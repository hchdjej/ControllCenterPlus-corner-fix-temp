"""Optional offline comparison. Run with the old, new and separate FlexMusic Rootless DEBs, in that order."""
from pathlib import Path
from tempfile import TemporaryDirectory
import hashlib
import json
import plistlib
import subprocess
import sys

def field(deb, key):
    return subprocess.check_output(['dpkg-deb','-f',deb,key],text=True).strip()
def content(root):
    return {p.relative_to(root):hashlib.sha256(p.read_bytes()).digest()
            for p in root.rglob('*') if p.is_file()}
def unpack(deb,root):
    subprocess.run(['dpkg-deb','-x',deb,root],check=True)

def compare(old,new,separate):
    assert field(old,'Package')==field(new,'Package')=='com.saoqiang.controllcenter'
    assert field(separate,'Package')!=field(new,'Package')
    subprocess.run(['dpkg','--compare-versions',field(old,'Version'),'lt',field(new,'Version')],check=True)
    assert all(field(d,'Architecture')=='iphoneos-arm64' for d in (old,new,separate))
    lib=Path('var/jb/Library')
    schema=lib/'PreferenceBundles/ControllCenterPlusPrefs.bundle/Settings.json'
    module=lib/'ControlCenter/Bundles/MusicPlus.bundle'
    with TemporaryDirectory() as folder:
        root=Path(folder)/'upgrade'
        unpack(separate,root)
        protected=content(root)
        unpack(old,root)
        before=json.loads((root/schema).read_text())
        clean=Path(folder)/'clean'
        unpack(new,clean)
        files=content(clean)
        assert all(k.is_relative_to(lib) for k in files)
        assert not protected.keys() & files.keys()
        # dpkg -x alone overlays files. Model removal of obsolete package-owned data.
        retired=set(content(root))-protected.keys()-files.keys()
        assert retired <= {schema.with_name("SpectrumPreview.plist")}
        for path in retired: (root/path).unlink()
        # The bundle must be independent of the existing class and domain.
        cfg=plistlib.loads((clean/module/'Info.plist').read_bytes())
        oldcfg=plistlib.loads((root/module.parent/'FlexMusic.bundle/Info.plist').read_bytes())
        for key in ('CFBundleIdentifier','NSPrincipalClass','CFBundleExecutable','CFBundleDisplayName'):
            assert cfg[key]!=oldcfg[key]
        for _ in range(2):
            unpack(new,root)
            assert content(root)=={**protected,**files}
        after=json.loads((root/schema).read_text())
        if "MusicBackground" not in before:
            assert after["MusicPlus"][0]["rows"].pop()==dict(kind="page",key="MusicBackground",title="Video Nền Music Plus",note="Chọn Ảnh Hoặc Video")
            bg=after.pop("MusicBackground")[0]
            assert bg["title"]=="Video Nền"
            enabled,hidden=bg["rows"]
            assert enabled["default"] is False and hidden["default"] is False
            assert enabled["children"]==[dict(kind="musicBackground",title="Chọn Hình Nền",key="ccbMusicBackgroundMaterial",default="",note="Chọn Ảnh Hoặc Video")]
        if "MusicInfo" not in before:
            assert after["MusicPlus"][0]["rows"].pop()["key"]=="MusicInfo"
            added=after.pop("MusicInfo")
            assert [len(g["rows"]) for g in added]==[3,4]
            assert all(r["default"] is False for g in added for r in g["rows"] if r["kind"]=="toggle")
        if "MusicSpectrum" not in before:
            assert after["MusicPlus"][0]["rows"].pop()["key"]=="MusicSpectrum"
            assert [len(g["rows"]) for g in after.pop("MusicSpectrum")]==[6,4,9]
        if not any(r["key"]=="ccbMusicRhythmBarStyle" for g in before.get("MusicAlbum",[]) for r in g["rows"]):
            assert after["MusicAlbum"][2]["rows"].pop(1)==dict(kind="musicBarStyle",
                key="ccbMusicRhythmBarStyle",title="Kiểu Thanh Nhạc",default=0,
                requires="ccbMusicRhythmParticlesEnabled",
                values=["Chỉ hiện hạt","Sóng chân bìa","Sóng đôi","Vòm LED","Hạt nhạc","Quỹ đạo"])
        if "MusicAlbum" not in before:
            assert after["MusicPlus"][0]["rows"].pop()["key"]=="MusicAlbum"
            assert [len(g["rows"]) for g in after.pop("MusicAlbum")]==[3,8,6,3,4]
        if not any(r["key"]=="ccbMusicCornerGIFEnabled" for g in before.get("MusicLayout",[]) for r in g["rows"]):
            added=after["MusicLayout"][1]["rows"].pop()
            assert added["key"]=="ccbMusicCornerGIFEnabled" and added["default"] is False
            assert [r["key"] for r in added["children"]]==["ccbMusicCornerGIF"+k for k in ("Asset","Size","OffsetX","OffsetY")]
            assert added["children"][1]["max"]==300 and added["children"][1]["default"]==50
        if "MusicMisc" not in before:
            assert after["MusicLayout"][1]["rows"].pop()["key"]=="MusicMisc"
            assert after.pop("MusicMisc")
        else:
            old_footer=before["MusicMisc"][0]["footer"]
            before["MusicMisc"][0]["footer"]=old_footer.replace("chữ Phát nhạc.", "chữ saoqiang.")
            assert "chữ saoqiang." in after["MusicMisc"][0]["footer"]
        if "MusicPlus" not in before:
            assert after['Root'][1]['rows'].pop(0)['key']=='MusicPlus'
            for page in ('MusicPlus','MusicLayout','MusicPositions'):
                assert after.pop(page)
        assert after==before
        print('PASS',field(old,'Version'),'to',field(new,'Version'),len(files),'payload files,',
              len(protected),'separate files unchanged, prior rows unchanged, spectrum page verified')
if __name__=='__main__':
    compare(*sys.argv[1:])
