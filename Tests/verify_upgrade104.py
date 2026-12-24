"""Compare Rootless packages before and after adding the album controls."""
import json
from pathlib import Path
import plistlib
import sys
import verify_upgrade92 as baseline

def compare(before, after):
    modes, old = before
    updated, new = after
    assert modes == updated and old.keys() == new.keys()
    control = Path("DEBIAN/control")
    assert b"Version: 1.2.6-103\n" in old[control]
    assert old[control].replace(b"Version: 1.2.6-103\n", b"Version: 1.2.6-104\n") == new[control]
    for path in baseline.INFOS:
        info = plistlib.loads(old[path])
        assert info["CFBundleVersion"] == "103"
        info["CFBundleVersion"] = "104"
        assert plistlib.loads(new[path]) == info
    config = baseline.PREFS/"Settings.json"
    module = baseline.MUSIC/"MusicPlus"
    changes = {p for p in old if old[p] != new[p]}
    # All three programs include the shared preference allowlist.
    assert changes == baseline.INFOS | baseline.PROGRAMS | {control, config, module}, changes
    for p in baseline.PROGRAMS | {module}:
        for key in (b"ccbMusicArtworkScale", b"ccbMusicExpandedArtworkScale"):
            assert new[p].count(key + b"\0") >= 2, (p, key)
    a, b = json.loads(old[config]), json.loads(new[config])
    assert b["MusicPlus"][0]["rows"].pop()["key"] == "MusicCoverSize"
    page = b.pop("MusicCoverSize")
    assert page[0]["rows"][0]["key"] == "ccbMusicExpandedArtworkScale"
    assert page[1]["rows"][0]["key"] == "resetCoverSizes"
    prior, now = [m["MusicPositions"][0]["rows"][0] for m in (a,b)]
    assert prior["key"] == "ccbMusicArtworkScale" and prior["default"] == .8
    prior.update(min=.4,step=.008,decimals=3,percentOfDefault=True)
    assert prior == now and a == b
    print("PASS 104: both keys in arm64 and arm64e, no other settings changed, identical audio and assets")

if __name__ == "__main__":
    assert __debug__ and len(sys.argv) == 3
    baseline.compare = compare
    baseline.verify(*sys.argv[1:],labels=("103","104"))
