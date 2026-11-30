#!/usr/bin/env python3
"""Recheck GUI outputs. Requires Pillow/NumPy; argument = external id-photo-qa folder.

Original reference credit and prepared green fixture are in fixture-provenance.json.
This script only reads images; it does not edit them or simulate a GUI operation.
"""
import hashlib, io, json, pathlib, sys, zipfile
import numpy as np
from PIL import Image

root = pathlib.Path(sys.argv[1])
digest = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()

def read_project(name, original_bytes):
    with zipfile.ZipFile(root / name) as archive:
        assert archive.testzip() is None
        model = json.loads(archive.read('document.json'))
        images = [l for l in model['layers'] if l['type'] == 'image']
        hidden = [l for l in images if not l['isVisible']]
        visible = [l for l in images if l['isVisible']]
        assert len(hidden) == len(visible) == 1
        assert archive.read('assets/' + hidden[0]['sourceID']) == original_bytes
        for source in model['sources']:
            assert hashlib.sha256(archive.read('assets/' + source['id'])).hexdigest() == source['id']
        derived_bytes = archive.read('assets/' + visible[0]['sourceID'])
        derived = np.asarray(Image.open(io.BytesIO(derived_bytes)).convert('RGBA'))
        proof = dict(crcValid=True, immutableOriginalBytesAndSHA256=True,
                     canvas=model['canvas'], ppi=model['ppi'], layers=len(model['layers']),
                     formatVersion=model['formatVersion'], sha256=digest(root / name))
        return model, derived, derived_bytes, proof

model, derived, cutout_bytes, automatic = read_project('native-auto-cutout.paxis', (root/'nasa-S69-31741.jpg').read_bytes())
png = Image.open(root/'native-auto-transparent.png')
pixels = np.asarray(png.convert('RGBA'))
assert pixels.shape == derived.shape and np.array_equal(pixels, derived)
automatic.update(nativeExportSize=png.size, pngDPI=png.info.get('dpi'),
                 opaqueDerivedPixels=int(np.count_nonzero(derived[:,:,3] == 255)),
                 opaquePixelsChangedDuringExport=0,
                 transparentExportPixels=int(np.count_nonzero(pixels[:,:,3] == 0)),
                 exportRGBAComparedToDerivedMaxDifference=0,
                 exportSHA256=digest(root/'native-auto-transparent.png'))
results = {'autoCutout': automatic}
for size, original, expected in [('3x4', (root/'vision-green-fixture.png').read_bytes(), (354,472)),
                                 ('4x6', cutout_bytes, (472,709))]:
    model, _, _, proof = read_project(f'native-id-{size}.paxis', original)
    png = Image.open(root/f'native-id-{size}.png'); pixels = np.asarray(png.convert('RGBA'))
    assert png.size == expected and model['canvas'] == dict(width=expected[0], height=expected[1])
    assert model['ppi'] == 300 and all(abs(v - 300) < 0.02 for v in png.info['dpi'])
    assert np.all(pixels[:,:,3] == 255) and list(pixels[0,0]) == [70,153,229,255]
    for layer in model['layers']:
        if layer['type'] == 'image': assert layer['transform'][0] == layer['transform'][4]
    proof.update(nativePNGDimensions=expected, nativePNGdpi=png.info['dpi'], uniformScale=True,
                 opaqueBlueCorner=[70,153,229,255], allPNGpixelsOpaque=True,
                 exportSHA256=digest(root/f'native-id-{size}.png'))
    results['id'+size] = proof
print(json.dumps(results, indent=2))
