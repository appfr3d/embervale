"""Original 18-second folk cue. Procedural plucked strings, pipe and frame drum."""
import wave
import numpy as np
rate=48000
mix=np.zeros((18*rate,2))
rng=np.random.default_rng(71)

def put(at,waveform,pan=0.):
    start=round(at*rate)
    count=min(len(waveform),len(mix)-start)
    mix[start:start+count]+=waveform[:count,None]*np.array([1-pan,1+pan])

def voice(at,note,volume,pan,length=1.6,pipe=False):
    t=np.arange(int(rate*length))/rate
    phase=t*(440*2**((note-69)/12))*np.pi*2
    if pipe:
        p=phase+.09*np.sin(34*t)
        signal=np.sin(p)+.23*np.sin(2*p)+.09*np.sin(3*p)+.016*rng.normal(size=t.size)
        signal*=np.minimum(1,t*19)*np.minimum(1,(length-t)*8)
    else:
        signal=sum(np.sin(phase*h)*a*np.exp(-t*(1.8+h)) for h,a in [(1,1),(2,.51),(3,.26),(5,.16),(7,.07)])
        signal*=np.minimum(1,t*380)*np.minimum(1,(length-t)*10)
    put(at,volume*signal,pan)

chords=[[38,45,50,53,57],[34,41,46,50,53],[41,48,53,57,60],[36,43,48,52,55],
        [38,45,50,53,57],[43,50,55,58,62],[34,41,46,50,53],[36,43,48,52,55],[38,45,50,53,57]]
for bar,chord in enumerate(chords):
    for i,k in enumerate([0,2,3,1,4,2,3,1] if bar<8 else [0,1,2,3,4]):
        voice(bar*2+i*(.25 if bar!=8 else .055),chord[k],.24 if k==0 else .125,(-1)**i*.24)
    for beat in ([0,1,1.75] if 2<=bar<8 else [0]):
        t=np.arange(18000)/rate
        drum=np.sin(2*np.pi*(82*t-.28*np.exp(-50*t)))*np.exp(-13*t)
        put(bar*2+beat,drum*(.19 if beat==0 else .11))
for i,n in enumerate([69,74,77,76,74,72,70,69,65,69,72,77,76,72,67,69,
                     74,77,81,79,77,74,70,67,70,74,77,79,76,72,69,72]):
    voice(i*.5+.01,n,.092,-.13,.52,True)
voice(16,74,.11,-.1,1.43,True)
for t in [3.3,6.6,10.1,14.6,16]:
    voice(t,86,.048,.42)
for delay,gain in [(.037,.13),(.071,.12),(.197,.115),(.316,.095)]:
    n=int(delay*rate)
    mix[n:]+=mix[:-n,::-1]*gain
mix[-rate:]*=np.linspace(1,0,rate)[:,None]
mix*=.85/np.abs(mix).max()
with wave.open("build/score.wav","wb") as out:
    out.setparams((2,2,rate,0,'NONE',''))
    out.writeframes((mix*32767).astype('<i2').tobytes())
