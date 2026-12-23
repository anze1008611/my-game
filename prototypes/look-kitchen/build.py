import sys,time; t0=time.time()
from chars import *
# ---------- 人物 ----------
with at((-2.75,-.75,0),rz=math.radians(52)):   # 阿秀：迈步，把水瓢泼出去
    girl('xiu','braid',1.3,dict(feet=((-.02,.16),(.03,-.16)),lean=.13,arms=[((-.30,-.10,.60),(-.27,-.33,.70)),((.27,-.20,.66),(.17,-.46,.84))],head=(-.42,.06,.05),face=dict(look=(.5,0),mouth='o',brow=.25)))
    tube([(.14,-.44,.83),(.15,-.66,.93),(.155,-.80,.985)],.017,'bamboo',n=10); lathe([(.005,-.055),(.06,-.045),(.095,0),(.10,.05),(.092,.05),(.085,.0),(.05,-.035),(.004,-.042)],'bamboo',c=(.157,-.89,1.03),n=26)
with at((.70,-.86,0),rz=math.radians(-28)):   # 细妹：抹了灰，缩在木桶后，食指按着嘴
    girl('mei','bun',1.05,dict(crouch=.24,feet=((-.03,-.10),(.04,-.13)),lean=.10,arms=[((-.27,-.12,.56),(-.17,-.36,.50)),((.29,-.13,.62),(.075,-.300,.80))],head=(.22,.02,-.10),face=dict(look=(.75,.25),wide=1.08,mouth='flat',brow=.45)))
with at((2.55,.10,0),rz=math.radians(-58)):  # 熊：弯腰嗅，一只爪往前探
    bear(dict(arms=[((-.62,-.30,1.02),(-.50,-.68,1.12)),((.62,-.34,.98),(.40,-.80,.92))],head=(-.10,.20,-.05)))
# ---------- 灶 ----------
sx,sy=-.75,.55
def brickwall(x0,x1,z0,z1,y,m='adobe',bw=.36,bh=.17,d=.12,skip=None,ry=0):
    z=z0;r=0
    while z<z1-.02:
        x=x0-(bw/2 if r%2 else 0)
        while x<x1-.02:
            a,b=max(x,x0),min(x+bw,x1)
            if b-a>.05 and not(skip and skip((a+b)/2,z+bh/2)): box(((a+b)/2,y+rng.normal(0,.006),z+bh/2),(b-a-.014,d,bh-.014),m if rng.random()>.16 else m+'2',.022,rot('Z',rng.normal(0,.012))@rot('Y',rng.normal(0,.012)))
            x+=bw
        z+=bh;r+=1
mouth=lambda x,z:((x-sx)/.33)**2+((z-.20)/.38)**2<1 and z>.0
brickwall(sx-.95,sx+.95,0,.86,sy-.55,'stove',.30,.145,.16,skip=mouth)
for s in(-1,1):
    with at((sx+s*.95,sy,0),rz=math.pi/2): brickwall(-.55,.55,0,.86,0,'stove',.30,.145,.16)
box((sx,sy,.90),(2.06,1.26,.10),'clay',.045)
box((sx,sy+.10,.35),(1.7,.85,.7),'soot',.02) if 0 else None
for a in np.linspace(.0,math.pi,11):   # 灶口的拱砖
    with at((sx+.40*math.cos(a),sy-.60,.13+.42*math.sin(a)),ry=-(a-math.pi/2)): box((0,0,0),(.125,.16,.15),'stove2',.02)
box((sx,sy-.25,.012),(.72,.8,.03),'ash',.01)
lathe([(.0,-.02),(.30,.0),(.46,.10),(.50,.17),(.515,.17),(.475,.09),(.31,-.02),(.0,-.045)],'iron',c=(sx-.05,sy-.02,.90),n=40)
lathe([(.47,0),(.46,.07),(.30,.16),(.10,.21),(.0,.215)],'wood',c=(sx-.05,sy-.02,1.07),n=26); tube([(sx-.13,sy-.02,1.30),(sx-.05,sy-.02,1.34),(sx+.03,sy-.02,1.30)],.022,'wood2')
for i,(a,l) in enumerate([(.5,.62),(-.35,.66),(.12,.7),(-.7,.5)]): # 柴
    d=np.array([math.sin(a),-math.cos(a),0]); c=np.array([sx,sy-.30,.07+.035*i]); tube([c-d*l*.4,c+d*l*.55],[.05,.043],'log',n=12); ell(c+d*l*.555,(.036,.012,.036),'logend',face_R(d))
for i in range(15):  # 毛毡火苗
    x=rng.normal(0,.13); y=rng.uniform(-.40,-.12); h=rng.uniform(.20,.46)*(1-abs(x)*1.6); w=rng.uniform(.045,.085); b=np.array([sx+x,sy+y,.12]); k=rng.normal(0,.05)
    tube([b,b+[k*.4,0,h*.30],b+[-k,0,h*.68],b+[k*1.3,0,h]],[w*.75,w,w*.55,.004],['fl_red','fl_org','fl_yel'][i%3],n=18,k=12,flat=.42)
for i in range(26): ell((sx+rng.normal(0,.17),sy-.35+rng.normal(0,.12),.05+rng.random()*.05),rng.uniform(.018,.04),'ember',seg=10)
# ---------- 木桶、水缸 ----------
def barrel(c,r,h,n=18):
    with at(c):
        for i in range(n):
            a=2*math.pi*(i+.5)/n; w=2*r*math.sin(math.pi/n)*1.02; P=[]
            for t in np.linspace(0,1,9): q=r*(1+.13*math.sin(math.pi*t)); P.append((q*math.cos(a),q*math.sin(a),t*h+(rng.normal(0,.004))))
            v=[];d=np.array([math.cos(a),math.sin(a),0]);s=np.array([-math.sin(a),math.cos(a),0])
            for t,p in zip(np.linspace(0,1,9),P):
                ww=w*(1+.13*math.sin(math.pi*t))/2-.004; p=np.array(p)
                for u,k in((-1,-.018),(-.9,.010),(0,.018),(.9,.010),(1,-.018),(1,-.05),(-1,-.05)): v.append(p+s*u*ww+d*k)
            make(v,grid_faces(9,7)+[tuple(range(7)),tuple(range(56,63))],'wood' if i%4 else 'wood2')
        for t in(.13,.30,.72,.88): q=r*(1+.13*math.sin(math.pi*t))+.020; lathe([(q,t*h-.022),(q+.014,t*h),(q,t*h+.022)],'rope',n=7)
        lathe([(0,h-.05),(r*.98,h-.05)],'wood2',n=3)
barrel((1.42,-.55,0),.335,.92)
lathe([(.0,.0),(.26,.0),(.40,.22),(.43,.45),(.36,.68),(.33,.72),(.36,.76),(.31,.76),(.29,.70),(.0,.66)],'glaze',c=(-3.52,.25,0),n=60); lathe([(.0,.69),(.30,.69)],'waterflat',c=(-3.52,.25,0),n=3)
# ---------- 后墙、窗、地 ----------
Y=1.75; wx0,wx1,wz0,wz1=1.15,2.75,1.55,2.75
cxw=(wx0+wx1)/2
win=lambda x,z:wx0<x<wx1 and wz0<z<wz1
brickwall(-5.6,5.6,0,4.3,Y,'adobe',.40,.19,.16,skip=win)
for q,w in [((-2.25,Y+.02,2.15),(6.8,.10,4.4)),((4.2,Y+.02,2.15),(2.9,.10,4.4)),((cxw,Y+.02,wz0/2),(wx1-wx0+.06,.10,wz0)),((cxw,Y+.02,(wz1+4.4)/2),(wx1-wx0+.06,.10,4.4-wz1))]: box(q,w,'mortar',0)
for i in range(0): ell((rng.uniform(-5,.8),Y-.085,rng.uniform(1.4,3.2)),(rng.uniform(.4,.95),.022,rng.uniform(.25,.6)),'lime',rot('Y',rng.uniform(-.4,.4)))
cx,cz=(wx0+wx1)/2,(wz0+wz1)/2; W,H=wx1-wx0,wz1-wz0
for s in(-1,1): box((cx+s*(W/2+.02),Y-.06,cz),(.13,.30,H+.26),'wood2',.02); box((cx,Y-.07,cz+s*(H/2+.02)),(W+.42,.32,.13),'wood2',.02)
for i in range(1,6): box((wx0+W*i/6,Y,cz),(.05,.05,H),'wood2',.01)
for i in range(1,4): box((cx,Y+.005,wz0+H*i/4),(W,.05,.045),'wood2',.01)
for r in range(-4,9):
    for k in range(17):
        x=-5.8+k*.72+(.36 if r%2 else 0); y=-2.75+r*.5; box((x,y,-.035+rng.normal(0,.005)),(.70,.48,.07),'tile' if rng.random()>.2 else 'tile2',.022,rot('Z',rng.normal(0,.008))@rot('X',rng.normal(0,.006)))
# ---------- 梁、架子、挂着的东西 ----------
tube([(-5.8,.2,3.62),(0,.2,3.66),(5.8,.2,3.60)],[.17,.16,.17],'wood2',n=30)
for x in(-4.1,-1.9,.35,3.55): tube([(x,-2.2,3.92),(x,1.9,3.86)],[.10,.10],'wood2',n=12)
tube([(3.95,.9,0),(3.93,.9,3.7)],[.15,.13],'wood2',n=20)
box((-2.35,1.50,2.02),(1.75,.42,.055),'wood',.015)
for x in(-3.0,-1.7): box((x,1.55,1.90),(.06,.30,.20),'wood2',.015)
for i,(x,m,r) in enumerate([(-2.98,'bowl',.13),(-2.66,'glaze',.12),(-2.30,'bowl',.145),(-1.92,'glaze',.10),(-1.65,'bowl',.12)]):
    if m=='bowl':
        for k in range(3-i%2): lathe([(.05,0),(.055,.02),(r,.09),(r-.012,.09),(.045,.03),(0,.028)],m,c=(x,1.45,2.05+k*.04),n=20)
    else: lathe([(0,0),(r*.7,0),(r,.10),(r*.95,.2),(r*.5,.27),(r*.55,.31),(r*.4,.31),(0,.29)],m,c=(x,1.45,2.05),n=30)
def hang(x,y,z,l): tube([(x,y,z),(x+.01,y,z-l)],.008,'rope',n=6,k=6); return z-l
for k,x in enumerate((-.62,-.42)):   # 玉米串
    z=hang(x,.1,3.52,.28)
    for i in range(7):
        a=i*2.4; c=np.array([x+.055*math.cos(a),.1+.055*math.sin(a),z-.05-i*.075]); d=np.array([math.cos(a)*.5,math.sin(a)*.5,-1]); tube([c,c+d*.09,c+d*.17],[.028,.036,.014],'corn',n=9,k=10); tube([c,c-d*.05],[.02,.03],'husk',n=5,k=8)
for x in(.02,.22):  # 干辣椒（暗红，不抢警示色）
    z=hang(x,.1,3.52,.25)
    for i in range(22): a=i*2.4; c=np.array([x+.02*math.cos(a),.1+.02*math.sin(a),z-i*.028]); tube([c,c+[.05*math.cos(a),.05*math.sin(a),-.03],c+[.075*math.cos(a),.075*math.sin(a),-.09]],[.012,.015,.003],'chili',n=7,k=7)
z=hang(-3.55,.0,3.55,.35); lathe([(.30,-.02),(.31,0),(.29,.02)],'rope',c=(-3.55,0,z-.34),n=8); lathe([(.02,-.55),(.22,-.54),(.285,-.45),(.30,-.34)],'basket',c=(-3.55,0,z),n=20)
for s in(-1,1): tube([(-3.55+s*.29,0,z-.34),(-3.55+s*.2,0,z-.1),(-3.55,0,z)],.014,'rope',n=14,k=8)
lathe([(.0,.17),(.10,.15),(.17,.06),(.40,.0),(.41,-.01),(.17,.035),(0,.14)],'basket',c=(0,0,0),n=26) if 0 else None
with at((3.45,1.55,2.55),rx=math.pi/2-.12): lathe([(.0,.16),(.09,.145),(.17,.06),(.43,.0),(.44,-.012),(.17,.03),(0,.13)],'basket',n=30)   # 墙上的凉帽
for i in range(17):  # 柴堆
    r=.075; row=0 if i<7 else 1 if i<13 else 2; k=i if row==0 else i-7 if row==1 else i-13; x=3.30+k*.155+row*.078; z=.075+row*.135; y=1.05
    tube([(x,y-.42,z),(x+rng.normal(0,.02),y+.3,z)],[r,r*.92],'log',n=10); ell((x,y-.435,z),(r*.86,.012,r*.86),'logend')
# 前景：虚化的门框和扫帚
box((-4.45,-2.6,1.8),(.42,.3,4.4),'wood2',.04); box((4.42,-2.6,1.8),(.36,.3,4.4),'wood2',.04)
# ---------- 泼出去的水 ----------
a0=np.array([-2.02,-1.31,1.08]); a1=np.array([sx-.02,sy-.75,.34]); n=30; W=[]; B=[]
for i in range(n):
    t=i/(n-1); p=a0+(a1-a0)*t+np.array([0,0,4*.42*t*(1-t)]); r=.028+.055*math.sin(math.pi*min(1,t*1.12))**.8*(1+.25*math.sin(t*23)); 
    B.append(ell(p+rng.normal(0,.012,3),(r*1.25,r,r),'water',seg=16))
    for _ in range(5):
        q=p+rng.normal(0,.060+.05*t,3); s=rng.uniform(.006,.024); (B if s>.017 else W).append(ell(q,s,'water',seg=12))
for i in range(46):  # 溅开的水花
    a=rng.uniform(.1,math.pi-.1); l=rng.uniform(.08,.42); ell(a1+[l*math.cos(a)*.9,-rng.uniform(0,.25),l*math.sin(a)*.9-.05],rng.uniform(.006,.020),'water',seg=10)
fuse(B,'water',.011,5,'water_arc')
print('几何',time.time()-t0)
export('game/scene.glb'); import os; print('完成',time.time()-t0,os.path.getsize('game/scene.glb')/1e6,'MB', sum(len(o.data.polygons) for o in bpy.data.objects))
