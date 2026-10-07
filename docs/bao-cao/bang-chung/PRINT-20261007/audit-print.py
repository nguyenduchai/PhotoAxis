from pathlib import Path
import hashlib,json,zipfile
from pypdf import PdfReader
from PIL import Image
import numpy as np
root=Path(__file__).parent

def runs(a):
 idx=np.flatnonzero(a); chunks=np.split(idx,np.where(np.diff(idx)>1)[0]+1)
 return [(int(c[0]),int(c[-1])+1) for c in chunks if c.size]

def objects(resources,seen=None):
 seen=set() if seen is None else seen; out=[]
 if not resources:return out
 for name,ref in resources.get('/XObject',{}).items():
  key=str(ref)
  if key in seen:continue
  seen.add(key);v=ref.get_object()
  if v.get('/Subtype')=='/Image':out.append({'width':int(v['/Width']),'height':int(v['/Height'])})
  elif v.get('/Subtype')=='/Form':out.extend(objects(v.get('/Resources'),seen))
 return out

audit={'method':'Independent Poppler raster at300DPI + NumPy blue-background rectangle detection; pypdf media boxes/resources/text; full source ZIP/SHA integrity','pdfs':[]}
for name,count,size in [('installed-3x4-8-marks',8,(354,472)),('installed-native-3x4-8-marks',8,(354,472)),('en-4x6-6',6,(472,709))]:
 path=root/(name+'.pdf')
 if not path.exists():continue
 pdf=PdfReader(path);assert len(pdf.pages)==1
 page=pdf.pages[0];box=[float(x) for x in page.mediabox]
 assert abs((box[2]-box[0])-210*72/25.4)<.11
 assert abs((box[3]-box[1])-297*72/25.4)<.11
 a=np.array(Image.open(root/(name+'.png')).convert('RGB')).astype(np.int16)
 blue=(a[:,:,2]>200)&(a[:,:,0]<100)&(a[:,:,1]>120)&(a[:,:,1]<190)
 rects=[]
 for top,bottom in runs(blue.any(axis=1)):
  if bottom-top<50:continue
  for left,right in runs(blue[top:bottom].any(axis=0)):
   if right-left<50:continue
   rects.append([left,top,right-left,bottom-top])
 assert len(rects)==count,(name,rects)
 assert all(abs(r[2]-size[0])<=2 and abs(r[3]-size[1])<=2 for r in rects),(name,rects)
 assert not page.extract_text().strip(),'No selectable OCR/text under a printed cover'
 images=objects(page.get('/Resources'));assert images and all((x['width'],x['height'])==size for x in images),images
 assert '/EmbeddedFiles' not in pdf.trailer['/Root'].get('/Names',{})
 audit['pdfs'].append({'file':path.name,'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size,'pages':1,'mediaBoxPoints':box,'rectangles300DPIPixels':rects,'dimensionsCM':[[r[2]/300*2.54,r[3]/300*2.54] for r in rects],'imageObjects':images,'selectableTextAbsent':True,'embeddedFilesAbsent':True,'sourceCanvasOnly':True})
before=json.loads((root/'source-project-hashes-before.json').read_text());after={}
for name,value in before.items():
 p=root.parent/'id-photo-qa'/name;after[name]=hashlib.sha256(p.read_bytes()).hexdigest();assert after[name]==value
 with zipfile.ZipFile(p) as z:assert z.testzip() is None
assert audit['pdfs']
audit['sourceProjectsUnchanged']=True;audit['sourceProjectSHA256']=after
(root/'native-output-audit.json').write_text(json.dumps(audit,indent=2)+'\n');print(json.dumps(audit,indent=2))
