"""灶下。x、z 和 godot/data/level.json 一致；这里 y 朝里是正，后墙在 y=1.75。
名字以 room 开头的是不动的东西，其余的以挂点或底面中心为原点，由 godot/view/stage.gd 摆放。"""
import sys
from kit import *
def face_R(d): y=-np.asarray(d,float); x=np.cross(y,[0,0,1]); x/=np.linalg.norm(x); return np.stack([x,y,np.cross(x,y)],1)
Y=1.75; X0,X1=-3.0,22.2; TOP=5.0
class near:  # 按 x 分成四段，方便剔除看不见的
    def __init__(s,x): s.p=part('room%d'%min(3,max(0,int((x+3)//6.5))))
    def __enter__(s): s.p.__enter__()
    def __exit__(s,*a): s.p.__exit__()
J=lambda k=.006: rng.normal(0,k)
WIN=[(1.95,3.65,1.62,2.80),(14.35,16.05,1.62,2.80)]; DOOR=(20.55,21.95,0,2.32); HOLES=WIN+[DOOR]
hole=lambda x,z,m=0: any(a-m<x<b+m and c-m<z<d+m for a,b,c,d in HOLES)
# ---------- 墙：下半截土砖，上半截木架子夹白灰 ----------
for r in range(7):
    z=r*.17; x=X0-(.2 if r%2 else 0)
    while x<X1:
        a,b=max(x,X0),min(x+.40,X1)
        for p,q,_,_ in [DOOR]:
            if a<q and b>p: a,b=(a,p) if a<p else (q,b)
        if b-a>.05:
            with near(a): box(((a+b)/2,Y+J(),z+.085),(b-a-.014,.18,.156),'adobe' if rng.random()>.2 else 'adobe2',.022,rot('Z',J(.012))@rot('Y',J(.012)))
        x+=.40
COL=[-2.85,1.05,5.35,10.15,13.35+.15,17.35,19.95,22.1]
def solid(x0,x1,z0,z1,m,y,d):  # 挖掉窗和门的墙板
    xs=sorted({x0,x1,*[q for h in HOLES for q in h[:2] if x0<q<x1]}); zs=sorted({z0,z1,*[q for h in HOLES for q in h[2:] if z0<q<z1]})
    for a,b in zip(xs,xs[1:]):
        for c,e in zip(zs,zs[1:]):
            if not hole((a+b)/2,(c+e)/2):
                with near((a+b)/2): box(((a+b)/2,y,(c+e)/2),(b-a+.002,d,e-c+.002),m,0)
solid(X0-.3,X1+.3,0,1.19,'mortar',Y+.05,.12); solid(X0-.3,X1+.3,1.19,TOP+1.2,'lime',Y+.06,.14)
for x in COL:
    with near(x): tube([(x,Y-.06,0),(x+J(),Y-.06,2.6),(x+J(),Y-.06,TOP+.6)],[.125,.115,.105],'wood2',n=22); lathe([(.0,.0),(.20,.0),(.215,.05),(.19,.11),(0,.11)],'stone',c=(x,Y-.08,0),n=14,seg=28)
for a,b in zip(COL,COL[1:]):
    for z,h in((1.24,.10),(3.05,.13),(4.25,.12)):
        for c,d in([(a,DOOR[0]),(DOOR[1],b)] if a<DOOR[0]<b and z<DOOR[3] else [(a,b)]):  # 门洞里不横梁
            with near((a+b)/2): box(((c+d)/2,Y-.03,z),(d-c,.13,h),'woodx',.015)
    n=max(1,round((b-a)/1.35))
    for i in range(1,n):
        x=a+(b-a)*i/n
        for z0,z1 in((1.24,3.05),(3.05,4.25),(4.25,TOP+.6)):
            if not hole(x,(z0+z1)/2,.12):
                with near(x): box((x,Y-.02,(z0+z1)/2),(.075,.10,z1-z0),'wood',.012)
for x0,x1,z0,z1 in WIN:
    cx,cz,W,H=(x0+x1)/2,(z0+z1)/2,x1-x0,z1-z0
    with near(cx):
        for s in(-1,1): box((cx+s*(W/2+.02),Y-.05,cz),(.12,.28,H+.24),'wood2',.02); box((cx,Y-.06,cz+s*(H/2+.02)),(W+.38,.30,.12),'woodx',.02)
        for i in range(1,8): box((x0+W*i/8,Y,cz),(.036,.045,H),'wood2',.008)
        for z in(.16,.30,.70,.84): box((cx,Y+.004,z0+H*z),(W,.045,.034),'wood2',.008)
        lathe([(0,0),(.07,0),(.10,.07),(.09,.13),(.055,.17),(.065,.19)],'glaze',c=(x0+.22,Y-.13,z0-.03+.04),n=18,seg=24)
for x in(X0-.12,X1+.12):
    with near(x): box((x,-.4,2.6),(.2,4.6,5.6),'lime',0); box((x+(.12 if x<0 else -.12),-.45,.6),(.05,4.4,1.2),'adobe2',.01)
# ---------- 地、屋顶 ----------
for r in range(-6,8):
    x=-3.4+(.36 if r%2 else 0)
    while x<22.8:
        with near(x): box((x,-2.72+(r+6)*.345,-.035+J(.005)),(.70,.332,.07),'tile' if rng.random()>.22 else 'tile2',.018,rot('Z',J(.008))@rot('X',J(.006)))
        x+=.715
with near(3): box((9.6,-.5,-.09),(27,5.5,.04),'mortar',0)
# 台口：这是一座木头搭的小戏台，前沿钉着木板，缝了一排针脚
for r in range(4):
    x=-4.2-(.9 if r%2 else 0)
    while x<23.5:
        with near(x+1): box((x+1.1,-3.02+J(.006),-.17-r*.30),(2.18,.12,.285),'woodx',.022,rot('Y',J(.003))); [ell((x+1.1+s*1.0,-3.09,-.17-r*.30),(.022,.012,.022),'iron',seg=10) for s in(-1,1)]
        x+=2.2
with near(3): box((9.6,-2.99,.0),(27,.24,.07),'wood2',.025)
for i in range(118):
    x=-3.8+i*.23
    with near(x): tube([(x-.07,-3.13,-.012),(x,-3.142,-.006),(x+.07,-3.13,-.012)],.011,'thread_cream',n=6,k=6)
for x0,x1 in((-3.6,3.5),(3.5,10),(10,16.5),(16.5,22.8)):
    with near(x0+1): tube([(x0,.75,4.62),((x0+x1)/2,.75,4.66),(x1,.75,4.62)],[.16,.17,.16],'wood2',n=20)
for x in COL:
    with near(x): tube([(x,-2.6,4.98),(x,1.9,4.80)],[.10,.10],'wood2',n=10)
x=-3.3
while x<22.6:
    with near(x): box((x,-.4,5.30),(.085,4.8,.07),'wood2',.01,rot('X',-.07)); 
    x+=.42
with near(9): box((9.6,-.4,5.42),(27,5.2,.05),'soot',0,rot('X',-.07))
# 两边的幕布：靛蓝粗布，挡住台外
for x0,x1 in((-9.0,-3.15),(22.35,28.5)):
    n=int((x1-x0)*26); K=14; zs=np.linspace(-1.4,6.4,K); V=[]; inner=x1 if x0<0 else x0
    for k,z in enumerate(zs):
        for i in range(n+1): x=x0+(x1-x0)*i/n; f=.10+.03*math.sin(z*.9); V.append((x+.02*math.sin(z*1.3+i*.2),-2.86+f*math.sin((x-inner)*9.5+.25*math.sin(z*.8))+.03*math.sin((x-inner)*23),z))
    with near(x0+1): make(V,[(k*(n+1)+i,k*(n+1)+i+1,(k+1)*(n+1)+i+1,(k+1)*(n+1)+i) for k in range(K-1) for i in range(n)],'curtain')
# ---------- 灶 ----------
sx,sy=12.4,1.17
def bricks(x0,x1,z1,y,skip=None):
    r=0;z=0
    while z<z1-.02:
        x=x0-(.15 if r%2 else 0)
        while x<x1-.02:
            a,b=max(x,x0),min(x+.30,x1)
            if b-a>.05 and not(skip and skip((a+b)/2,z+.07)): box(((a+b)/2,y+J(),z+.0725),(b-a-.014,.16,.131),'stove',.022,rot('Z',J(.012))@rot('Y',J(.012)))
            x+=.30
        z+=.145;r+=1
with part('room2'):
    bricks(sx-.95,sx+.95,.86,sy-.50,lambda x,z:((x-sx)/.33)**2+((z-.20)/.38)**2<1)
    for s in(-1,1):
        with at((sx+s*.95,sy,0),rz=math.pi/2): bricks(-.5,.5,.86,0)
    box((sx,sy,.90),(2.06,1.18,.10),'clay',.045); box((sx,sy+.12,.40),(1.7,.7,.75),'soot',0); box((sx,sy-.22,.015),(.72,.75,.03),'ash',.01)
    for a in np.linspace(0,math.pi,11):
        with at((sx+.40*math.cos(a),sy-.55,.13+.42*math.sin(a)),ry=-(a-math.pi/2)): box((0,0,0),(.125,.16,.15),'stove2',.02)
    lathe([(0,-.02),(.30,0),(.46,.10),(.50,.17),(.515,.17),(.475,.09),(.31,-.02),(0,-.045)],'iron',c=(sx-.05,sy-.02,.90),n=36)
    for i,(a,l) in enumerate([(.5,.62),(-.35,.66),(.12,.7),(-.7,.5)]):
        d=np.array([math.sin(a),-math.cos(a),0]); c=np.array([sx,sy-.28,.07+.035*i]); tube([c-d*l*.4,c+d*l*.55],[.05,.043],'log',n=12); ell(c+d*l*.555,(.036,.012,.036),'logend',face_R(d),seg=16)
    lathe([(0,0),(.17,0),(.20,.10),(.215,.26),(.20,.27),(.18,.24),(0,.22)],'wood',c=(12.98,.42,0),n=16,seg=30); lathe([(.215,.07),(.222,.09),(.215,.11)],'rope',c=(12.98,.42,0),n=6); lathe([(0,.235),(.185,.235)],'waterflat',c=(12.98,.42,0),n=3)
    # 灶台上的油罐、竹筒筷子
    lathe([(0,0),(.06,0),(.09,.07),(.08,.14),(.045,.18),(.055,.20)],'glaze',c=(sx+.80,sy+.2,.95),n=18,seg=24); lathe([(0,0),(.05,0),(.05,.17),(.042,.17),(.042,.02)],'bamboo',c=(sx-.85,sy+.2,.95),n=10,seg=20)
    for k in range(6): tube([(sx-.85+J(.012),sy+.2+J(.012),1.0),(sx-.85+J(.03),sy+.2+J(.03),1.24)],.005,'bamboo2',n=4,k=5)
with part('lid'): lathe([(.47,0),(.46,.07),(.30,.16),(.10,.21),(0,.215)],'wood',n=26); tube([(-.08,0,.23),(0,0,.27),(.08,0,.23)],.022,'wood2')
with part('flame'): tube([(0,0,0),(.02,0,.30),(-.03,0,.68),(.05,0,1)],[.14,.20,.11,.01],'fl_org',n=18,k=12,flat=.42)
with part('flame2'): tube([(0,0,0),(-.03,0,.30),(.03,0,.68),(-.04,0,1)],[.12,.17,.09,.01],'fl_yel',n=18,k=12,flat=.42)
with part('flame3'): tube([(0,0,0),(.04,0,.30),(-.02,0,.68),(.07,0,1)],[.14,.21,.12,.01],'fl_red',n=18,k=12,flat=.42)
with part('embers'):
    for i in range(26): ell((rng.normal(0,.17),rng.normal(0,.12),.05+rng.random()*.05),rng.uniform(.018,.04),'ember',seg=10)
# ---------- 桶、缸、箱、踏碓、竹篱 ----------
with part('barrel'):
    n=18;r=.335;h=.92
    for i in range(n):
        a=2*math.pi*(i+.5)/n; w=2*r*math.sin(math.pi/n)*1.02; d=np.array([math.cos(a),math.sin(a),0]);s=np.array([-math.sin(a),math.cos(a),0]); v=[]
        for t in np.linspace(0,1,9):
            q=r*(1+.13*math.sin(math.pi*t)); p=np.array([q*math.cos(a),q*math.sin(a),t*h+(J(.004) if 0<t<1 else 0)]); ww=w*(1+.13*math.sin(math.pi*t))/2-.004
            for u,k in((-1,-.018),(-.9,.010),(0,.018),(.9,.010),(1,-.018),(1,-.05),(-1,-.05)): v.append(p+s*u*ww+d*k)
        make(v,grid_faces(9,7)+[tuple(range(7)),tuple(range(56,63))],'wood' if i%4 else 'wood2')
    for t in(.13,.30,.72,.88): q=r*(1+.13*math.sin(math.pi*t))+.020; lathe([(q,t*h-.022),(q+.014,t*h),(q,t*h+.022)],'rope',n=7)
    lathe([(0,h-.05),(r*.98,h-.05)],'wood2',n=3)
with near(8.75): lathe([(0,0),(.26,0),(.40,.22),(.43,.45),(.36,.68),(.33,.72),(.36,.76),(.31,.76),(.29,.70),(0,.66)],'glaze',c=(8.75,.98,0),n=60); lathe([(0,.69),(.30,.69)],'waterflat',c=(8.75,.98,0),n=3)
for px,py in((9.55,.72),(20.0,.80)):   # 泥炉上的旧铁锅，锅底厚厚一层灰
    with near(px),at((px,py,0)):
        lathe([(0,0),(.20,0),(.25,.10),(.25,.26),(.22,.30),(.19,.26),(0,.24)],'clay',n=22,seg=36); lathe([(0,.27),(.19,.29),(.30,.38),(.33,.44),(.345,.44),(.31,.36),(.20,.265),(0,.245)],'soot',n=26,seg=44)
        for s in(-1,1): tube([(s*.33,-.05,.43),(s*.40,0,.45),(s*.33,.05,.43)],.012,'iron',n=10,k=8)
        for k in range(9): a=rng.uniform(0,6.28); q=rng.uniform(.24,.42); ell((q*math.cos(a),q*math.sin(a),.006),(rng.uniform(.03,.07),rng.uniform(.03,.06),.008),'soot',seg=12)
with part('crate'):
    W,D,H=.80,.62,.75
    for k in range(4):
        z=.05+(k+.5)*(H-.08)/4; hh=(H-.08)/4-.008
        for s in(-1,1): box((0,s*(D/2-.02),z),(W-.06,.04,hh),'woodx',.010); box((s*(W/2-.02),0,z),(.04,D-.06,hh),'wood',.010)
    for a in(-1,1):
        for b in(-1,1): box((a*(W/2-.035),b*(D/2-.035),H/2),(.075,.075,H),'wood2',.012)
    box((0,0,H-.012),(W+.01,D+.01,.035),'woodx',.012); box((0,0,.04),(W-.05,D-.05,.05),'wood2',.01)
    y=-D/2-.012; box((0,y+.004,.40),(.34,.012,.34),'paper',.004,rot('Y',math.pi/4))
    for p in([(0,-.115),(0,.115)],[(-.115,0),(.115,0)],[(-.085,.095),(-.035,.035)],[(.085,.095),(.035,.035)],[(-.022,-.022),(-.10,-.10)],[(.022,-.022),(.10,-.10)]): tube([(q[0],y-.008,.40+q[1]) for q in p],[.013,.009],'ink',n=6,k=8,flat=.6)
with part('plank'):   # 踏碓的横木，转轴在正中
    box((0,0,-.045),(2.44,.40,.09),'woodx',.022); 
    for s in(-1,1): lathe([(0,.0),(.13,.0),(.135,.012),(0,.016)],'rope',c=(s*.98,0,0),n=8,seg=26); box((s*1.10,0,-.045),(.05,.43,.11),'iron',.012)
    tube([(0,-.27,-.06),(0,.27,-.06)],.045,'wood2',n=8,k=14)
with near(4):
    for s in(-1,1): box((4.0,s*.255,.13),(.34,.09,.26),'wood2',.02); box((4.0,s*.255,.03),(.60,.13,.06),'stone',.015)
    lathe([(0,0),(.20,0),(.24,.06),(.25,.26),(.20,.27),(.15,.16),(0,.12)],'stone',c=(4.62,.80,0),n=26,seg=36); tube([(4.62,.80,.18),(4.50,.70,.62)],[.055,.035],'wood',n=12)   # 旁边的石臼和杵
with part('fence'):  # 竹篱：底边悬空，原点在地面
    B=.78
    for i in range(19):
        y=-.95+i*.142; x=-.10*(y-.35); h=2.12+J(.05); r=.040+abs(J(.004)); tube([(x,y,B+J(.012)),(x+J(.004),y,1.5),(x,y,h)],r,'bamboo' if i%3 else 'bamboo2',n=16,k=10)
        for z in(1.05,1.42,1.80): lathe([(r+.001,-.012),(r+.007,0),(r+.001,.012)],'bamboo2',c=(x,y,z+J(.05)),n=5,seg=12)
    for z in(.98,1.92):
        for s in(-1,1): tube([(-.10*(-1.0-.35)+s*.055,-1.0,z),(-.10*(1.65-.35)+s*.055,1.65,z)],.028,'bamboo',n=10,k=10)
        for i in range(0,19,2): y=-.95+i*.142; lathe([(.060,-.02),(.072,0),(.060,.02)],'rope',c=(-.10*(y-.35),y,z),n=5,seg=12)
with near(10.2): tube([(10.3+.14,-1.12,0),(10.3+.14,-1.12,2.75)],.065,'bamboo2',n=14,k=12); tube([(10.3-.16,1.55,2.70),(10.3+.16,-1.25,2.70)],.05,'bamboo',n=12)
# ---------- 搁板、凳子、碗 ----------
with near(7):
    for i in range(5): box((7.0,-.28+i*.42+.02,2.665+J(.003)),(2.24,.405,.07),'woodx',.014,rot('Y',J(.004)))
    for x in(6.05,7.95): box((x,.60,2.60),(.10,2.25,.09),'wood2',.015); tube([(x,-.42,2.55),(x,-.40,3.6),(x,.62,4.66)],.020,'rope',n=20,k=8); lathe([(.03,0),(.045,.02),(.03,.04)],'rope',c=(x,-.42,2.62),n=6,seg=14)
    for x,y,k in((6.25,1.15,'glaze'),(6.62,1.30,'glaze'),(7.95,1.2,'glaze')): r=rng.uniform(.13,.19); lathe([(0,0),(r*.7,0),(r,.5*r),(r*.95,1.2*r),(r*.55,1.7*r),(r*.62,1.9*r),(r*.45,1.9*r),(0,1.75*r)],k,c=(x,y,2.70),n=26,seg=36)
    lathe([(0,0),(.20,.0),(.28,.10),(.31,.24),(.30,.25),(.26,.12),(0,.05)],'basket',c=(7.15,1.25,2.70),n=20,seg=40); [ell((7.15+J(.10),1.25+J(.10),2.90+J(.02)),(.06,.06,.055),'corn',seg=14) for k in range(8)]
    tube([(7.4,.50,2.70),(7.4,.50,3.62)],.030,'wood2',n=8); tube([(7.4,.50,3.50),(7.4,.28,3.56)],.016,'wood2',n=6); box((7.4,.50,2.72),(.22,.22,.05),'wood2',.012)
with near(-2):
    box((-1.8,.56,.47),(2.0,.40,.06),'woodx',.015)
    for x in(-2.6,-1.0):
        for y in(.42,.70): tube([(x,y,.45),(x+(-.05 if x<-1.8 else .05),y+(-.03 if y<.5 else .03),0)],[.030,.034],'wood2',n=8)
def bowl(r): lathe([(.42*r,0),(.46*r,.015),(r,.68*r),(.92*r,.68*r),(.38*r,.03),(0,.025)],'bowl',n=26,seg=40); lathe([(r*.93,.60*r),(r*.975,.64*r)],'bowlline',n=3,seg=40)
for i,r in enumerate((.165,.150,.135,.122,.108)):
    with part('bowl%d'%i): bowl(r)
with part('spool'):   # 比人还敦实的线轴：外婆的
    lathe([(0,0),(.30,0),(.32,.03),(.30,.07),(.19,.12),(.17,.14)],'wood',n=22); lathe([(.17,.56),(.19,.58),(.30,.63),(.32,.67),(.30,.70),(.06,.70),(.05,.66)],'wood',n=22); lathe([(.22,.12),(.25,.20),(.255,.35),(.25,.50),(.22,.58)],'yarn',n=20)
    for k in range(17): z=.135+k*.026; lathe([(.248,z-.010),(.262,z),(.248,z+.010)],'yarn',n=5,seg=36)
with part('needle'):
    tube([(0,0,0),(0,0,.6),(0,0,1.45),(0,0,1.72)],[.003,.020,.024,.020],'steel',n=30,k=12); o=OBJ[-1]
    tube([(0,-.005,1.60),(.10,-.03,1.50),(.22,-.02,1.1),(.30,-.05,.5),(.52,-.10,.012),(.9,-.2,.012),(1.05,-.5,.012)],.012,'yarn',n=60,k=8)
# ---------- 挂着的东西（原点在绳头，往下垂） ----------
with part('cord'): tube([(0,0,0),(0,0,-1)],.010,'rope',n=4,k=8)
with part('corn'):
    for i in range(9):
        a=i*2.4; c=np.array([.055*math.cos(a),.055*math.sin(a),-.03-i*.075]); d=np.array([math.cos(a)*.5,math.sin(a)*.5,-1]); tube([c,c+d*.09,c+d*.17],[.028,.036,.014],'corn',n=9,k=10); tube([c,c-d*.05],[.02,.03],'husk',n=5,k=8)
    tube([(0,0,0),(0,0,-.72)],.012,'rope',n=5,k=8)
with part('chilis'):
    for i in range(26): a=i*2.4; c=np.array([.02*math.cos(a),.02*math.sin(a),-i*.028]); tube([c,c+[.05*math.cos(a),.05*math.sin(a),-.03],c+[.075*math.cos(a),.075*math.sin(a),-.09]],[.012,.015,.003],'chili',n=7,k=7)
    tube([(0,0,0),(0,0,-.74)],.010,'rope',n=5,k=8)
with part('garlic'):
    for i in range(14):
        a=i*2.4; c=np.array([.06*math.cos(a),.06*math.sin(a),-.04-i*.045]); ell(c,(.045,.045,.040),'catw',seg=16); tube([c+[0,0,.03],(0,0,c[2]+.08)],[.012,.006],'husk',n=5,k=6)
with part('hbasket'):
    lathe([(.30,-.36),(.31,-.34),(.29,-.32)],'rope',n=8); lathe([(0,-.555),(.02,-.55),(.22,-.54),(.285,-.45),(.30,-.34)],'basket',n=20)
    for s in(-1,1): tube([(s*.29,0,-.34),(s*.2,0,-.1),(0,0,0)],.014,'rope',n=14,k=8)
    for k in range(6): ell((J(.09),J(.09),-.36+J(.02)),(.055,.055,.05),'leaf',seg=12)
with part('lamp'):   # 油灯
    lathe([(0,-.40),(.10,-.40),(.14,-.36),(.13,-.33),(.05,-.31),(0,-.31)],'brass',n=18,seg=30); lathe([(.05,-.325),(.045,-.30),(.02,-.285),(0,-.285)],'brass',n=8,seg=18)
    for a in(0,2.09,4.19): tube([(.13*math.cos(a),.13*math.sin(a),-.35),(.09*math.cos(a),.09*math.sin(a),-.12),(0,0,0)],.006,'brass',n=10,k=6)
    lathe([(.15,-.075),(.08,-.045),(.02,-.03),(0,-.03)],'brass',n=8,seg=26)
with part('lampfire'): tube([(0,0,0),(0,0,.028),(0,0,.06),(0,0,.085)],[.010,.016,.009,.001],'fl_yel',n=12,k=10)
with part('bigbasket'):  # 罩熊的大竹箩：口朝下，原点在口沿
    lathe([(.74,0),(.76,.03),(.74,.06)],'rope',n=8,seg=64); lathe([(.74,.05),(.76,.45),(.74,.95),(.66,1.45),(.55,1.78),(.40,1.92),(0,1.95)],'basket',n=44,seg=72)
    for k in range(12): z=.16+k*.142; r=np.interp(z,[.05,.45,.95,1.45,1.78],[.74,.76,.74,.66,.55]); lathe([(r,z-.028),(r+.022,z),(r,z+.028)],'husk' if k%3==0 else 'basket',n=6,seg=64)
    for k in range(20): a=k*2*math.pi/20; tube([(r*math.cos(a),r*math.sin(a),z) for r,z in((.755,.04),(.775,.45),(.755,.95),(.675,1.45),(.565,1.78),(.41,1.93))],.016,'husk',n=20,k=6)
    tube([(-.16,0,1.94),(-.10,0,2.08),(.10,0,2.08),(.16,0,1.94)],.024,'rope',n=14,k=8)
with part('handle'): tube([(0,0,0),(0,0,-.10)],.013,'rope',n=4,k=8); lathe([(.085,-.155),(.105,-.17),(.085,-.185),(.065,-.17),(.085,-.155)],'wood',n=10,seg=30,sp=False); lathe([(.02,-.09),(.03,-.11),(.02,-.13)],'rope',n=6,seg=14)
with part('pulley'): tube([(0,-.05,0),(0,.05,0)],.09,'wood2',n=6,k=26); tube([(0,-.08,0),(0,.08,0)],.03,'iron',n=5,k=12); box((0,0,.14),(.05,.14,.24),'iron',.01)
# ---------- 谷桶、门、柴 ----------
with near(15.2):
    n=14
    for i in range(n):
        a=2*math.pi*(i+.5)/n; box((15.2+.60*math.cos(a),1.02+.52*math.sin(a),.52),(.272,.045,1.04),'wood',.012,rot('Z',a+math.pi/2))
    for z in(.18,.84): lathe([(.645,z-.03),(.665,z),(.645,z+.03)],'rope',c=(15.2,1.02,0),n=7,sy=.87)
    lathe([(0,.62),(.58,.62)],'corn',c=(15.2,1.02,0),n=3,sy=.86)
with part('binlid'): lathe([(.66,0),(.67,.02),(.66,.05),(0,.055)],'wood',n=12,sy=.87); tube([(-.12,0,.05),(0,0,.11),(.12,0,.05)],.02,'wood2',n=10)
x0,x1,_,h=DOOR; w=(x1-x0)/2
for k,s in((0,1),(1,-1)):
    with part('leaf%d'%k):  # 原点在门轴
        for i in range(4): box((s*(w*(i+.5)/4),0,h/2),(w/4-.008,.055,h-.03),'wood',.010)
        for z in(.35,h-.35): box((s*w/2,-.045,z),(w-.05,.04,.12),'woodx',.010)
        lathe([(.05,0),(.055,.01),(.045,.02)],'iron',n=5,seg=20,c=(s*(w-.10),-.05,1.28)) if 0 else None; box((s*(w-.10),-.045,1.30),(.05,.03,.13),'iron',.01)
        box((s*(w-.30),-.10,1.03),(.09,.12,.05),'iron',.012); box((s*(w-.30),-.15,1.09),(.09,.03,.14),'iron',.010)
with near(21):
    for x in(x0-.07,x1+.07): box((x,Y-.05,h/2+.05),(.14,.30,h+.1),'wood2',.02)
    box((21.25,Y-.05,h+.08),(w*2+.42,.32,.16),'woodx',.02); box((21.25,Y-.02,.03),(w*2,.26,.07),'wood2',.02)
with part('bar'): tube([(-.68,0,0),(0,0,.008),(.68,0,0)],[.068,.075,.068],'wood',n=22,k=14); [lathe([(.075,-.02),(.085,0),(.075,.02)],'iron',n=5,seg=16) if 0 else None]
k=0
for row,n in enumerate((9,8,7,5)):
    for i in range(n):
        r=.082; q=17.72+i*.176+row*.088+J(.01); z=.085+row*.150
        with near(18): tube([(q,.82,z),(q+J(.02),1.60,z)],[r,r*.94],'log',n=9,k=14); ell((q,.812,z),(r*.86,.012,r*.86),'logend',seg=20)
# ---------- 墙上、角落的零碎 ----------
with near(-1.6),at((-1.55,1.60,2.35),rx=math.pi/2-.10): lathe([(0,.16),(.09,.145),(.17,.06),(.43,0),(.44,-.012),(.17,.03),(0,.13)],'basket',n=30)  # 斗笠
with near(6.4),at((6.35,1.60,1.75),rx=math.pi/2-.08): lathe([(0,.0),(.36,.0),(.42,.05),(.43,.09),(.41,.09),(.38,.03),(0,.02)],'basket',n=24)  # 簸箕
with near(11):
    for i,(x,l) in enumerate(((11.05,.46),(11.30,.40),(11.55,.52))): tube([(x,1.62,2.55),(x,1.60,2.55-l*.6)],.012,'wood',n=6,k=8); lathe([(0,0),(.05,.0),(.075,.03),(.08,.05)],'iron' if i%2 else 'bamboo',c=(x,1.58,2.55-l),n=8,seg=20)
    box((11.3,1.64,2.60),(.80,.05,.07),'woodx',.01)
with near(17): tube([(16.95,1.45,0),(17.02,1.58,1.25)],.018,'bamboo',n=10,k=8); [tube([(16.95+J(.01),1.45,.32),(16.93+J(.07),1.40+J(.04),.01)],[.010,.007],'husk',n=5,k=5) for k in range(46)]; lathe([(.045,.26),(.055,.30),(.045,.34)],'rope',c=(16.96,1.45,0),n=6,seg=14)
with near(5.2):
    for x,y,s in((5.75,1.25,.24),(6.12,1.42,.18),(5.55,1.50,.15)):
        for k in range(9): a=k*2*math.pi/9; ell((x+s*.42*math.cos(a),y+s*.42*math.sin(a),s*.68),(s*.62,s*.46,s*.68),'pumpkin',rot('Z',a),seg=20)
        tube([(x,y,s*1.25),(x+.02,y,s*1.6)],[s*.14,s*.10],'husk',n=5)
# 前景：糊掉的几样东西，不挡脚
for x,y,s in((-2.3,-2.35,.26),(6.9,-2.5,.24),(18.6,-2.45,.25)):
    with near(x):
        for k in range(9): a=k*2*math.pi/9; ell((x+s*.42*math.cos(a),y+s*.42*math.sin(a),s*.68),(s*.62,s*.46,s*.68),'pumpkin',rot('Z',a),seg=18)
with near(12): lathe([(0,0),(.22,0),(.30,.12),(.33,.28),(.32,.29),(.27,.14),(0,.05)],'basket',c=(12.2,-2.5,0),n=18)
# ---------- 猫、线球、水瓢 ----------
with part('cat'):   # 蜷成一团，原点在垫子底
    lathe([(0,0),(.30,0),(.34,.035),(.30,.07),(0,.075)],'husk',n=16); b=ell((0,0,.18),(.25,.19,.125),'cat'); c=ell((-.13,-.07,.16),(.13,.12,.10),'cat'); fuzz([b,c],'cat_fz',5200,.030,.0014,.5); o=ell((.02,-.16,.115),(.13,.055,.045),'catw'); fuzz([o],'catw_fz',500,.022,.0012,.5)
with part('cat_head'):
    h=ell((0,0,0),(.105,.095,.088),'cat'); m=ell((0,-.075,-.030),(.050,.036,.034),'catw'); fuzz([h],'cat_fz',2200,.020,.0011,.5,keep=lambda P:P[:,1]>-.085); ell((0,-.112,-.018),(.012,.008,.009),'tongue',seg=12)
    for s in(-1,1):
        e=lathe([(.036,0),(.030,.028),(.004,.064)],'cat',c=(s*.062,.005,.066),n=8,seg=14,sy=.5); fuzz([e],'cat_fz',160,.014,.001,.4); tube([(s*.020,-.090,.012),(s*.040,-.092,.002),(s*.060,-.080,.014)],.0045,'ink',n=9,k=6)
        for k in(-1,0,1): tube([(s*.035,-.100,-.028+k*.006),(s*.12,-.105,-.022+k*.018)],[.0016,.0008],'catw',n=5,k=5)
with part('cat_tail'): o=tube([(0,0,0),(-.10,-.06,-.02),(-.22,-.04,-.03),(-.30,.05,-.02)],[.036,.036,.034,.026],'cat',n=20,k=12); fuzz([o],'cat_fz',1100,.026,.0013,.5); ell((-.30,.05,-.02),(.034,.036,.030),'catw')
for k,(nm,m) in enumerate((('yarnball','yarn'),('yarnball2','yarn2'))):
    with part(nm):
        ell((0,0,0),.145,m,seg=24)
        for i in range(26):
            R=rot('Z',rng.uniform(0,6.3))@rot('X',rng.uniform(0,3.1)); a=np.linspace(0,2*math.pi,22); q=np.stack([np.cos(a),np.sin(a),rng.uniform(-.35,.35)*np.ones(22)],1); q/=np.linalg.norm(q,axis=1)[:,None]; tube(list((q*.150)@R.T),.0085,m,n=44,k=6)
with part('ladle'):  # 原点是手握的地方，瓢朝前
    tube([(0,.10,-.04),(0,-.12,.05),(0,-.36,.150)],[.015,.017,.016],'bamboo',n=12); lathe([(.005,-.055),(.06,-.045),(.095,0),(.10,.05),(.092,.05),(.085,0),(.05,-.035),(.004,-.042)],'bamboo',c=(0,-.45,.19),n=26)
with part('ladlewater'): lathe([(0,.03),(.05,.031),(.088,.028)],'waterflat',c=(0,-.45,.19),n=8,seg=30)
# ---------- 外面：竹林、小路、远山 ----------
with part('outside'):
    box((10,8,-.14),(60,14,.1),'grass',0); tube([(21.25,1.9,-.02),(21.4,4,-.03),(22.6,7,-.04),(21.8,11,-.05),(23.5,15,-.06)],[.62,.60,.55,.5,.4],'path',n=40,k=10,flat=.03)
    for i in range(46):
        x=rng.uniform(-3,27); y=rng.uniform(4.6,11.5)
        if 20.2<x<23.4 and y<9: continue
        hh=rng.uniform(5,8); b=J(.5); tube([(x,y,0),(x+b*.3,y,hh*.5),(x+b,y,hh)],[.055,.045,.015],'bamboo2',n=14,k=8)
        for k in range(12):
            z=hh*rng.uniform(.45,1); a=rng.uniform(0,6.28); c=np.array([x+b*(z/hh)**1.6,y,z]); d=np.array([math.cos(a),math.sin(a)*.6,-.35]); s=np.cross(d,[0,0,1]); 
            for q in range(3): p=c+d*.22*q; e=d*.5+s*(q-1)*.5; make([p,p+e*.22+s*.035,p+e*.52,p+e*.22-s*.035],[(0,1,2,3)],'leaf',smooth=False)
pack(sys.argv[1])
