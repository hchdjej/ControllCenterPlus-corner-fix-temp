from pathlib import Path
import re,json
source=Path('Prefs/Language84.m').read_text()
entries=re.findall(r'@"([^"\n]+)":@"([^"\n]+)"',source)
d=dict(entries)
assert len(entries)==len(d)
for vi,zh in entries:
    spec=r'%[\d.l]*[@a-z]'
    assert re.findall(spec,vi)==re.findall(spec,zh),vi
    assert vi.count(r'\n')==zh.count(r'\n')
    assert re.search('[一-龥]',zh) or zh=='1×1、1×2 和 2×1',zh
pages=json.loads(Path('Prefs/Resources/Settings.json').read_text())
def visible(obj,field=''):
    if isinstance(obj,dict):
        for k,v in obj.items():yield from visible(v,k)
    elif isinstance(obj,list):
        for v in obj: yield from visible(v,field)
    elif isinstance(obj,str) and field in ('title','values','note','footer','hint'):
        if obj and obj not in ('GIF GIF GIF','Safari') and any(ch.isalpha() for ch in obj):
            yield obj
words=set(visible(pages))
assert not words-d.keys(),words-d.keys()
for path in Path('Prefs').glob('*.[mh]'):
    for v in re.findall(r'CCText84\(@"([^"]+)"\)',path.read_text()):assert v in d,v
root=Path('Prefs/Settings.m').read_text()
for item in ('©2026 saoqiang · 控制中心合集','Ngôn Ngữ','简体中文','Tiếng Việt'):
    assert item in root
print('PASS',len(pages),'settings pages,',len(words),'unique labels and notes,',len(entries),'translations. Format specifiers preserved.')
