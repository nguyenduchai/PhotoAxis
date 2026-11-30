#!/usr/bin/env python3
"""Read-only audit of the synthetic native QA outputs; no app import or rendering."""
import hashlib,json,pathlib,struct,subprocess,sys,zipfile
root=pathlib.Path(sys.argv[1])
sha=lambda data:hashlib.sha256(data).hexdigest()
with zipfile.ZipFile(root/'native-probe-24mp-10layers.paxis') as before, zipfile.ZipFile(root/'runtime-native-edited.paxis') as after:
    assert before.testzip() is None and after.testzip() is None
    a=json.loads(before.read('document.json'));b=json.loads(after.read('document.json'))
    assert len(a['layers'])==10 and len(b['layers'])==11
    assert a['layers']==b['layers'][:10]
    assert b['layers'][-1]['text']['text']=='PhotoAxis runtime check'
    assert a['canvas']==b['canvas']=={'width':6000,'height':4000}
    assert a['ppi']==b['ppi']==144
    assets=[]
    for name in before.namelist():
        if name.startswith('assets/'):
            assert before.read(name)==after.read(name)
            assert sha(before.read(name))==name.split('/')[1]
            assets.append({'path':name,'sha256':sha(before.read(name)),'byteIdentical':True})
    project={'zipCRC':'PASS','originalLayerCount':10,'savedLayerCount':11,'originalLayersUnchanged':True,
             'newText':'PhotoAxis runtime check','textInputMethod':'clipboard paste + CmdReturn; NOT IME evidence',
             'canvas':b['canvas'],'ppi':b['ppi'],'assets':assets,'formatVersion':b['formatVersion']}
# Independent JPEG segment parsing, separate from the app export pipeline.
data=(root/'runtime-native-web.jpg').read_bytes();assert data[:2]==b'\xff\xd8'
pos=2;size=None;dpi=None;iccParts={};iccTotal=None;jfifUnits=None;exif=None
while pos<len(data):
    assert data[pos]==255
    while data[pos]==255:pos+=1
    marker=data[pos];pos+=1
    if marker in (0xda,0xd9):break
    n=int.from_bytes(data[pos:pos+2],'big');payload=data[pos+2:pos+n];pos+=n
    if marker in (0xc0,0xc1,0xc2):
        depth,height,width,components=struct.unpack('>BHHB',payload[:6]);size=(width,height)
        assert depth==8 and components==3
    if marker==0xe0 and payload.startswith(b'JFIF\0'):
        jfifUnits=payload[7];x,y=struct.unpack('>HH',payload[8:12]);dpi=(x,y) if jfifUnits==1 else None
    if marker==0xe1 and payload.startswith(b'Exif\0\0'):
        exif=payload[6:]
    if marker==0xe2 and payload.startswith(b'ICC_PROFILE\0'):
        iccParts[payload[12]]=payload[14:];iccTotal=payload[13]
if exif:
    order='>' if exif[:2]==b'MM' else '<'
    assert exif[:2] in (b'MM',b'II')
    assert struct.unpack_from(order+'H',exif,2)[0]==42
    offset=struct.unpack_from(order+'I',exif,4)[0]
    count=struct.unpack_from(order+'H',exif,offset)[0];tags={}
    for i in range(count):
        entry=offset+2+i*12
        tag,kind,n=struct.unpack_from(order+'HHI',exif,entry)
        if tag in (282,283):
            assert kind==5 and n==1
            at=struct.unpack_from(order+'I',exif,entry+8)[0]
            num,den=struct.unpack_from(order+'II',exif,at);tags[tag]=num/den
        if tag==296:
            assert kind==3 and n==1
            tags[tag]=struct.unpack_from(order+'H',exif,entry+8)[0]
    assert tags[296]==2
    dpi=(tags[282],tags[283])
assert size==(2048,1365) and dpi==(144,144)
assert iccTotal and sorted(iccParts)==list(range(1,iccTotal+1))
icc=b''.join(iccParts[i] for i in sorted(iccParts))
assert icc[36:40]==b'acsp' and b'sRGB' in icc
metadata=subprocess.check_output(['sips','-g','pixelWidth','-g','pixelHeight','-g','dpiWidth','-g','dpiHeight','-g','profile',str(root/'runtime-native-web.jpg')],text=True)
assert 'sRGB IEC61966-2.1' in metadata
result={'pass':True,'scope':'Native open/pan/cancel/paste/Save As/Web JPEG on synthetic 24MP project; not full A39 or IME qualification',
        'project':project,'jpeg':{'width':size[0],'height':size[1],'dpiWidth':dpi[0],'dpiHeight':dpi[1],
        'depth':depth,'components':components,'iccBytes':len(icc),'profile':'sRGB IEC61966-2.1',
        'resolutionSource':'EXIF TIFF resolution in inches','jfifUnits':jfifUnits,
        'decoder':'independent Python JPEG segment parser + sips metadata'},
        'fileSHA256':{name:sha((root/name).read_bytes()) for name in ['native-probe-24mp-10layers.paxis','runtime-native-edited.paxis','runtime-native-web.jpg']}}
print(json.dumps(result,ensure_ascii=False,indent=2))
