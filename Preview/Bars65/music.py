from pathlib import Path
code=Path('../Album63/sound.py').read_text()
code=code[:code.index('sp.run(')].replace('dur=52','dur=36').replace('range(26)','range(18)').replace('if b==25: continue','if b==17: continue').replace('a=np.tanh(a*1.38)','''# tiny bell accents on each change of section, a short break leading to the comparison
for t in [5.75,11.75,17.75,23.75,29.75]:
 for j,nn in enumerate((81,85,88)):
  note(t+j*.125,nn,.058,1.1)
for j,nn in enumerate((69,73,76,80,85)):
 note(34+j*.088,nn,.065,1.5)
a+=lead*.09
a=np.tanh(a*1.47)''')
# Add the accents to the mix, not just the base chords.
code=code.replace('a+=lead\n# tiny','# tiny').replace('a+=lead*.09','a+=lead*1.045')
exec(code)
