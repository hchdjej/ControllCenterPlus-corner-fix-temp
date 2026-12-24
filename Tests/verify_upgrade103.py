"""Compare a 102 package and its Music Plus update without installing either."""
from pathlib import Path
import sys
import plistlib
import verify_upgrade92 as baseline

def compare(before, after):
    modes, old = before
    updated, new = after
    assert modes == updated and old.keys() == new.keys()
    control = Path("DEBIAN/control")
    assert b"Version: 1.2.6-102\n" in old[control]
    assert old[control].replace(b"Version: 1.2.6-102\n", b"Version: 1.2.6-103\n") == new[control]
    for p in baseline.INFOS:
        info = plistlib.loads(old[p])
        assert info["CFBundleVersion"] == "102"
        info["CFBundleVersion"] = "103"
        assert plistlib.loads(new[p]) == info
    module = baseline.MUSIC/"MusicPlus"
    for key in (b"mergeFrom:sameApp:skipping:", b"applyFallbackStatus",
                b"_MPNowPlayingInfoPropertyIsLiveStream", b"_MPNowPlayingInfoPropertyExternalContentIdentifier"):
        assert new[module].count(key+b"\0") >= 2
    prefs=baseline.PREFS/"ControllCenterPlusPrefs"
    assert new[prefs].count(b"CCPMBarStylePicker\0")>=2
    assert new[prefs].count(b"_UIFontTextStyleBody\0")>=2
    for symbol in (b"fitInk:", b"setSpectrumHeight:gap:", b"roundArtwork", b"rimMargin"):
        assert new[module].count(symbol+b"\0")>=2
    changes = {p for p in old if old[p] != new[p]}
    assert changes == baseline.INFOS | {control, module, prefs}, changes
    print("PASS only MusicPlus, preferences binaries and release numbers changed")

if __name__ == "__main__":
    assert __debug__ and len(sys.argv) == 3
    baseline.compare = compare
    baseline.verify(*sys.argv[1:],labels=("102","103"))
