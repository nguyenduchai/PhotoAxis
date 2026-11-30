"""Independent tester audit. Run with Python containing Pillow, numpy, pypdf.

Usage: python audit-outputs.py --input-root "$BUILD_ROOT/tester-qa"
Native QA artifacts stay outside Git. Poppler renders the PDFs independently.
"""
import argparse, hashlib, json, subprocess, zipfile
from pathlib import Path
from PIL import Image
from pypdf import PdfReader
import numpy as np

args = argparse.ArgumentParser()
args.add_argument('--input-root', type=Path, required=True)
root = args.parse_args().input_root

def digest(path): return hashlib.sha256(path.read_bytes()).hexdigest()
def runs(mask):
    indices = np.flatnonzero(mask)
    return [(int(p[0]), int(p[-1])+1) for p in np.split(indices, np.where(np.diff(indices)>1)[0]+1) if p.size]
def images(resources):
    result = []
    for value in (resources or {}).get('/XObject', {}).values():
        value = value.get_object()
        if value.get('/Subtype') == '/Image': result.append([int(value['/Width']), int(value['/Height'])])
        elif value.get('/Subtype') == '/Form': result += images(value.get('/Resources'))
    return result

audit = {'method': 'Poppler300DPI + pypdf resources/text + NumPy pixels + project ZIP/SHA', 'pdfs': []}
cases = [('vi-3x4-8-marks.pdf', 1, 8, [354,472]), ('vi-native-3x4-8-marks.pdf', 1, 8, [354,472]),
         ('vi-privacy-print.pdf', 1, 1, [354,472]), ('vi-sheet-export.pdf', 2, None, [2480,3508]),
         ('vi-sheet-native.pdf', 2, None, [2480,3508])]
for name, pages, copies, size in cases:
    path = root/name
    reader = PdfReader(path)
    assert len(reader.pages) == pages
    assert '/EmbeddedFiles' not in reader.trailer['/Root'].get('/Names', {})
    page_records = []
    for page in reader.pages:
        box = [float(x) for x in page.mediabox]
        assert abs(box[2]-box[0]-210*72/25.4) < .11
        assert abs(box[3]-box[1]-297*72/25.4) < .11
        assert not page.extract_text().strip()
        payload = images(page.get('/Resources'))
        assert payload and all(item == size for item in payload), (name,payload)
        page_records.append({'mediaBoxPoints': box, 'imageDimensions': payload})
    record = {'file': name, 'sha256': digest(path), 'pages': pages, 'pageChecks': page_records,
              'selectableTextAbsent': True, 'embeddedFilesAbsent': True}
    if copies and 'privacy' not in name:
        prefix = root/(path.stem+'-poppler')
        subprocess.run(['pdftoppm','-singlefile','-png','-r','300',str(path),str(prefix)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
        a = np.array(Image.open(str(prefix)+'.png').convert('RGB')).astype(np.int16)
        blue = (a[:,:,2]>200)&(a[:,:,0]<100)&(a[:,:,1]>120)&(a[:,:,1]<190)
        rectangles = []
        for top,bottom in runs(blue.any(axis=1)):
            if bottom-top < 50: continue
            for left,right in runs(blue[top:bottom].any(axis=0)):
                if right-left >= 50: rectangles.append([left,top,right-left,bottom-top])
        assert len(rectangles) == copies, rectangles
        assert all(abs(r[2]-size[0]) <= 2 and abs(r[3]-size[1]) <= 2 for r in rectangles)
        record['rectangles300DPIPixels'] = rectangles
    audit['pdfs'].append(record)

with zipfile.ZipFile(root/'vi-privacy.paxis') as archive:
    assert archive.testzip() is None
    model = json.loads(archive.read('document.json'))
    cover = model['layers'][-1]
    assert cover['name'] == 'Che nội dung' and cover['isLocked'] and cover['isVisible']
    x,y = int(cover['transform'][2]),int(cover['transform'][5])
    w,h = int(cover['shape']['size']['width']),int(cover['shape']['size']['height'])
    original = np.array(Image.open(root.parent/'id-photo-qa/native-id-3x4.png').convert('RGBA'))
    output = np.array(Image.open(root/'vi-privacy.png').convert('RGBA'))
    assert original.shape == output.shape == (472,354,4)
    mask = np.zeros((472,354),dtype=bool); mask[y:y+h,x:x+w] = True
    assert np.array_equal(original[~mask],output[~mask])
    assert (output[mask] == [0,0,0,255]).all()
    audit['privacy'] = {'coverXYWH': [x,y,w,h], 'outsidePixelsUnchanged': True,
                        'coverOpaqueBlack': True, 'projectRetainsOriginalSources': True,
                        'flattenedPNGSize': [354,472], 'sha256': digest(root/'vi-privacy.png')}

expected_hashes = {'native-id-3x4.paxis':'f59ddcaea5e70bb6e652ef4e1c4253bed89fe96546abbc211ab04c03d96ba275',
                   'native-id-4x6.paxis':'2c938f4c0bbae5c8e9bf63a735f24b9d4ba570aa712d03fdfc47842c6ef0d613'}
for name, expected in expected_hashes.items():
    path = root.parent/'id-photo-qa'/name
    assert digest(path) == expected
    with zipfile.ZipFile(path) as archive: assert archive.testzip() is None
audit['sourceProjectsUnchanged'] = expected_hashes
whole = (root/'vi-ocr.txt').read_text().strip().splitlines()
roi = (root/'vi-ocr-roi.txt').read_text().strip().splitlines()
expected = ['HỒ SƠ ĐIỀU TRA','Tài liệu kiểm thử tiếng Việt','Không suy đoán phần không đọc được','DỮ LIỆU NGOÀI VÙNG OCR']
assert whole == expected
assert len(roi) == 3 and expected[-1] not in roi
audit['ocr'] = {'wholeExact': True, 'roiExcludesFourthLine': True, 'roiExact': roi == expected[:3],
                'expectedROI': expected[:3], 'actualROI': roi, 'manualReviewRequired': roi != expected[:3]}
assert not (root/'nup-should-not-exist.pdf').exists()
audit['rejectedNupOutputAbsent'] = True
(root/'native-output-audit.json').write_text(json.dumps(audit,ensure_ascii=False,indent=2)+'\n')
print(json.dumps(audit,ensure_ascii=False,indent=2))
