"""Generate a local 12 s mono/24 kHz test fixture for the accelerated replays."""
import math, random, struct, sys, wave
rng=random.Random(79)
data=bytearray()
for i in range(12*24000):
    t=i/24000
    a=t%0.48
    x=.25*math.sin(2*math.pi*(100*t+13*math.sin(2.1*t)))
    x+=.26*math.exp(-8*a)*math.sin(2*math.pi*(35*a+4*(1-math.exp(-20*a))))
    x+=.19*math.sin(2*math.pi*(370*t+83*math.sin(t*3.1)))
    x+=.18*math.sin(2*math.pi*(1400*t+14*math.sin(t*8)))
    x+=.12*math.exp(-8*(t%.24))*rng.uniform(-1,1)
    data.extend(struct.pack('<h',int(32767*x)))
with wave.open(sys.argv[1],'wb') as f:
    f.setparams((1,2,24000,0,"NONE","not compressed"))
    f.writeframes(data)
