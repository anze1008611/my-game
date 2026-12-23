"""熊家婆。脸上的锅底灰是材质参数，洗一次淡一层。用法：python bear.py 输出.bin"""
import sys
from kit import *
def face_R(d): y=-d; x=np.cross(y,[0,0,1]); x/=np.linalg.norm(x); return np.stack([x,y,np.cross(x,y)],1)
def stitches(fn,n,m,r=.0035,gap=.5):
    for i in range(n): a=fn(i/n); b=fn((i+gap)/n); tube([a,(np.asarray(a)+b)/2,b],r,m,n=5,k=6)
J={'body':(0,0,.62),'chest':(0,0,1.10),'hem':(0,0,.50)}
for i,s in enumerate((-1,1)): J.update({'au%d'%i:(s*.40,-.03,1.36),'af%d'%i:(s*.655,-.03,.965),'ah%d'%i:(s*.79,-.03,.575),'lu%d'%i:(s*.24,0,.62),'lf%d'%i:(s*.265,-.01,.34),'lh%d'%i:(s*.27,-.02,.10)})
RIGS['bear']=J; V=lambda k:np.array(J[k])
with part('bear_body','torso'):
    prof=[(.575,.42),(.57,.50),(.56,.72),(.545,1.0),(.48,1.28),(.40,1.48),(.27,1.62)]
    coat=lathe(prof,'bear_coat',sy=.94,fold=.05,nf=10,n=50); tr=lathe([(.60,.425),(.612,.47),(.60,.53)],'bear_trim',sy=.94,fold=.05,nf=10,n=8); lathe([(.56,.44),(.3,.47),(0,.48)],'bear',sy=.94,fold=.05,nf=10,n=8)
    ell((0,-.05,1.54),(.30,.28,.22),'bear')
    def hem(t): a=2*math.pi*t; k=.622*(1+.045*math.sin(10*a+.7*math.sin(2*a))); return np.array([k*math.cos(a),k*.94*math.sin(a),.478])
    stitches(hem,52,'thread_red',r=.006)
    for a,z,s in((-1.95,.86,.13),(-1.05,1.12,.10),(-2.7,.64,.11),(-.55,.70,.12)):
        r=np.interp(z,[q[1] for q in prof],[q[0] for q in prof])+.012; c=np.array([r*math.cos(a),r*.94*math.sin(a),z]); d=np.array([math.cos(a),math.sin(a),.12]); d/=np.linalg.norm(d); R=face_R(d)@rot('Y',.2); box(c,(s*1.9,.02,s*1.7),'patch' if s>.105 else 'patch2',.012,R)
        for k in range(16):
            t=k/16*4; e=int(t); u=t-e-.5+.06; q=[(u,.5),(.5,-u),(-u,-.5),(-.5,u)][e]; n=[(0,1),(1,0),(0,-1),(-1,0)][e]; P=np.array([q[0]*s*1.9,-.014,q[1]*s*1.7]); K=np.array([n[0],0,n[1]])*.022; tube([c+R@(P-K),c+R@(P+[0,-.006,0]),c+R@(P+K)],.0045,'thread_cream',n=5,k=6)
    # 围裙：扣子抢走以后换成兜布
    fuzz([coat,tr],'bear_coat_fz',8000,.016,.0013,.7)
for i,s in enumerate((-1,1)):
    with part('bear_body','leg%d'%i): L=tube([V('lu%d'%i)+[0,0,.04],V('lf%d'%i),V('lh%d'%i)],[.21,.19,.17],'bear',n=24); fuzz([L],'bear_fz',3600,.07,.0030,.35,(0,0,-.55),keep=lambda P:P[:,2]<.55)
    with part('bear_body','lh%d'%i):
        o=ell((s*.27,-.10,.085),(.165,.23,.09),'bear'); fuzz([o],'bear_fz',2600,.055,.0028,.4,(0,0,-.2))
        for k in(-1.2,-.4,.4,1.2): b=np.array([s*.27+k*.075,-.30+abs(k)*.02,.06]); tube([b,b+[0,-.045,-.005],b+[0,-.075,-.030]],[.018,.013,.003],'claw',n=8,k=8)
    sh,el,ha=V('au%d'%i),V('af%d'%i),V('ah%d'%i); d=(ha-el)/np.linalg.norm(ha-el)
    with part('bear_body','arm%d'%i): a=tube([sh,el,ha],[.20,.185,.19],'bear_coat',n=36,k=20); q=tube([ha-d*.04,ha+d*.04],[.205,.21],'bear_trim',n=6,k=20); fuzz([a,q],'bear_coat_fz',2800,.016,.0013,.7)
    with part('bear_body','ah%d'%i):
        pw=ell(ha+d*.13,(.135,.135,.135),'bear'); fuzz([pw],'bear_fz',3200,.055,.003,.4,d*.8); y=np.array([0,-1,0]); x=np.cross(d,y); ell(ha+d*.15+y*.105,(.07,.04,.075),'pad')
        for k in(-1.5,-.5,.5,1.5): b=ha+d*.215+x*k*.055+y*.03; tube([b,b+d*.05+y*.01,b+d*.09+y*.045],[.020,.015,.003],'claw',n=10,k=10)
g=np.array([0,.55,-.35])
with part('bear_head'):
    hd=fuse([ell((0,.02,0),(.33,.31,.31),'bear'),ell((0,-.24,-.055),(.20,.24,.15),'bear'),ell((0,-.42,-.065),(.135,.13,.105),'bear'),ell((-.17,-.12,-.10),(.16,.16,.15),'bear'),ell((.17,-.12,-.10),(.16,.16,.15),'bear')],'bear_face',.018,6)
    fuzz([hd],'bear_face_fz',15000,.050,.0024,.35,g,keep=lambda P:P[:,1]>-.45)
    ell((0,-.545,-.015),(.062,.045,.045),'nose'); ell((-.018,-.585,.004),(.012,.006,.009),'eye_glint')
    tube([(0,-.555,-.055),(0,-.545,-.11)],.006,'mouth',n=6,k=6)
    for s,x in((-1,-.085),(-1,-.045),(1,.045),(1,.085)): lathe([(.017,0),(.012,-.028),(.001,-.055)],'claw',c=(x,-.505+abs(x)*.35,-.142),n=6,seg=10)
    for s in(-1,1):
        er=ell((s*.23,.02,.29),(.095,.055,.095),'bear_face'); fuzz([er],'bear_face_fz',1300,.045,.0022,.4,(0,0,0)); ell((s*.225,-.035,.285),(.055,.02,.055),'ear_in')
        e=np.array([s*.52,-1,.22]); e/=np.linalg.norm(e); ell(np.array([s*.150,-.262,.085]),(.056,.03,.056),'bear_eye',face_R(e))
    seg=80;n=44;th=np.linspace(1e-3,math.pi,n);ph=np.linspace(0,2*math.pi,seg,endpoint=False);T,P=np.meshgrid(th,ph,indexing='ij'); d=np.stack([np.sin(T)*np.cos(P),np.sin(T)*np.sin(P),np.cos(T)],-1); r=np.array([.375,.365,.355])+.010*np.sin(9*P+3*T)[...,None]
    W=(d*r+[0,.045,-.01]).reshape(-1,3); cut=(W[:,1]<-.145+.10*(W[:,2]>.2)*(W[:,2]-.2)/.15); o=make(W,[f for f in grid_faces(n,seg) if not cut[list(f)].any()],'scarf'); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.022; bake(o); rim=[]
    for a in np.linspace(0,2*math.pi,33)[:-1]: rim.append((.335*math.cos(a),-.135+.03*(math.sin(a)>.5),.335*math.sin(a)*.97-.01))
    rim.append(rim[0]); e=tube(rim,.022,'scarf_edge',n=90,k=10); fuzz([o,e],'scarf_fz',5000,.013,.0012,.7)
    for i in range(70):
        a=rng.uniform(0,2*math.pi); t=rng.uniform(.15,2.4); dd=np.array([math.sin(t)*math.cos(a),math.sin(t)*math.sin(a),math.cos(t)]); q=dd*(np.array([.375,.365,.355])+.014+.010*math.sin(9*a+3*t))+[0,.045,-.01]
        if q[1]<-.10: continue
        R=face_R(dd)
        for k in range(5): w=k*2*math.pi/5; ell(q+R@np.array([math.cos(w)*.019,0,math.sin(w)*.019]),(.012,.005,.012),'flower',R,seg=10)
        ell(q+R@np.array([0,-.003,0]),(.009,.006,.009),'button',R,seg=10)
    ell((0,-.16,-.365),(.055,.05,.045),'scarf')
    for s in(-1,1): tube([(0,-.16,-.365),(s*.09,-.20,-.40),(s*.15,-.20,-.50)],[.03,.055,.07],'scarf',n=14,flat=.3)
with part('bear_jaw'):   # 下巴，转轴在 (0,-.20,-.13)
    o=fuse([ell((0,-.14,-.055),(.125,.20,.060),'bear'),ell((0,-.27,-.045),(.095,.085,.055),'bear')],'bear_face',.016,5); fuzz([o],'bear_face_fz',3000,.036,.0022,.35,(0,.4,-.5),keep=lambda P:P[:,2]<-.03)
    ell((0,-.17,-.012),(.095,.15,.022),'mouth'); ell((0,-.20,.004),(.055,.11,.016),'tongue')
    for x in(-.062,.062): lathe([(.013,0),(.009,.022),(.001,.042)],'claw',c=(x,-.29,-.012),n=6,seg=10)
with part('bear_pupil'): ell((0,0,0),(.016,.010,.032),'eye_black'); ell((.013,-.008,.016),(.008,.005,.008),'eye_glint')
with part('bear_lid'):   # 半圆的眼皮，绕横轴转
    n=14;seg=28; v=[]
    for i in range(n):
        for k in range(seg): a=math.pi/2*i/(n-1); b=2*math.pi*k/seg; v.append((.064*math.sin(a)*math.cos(b),-.0,.064*math.sin(a)*math.sin(b))); v[-1]=(v[-1][0],-.046*math.cos(a),v[-1][2])
    o=make(v,grid_faces(n,seg),'bear_face'); W=[p.co.z for p in o.data.vertices]; bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[q for q in bm.verts if q.co.z<-.004],context='VERTS'); bm.to_mesh(o.data); bm.free(); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.010; bake(o); tube([(-.066,0,0),(-.045,-.034,0),(0,-.050,0),(.045,-.034,0),(.066,0,0)],.010,'bear_face',n=18,k=8)
with part('bear_sack'):  # 兜人的围裙：蓝白印花布，口上打结
    o=lathe([(.0,.0),(.20,.012),(.30,.12),(.315,.28),(.25,.44),(.14,.53),(.115,.56),(.15,.60)],'sack',fold=.03,nf=7,n=40); fuzz([o],'sack_fz',2600,.010,.0010,.7); lathe([(.128,.535),(.142,.55),(.128,.57)],'rope',n=6)
    for s in(-1,1): tube([(s*.05,-.12,.56),(s*.14,-.17,.60),(s*.20,-.15,.52)],[.02,.045,.03],'sack',n=12,flat=.35)
    for i in range(34):
        a=rng.uniform(0,2*math.pi); z=rng.uniform(.06,.46); r=np.interp(z,[.0,.12,.28,.44,.53],[.18,.302,.318,.255,.145]); d=np.array([math.cos(a),math.sin(a),0]); R=face_R(d); c=d*r+[0,0,z]
        for k in range(4): w=k*math.pi/2+.4; ell(c+R@np.array([math.cos(w)*.017,0,math.sin(w)*.017]),(.013,.004,.009),'flower',R@rot('Y',-w),seg=10)
pack(sys.argv[1],{'face':{'bear':{'eye':[.150,.085,.262],'eye_az':math.atan2(.52,1),'eye_el':.19,'jaw':[0,-.13,.20],'neck':[0,1.60,.06],'head_up':.26}}})
