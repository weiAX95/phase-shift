"""PHASE SHIFT / 相变 — an original, entirely synthesized stereo score.
44 s at 120 bpm; wet returns, effects and mastering rendered offline.
Run with numpy scipy soundfile and pyloudnorm. Nothing is sampled or fetched.
"""
import numpy as np
from scipy import signal,ndimage
import math,time,sys
from functools import lru_cache
import soundfile as sf
import pyloudnorm as pyln
start = time.monotonic()
def log(*args): print('%.2fs'%(time.monotonic()-start),*args,flush=True)
fs=48000
N=44*fs
T=np.arange(N)/fs
pi2=2*np.pi
rnd=np.random.default_rng(11144)
def idx(seconds): return round(seconds*fs)
def secs(s): return np.arange(round(s*fs))/fs
def noise(t): return rnd.standard_normal(len(t))
def tone(p): return np.sin(pi2*p)
def saw(p): return 2*(p-np.floor(p+0.5))
def hz(n): return 440*2**((n-69)/12)
def db(x): return 20*np.log10(1e-10+x)
def amp(x): return 10**(x/20)
def root(x): return np.mean(x*x)**.5
def unit(x): return x/(root(x)+1e-12)
def maxrms(x,window=.050):
    n=max(1,min(len(x),idx(window)))
    return (np.mean(np.square(x[:len(x)//n*n].reshape(-1,n)),axis=-1).max()+1e-10)**.5
def mono(x): return x if x.ndim==1 else x.mean(axis=1)
def as2(x): return x if x.ndim==2 else np.column_stack((x,x))
def pan(x,p):
    if np.ndim(p):
        a=np.clip(p,-1,1)*np.pi/4+np.pi/4
        return as2(x)*np.column_stack((np.cos(a),np.sin(a)))*1.4142
    a=np.clip(p,-1,1)*np.pi/4+np.pi/4
    return as2(x)*np.array([np.cos(a),np.sin(a)])*1.4142
@lru_cache(None)
def design(lo,hi,order=2):
    if lo and hi: return signal.butter(order,[lo,hi],btype='bandpass',fs=fs,output='sos')
    return signal.butter(order,lo or hi,btype='highpass' if lo else 'lowpass',fs=fs,output='sos')
def filt(x,lo=0,hi=0,k=2): return signal.sosfilt(design(lo,hi,k),x,axis=0)
def gainenv(x,env): return x*env if x.ndim==1 else x*env[:,None]
def ramp(t,a,b):
    x=np.clip((t-a)/(b-a),0,1)
    return (3-2*x)*x*x
def edge(t,attack,release): return ramp(t,0,attack)*ramp(t,t[-1],t[-1]-release)
def shape(t,*knots): return np.interp(t,knots[0::2],knots[1::2])
def box(): return np.zeros((N,2),np.float32)
b={k:box() for k in ['sub','pad','reese','drums','piano','arp','hero','engine','foley','high','hall','room','delay']}
def put(name,s,x,rms=None,p=0,hall=0,room=0,delay=0,win=.050):
    if rms is not None: x=x*(rms/maxrms(mono(x)*0.7+as2(x)[:,0]*0.3,win))
    z=pan(x,p).astype(np.float32)
    z*=edge(np.arange(len(z)),max(2,min(25,len(z)//5)),max(2,min(180,len(z)//5)))[:,None]
    lo=idx(s); hi=min(N,lo+len(z))
    if hi<=0 or hi<=lo:return
    if lo<0: z=z[-lo:];lo=0
    z=z[:hi-lo]
    b[name][lo:hi]+=z
    if hall:b['hall'][lo:hi]+=z*hall
    if room:b['room'][lo:hi]+=z*room
    if delay:b['delay'][lo:hi]+=z*delay

# The suspended added 9th, and its resolution to a D-major seventh, identify the glass motif.
chords={
 'F':(30,[49,54,57,61,68]), # F# minor 9
 'D':(26,[45,50,57,61,66]), # D maj 7
 'A':(33,[45,52,57,61,66]), # A6
 'B':(35,[47,54,57,62,66]), # B minor
 'E':(28,[47,52,56,59,66]), # E add9
 'S':(25,[44,49,54,56,61]), # C# suspended
 'C':(25,[44,49,53,56,61]), # C# major
}
def choir(s,L,c,v,bright=0,attack=.5,release=.6):
    base,notes=chords[c]
    t=secs(L+release)
    sound=np.zeros((len(t),2))
    for i,n in enumerate(notes):
        # A loose ensemble of virtual strings: slow pitch wander + detune.
        total=0
        for j in range(5):
            ph=hz(n+rnd.uniform(-.128,.128))*t+rnd.random()+.036*tone(t*rnd.uniform(.21,1.08)+rnd.random())+.021*tone(t*rnd.uniform(4.1,5.5)+rnd.random())
            total=total+pan(saw(ph)+.57*tone(ph),(-.88+j*.44)*(-1)**i)
        sound+=gainenv(total,(1-.069*i)*(.82+.15*tone(t*rnd.uniform(.18,.4)+i*.52)))
    sound=filt(sound,145,6100,3)
    bed=filt(sound,0,795)
    light=filt(sound,830)
    breath=(.13+bright*.85)*(.38+.62*ramp(t,.05,L-.1))*ramp(t,L+.3,L-.25)
    body=unit(bed)+gainenv(unit(light),breath*.64)
    body=gainenv(body,edge(t,attack,release))
    put('pad',s,body,v,hall=.52)
def bass(s,L,n,v,br=.3,decay=0,attack=.026,release=.135,drift=.025):
    if isinstance(n,str): n=chords[n][0]
    t=secs(L+release);f=hz(n)
    phase=f*t+drift*(1-np.exp(-80*t))
    snd=np.tanh((1+.5*br)*tone(phase)+(.43+.14*br)*tone(phase*2+.13)+.13*tone(phase*3-.09)+br*.16*tone(phase*4-.21))
    snd=filt(snd,25,125+br*300)*np.exp(-decay*t)*edge(t,attack,release)
    put('sub',s,snd,v)
def reese(s,L,n,v,opened=.6,attack=.024,release=.09,gates=0,push=0):
    if isinstance(n,str): n=chords[n][0]
    t=secs(L+release);f=hz(n)
    ph=f*t+push*f*.055*(1-np.exp(-t/.055))
    # Harmonic grit from a stack of beating oscillators and shifting vowels.
    sides=[]
    for lr in [-1,1]:
        x=.7*saw(ph*(1+lr*.004)+.03)+.9*saw(ph*(2-lr*.012)+.25)+.62*saw(ph*(2+.018*lr)-.25)+.37*saw(ph*(4+.017*lr)+.15)+.4*tone(ph*2.996)
        x=filt(np.tanh(x*1.8),80,4500)
        soft=unit(filt(x,86,290,2)); glass=unit(filt(x,250,885,2)); grit=unit(filt(x,830,3300,2))
        g=(.22+.78*np.exp(-6*t))*(1-gates)+gates*(.27+.73*(.5+.5*np.cos(pi2*t*4))**2)
        sides.append(soft+.75*(.36+g*opened)*glass+.43*g*opened*grit)
    x=gainenv(np.column_stack(sides),edge(t,attack,release))
    put('reese',s,x,v,hall=.18,room=.24)

for s,L,chord,amp_,bright,att,tail in [
    (-.12,4.12,'F',.047,.11,1,1),(4,2,'D',.059,.20,.40,.78),(6,2,'F',.061,.15,.30,.62),(8,2,'E',.069,.33,.41,.53),
    (10,2,'D',.086,.36,.13,.65),(12,2,'F',.077,.42,.29,.70),(14,2,'E',.080,.38,.27,.78),(16,2,'B',.085,.40,.25,.50),
    (18,1,'S',.078,.46,.24,.33),(19,.40,'C',.075,.49,.09,.16),
    (20,2,'F',.078,.51,.12,.48),(22,2,'A',.087,.50,.13,.65),(24,2,'D',.083,.56,.12,.40),(26,1.85,'E',.080,.61,.13,.24),
    (28,2,'D',.128,.57,.155,1.1),(30,2,'E',.12,.48,.22,1.0),(32,2,'F',.146,.70,.095,.95),(34,2,'A',.14,.78,.17,.83),(36,1.94,'E',.146,.8,.14,.53),
    (38,3.2,'F',.104,.25,.10,2.25)]:
    choir(s,L,chord,amp_,bright,att,tail)
    if 20<=s<28: continue
    bass(max(0,s),L,chord,.132 if s<10 else .168 if s<19 else .127 if s<28 else .185,bright,decay=.21 if s<6 else .09,attack=.18 if s<10 else .041,release=min(.31,tail))
for s,L,c,v,bright in [(0,1.65,'F',.075,.56),(4,1.4,'D',.062,.24),(6,1.13,'F',.071,.37),(8,1.7,'E',.057,.28),(10,1.6,'D',.129,1.04),(12,1.2,'F',.106,.9),(14,1.39,'E',.101,.56),(16,1.68,'B',.142,.96),(18,1.48,'S',.12,1),(28,1.51,'D',.12,.95),(30,1.22,'E',.077,.63),(32,1.48,'F',.106,.88),(34,1.56,'A',.096,.66),(36,1.32,'E',.098,.82),(38,1.98,'F',.106,.55)]:
    reese(s,L,c,v,bright,attack=.028,release=.45,gates=.35,push=.22)
log('Ensemble')

# Glass/felt strikes. Slightly stiff string modes; filtering & independent hammer noise.
def key(s,n,v,L=2.05,p=0,glass=.35,stacc=False):
    t=secs(L);f=hz(n)
    sig=[]
    for hand in (-1,1):
        partials=np.zeros_like(t)
        for j,weight in enumerate([1,.58,.285,.17,.10,.068,.047,.027,.019,.016,.009,.007],1):
            if j*f>10800:break
            phi=f*t*j*(1+hand*.00094)*(1+.00012*j*j)**.5 +.035*tone(4.8*t)*ramp(t,.45,1)
            tau=(.61+.29*L)*1.85/(.85+.2*j+.021*j*j) if not stacc else .155/(.80+.15*j)
            partials+=weight*tone(phi+j*.193)*np.exp(-t/tau)
        partials+=glass*(.57*tone(f*t*2.75)*np.exp(-5*t)+.23*tone(f*t*5.406)*np.exp(-12*t))
        hammer=unit(filt(noise(t),470,5100))*.12*np.exp(-t/.014)
        sig.append(partials+hammer)
    attack=.002 if stacc else .004
    env=edge(t,attack,min(.56,L*.38))*(.71+.29*np.exp(-5*t))
    x=gainenv(np.column_stack(sig),env)
    put('arp' if stacc else 'piano',s,x,v,p=p,hall=.31 if stacc else .79,delay=.43 if stacc else .48,room=.27)

def melody(seq,v=1,glass=.29):
    for i,(s,n,strength,d) in enumerate(seq):
        key(s,n,strength*v,d,(-1)**i*.11,glass)
        if strength>.086:
            key(s+.009,n-12,strength*v*.38,d*.78,(-1)**(i+1)*.31,.04)
melody([
 (.055,73,.136,2.32),(1.50,68,.078,1.54),(1.76,69,.092,1.45),(2.74,64,.081,1.27),(3,66,.102,1.95),
 (4.01,73,.114,1.82),(5.25,69,.070,1.42),(5.75,68,.063,1.24),(6.02,66,.104,1.75),(7.25,61,.071,1.38),(8.0,64,.086,1.75),(8.75,68,.077,1.25),
 (10,73,.112,2.22),(11.25,68,.078,1.28),(11.51,69,.098,1.58),(12.76,64,.070,1.35),(13,66,.101,1.66),(14,71,.112,1.51),(15,68,.080,1.14),(15.5,64,.082,1.02),
 (16,62,.087,1.17),(16.75,66,.084,1),(17.25,71,.082,.93),(18,73,.092,1.18),(18.76,68,.072,.72)
],1,.4)
melody([
 (28.03,73,.156,2.1),(29.25,68,.095,1.32),(29.5,69,.126,1.68),(30.24,64,.084,1.49),(30.5,66,.099,1.32),(31.25,68,.098,1.09),
 (32.01,69,.132,2.04),(33,73,.107,1.9),(33.75,76,.097,1.2),(34.01,78,.120,1.85),(35.25,76,.113,1.54),(36,71,.109,1.1),(36.75,73,.104,1.11),(37,68,.098,.92),(37.51,64,.061,.63),
 (38.05,66,.151,2.44),(38.8,73,.078,2.04),(40.04,78,.064,3.86)
],1,.18)
patterns={'F':[54,61,66,68,69,61,68,61],'E':[52,59,64,66,68,59,66,59],'D':[50,57,61,66,69,61,66,61],
'A':[57,61,64,69,73,64,69,64],'B':[59,62,66,71,74,66,71,66],'S':[56,61,66,68,73,66,68,61]}
for s,c in [(6,'F'),(8,'E'),(10,'D'),(12,'F'),(14,'E'),(16,'B'),(18,'S'),(20,'F'),(22,'A'),(24,'D'),(26,'E'),(32,'F'),(34,'A'),(36,'E')]:
    count=16 if 16<=s<28 else 8
    for i in range(count):
        at=s+i*2/count+.006*(i%2)
        if 19.48<at<20 or 27.55<at<28: continue
        st=patterns[c][i%8]
        if i>=8 and i%2 and s>=24:st+=12
        if s==18 and at>=19 and st%12==6:st-=1
        vol=np.interp(at,[6,8,10,15.5,16,18.75,20,24,27.9,32,37.9],[.02,.037,.063,.072,.046,.083,.067,.073,.085,.044,.064])
        key(at,st,vol*[1,.52,.72,.58,.84,.55,.79,.47][i%8],.46,rnd.uniform(-.4,.4),.065,True)
log('Keys')
# Bowed high melody builds in octaves against harmonically resolved chords.
def sustain(s,n,v,L,port=.1,scoop=-.28,release=.29,hero=False):
    t=secs(L+release)
    f=hz(n); sides=[]
    for hand in (-1,1):
        z=0
        for i in range(5):
            det=n+rnd.uniform(-.116,.116)
            progress=t*hz(det)+.024*tone((5+.17*i)*t+rnd.random())+.042*tone(t*.88+rnd.random())+(hz(det+scoop)-hz(det))*.071*(1-np.exp(-t/.071))+rnd.random()
            z+=saw(progress)+.58*tone(progress)+.18*tone(progress*2)
        sides.append(z)
    ss=np.column_stack(sides)
    a=filt(ss,200,2300)
    gloss=filt(ss,2100,5200)
    snd=gainenv(unit(a)+unit(gloss)*.114,edge(t,port,release))
    put('hero',s,snd,v,hall=.75,delay=.19)
for s,n,L,v in [(28,61,1.5,.049),(29.5,62,.5,.044),(30,64,1,.059),(31,68,1,.059),(32,69,1,.073),(33,73,.83,.076),(33.81,76,.23,.07),(34,78,1.25,.079),(35.25,76,.74,.072),(36,71,.75,.071),(36.75,73,.25,.069),(37,68,.85,.063),(38,66,2.2,.039)]:
    sustain(s-.025,n,v,L,port=min(.21,L*.37),scoop=-.21,release=min(.43,.31*L))
    sustain(s+.017,n-12,v*.53,L,port=min(.21,L*.37),scoop=-.36,release=min(.4,.35*L))
log('High strings')
# Drum kit. Use swept oscillators and resonant burst excitation instead of recorded hits.
ducks=[]
def kick(s,v,long=False):
    t=secs(.67 if long else .45)
    ph=(45.9*t+3.06*(1-np.exp(-26*t))+1.02*(1-np.exp(-233*t)))
    decay=.21 if long else .141
    dry=1.05*tone(ph)+.16*tone(2*ph+.11)*np.exp(-5*t)
    click=unit(filt(noise(t),1233,7400))*.20*np.exp(-t/.007)
    whack=tone(119*t+1.92*(1-np.exp(-95*t)))*np.exp(-t/.031)*.37
    x=np.tanh(1.55*(dry+click+whack))*np.exp(-(t/decay)**1.45)*edge(t,.001,.06)
    put('drums',s,x,v,room=.13)
    ducks.append((s,v))
def tom(s,n,v,p=0,hall=.53):
    t=secs(.82)
    ph=hz(n)*t+1.65*(1-np.exp(-27*t))
    body=tone(ph)*np.exp(-7*t)+.26*tone(ph*1.56)*np.exp(-12*t)+.22*tone(ph*2.19)*np.exp(-17*t)
    ring=unit(filt(noise(t),195,730))*.17*np.exp(-8*t)
    tap=unit(filt(noise(t),340,4010))*.25*np.exp(-t/.024)
    x= np.tanh(1.3*(body+ring+tap))*edge(t,.001,.12)
    put('drums',s,x,v,p=p,hall=hall,room=.35)
def clack(s,v,p=0,tune=1,body=1):
    t=secs(.35)
    freqs=[289,437,831,1141,1842,3766,4263]
    hit=sum((.85**i)*tone(t*(f+rnd.uniform(-3,3))*tune)*np.exp(-t*(14+i*9)) for i,f in enumerate(freqs))
    x=(.44*hit+unit(filt(noise(t),540,5640))*np.exp(-t/.018))*edge(t,.0007,.052)
    put('foley',s,x,v,p,room=.65,hall=.34)
def snare(s,v,heavy=False):
    t=secs(.54)
    ph=162*t+1.15*(1-np.exp(-t/.013))
    body=tone(ph)*np.exp(-t/.077)+.44*tone(ph*1.54)*np.exp(-t/.054)
    hiss=unit(filt(noise(t),925,8750))
    bite=unit(filt(noise(t),550,2280))
    x=.89*body+(.42*hiss+.49*bite)*np.exp(-t/.102)
    x=np.tanh(1.35*x)*edge(t,.0007,.046)
    put('drums',s,x,v,room=.46,hall=.54 if heavy else .32)
    for p in (-.72,.69):
        t=secs(.246)
        env=(np.exp(-t/.056)+.82*np.exp(-np.abs(t-.014)/.005)+.7*np.exp(-np.abs(t-.027)/.004))
        x=unit(filt(noise(t),810,5230))*env
        put('drums',s+rnd.uniform(.004,.012),x,v*.26,p,hall=.49,room=.22)
def hat(s,v,p,d=.044):
    t=secs(.07+d*3)
    metal=sum(np.sign(tone(i*t+1.4)) for i in [1051,1597,2279,3210,4188])
    x=filt(noise(t)+.22*metal,5365,12630)*np.exp(-t/d)*edge(t,.0008,.04)
    put('high',s,x,v,p,room=.27)
def splash(s,v,p=0,L=2.5):
    t=secs(L)
    x1=unit(filt(noise(t),2940,12570,2))
    x2=unit(filt(noise(t),6770,13040,2))
    x3=tone(t*3769+2.28*tone(867*t))*.27
    x=(x1*.66+x2*.55+x3)*np.exp(-t/(L*.20))*edge(t,.007,.24)
    put('high',s,x,v,p,hall=.65,room=.53)
def rumble(s,v,root_=40):
    t=secs(2.2)
    x=tone(t*root_+3.5*(1-np.exp(-20*t)))*.72 + tone(1.54*root_*t+1.76*(1-np.exp(-25*t)))*.18 + unit(filt(noise(t),36,125))*.27
    x*=edge(t,.004,.19)*np.exp(-t/.53)
    put('drums',s,x,v,hall=.22)
def hit(s,v,strong=False):
    kick(s,v,long=True)
    tom(s+.002,40,v*.42,p=-.12)
    tom(s+.024,47,v*.25,p=.23)
    clack(s+.021,v*.16,p=-.21,tune=.62)
    splash(s+.016,v*.139,p=.28,L=3.1)
    rumble(s+.062,v*(.52 if strong else .32),38 if strong else 42)

for s,v in [(0,.264),(6,.21),(10,.31),(16,.312),(20,.34),(24,.34),(28,.326),(32,.309),(34,.245),(36,.26),(38,.322)]:
    hit(s,v,s in {0,20,28,38})
for s in [2,4,6.75,7.5,8,8.75,9.25]:
    kick(s,.125 if s<6 else .186)
for s,v in [(10.75,.191),(11.50,.211),(12,.26),(12.75,.201),(13.5,.214),(14,.272),(14.75,.216),(15.5,.208),(17,.213),(18,.24),(19,.23)]:
    kick(s,v)
for s in [11,13,15,17]: snare(s,.126,True)
for s in [11.755,13.753,15.757,16.75,17.5,17.75,18.25,18.75,19.25]:
    tom(s,rnd.choice([43,47,49]),rnd.uniform(.084,.132),rnd.uniform(-.39,.39))
for s in np.arange(10,19.49,.25):
    i=int((s-10)*4)
    clack(s+.002*(i%2),[.036,.021,.027,.045][i%4],p=(.45 if i%4<2 else -.48),tune=[.77,1.64,1.13,1.42,1,.97,1.45,1.73][i%8])
    if i%2:hat(s+.003,.022,-.22,.05)
for i in range(8):
    s=18+i*.125
    snare(s,.036+.009*i)
for i in range(8):
    s=19+i*.0625
    snare(s,.042+.009*i)

# Eight-second tunnel, with a syncopated C#-F# bass and a filter opening across the bar.
for bar,c in [(20,'F'),(22,'A'),(24,'D'),(26,'E')]:
    sub=chords[c][0]
    for j in range(4):
        at=bar+.5*j
        if at not in [20,24]:kick(at,.315)
        if j%2: snare(at+.006,.155,True)
        if j==3:snare(at+.380,.052)
        if at<27.5:
            hat(at+.25,.044,.31,.109)
            hat(at+.125,.021,-.49,.024)
            hat(at+.378,.027,-.24,.029)
        if at in [21.5,23.5,25.5]:
            kick(at+.253,.217)
        bass(at,.448,sub,.217,.86,decay=.3,attack=.06,release=.05)
        reese(at+.017,.420,sub,.166,1.16,attack=.023,release=.057,gates=.82,push=.12)
        for k in [0,1,2]:
            if k==2 and j==1: continue
            pt=at+.125+k*.125
            ht=sub+([12,19 if j!=3 else 24,12][k] if not (j==2 and k==0) else 24)
            reese(pt,.092,ht,.060 if k!=1 else .104,1.37,attack=.004,release=.049,push=.054)
    splash(bar,.041,-.32 if bar==22 else .28)
for i,s in enumerate(np.arange(27.25,27.96,.0625)):
    tom(s,48-i*.6,.063+.006*i,p=np.sin(i/3.6)*.3)
for s in [30,31.5,32.75,33.5,34.75,35.5,36.75,37.5]:
    kick(s,.194,True)
for s in [29.50,30.625,31.0,31.75,33.125,33.75,35.00,35.75,37.00,37.25,37.625]:
    tom(s,43+rnd.choice([-2,1,5]),.12,rnd.uniform(-.39,.39))
for s in [33,35,37]:
    snare(s,.126,True)
    splash(s+.022,.025,-.62,L=1.6)
log('Rhythm')

# Sound effects. Synthetic ocean with small droplets, electrical arcs, hard mechanical ratchets and wide air trails.
def wind(s,d,low,high,v,atk=.35,peak=.5,panrate=0.,bus='foley',room=.13):
    t=secs(d)
    sides=[]
    for j in range(2):
        n=filt(noise(t),low,high)
        sides.append(n*(.64+.35*tone((.18+j*.04)*t+j*.78)))
    x=gainenv(np.column_stack(sides),edge(t,atk, d*(1-peak)))
    put(bus,s,x,v,p=.29*tone(t*panrate),room=room)
wind(-.25,10.25,137,1100,.058,1,.75)
wind(0,9.7,790,5740,.021,.5,.68,.12)
wind(28,15.83,108,1750,.053,1.15,.34,.064)
wind(28.3,15.6,1460,7000,.018,.94,.44,.27)
def drops(s,L,count,keys,v):
    for i in range(count):
        t=secs(.129+rnd.random()*.122)
        f=hz(rnd.choice(keys))*rnd.choice([1,2,4])
        ph=t*f+f*rnd.uniform(.0002,.003)*(np.exp(-t*125))
        env=edge(t,.0018,.046)*np.exp(-t*rnd.uniform(21,74))
        d=tone(ph)+.41*tone(ph*1.85)+.19*tone(ph*3.2)
        x=filt(d*env,310,8070)
        put('foley',s+rnd.random()*L,x,v*rnd.uniform(.17,1),p=rnd.uniform(-.92,.92),hall=.77,delay=.16,win=.014)
drops(.06,5.94,54,[66,69,73,76,80],.019)
drops(6,3.18,65,[61,66,68,73,78],.027)
drops(10,5.9,56,[61,66,69,71,76],.023)
drops(28.12,6.9,49,[69,73,76,78],.024)
drops(38,4.3,32,[66,73,76,78],.021)
def spark(s,v,L,p=0):
    t=secs(L+.21)
    e=0
    for _ in range(max(3,int(41*L))):
        at=rnd.random()*L
        e=e+np.where(t>=at,np.exp(-np.maximum(0,t-at)/rnd.uniform(.0007,.015))*rnd.random(),0)
    n=filt(np.tanh(2.3*noise(t)),840,9040)
    z=tone(310*t+1.3*tone(t*400)+.17*noise(t))
    put('foley',s,(.55*n+.45*z)*e,v,p,room=.35,hall=.12)
for s,v,L,p in [(.31,.052,.29,-.42),(1.67,.031,.21,.23),(3.26,.051,.28,.71),(5.55,.049,.14,-.26),(6.11,.057,.58,-.72),(7.26,.064,.27,.39),(8.35,.05,.34,-.27),(9.17,.057,.29,.74),(10,.062,.45,-.45),(12.4,.06,.26,.54),(16.019,.067,.28,.58),(19.43,.047,.15,-.62),(24,.056,.26,.49),(27.33,.051,.24,-.32),(38.07,.061,.34,.37)]:
    spark(s,v,L,p)

def whoosh(at,L,v,p=.72,speed=1.0,bright=.6,tail=.27,swish=1):
    t=secs(L+tail)
    x=t-L
    gamma=np.arctan(x*22*speed)*2/np.pi
    # Near-field doppler crossing and moving resonances.
    angle=gamma*p
    f=(291+155*bright)*(1-.58*gamma)
    low=np.cumsum(f)/fs
    hi=np.cumsum(f*5.17)/fs
    src=tone(low)*.17+tone(hi)*.057*bright
    hiss=filt(noise(t),410,6400)
    x1=unit(filt(hiss+src,328,4710))
    x2=unit(filt(noise(t),61,336))
    wh=unit(filt(noise(t),1340,9010))
    vol=edge(t,min(.26,L*.8),tail)*np.exp(-np.abs(x)*np.where(x>0,6*speed,3.1/L))
    snd=(x2*.72+x1*.31*bright+wh*.27*bright+src*swish)*vol
    put('engine',at-L,snd,v,p=angle,room=.28,hall=.15)
for args in [
 (1.45,.68,.066,.73,.9,.49),(3.035,.8,.065,-.51,.62,.55),(4,.57,.076,.8),(5.975,1.4,.158,-.67,.85,.81),
 (6.78,.45,.079,.79,.9,.66),(7.5,.59,.084,-.9),(8,.41,.09,.61),(9.985,1.47,.175,-.22,.95,1.04),
 (10.75,.43,.093,.89,1.9,.66),(11.5,.4,.095,-.92,2,.6),(12,1.1,.11,.76,1,.62),(13.5,.37,.106,-.74),
 (14,.86,.119,-.46),(14.75,.41,.099,.85,1.85),(15.5,.34,.087,-.87,1.84),(16,.86,.168,.46,.74,.92),
 (16.55,.52,.11,-.75,1.82),(17.15,.54,.118,.71,1.42),(18,.63,.125,-.45,1.18),(19.44,.62,.163,.24,1,.97),
 (19.985,.34,.138,.49,.68,.98),(20.5,.57,.114,-.83,2.0,.63),(21.25,.62,.112,.83,1.91,1.04),
 (21.93,.41,.126,-.69,1.4,.75),(22.75,.7,.108,.89,1.9,.8),(23.5,.39,.113,-.88,1.64,.88),
 (24,.94,.156,.69,.79,1.02),(24.768,.61,.13,-.9,1.9,.8),(25.25,.58,.108,.76,1.8,.72),
 (25.89,.35,.095,-.81,2,.63),(26.256,.51,.119,.75,1.62,.71),(26.77,.44,.15,-.64,1.9,.9),(27.2,.3,.092,.7),
 (27.98,1.34,.188,.38,.89,1),(31.94,1.45,.113,-.61,.71,.63),(33.98,.82,.084,.63,1,.58),(36,1.28,.092,-.49),
 (37.94,1.42,.166,.32,.81,.78)]:
    whoosh(*args)
def latch(at,v,p):
    t=secs(.58)
    src=filt(noise(t),117,2380)
    z=(.41*src+tone(89*t+.45*(1-np.exp(-t*57)))+.39*tone(298*t)+.31*tone(156*t))
    put('foley',at,z*edge(t,.001,.16)*np.exp(-13*t),v,p,hall=.6,room=.72)
    for j,dt in enumerate([-.08,-.021,.00,.039,.088]):clack(at+dt,v*[.2,.42,.67,.37,.21][j],p=p*.87,tune=[.93,1.47,.87,.56,.57][j])
for s,v,p in [(10,.094,.54),(12,.093,-.47),(14.75,.107,.62),(16.021,.16,-.35),(16.555,.117,.64),(17.17,.145,-.64),(18,.123,.29),(19.438,.15,-.15),(20.0,.106,.49),(24,.111,-.21),(38.025,.131,.14)]:
    latch(s,v,p)

def rise(s,d,f0,octaves,v,p,stereo=.2,power=1.25):
    t=secs(d)
    progress=np.clip(t/d,0,1)
    ph=np.cumsum(f0*2**(progress**power*octaves))/fs
    snd=[]
    for hand in [-1,1]:
        a=ph*(1+hand*.006)
        x=filt(.41*saw(a)+.28*saw(a*2.015)+.28*tone(a)+.37*tone(1.494*a),78,4810)
        wh=unit(filt(noise(t),718,7238))
        motor=(.70+.30*tone(.1*a))
        snd.append(x*1.74*motor+.30*wh*progress**2)
    x=gainenv(np.column_stack(snd),edge(t,d*.74,.05)*(.32+.68*progress**1.3))
    put('engine',s,x,v,p=p+stereo*tone(.53*t),room=.33,hall=.27)
rise(7.8,2.2,46.24,3,.072,-.09)
rise(13,2.95,92.5,2,.049,.17)
rise(16,3.48,56,3.4,.082,-.17)
rise(17,2.44,122.35,3,.050,.11)
rise(20,4.07,46.25,2.12,.063,-.17)
rise(23.52,4.41,46.25,3.0,.073,.22)
rise(26.1,1.84,122.35,3.1,.084,-.11)
rise(36,1.92,46.25,2,.044,-.12)
wind(16.02,3.57,224,4390,.052,2.9,.91)
wind(19.94,8.4,98,535,.067,.5,.93,.26)
wind(24,4,2200,8100,.054,3.55,.94)
wind(27.92,5.54,482,7110,.061,.174,.10)
wind(37.97,5.69,358,4940,.043,.20,.06)
log('Foley')
# Spatial and dynamic mixing.
def space(x,rt,low,high,predelay,width,decay,late):
    t=secs(rt*1.12)
    out=box()
    d=idx(predelay)
    for ch in range(2):
        src=x[:,ch]*width+x[:,1-ch]*(1-width)
        src=filt(src,low,high,2)
        rec=noise(t)
        tail=rec*edge(t,.035 if late else .008,.15)*np.exp(-t*6.91/rt)
        tail+=filt(rec,0,2000,1)*.4*np.exp(-t*6/rt)
        tail=tail/np.linalg.norm(tail)
        ir=tail.copy()
        for i in range(16):
            t0=rnd.uniform(0,.088 if late else .059)
            ir[idx(t0)]+=rnd.choice([-1.,1.])*np.exp(-t0*11)*.145
        wet=signal.oaconvolve(src.astype(np.float32),ir.astype(np.float32),mode='full')
        out[d:,ch]=wet[:N-d]
    scale=root(filt(x,low,high))/root(out)
    return out*scale*decay
echo=box()
dry=filt(b['delay'],365,4930)
for i in range(1,5):
    n=idx(i*.375)
    fade=.75*.55**(i-1)
    echo[n:]+=pan(dry[:N-n],.58*(-1)**i)*fade
b['hall']+=.74*echo
hall=space(b['hall'],4.02,228,6990,.045,.78,.88,True)
room=space(b['room'],.85,169,7440,.017,.93,.55,False)
log('Spatial')
duck=np.zeros(N)
for at,v in ducks:
    t=secs(.38)
    z=shape(t,0,0,.005,1,.060,1,.090,.88,.153,.42,.24,.13,.38,0)
    j=idx(at-.004);k=min(j+len(t),N)
    duck[max(0,j):k]=np.maximum(duck[max(0,j):k],z[max(0,-j):k-j]*np.clip(v/.31,0,1))
def balance(x,amount,vol):
    return x*(1-amount*duck[:,None])*vol
mix=box()
channels=[
 ('drums',b['drums'],.0,1.02),
 ('sub',b['sub'],.78,1.02),
 ('reese',b['reese'],.58,.87),
 ('piano',b['piano'],.12,1.32),
 ('arp',b['arp'],.27,1.05),
 ('pad',b['pad'],.40,1.02),
 ('hero',b['hero'],.15,.92),
 ('engine',b['engine'],.44,.83),
 ('high',b['high'],.04,.96),
 ('foley',b['foley'],.23,.94),
 ('room',room,.24,.74),
 ('hall',hall,.18,.84),
 ('echo',echo,.22,.88)]
for name,z,dip,weight in channels:
    a=balance(z,dip,weight)
    log(name,' '.join('%.1f'%db(root(a[idx(i):idx(i+2)])) for i in range(0,44,2)))
    mix+=a
# Expose the gaps before the tunnel & planet with a short suction envelope.
brk=shape(T,0,1,19.42,1,19.518,.12,19.63,.065,19.85,.1,19.992,.60,20.,1,27.78,1,27.915,.24,27.96,.17,28,1,37.69,1,37.875,.54,37.97,.32,38.,1,44,1)
mix*=brk[:,None]
# Remove phase-sensitive extreme lows, sculpt the midrange, round the peaks.
mix=filt(mix,29,17200,3)
mix-=.22*filt(mix,184,463,1)
mix-=.11*filt(mix,1990,4010,1)
mix+=.15*filt(mix,6810,15160,1)
mid=mono(mix)
side=filt((mix[:,0]-mix[:,1])*.5,135,0)
mix=np.column_stack((mid+side,mid-side))
def avg(x,w):return ndimage.uniform_filter1d(x,idx(w))
def ultra(x):return signal.resample_poly(x,4,1,axis=0,window=('kaiser',8.4))
slow=(np.abs(avg(np.mean(mix**2,axis=1),.72))+1e-10)**.5
slow2=avg(slow,.47)
gain=(.27/np.clip(slow2,.137,.55))**.67
gain*=shape(T,0,1.12,2,1.0,6,1.02,10,.96,15,.97,16,1,19,1.03,20,1.06,24,1.06,27.9,1.04,28,1.04,32,1.04,36,1.04,38,1.06,39.5,1.03,41,1.03,44,.9)
mix=gainenv(mix,gain*edge(T,.008,2.84))
mix=.96*np.tanh(1.31*mix)
meter=pyln.Meter(fs)
pre=meter.integrated_loudness(mix)
log('Pre-mix LUFS',pre)
mix=mix*amp(-13-pre)
p=np.max(abs(mix),axis=1)
ceiling=amp(-1.55)
env=ndimage.maximum_filter1d(p,idx(.016))
delta=np.minimum(1,ceiling/(env+1e-8))
gain=avg(delta,.012)
gain=np.minimum(gain,avg(delta,.096)**.62)
mix=gainenv(mix,gain)
actual=np.max(np.abs(ultra(mix)))
if actual>amp(-1.3):mix*=amp(-1.3)/actual
log('Integrated LUFS',meter.integrated_loudness(mix),'true peak',db(np.max(np.abs(ultra(mix)))),'dBTP. duration',len(mix)/fs)
log('2s RMS dB',' '.join('%.1f'%db(root(mix[idx(i):idx(i+2)])) for i in range(0,44,2)))
log('Stereo correlation:',np.corrcoef(mix.T)[0,1])
sf.write('score.wav',mix,fs,subtype='PCM_24')
log('Delivered')
