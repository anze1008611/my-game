"""所有声音和音乐都在这里用算式合成，没有用任何现成素材。
用法：python make.py 输出目录 [名字开头…]    音效存 wav，循环和音乐存 ogg（要有 ffmpeg）"""
import sys,os,subprocess,wave,zlib
import numpy as np
R=44100; OUT=sys.argv[1]; ONLY=sys.argv[2:]; S={}
def seed(n): global rng; rng=np.random.default_rng(zlib.crc32(n.encode()))
def T(s): return np.arange(int(s*R))/R
def nz(n): return rng.normal(0,1,int(n))
def band(x,lo,hi,soft=.35):   # 柔和的带通
    X=np.fft.rfft(x,axis=-1); f=np.fft.rfftfreq(x.shape[-1],1/R)+1e-6; g=1/(1+(lo/f)**(2/soft))*1/(1+(f/hi)**(2/soft)); return np.fft.irfft(X*g,x.shape[-1],axis=-1)
def env(n,a,d,hold=0): t=np.arange(int(n))/R; return np.minimum(t/max(a,1e-4),1)*np.exp(-np.maximum(t-a-hold,0)/d)
def modal(s,F,D,A,bend=0):  # 敲东西：几个衰减的正弦
    t=T(s); y=np.zeros_like(t)
    for f,d,a in zip(F,D,A): y+=a*np.sin(2*np.pi*f*(t+bend*(1-np.exp(-t/.03))*.03)+rng.uniform(0,.6))*np.exp(-t/d)
    return y*np.minimum(t/.0008,1)
def mix(n,*p):   # p: (起始秒, 声音, 音量)
    y=np.zeros(int(n*R))
    for at,x,g in p: i=int(at*R); m=min(len(x),len(y)-i); y[i:i+m]+=x[:m]*g
    return y
def room(x,s=.5,wet=.2,lo=200,hi=5000):
    n=int(s*3*R); k=band(rng.normal(0,1,n)*np.exp(-np.arange(n)/R/s*2.2),lo,hi); k/=np.sqrt((k**2).sum()); m=len(x)+n; N=1<<int(np.ceil(np.log2(m))); y=np.fft.irfft(np.fft.rfft(x,N)*np.fft.rfft(k,N),N)[:m]; y[:len(x)]+=x*(1-wet)/max(wet,1e-6); return y*wet
def cut(x,s,f=.03): x=x[:int(s*R)].copy(); k=int(f*R); x[-k:]*=np.linspace(1,0,k); return x
def sat(x,g): return np.tanh(x*g)/np.tanh(g)
def norm(x,p=.7): x=x-x.mean(-1,keepdims=True) if x.ndim>1 else x-x.mean(); return x/np.abs(x).max()*p
def sfx(name,p=.7):
    def d(f):
        if ONLY and not any(name.startswith(o) for o in ONLY): return f
        seed(name); x=norm(f(),p); k=int(.004*R); x[-k:]*=np.linspace(1,0,k); S[name]=x; return f
    return d
# ------------------------------------------------ 嗓子：谐波叠加，乘上元音的共鸣峰
VOW={'a':(850,1300,2800),'o':(520,900,2600),'e':(560,1750,2600),'i':(320,2300,3100),'u':(360,760,2400),'y':(330,1900,2500)}
def sing(f0,vow,amp,scale=1.0,breath=.04,rough=0.0,tilt=1.15,H=34):
    """f0、amp 是每个采样点的数组；vow 是一串元音，平均铺在整段上"""
    n=len(f0); ph=2*np.pi*np.cumsum(f0*(1+rough*band(nz(n),20,70)*.9/1.0*.12))/R; k=np.linspace(0,1,n); q=np.linspace(0,1,len(vow)) if len(vow)>1 else [0]; V=np.array([VOW[v] for v in vow],float)*scale
    F=[np.interp(k,q,V[:,i]) if len(vow)>1 else np.full(n,V[0,i]) for i in range(3)]; y=np.zeros(n)
    def form(f): return sum(g/(1+((f-c)/(b*scale))**2) for c,g,b in zip(F,(1,.62,.28),(110,150,210)))+.015
    for h in range(1,H+1):
        f=f0*h
        if f.min()>9000: break
        y+=np.sin(ph*h)/h**tilt*form(f)*(f<11000)
    y+=breath*band(nz(n),1500*scale,6500)*1.2; return y*amp
def syll(base,vow,tone,s,scale,**k):
    t=np.linspace(0,1,int(s*R)); c={1:1.12+0*t,2:.92+.26*t,3:.95-.18*np.sin(np.pi*t),4:1.22-.36*t,0:1.0-.08*t}[tone]; f=base*c*(1+.012*np.sin(2*np.pi*5.5*t*s)); a=np.minimum(t/.12,1)*np.minimum((1-t)/.35,1)**1.2; x=sing(f,vow,a,scale,**k)
    c0=int(.022*R); x[:c0]+=band(nz(c0),1800,5200)*np.hanning(c0)*.10; return x
SY=[('a',1),('io',4),('ei',2),('ua',3),('o',0),('ye',4),('ai',1),('u',2)]
for w,(b,sc,s,k) in {'xiu':(300,1.10,.13,{'breath':.03}),'mei':(405,1.24,.11,{'breath':.035}),'gran':(212,.98,.17,{'breath':.09,'rough':.25,'tilt':1.3}),'bear':(168,.86,.17,{'breath':.09,'rough':.8,'tilt':1.0})}.items():
    for i,(v,t) in enumerate(SY): sfx('voice_%s%d'%(w,i),.6)(lambda:syll(b*(1+.03*np.sin(i*2.1)),v,t,s*(1+.12*np.cos(i*1.7)),sc,**k))
# ------------------------------------------------ 脚步和落地
@sfx('step')
def _(): return mix(.16,(0,band(nz(.06*R),90,900)*env(.06*R,.002,.014),1),(.004,modal(.12,[96,170],[.03,.018],[1,.5]),.9),(.012,band(nz(.05*R),1500,5200)*env(.05*R,.006,.012),.18))
@sfx('step_soft',.6)
def _(): return mix(.14,(0,band(nz(.10*R),250,2400)*env(.10*R,.018,.022),1),(.008,modal(.08,[90],[.02],[1]),.35))
@sfx('step_wood')
def _(): return mix(.18,(0,modal(.18,[205,342,610,980],[.04,.03,.02,.012],[1,.7,.4,.2]),1),(0,band(nz(.04*R),300,2500)*env(.04*R,.001,.008),.5))
@sfx('stomp',.85)
def _(): return room(mix(.45,(0,modal(.4,[46,71,118],[.13,.08,.04],[1.2,.8,.4],.6),1),(0,band(nz(.10*R),60,700)*env(.10*R,.002,.03),.9),(.03,band(nz(.2*R),2000,6000)*env(.2*R,.01,.05),.05)),.25,.25,60,2500)
@sfx('jump',.6)
def _(): t=T(.16); return band(nz(len(t)),500,3200)*np.sin(np.pi*np.minimum(t/.15,1))**1.4+.45*np.sin(2*np.pi*np.cumsum(210+900*t)/R)*env(len(t),.01,.05)
@sfx('land')
def _(): return mix(.26,(0,modal(.24,[78,128,210],[.06,.04,.02],[1,.7,.3],.4),1),(0,band(nz(.09*R),120,1500)*env(.09*R,.002,.022),.9),(.02,band(nz(.12*R),2500,7000)*env(.12*R,.01,.03),.08))
@sfx('land_wood')
def _(): return room(mix(.3,(0,modal(.3,[142,238,402,690],[.09,.06,.035,.02],[1,.8,.5,.25]),1),(0,band(nz(.05*R),200,3000)*env(.05*R,.001,.01),.5)),.2,.15)
@sfx('thud',.92)
def _(): return room(mix(.9,(0,modal(.8,[41,66,104],[.24,.15,.07],[1.3,.9,.5],.8),1),(0,band(nz(.3*R),80,1600)*env(.3*R,.002,.06),1),(.05,sum(modal(.3,[f],[.05],[1]) for f in(820,1130,1510)),.10),(.11,band(nz(.3*R),1500,6000)*env(.3*R,.01,.07),.16)),.45,.3,60,4000)
# ------------------------------------------------ 踏碓、水瓢、碗
@sfx('clack',.85)
def _(): return room(mix(.4,(0,modal(.35,[188,316,533,870,1340],[.10,.07,.045,.025,.012],[1,.9,.6,.4,.25]),1),(0,band(nz(.03*R),500,6000)*env(.03*R,.0008,.006),.7),(.055,modal(.2,[205,340],[.05,.03],[1,.6]),.35)),.3,.2)
@sfx('boing',.8)
def _():
    t=T(.75); f=170+520*np.minimum(t/.42,1)**.7; w=np.sin(2*np.pi*np.cumsum(f*(1+.10*np.exp(-t*3)*np.sin(2*np.pi*19*t)))/R); return mix(.8,(0,modal(.35,[150,262,441],[.10,.06,.03],[1,.8,.5]),1.1),(.01,(w+.35*np.sin(2*np.pi*np.cumsum(2*f)/R))*env(len(t),.01,.22),.55),(.02,band(nz(.6*R),700,4500)*np.sin(np.pi*T(.6)/.6)**2,.30))
@sfx('clatter',.8)
def _(): return room(mix(.8,*[(a,modal(.22,[f,f*1.62,f*2.4],[.05,.03,.016],[1,.6,.35]),g) for a,f,g in((0,640,1),(.13,700,.75),(.23,610,.55),(.30,735,.4),(.355,668,.28),(.395,720,.2),(.43,690,.13))]),.25,.2)
@sfx('pop',.7)
def _(): t=T(.14); return np.sin(2*np.pi*np.cumsum(260+1500*t**.6)/R)*env(len(t),.003,.03)+.3*band(nz(len(t)),800,4000)*env(len(t),.001,.008)
def bowl(f): return lambda:room(mix(2.2,(0,modal(2.1,[f,f*1.004,f*2.71,f*5.15,f*8.2],[.75,.70,.32,.12,.05],[1,.55,.42,.20,.09]),1),(0,band(nz(.02*R),2000,9000)*env(.02*R,.0005,.004),.25)),.5,.18)
for i,f in enumerate((587.33,659.26,739.99,880.0,987.77)): sfx('bowl%d'%i,.6)(bowl(f))
@sfx('clink',.5)
def _(): return modal(.8,[1410,2230,3950],[.22,.12,.05],[1,.6,.3])
@sfx('rustle',.6)
def _():
    n=int(.5*R); g=np.zeros(n)
    for k in range(34): i=int(rng.beta(1.6,2.6)*n*.9); g[i:]+=rng.uniform(.3,1)*np.exp(-np.arange(n-i)/R/rng.uniform(.003,.012))
    return band(nz(n),1800,8500)*g
# ------------------------------------------------ 水和火
def drops(n,s,lo=500,hi=1700): return [(rng.uniform(0,s)**1.0,(lambda f,d:np.sin(2*np.pi*np.cumsum(f*(1+1.1*T(d)/d))/R)*env(int(d*R),.002,d*.32))(rng.uniform(lo,hi),rng.uniform(.03,.09)),rng.uniform(.1,.5)) for _ in range(n)]
@sfx('scoop',.7)
def _(): t=T(.55); return mix(.8,(0,band(nz(len(t)),300,2600)*np.sin(np.pi*np.minimum(t/.5,1))**2,.7),(.05,np.sin(2*np.pi*np.cumsum(230+520*(t/.55)**2)/R)*np.sin(np.pi*t/.55)**2,.35),*drops(16,.6))
@sfx('splash',.85)
def _(): return room(mix(1.2,(0,band(nz(.5*R),250,3800)*env(.5*R,.003,.075),1.2),(.02,band(nz(.8*R),1800,9000)*env(.8*R,.02,.16),.55),(0,modal(.2,[92,150],[.05,.03],[1,.6]),.7),*drops(38,.9,400,2200)),.3,.2)
@sfx('hiss',.8)
def _(): t=T(2.6); a=np.minimum(t/.03,1)*(np.exp(-t/.55)+.18*np.exp(-t/1.3)); w=1+.35*band(nz(len(t)),3,14)*3; return band(nz(len(t)),1600,9500)*a*w+.35*band(nz(len(t)),200,1100)*np.exp(-t/.18)
@sfx('ignite',.75)
def _(): t=T(1.3); return room(band(nz(len(t)),70,900)*np.sin(np.pi*np.minimum(t/.8,1))**2*1.3+band(nz(len(t)),900,4200)*np.minimum(t/.18,1)*np.exp(-np.maximum(t-.18,0)/.28)*.45,.3,.15)
@sfx('smack',.95)
def _(): return room(mix(.9,(0,band(nz(.07*R),300,5200)*env(.07*R,.0006,.015),1.5),(0,modal(.3,[105,188],[.07,.05],[1,.6],.8),1),(.02,band(nz(.6*R),900,7500)*env(.6*R,.01,.11),.7),*drops(30,.7,350,1500)),.35,.22)
@sfx('flop',.75)
def _(): return mix(.5,(0,band(nz(.2*R),120,1300)*env(.2*R,.004,.045),1.2),(0,modal(.15,[88],[.05],[1]),.6),(.05,band(nz(.3*R),900,4000)*env(.3*R,.02,.06),.25))
@sfx('whoosh',.7)
def _(): t=T(.42); a=np.sin(np.pi*(t/.42)**.7)**2; return band(nz(len(t)),400,2200)*a+.5*band(nz(len(t)),1600,5200)*a**2
@sfx('soot',.7)
def _(): return mix(.6,*[(a,band(nz(.09*R),300,3300)*env(.09*R,.008,.022),g) for a,g in((0,1),(.11,.8),(.21,.9),(.32,.6))])
# ------------------------------------------------ 猫、熊、绳子、门
@sfx('meow',.75)
def _(): t=np.linspace(0,1,int(.72*R)); f=np.interp(t,[0,.12,.38,.7,1],[560,690,760,640,470]); a=np.minimum(t/.10,1)*np.minimum((1-t)/.3,1); return room(sing(f,'yieaau',a,1.30,breath=.03,tilt=.9),.25,.15)
@sfx('purr',.55)
def _(): t=T(2.4); g=(.5+.5*np.sin(2*np.pi*25*t))**3; b=.55+.45*np.sin(2*np.pi*t/1.2); return (band(nz(len(t)),70,420)*1.4+.5*np.sin(2*np.pi*52*t))*g*b*np.minimum(t/.2,1)*np.minimum((2.4-t)/.5,1)
def growl(f0,s,a,v='uo',sc=.62,rough=2.6): t=np.linspace(0,1,int(s*R)); f=np.interp(t,np.linspace(0,1,len(f0)),f0); return sat(sing(f,v,np.interp(t,np.linspace(0,1,len(a)),a),sc,breath=.18,rough=rough,tilt=.75)*(1+.5*np.sin(2*np.pi*31*t*s)),1.6)
@sfx('caught',.85)
def _(): return room(mix(1.2,(0,band(nz(.35*R),150,1800)*env(.35*R,.02,.10),1),(.05,growl([95,120,88],.7,[0,1,.6,0]),.8),(.02,modal(.3,[70,110],[.1,.06],[1,.6]),.8)),.3,.2,80,3000)
@sfx('bigroar',.95)
def _(): return room(mix(1.8,(0,growl([140,215,190,120],1.4,[0,1,.9,.5,0],'uaao',.70),1),(0,modal(.5,[52],[.2],[1]),.6)),.5,.25,80,4000)
@sfx('huh',.7)
def _(): return growl([120,165],.34,[0,1,0],'ue',.80,1.2)
@sfx('sniff',.55)
def _(): return mix(.75,*[(a,band(nz(.13*R),900,4200)*np.sin(np.pi*T(.13)/.13)**1.5,g) for a,g in((0,.8),(.19,1),(.40,1))])
@sfx('untie',.75)
def _(): return mix(.75,(0,band(nz(.4*R),500,4200)*np.sin(np.pi*T(.4)/.4)**2,.7),(.30,modal(.1,[520,870],[.02,.012],[1,.6]),.9),(.36,np.sin(2*np.pi*np.cumsum(420+900*T(.2))/R)*env(.2*R,.01,.06),.5))
@sfx('rope',.85)
def _(): return room(mix(1.2,(0,band(nz(.7*R),500,2600)*(.4+.6*(np.sin(2*np.pi*34*T(.7))>0))*env(.7*R,.02,.2),.8),(.02,sum(modal(.2,[f],[.03],[1]) for f in(410,620)),.5),(.30,band(nz(.7*R),500,3000)*np.sin(np.pi*T(.7)/.7)**2,.8)),.3,.2)
@sfx('tug',.6)
def _(): t=T(.28); return band(nz(len(t)),300,1900)*(.3+.7*(np.sin(2*np.pi*(26+30*t)*t)>.2))*np.sin(np.pi*t/.28)**.8
@sfx('creak',.6)
def _(): t=T(.55); f=118+50*np.sin(np.pi*t/.55); p=(np.cumsum(f)/R)%1; return band((np.exp(-p*9)-.1)*(1+.2*nz(len(t))),350,2600)*np.sin(np.pi*t/.55)
@sfx('dooropen',.85)
def _(): t=T(1.5); f=70+60*(t/1.5); p=(np.cumsum(f)/R)%1; return room(mix(2.0,(0,modal(.4,[120,205,340],[.1,.07,.04],[1,.7,.4]),1),(.12,band((np.exp(-p*7)-.12)*(1+.3*nz(len(t))),260,2400)*np.sin(np.pi*t/1.5)**.7,.7),(1.45,modal(.4,[84,140],[.12,.07],[1,.6]),.8)),.5,.25)
@sfx('bin',.9)
def _(): return room(mix(1.4,(0,modal(.4,[92,150,248],[.12,.08,.05],[1,.7,.4]),1.1),(.03,band(nz(1.0*R),1500,8000)*env(1.0*R,.02,.24)*(.6+.4*band(nz(R),8,40)*4),.6),(.32,growl([210,150],.35,[0,1,0],'oo',.8,1),.5)),.35,.22)
# ------------------------------------------------ 菜单
@sfx('ui_move',.45)
def _(): return modal(.12,[1180,1770],[.022,.012],[1,.4])
@sfx('ui_ok',.55)
def _(): return mix(.4,(0,modal(.3,[587,1174],[.09,.04],[1,.4]),1),(.07,modal(.3,[880,1760],[.11,.05],[1,.4]),1))
@sfx('stitch',.55)
def _(): return mix(.30,(0,band(nz(.10*R),2500,9000)*np.sin(np.pi*T(.10)/.10)**2,.35),(.09,modal(.05,[310,520],[.012,.008],[1,.6]),1),(.12,band(nz(.13*R),900,3800)*np.sin(np.pi*T(.13)/.13)**2,.55))
@sfx('warn',.6)
def _(): return mix(.7,(0,modal(.6,[233,235.5,466],[.24,.2,.1],[1,.8,.3]),1),(.0,modal(.2,[880],[.05],[1]),.2))
# ------------------------------------------------ 循环：首尾叠起来，接得上
def loop(x,f): k=int(f*R); y=x[...,:-k].copy(); r=np.sqrt(np.linspace(0,1,k)); y[...,:k]=y[...,:k]*r+x[...,-k:]*np.sqrt(1-r*r); return y
def want(n): return not ONLY or any(n.startswith(o) for o in ONLY)
if want('loop_fire'):
    seed('fire'); n=int(9*R); y=np.stack([band(nz(n),50,420)*(1+.5*band(nz(n),.5,4)*12)*.5+band(nz(n),700,3000)*.045 for _ in range(2)])
    for _ in range(130): i=rng.integers(0,n-3000); m=rng.integers(200,2600); c=nz(m)*np.exp(-np.arange(m)/(m*.18))*rng.gamma(1.2,.5); g=rng.uniform(.3,1); y[0,i:i+m]+=c*g; y[1,i:i+m]+=c*(1.3-g)
    S['loop_fire']=norm(loop(band(y,40,7000),1),.6)
if want('loop_night'):
    seed('night'); n=int(12.8*R); t=np.arange(n)/R; y=np.stack([band(nz(n),120,700)*.10*(1+.4*np.sin(2*np.pi*t/6.4+p)) for p in(0,1.5)])
    for f,per,ph,pan,g in((4150,.8,0,.2,.30),(4480,1.28,.4,.85,.20),(3720,2.56,.9,.55,.16)):
        a=np.zeros(n); u=(t+ph)%per
        for k in range(4): a+=np.exp(-((u-.08-k*.055)/.014)**2)
        s=np.sin(2*np.pi*f*t)*a*g; y[0]+=s*(1-pan); y[1]+=s*pan
    S['loop_night']=norm(loop(y,1.28),.4)
# ------------------------------------------------ 音乐：同一支摇篮调，三层叠着放（平静、起疑、追逐）
BPM=84; B=60/BPM; BAR=4*B; BARS=16; LEN=BAR*BARS; NOTE={'C':0,'D':2,'E':4,'F':6,'G':7,'A':9,'B':11}   # F 记作 F#
def hz(s): return 440*2**((NOTE[s[0]]+12*(int(s[1])+1)-69)/12)
def ks(f,s,bright=.5,damp=.996):   # 拨弦
    N=int(R/f-.5); m=int(s*R); y=np.zeros(m+N+1); b=band(nz(N*3),40,900+7000*bright)[N:2*N]; y[:N]=b/np.abs(b).max(); fr=R/f-.5-N
    for i in range(N,m,N):
        e=min(N,len(y)-i); a=y[i-N:i-N+e]; c=np.concatenate([[y[i-N-1] if i>N else 0],a[:-1]]); y[i:i+e]=damp*((1-.5-fr*.0)*a+.5*c)
    y=y[:m]; k=int(.05*R); y[-k:]*=np.linspace(1,0,k); return y*np.minimum(np.arange(m)/60,1)
def box(f,s=2.0): return modal(s,[f,f*2.0,f*3.01,f*6.2],[.62,.30,.16,.04],[1,.30,.16,.10])      # 八音盒
def xiao(f,s,vib=1): t=T(s); a=np.minimum(t/.14,1)*np.minimum((s-t)/.22,1); a=np.clip(a,0,1); p=2*np.pi*np.cumsum(f*(1+.006*vib*np.clip((t-.25)*3,0,1)*np.sin(2*np.pi*5.1*t))*(1-.035*np.exp(-t/.05)))/R; return (np.sin(p)+.28*np.sin(2*p)+.10*np.sin(3*p)+.10*band(nz(len(t)),f*.9,f*5)*2)*a
def pad(f,s): t=T(s); a=np.clip(np.minimum(t/.7,(s-t)/.9),0,1); return sum(np.sin(2*np.pi*f*d*t+q)*g for d,q,g in((1,0,1),(1.004,1,.8),(.997,2,.8),(2.001,.5,.25),(3.0,.2,.08)))*a
class Track:
    def __init__(s): s.y=np.zeros((2,int(LEN*R)))
    def add(s,beat,x,g,pan=.5):   # 尾巴绕回开头，循环才接得上
        n=s.y.shape[1]; i=int(beat*B*R)%n; idx=(i+np.arange(len(x)))%n; np.add.at(s.y[0],idx,x*g*np.sqrt(1-pan)); np.add.at(s.y[1],idx,x*g*np.sqrt(pan))
    def verb(s,sec,wet):
        n=s.y.shape[1]; o=[]
        for c in range(2): k=band(rng.normal(0,1,int(sec*3*R))*np.exp(-np.arange(int(sec*3*R))/R/sec*2.2),180,6500); k/=np.sqrt((k**2).sum()); z=np.zeros(n); np.add.at(z,np.arange(len(k))%n,k); o.append(np.fft.irfft(np.fft.rfft(s.y[c])*np.fft.rfft(z),n))
        s.y=s.y*(1-wet)+np.stack(o)*wet
A1=[(0,1.5,'A4'),(1.5,.5,'B4'),(2,1,'A4'),(3,1,'F4'),(4,1.5,'E4'),(5.5,.5,'F4'),(6,2,'D4'),(8,1.5,'E4'),(9.5,.5,'F4'),(10,1,'A4'),(11,1,'B4'),(12,3,'A4')]
A2=[(0,1.5,'A4'),(1.5,.5,'B4'),(2,1,'D5'),(3,1,'B4'),(4,1.5,'A4'),(5.5,.5,'F4'),(6,2,'E4'),(8,1.5,'F4'),(9.5,.5,'E4'),(10,1,'D4'),(11,1,'B3'),(12,3.5,'D4')]
B1=[(0,1,'D5'),(1,.5,'E5'),(1.5,.5,'D5'),(2,2,'B4'),(4,1,'B4'),(5,.5,'D5'),(5.5,.5,'B4'),(6,2,'A4'),(8,1,'F4'),(9,1,'A4'),(10,1,'B4'),(11,.5,'A4'),(11.5,.5,'F4'),(12,3,'E4')]
MEL=[(16*k+b,d,n) for k,P in enumerate((A1,A2,B1,A2)) for b,d,n in P]
CH=['D3 A3 F4','B2 F3 D4','E3 B3 G4','A2 E3 A3','D3 A3 F4','B2 F3 D4','G2 D3 B3','D3 A3 D4','G2 D3 B3','D3 A3 F4','B2 F3 D4','A2 E3 A3','D3 A3 F4','B2 F3 D4','A2 E3 G3','D3 A3 D4']
def calm(full):
    seed('calm%d'%full); t=Track()
    for i,(b,d,n) in enumerate(MEL):
        if full or i%9!=7: t.add(b,box(hz(n)*2,2.2),.20 if not full else .24,.60)
        if full: t.add(b,xiao(hz(n),d*B*1.02),.10,.42)
        elif 32<=b<48: t.add(b,xiao(hz(n),d*B*1.02),.085,.38)
    for k,c in enumerate(CH):
        a,b,c=c.split(); 
        for q,n in((0,a),(1,b),(2,c),(3,b)) if full or k%2==0 else ((0,a),(2,b)): t.add(k*4+q+rng.normal(0,.006),ks(hz(n),2.4,.30,.9965),.26,.32)
        if full: [t.add(k*4,pad(hz(n),BAR*1.15),.016,p) for n,p in((a,.3),(b,.7),(c,.5))]
    t.verb(1.5,.30); return t.y
def drum(f,s=.5,g=1): return modal(s,[f,f*1.55,f*2.2],[.16,.08,.05],[1,.4,.2],1.2)+band(nz(s*R),100,900)*env(s*R,.001,.018)*.5
def wood(f): return modal(.14,[f,f*1.7,f*2.9],[.028,.017,.009],[1,.6,.3])
if want('music_calm'): S['music_calm']=norm(calm(False),.62)
if want('music_full'): S['music_full']=norm(calm(True),.70)
if want('music_wary'):
    seed('wary'); t=Track()
    for k,c in enumerate(CH):
        a=c.split()[0]
        for q,g in((0,1),(.42,.6),(2,.9),(2.42,.55)): t.add(k*4+q,drum(52,.5),.55*g,.5)      # 心跳
        t.add(k*4,sat(pad(hz(a)/1.0,BAR*1.1)*(1+.3*np.sin(2*np.pi*6*T(BAR*1.1))),1.5),.10,.4); t.add(k*4,pad(hz(a)*2*2**(1/12),BAR*1.1),.018,.75)
        for q in(1.5,3.5): t.add(k*4+q,wood(880 if q<2 else 740),.10,.8)
    t.verb(1.0,.22); S['music_wary']=norm(t.y,.62)
if want('music_chase'):
    seed('chase'); t=Track()
    for k,c in enumerate(CH):
        a,b,_=c.split(); f=hz(a)
        for q in range(8): t.add(k*4+q*.5,ks(f*(1 if q%4!=3 else 2**(1/12)*1.5),.5,.7,.985),.55,.35)
        for q in(0,1,1.5,2,3,3.5): t.add(k*4+q,drum(68 if q in(0,2) else 98,.4),.6 if q in(0,2) else .36,.5)
        for q in range(16): t.add(k*4+q*.25,wood(1250 if q%4 else 960),.09 if q%4 else .17,.72)
        if k%4==3:
            for q in range(6): t.add(k*4+2.5+q*.25,drum(130+14*q,.25),.34,.5)
    t.verb(.6,.14); S['music_chase']=norm(sat(t.y/np.abs(t.y).max(),1.6),.66)
# ------------------------------------------------ 存盘
def put(n,x):
    a=np.clip(x if x.ndim==1 else x.T,-1,1); i=(a*32767).astype('<i2'); w=os.path.join(OUT,n+'.wav')
    with wave.open(w,'wb') as f: f.setnchannels(1 if x.ndim==1 else 2); f.setsampwidth(2); f.setframerate(R); f.writeframes(i.tobytes())
    if x.ndim>1: subprocess.run(['ffmpeg','-loglevel','error','-y','-i',w,'-c:a','libvorbis','-q:a','4',w[:-3]+'ogg'],check=True); os.remove(w)
for n,x in S.items(): put(n,x)
bad=[n for n,x in S.items() if np.abs(x).max()>.96 or np.sqrt((x**2).mean())<.012 or not np.isfinite(x).all()]
jump=[n for n,x in S.items() if x.ndim>1 and np.abs(x[:,0]-x[:,-1]).max()>.12]
print(len(S),'个声音','太响或没声：%s'%(bad or '无'),'接口有跳：%s'%(jump or '无'))
