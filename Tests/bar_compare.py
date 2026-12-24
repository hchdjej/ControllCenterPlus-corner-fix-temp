"""Use an existing demo directory, or generate the approved instrumental profile from source."""
import os,sys,pathlib,tempfile,wave,subprocess as sp,numpy as np,shutil
path=pathlib.Path
root=path(__file__).resolve().parents[1]
os.environ["PATH"]=os.defpath+":"+os.environ["PATH"]
with tempfile.TemporaryDirectory() as d:
    d=path(d)
    if len(sys.argv)>1:
        demo=path(sys.argv[1]).resolve()
    else:
        demo=d/"Bars65"
        shutil.copytree(root/"Preview/Bars65",demo)
        (d/"Album63").mkdir()
        shutil.copy(root/"Preview/Album63/sound.py",d/"Album63")
        sp.run([sys.executable,"music.py"],cwd=demo,check=True)
        sp.run(["cc","-O2","-std=c11",root/"Preview/Bars65/bands.c","-lm","-o",demo/"bands"],check=True)
        sp.run([sys.executable,"profile.py"],cwd=demo,check=True,stdout=sp.DEVNULL)
    with wave.open(str(demo/"audio.wav")) as w:
        assert (w.getframerate(),w.getnchannels(),w.getsampwidth())==(48000,1,2)
        pcm=w.readframes(w.getnframes())
    ref=np.fromfile(demo/"profile.bin",np.float32).reshape((-1,52))[:,:50]
    sp.run(["cc","-O2","-std=c11","-I"+str(root/"Tests/Fakes"),root/"Tests/BarReplay.c","-o",d/"replay","-lm"],check=True)
    data=sp.check_output([d/"replay"],input=pcm)
    computed=np.frombuffer(data,dtype=np.float32).reshape((-1,50))
    assert computed.shape==ref.shape==(2160,50)
    err=np.abs(computed-ref).max(0)
    print("Max absolute error (0...1) across 2,160 frames:", "48 bands",err[:48].max(),"bass",err[48],"energy",err[49])
    assert err[:48].max()<1.e-5 and err[48]<.0001 and err[49]<.0001
    print("PASS 103680 display levels from the demo recording, per-frame bass and loudness, stale RMS rejection")
