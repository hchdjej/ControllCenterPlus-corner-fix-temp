"""Rebuild traces with the root of an extracted 55 source archive as argument."""
from pathlib import Path
import sys
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root.parents[1]/'Tests'))
from one56 import run
old=Path(sys.argv[1]).resolve()
for version,path in ((55,old),(56,root.parents[1])):
    assert f'Version: 1.2.6-{version}' in (path/'control').read_text()
    run(path,root/f'trace{version}.csv')
