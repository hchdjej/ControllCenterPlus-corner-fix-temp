"""Validate the shipped logs. Pass --baseline DIR to also compare the
reference functions against an independent copy of the version 79 source."""
import argparse
import re
from pathlib import Path

tests=Path(__file__).resolve().parent
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--baseline',type=Path)
parser.add_argument('--pairs',type=Path,default=tests/'results-2B-80.txt')
parser.add_argument('--sources',type=Path,default=tests/'sources-2B-80.txt')
args=parser.parse_args()
if args.baseline:
    ref=(tests/'reference79.h').read_text()
    def method(text,name):
        i=text.index('static inline double '+name+'(')
        return text[i:text.index('\n}',i)+2]
    for filename,new,old in [('MusicPlus/AlbumMath.h','FMRingEnvelope79','FMRingEnvelope'),
                             ('Common/CCPMSparkFit79.h','CCPMBaselineFit79','CCPMStartFit79')]:
        original=(args.baseline/filename).read_text()
        assert method(ref,new).replace(new,old)==method(original,old)
    for f in ('MusicPlus/AlbumSignal.h','Common/CCPMMotion.h','Common/CCPMContinuity79.h',
              'Common/CCPMVisualHealth77.h','Common/CCPMAlbumLayout76.h','Common/MusicBars.h'):
        assert (args.baseline/f).read_bytes()==(tests.parent/f).read_bytes()
    print('PASS original 79 ring and fit methods and shared signal, clock, layout and motion code.')

full=args.pairs.read_text().splitlines()
split=args.sources.read_text().splitlines()
def read(lines,prefix):
    rows=[row for row in lines if row.startswith(prefix)]
    assert len(rows)==1,(prefix,len(rows))
    return {k:int(v) for k,v in re.findall(r'(\w+)=(\d+)\b',rows[0])}
assert full[0].startswith('sessions=40000 x 50000 ticks, ') and 'full_stride=1 seed=17192080' in full[0]
marks=[re.fullmatch(r'sessions (\d+) pairs (\d+) wall ([0-9.]+) s running checksums ([a-f0-9]{16}) ([a-f0-9]{16})',row)
       for row in full if row.startswith('sessions ')]
assert len(marks)==40
for i,m in enumerate(marks,1):
    assert m and int(m[1])==i*1000 and int(m[2])==i*50_000_000 and float(m[3])>0
tot=read(full,'pairs=')
activity=read(full,'interruption_window=')
assert tot['pairs']==tot['active']==tot['full_geometry']==2_000_000_000
for v in [79,80]:
    picked=read(full,f'v{v} unavailable=')
    vis=read(full,f'v{v} birth_attempts=')
    assert not (picked['missing_or_false'] or picked['expired'] or vis['false_births'])
    assert picked['unavailable']==activity['no_usable_source']
    assert vis['birth_attempts']>=vis['clipped_at_birth'] and vis['spline_passes']>=tot['pairs']
    assert any(row.startswith(f'v{v} birth_attempts=') and row.endswith('checksum='+marks[-1][4+v-79]) for row in full)
    counts={m:read(split,f'{m} v{v} ') for m in ('normal','recording_compact','recording_expanded_cool',
             'recording_expanded_hot','recording_expanded_all','all')}
    all_ticks=counts['all']
    wide=counts['recording_expanded_all']
    assert all_ticks['n']==tot['pairs'] and all(all_ticks[k]==value for k,value in picked.items())
    assert all_ticks['concurrent_options']==activity['concurrent_options']
    assert wide['n']==tot['recording_expanded'] and wide['n']+counts['recording_compact']['n']==tot['recording']
    assert counts['recording_expanded_hot']['n']==tot['hot_recording_expanded']
    for key,value in all_ticks.items():
        assert counts['normal'][key]+counts['recording_compact'][key]+wide[key]==value
        assert counts['recording_expanded_cool'][key]+counts['recording_expanded_hot'][key]==wide[key]
    print(f"v{v} recorded + expanded. {wide['n']:,} ticks, {wide['held_while_fresher']:,} repeated with a fresher alternative, {wide['behind_64ms']:,} behind by 64 ms or more.")
print('PASS 40 milestones, 2,000,000,000 paired active ticks at full geometry. All source subtotals reconcile.')
