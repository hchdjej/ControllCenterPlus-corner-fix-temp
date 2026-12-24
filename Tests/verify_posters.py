"""Run from source root. Pass both new DEBs, optionally --old with v23 RootHide.
No crash log or user files are needed for this regression check.
"""
import argparse
from pathlib import Path
import struct, subprocess, tempfile, uuid

def slices(binary):
    magic,n=struct.unpack_from('>II',binary)
    assert magic==0xcafebabe and n==2
    for i in range(n):
        cpu,sub,offset,size,_=struct.unpack_from('>IIIII',binary,8+20*i)
        assert cpu==0x100000c
        b=binary[offset:offset+size]
        assert len(b)==size and struct.unpack_from('<I',b)[0]==0xfeedfacf
        pos=32
        ident=None
        table=None
        for _ in range(struct.unpack_from('<I',b,16)[0]):
            cmd,sz=struct.unpack_from('<II',b,pos)
            assert sz>=8 and pos+sz<=len(b)
            if cmd==0x1b: ident=str(uuid.UUID(bytes=b[pos+8:pos+24]))
            if cmd==2: table=struct.unpack_from('<4I',b,pos+8)
            pos+=sz
        assert ident and table
        yield sub&0xffffff,ident,b,table

def check(package,old=False):
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(['dpkg-deb','-x',package,tmp],check=True)
        runtime=next(Path(tmp).rglob('ControllCenterPlus.dylib'))
        prefs=next(Path(tmp).rglob('ControllCenterPlusPrefs'))
        for path in [runtime] if old else [runtime,prefs]:
            seen=set()
            for subtype,ident,b,table in slices(path.read_bytes()):
                seen.add(subtype)
                if old:
                    if subtype!=2: continue
                    assert ident=='35ab69d9-e855-38a9-8653-73a1487d9398'
                    sym,n,strings,_=table
                    functions={}
                    for i in range(n):
                        index,kind,section,desc,addr=struct.unpack_from('<IBBHQ',b,sym+16*i)
                        if section==1 and addr<=0x49978:
                            functions[addr]=b[strings+index:].split(b'\0',1)[0]
                    start=max(functions)
                    assert functions[start].endswith(b'__prepare_block_invoke') and 0x49978-start==224
                    assert b'imageWithContentsOfFile:' in b
                    print('PASS old RootHide arm64e UUID and offset 0x49978 = __prepare_block_invoke +224')
                    continue
                assert ident!='35ab69d9-e855-38a9-8653-73a1487d9398'
                for forbidden in [b'imageWithContentsOfFile:',b'imageByPreparingForDisplay',b'initWithContentsOfFile:cache:']:
                    assert forbidden not in b
                for required in [b'_CGImageSourceCreateWithURL',b'_CGImageSourceCreateThumbnailAtIndex',b'_kCGImageSourceThumbnailMaxPixelSize']:
                    assert required in b,required
                if path==prefs:
                    assert b'_CGImageDestinationFinalize' in b
                print('PASS',package.name,path.name,'arm64e' if subtype==2 else 'arm64',ident,'ImageIO, no UIImage file-path selectors')
            assert seen=={0,2}

def check_sources():
    s=Path('Runtime/VideoBackdrop.m').read_text()
    start=s.index('static void prepare(')
    worker=s[start:s.index('static void prepareAsset(',start)]
    assert 'dispatch_async(mediaQueue,' in worker
    assert 'CCVDecodeImage(' in worker and 'dispatch_get_main_queue()' in worker
    assert 'if (clips[key]!=clip) return;' in worker
    assert 'imageWithCGImage' not in worker
    for source in (worker,Path('Common/VideoImage.h').read_text(),Path('Prefs/VideoImport.m').read_text()):
        for name in ('UIImage','UIScreen','UIApplication','dispatch_sync('):
            assert name not in source,name
    assert 'layer.contents=poster' in s
    print('PASS poster helper and worker source checks')
if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--old',type=Path)
    parser.add_argument('packages',nargs='*',type=Path)
    args=parser.parse_args()
    check_sources()
    if args.old: check(args.old,True)
    for package in args.packages: check(package)
