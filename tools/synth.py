# Genera todo el audio del juego. Uso: python3 tools/synth.py
import numpy as np, subprocess, os, wave
from scipy.signal import butter, sosfilt, fftconvolve, resample
SR=32000; R=np.random.default_rng(9); OUT=os.path.join(os.path.dirname(__file__),'../assets/sfx')
t_=lambda d:np.arange(int(d*SR))/SR
def bp(x,lo,hi,o=2): return sosfilt(butter(o,[lo,hi],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def noise(d): return R.standard_normal(int(d*SR))
def rev(x,d=2.2,mix=.35,br=4200):
    n=t_(d); ir=lp(noise(d),br)*np.exp(-n*5/d); ir/=np.sqrt((ir**2).sum())
    w=fftconvolve(x,ir); y=np.concatenate([x,np.zeros(len(w)-len(x))])*(1-mix); return y+w*mix
def save(n,x,peak=.8,loop=False):
    x=np.asarray(x,float); x=x/np.abs(x).max()*peak
    if not loop:
        f=int(.01*SR); x[-f:]*=np.linspace(1,0,f)
    p=f'/tmp/{n}.wav'
    with wave.open(p,'wb') as w: w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a','4',f'{OUT}/{n}.ogg'],check=True)
def xloop(x,f=.5):
    k=int(f*SR); y=x[:-k].copy(); a=np.linspace(0,1,k); y[:k]=y[:k]*np.sqrt(a)+x[-k:]*np.sqrt(1-a); return y
P=[(.5,.55,1.0),(1,1,.75),(1.19,.75,.6),(1.5,.35,.45),(2,.8,.4),(2.51,.25,.28),(2.66,.3,.25),(3.01,.28,.2),(4.17,.22,.13),(5.43,.13,.09),(6.8,.08,.06)]
def bell(f,d=5,b=1):
    t=t_(d); y=np.zeros(len(t))
    for r,a,dc in P:
        if f*r>SR*.45: continue
        for s in(-1,1): y+=a*(b if r>2 else 1)*np.sin(2*np.pi*(f*r+s*.35*r**.5)*t+R.random()*6)*np.exp(-t*3.2/(dc*d))
    k=int(.03*SR); y[:k]+=bp(noise(.03),800,5000)*np.linspace(1,0,k)*.8
    y[:60]*=np.linspace(0,1,60); return y
def sustain(f,d=4,det=0,parts=P):
    t=t_(d); y=np.zeros(len(t))
    for r,a,_ in parts:
        c=round(f*r*(1+det)*d)/d
        if c<SR*.45: y+=a*np.sin(2*np.pi*c*t+R.random()*6)
    return y
save('bell',rev(bell(220,5)))
save('bell_deep',rev(bell(110,6,1.6),3))
save('bell_rev',np.concatenate([rev(bell(220,3.2),1.5)[::-1][-int(3.2*SR):]*np.linspace(.05,1,int(3.2*SR)),rev(bell(196,3.5,1.4))]))
save('widow_step',rev(np.tanh(bell(73,3.5,2.2)*1.6)+np.pad(lp(noise(.5),900)*np.exp(-t_(.5)*9)*2,(0,int(3*SR))),2.5,.4),.9)
save('tune',sustain(220),.6,True)
ch=[110,164.8,220,277.2,329.6]; soft=[(1,1,0),(2,.3,0),(.5,.4,0),(1.19,.12,0)]
def drone(det):
    t=t_(12); y=np.zeros(len(t))
    for i,f in enumerate(ch): y+=sustain(f,12,det*[0,.012,-.016,.03,-.02][i],soft)*(.6+.4*np.sin(2*np.pi*(i+1)*t/12+i))/(1+i*.35)
    return y
save('drone',drone(0),.5,True); save('drone_bad',drone(1),.5,True)
w=noise(10.5); lfo=.55+.45*np.sin(2*np.pi*t_(10.5)/5); save('wind',xloop(bp(w,180,900)*lfo+bp(noise(10.5),900,2600)*.25*lfo**3),.5,True)
t=t_(6.4); br=np.maximum(0,np.sin(2*np.pi*t/3.2))**1.5; br2=np.maximum(0,-np.sin(2*np.pi*t/3.2))**2
save('breath',bp(noise(6.4),350,1500)*br+bp(noise(6.4),900,3200)*br2*.7+lp(noise(6.4),220)*br*1.2,.7,True)
t=t_(8); save('fogbreath',lp(noise(8),260,4)*np.sin(np.pi*t/8)**2*3+np.sin(2*np.pi*(62+4*np.sin(t))*t/1)*np.sin(np.pi*t/8)**2*.6+np.sin(2*np.pi*124*t)*np.sin(np.pi*t/8)**2*.3)
for i in range(3):
    d=.22; t=t_(d); save(f'wood{i}',(np.sin(2*np.pi*(150+22*i)*t*(1-.4*t))*np.exp(-t*30)+bp(noise(d),300,1800)*np.exp(-t*45)*.7),.6)
    save(f'stone{i}',bp(noise(d),500+90*i,3000)*np.exp(-t*42)+lp(noise(d),240)*np.exp(-t*30)*1.5,.5)
    d=.5; y=np.zeros(int(.8*SR))
    for k in range(4):
        b=bell(1500+R.random()*1400,d)*(.4+R.random()*.6); s=int(k*(.05+R.random()*.03)*SR); y[s:s+len(b)]+=b
    save(f'jingle{i}',y,.5)
y=np.zeros(int(2.6*SR))
for k in range(16):
    b=bell(900+R.random()*2200,.9)*(.3+R.random()*.7); s=int(R.random()**1.5*1.5*SR); y[s:s+len(b)]+=b
save('chimes',rev(y,1.2),.8)
d=1.3;t=t_(d);save('cloth',lp(bp(noise(d),200,2400)*np.sin(np.pi*t/d)**2*(.6+.4*np.sin(2*np.pi*7*t)),1800),.6)
d=1.5;t=t_(d);fm=np.cumsum(230+90*np.sin(2*np.pi*1.1*t)+30*np.sign(np.sin(2*np.pi*31*t)))/SR
save('creak',rev(bp(np.sign(np.sin(2*np.pi*fm)),300,2200)*np.sin(np.pi*t/d)**2,1,.3),.5)
d=.6;t=t_(d);save('door',rev(lp(noise(d),500)*np.exp(-t*12)*2+np.sin(2*np.pi*85*t)*np.exp(-t*10)+bp(noise(d),600,2000)*np.exp(-t*30),1,.3),.8)
# caja de música
mel=[0,7,4,12,11,7,4,2,0,5,9,12,11,7,2,-1]; y=np.zeros(int(16*SR))
def mb(f,d=2.2):
    t=t_(d); return (np.sin(2*np.pi*f*t)+.35*np.sin(2*np.pi*f*3.93*t)*np.exp(-t*7)+.2*np.sin(2*np.pi*f*2*t))*np.exp(-t*2.3)
for i,m in enumerate(mel*2):
    for (mm,dl,a) in((m,0,1),(m-12 if i%2==0 else m-5,.02,.45)):
        b=mb(523.25*2**(mm/12))*a; s=int((i*.5+dl)*SR); ix=(np.arange(len(b))+s)%len(y); y[ix]+=b
save('musicbox',y,.5,True)
# metal + gritos
def scream(d,f0=420,seed=0):
    t=t_(d); f=f0*(1+.25*np.sin(np.pi*t/d))*(1+.02*np.sin(2*np.pi*27*t+seed))
    s=2*((np.cumsum(f)/SR)%1)-1; s=s+noise(d)*.5
    y=bp(s,700,1300)+bp(s,1500,2400)*.9+bp(s,2800,4200)*.6
    return np.tanh(y*4)*np.minimum(1,t*25)*np.minimum(1,(d-t)*5)
def guitar(f,d):
    t=t_(d); s=sum(2*((f*m*c*t)%1)-1 for m in(1,1.498,2) for c in(.997,1.004)); return lp(hp(np.tanh(s*5),90),3600)
bt=.15; seq=[55,55,58.27,55,55,65.4,61.7,58.27]*4; y=np.zeros(int(bt*32*SR))
for i,f in enumerate(seq):
    s=int(i*bt*SR); g=guitar(f,bt)*(np.exp(-t_(bt)*(4 if i%4 else 1.2)))*.8; y[s:s+len(g)]+=g
    k=t_(.13); kk=np.sin(2*np.pi*(50*k+9*(1-np.exp(-k*45))))*np.exp(-k*22)*1.5; y[s:s+len(kk)]+=kk
    if i%4==2:
        sn=bp(noise(.14),500,6000)*np.exp(-t_(.14)*20)*1.1; y[s:s+len(sn)]+=sn
yy=y.copy(); sc=scream(2.2,330)*.35; yy[int(1.2*SR):int(1.2*SR)+len(sc)]+=sc
save('chase',np.tanh(yy),.75,True); save('chase_soft',np.tanh(y),.6,True)
d=2.6; m=np.zeros(int(d*SR)); g=guitar(49,2.2)*np.exp(-t_(2.2)*1.1); m[:len(g)]+=g
sc=scream(1.7,520); big=m.copy(); big[int(.02*SR):int(.02*SR)+len(sc)]+=sc*.9
bb=bell(98,2.6,2.5); save('big',rev(np.tanh(big+bb*.7),1.2,.2),.9); save('big_soft',rev(m*.4+bb,1.2,.25),.75)
c=sum(sustain(f,1.6,0,[(1,1,0),(2,.5,0),(3,.3,0)]) for f in(311,330,466,494,698)); t=t_(1.6)
save('sting',rev(np.tanh(c*.8)*np.exp(-t*3.2)*np.minimum(1,t*200)+lp(noise(1.6),300)*np.exp(-t*8)*2,1.4,.35),.75)
d=.9;t=t_(d);f=np.cumsum(620+380*np.sin(np.pi*t/d))/SR
save('cat',rev((bp(2*(f%1)-1,700,3500)*.6+bp(noise(d),2000,7000)*.8)*np.minimum(1,t*30)*np.exp(-t*2.5),.8,.25),.75)
d=1.8;save('hand',rev(np.tanh(bell(180,d,2)*np.exp(-t_(d)*2.5)*1.5)+np.pad(bp(noise(.09),200,2500)*2.5,(0,int(d*SR)-int(.09*SR))),1,.3),.8)
d=.7;t=t_(d);save('flies',sum(np.sin(2*np.pi*(2400-300*k-900*t)*t)*np.exp(-((t-.08*k)*14)**2) for k in range(6)),.35)
d=1.1;t=t_(d);save('sip',bp(noise(d),1200,4500)*np.sin(np.pi*t/d)**4*.5+np.pad(bell(2900,.4)*.5,(int(.6*SR),int(.1*SR)+9))[:len(t)],.4)
save('perfect',rev(sum(np.pad(bell(f,3),(int(i*.09*SR),int((3-i)*.09*SR))) for i,f in enumerate((440,554.4,659.3,880))),2,.4),.75)
save('ui',bp(noise(.09),700,3500)*np.exp(-t_(.09)*50),.35)
d=3;t=t_(d);save('fall',rev(lp(noise(d),400)*np.minimum(1,t)*np.exp(-t*.5)*3+np.sin(2*np.pi*(90-20*t)*t)*np.exp(-t),2,.3),.8)
# voces
def say(txt,voice,sp,pi):
    subprocess.run(['espeak-ng','-v',voice,'-s',str(sp),'-p',str(pi),'-w','/tmp/v.wav',txt],check=True)
    with wave.open('/tmp/v.wav') as w: a=np.frombuffer(w.readframes(-1),'<i2')/32768; r=w.getframerate()
    return resample(a,int(len(a)*SR/r))
def shift(x,k): return resample(x,int(len(x)/k))
nums={'es':'uno dos tres cuatro cinco seis siete ocho nueve diez'.split(),'en':'one two three four five six seven eight nine ten'.split()}
for L,ws in nums.items():
    for i,wd in enumerate(ws):
        a=shift(say(wd,L+'+f4',115,75),1.22); n=np.random.default_rng(i).standard_normal(len(a)); env=lp(np.abs(a),30)
        save(f'n_{L}_{i+1}',rev(hp(a,300)+bp(n,2500,6000)*env*.8,1.8,.45,6000),.7)
        b=shift(say(wd,L+'+m3',120,35),1.0); save(f'm_{L}_{i+1}',rev(hp(b,160),1.5,.35),.7)
a=shift(say('Ivo','es+whisper',95,40),.95); save('ivo',rev(hp(a,250),1.3,.3,6000),.8)
a=say('Afina, niño, que la ciudad tiene hambre','es+whisper',105,30); save('hambre',rev(hp(shift(a,.85),200),2,.4,5000),.7)
