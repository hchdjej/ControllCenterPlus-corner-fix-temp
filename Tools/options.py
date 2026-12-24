#!/usr/bin/env python3
"""Derive an exact preference allowlist from the settings model."""
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
def generate():
    pages = json.loads((root/"Prefs/Resources/Settings.json").read_text())
    # Also include choices managed by the theme and video galleries.
    keys = {"ccbLanguageZH", "ccbCurrentThemeName", "ccbVideoVolumePreferTile"}
    keys.update({"ccbMusicPreviousAsset", "ccbMusicPlayAsset", "ccbMusicPauseAsset", "ccbMusicNextAsset"})
    for name in ("Previous","Play","Pause","Next"):
        keys.update("ccbMusic"+name+suffix for suffix in ("Scale94","Offset94"))
    keys.add("ccbModuleGIFConnectivityEnabled")  # previous group switch, read-only fallback
    for slot in range(len(pages["ModuleGIF"]),64):
        keys.update(f"ccbModuleGIF{slot}{field}" for field in ("System","Enabled","Asset","Scale","X","Y"))
    for group in pages["ModuleGIF"]:
        for target in (item for row in group["rows"] for item in row["children"]):
            assert target["key"].endswith("Asset")
            keys.update(target["key"][:-5]+field for field in ("Scale","X","Y"))
    # Inline controls follow the selected spectrum effect or stored album style.
    keys.update(f"ccbMusicFX110{style}{mode}{field}" for style in range(1,6)
                for mode in "CE" for field in ("Width","Height","X","Y","Gain","Speed"))
    keys.update(f"ccbMusicZoom110{style}{mode}" for style in (0,*range(4,14)) for mode in "CE")
    keys.update(f"ccbVideo{i:02d}{field}" for i in range(57,64) for field in ("Asset","Enabled","System"))
    for groups in pages.values():
        for group in groups:
            for row in group["rows"]:
                for field in [row, *row.get("children", [])]:
                    if "default" in field:
                        keys.add(field["key"])
    return """// Generated with python3 Tools/options.py
#pragma once
#include <stdbool.h>
#include <string.h>

static inline bool CCKeyIsOption(const char *key) {
    if (!key) return false;
    static const char *const keys[] = {
""" + "".join(f'        "{key}",\n' for key in sorted(keys)) + """    };
    size_t lo=0, hi=sizeof(keys)/sizeof(*keys);
    while (lo<hi) {
        size_t mid=lo+(hi-lo)/2;
        int cmp=strcmp(key,keys[mid]);
        if (cmp==0) return true;
        if (cmp<0) hi=mid;
        else lo=mid+1;
    }
    return false;
}
"""
if __name__ == "__main__":
    (root/"Common/Options.h").write_text(generate())
