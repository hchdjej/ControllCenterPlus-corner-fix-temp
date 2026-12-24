"""python3 samples.py mono24k-s16.wav positions.txt"""
import pathlib, subprocess,sys,tempfile,wave
with tempfile.TemporaryDirectory() as tmp, wave.open(sys.argv[1]) as f:
 assert (f.getframerate(),f.getnchannels(),f.getsampwidth())==(24000,1,2) and f.getnframes()>=280800
 exe=tmp+'/source'
 subprocess.run(['cc','-Wall','-Wextra','-Werror','-std=c11','-O2',str(pathlib.Path(__file__).with_name('sample76.c')),'-lm','-o',exe],check=True)
 with open(sys.argv[2],'wb') as out:
  subprocess.run([exe],input=f.readframes(280800),stdout=out,check=True)
