"""Compare a 101 package and its Music Plus update without installing either."""
from pathlib import Path
import sys
import plistlib
import verify_upgrade92 as baseline

def compare(before, after):
    modes, old = before
    updated, new = after
    assert modes == updated and old.keys() == new.keys()
    control = Path("DEBIAN/control")
    assert b"Version: 1.2.6-101\n" in old[control]
    assert old[control].replace(b"Version: 1.2.6-101\n", b"Version: 1.2.6-102\n") == new[control]
    for p in baseline.INFOS:
        info = plistlib.loads(old[p])
        assert info["CFBundleVersion"] == "101"
        info["CFBundleVersion"] = "102"
        assert plistlib.loads(new[p]) == info
    module = baseline.MUSIC/"MusicPlus"
    for key in (b"mergeFrom:sameApp:skipping:", b"applyFallbackStatus",
                b"_MPNowPlayingInfoPropertyIsLiveStream", b"_MPNowPlayingInfoPropertyExternalContentIdentifier"):
        assert new[module].count(key+b"\0") >= 2
    changes = {p for p in old if old[p] != new[p]}
    assert changes == baseline.INFOS | {control, module}, changes
    print("PASS only MusicPlus binary and release numbers changed")

if __name__ == "__main__":
    assert __debug__ and len(sys.argv) == 3
    baseline.compare = compare
    baseline.verify(*sys.argv[1:],labels=("101","102"))
