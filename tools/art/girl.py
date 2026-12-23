"""两姐妹。骨骼名见 kit.BONES；头、眼珠、嘴、眉毛、辫子是分开的物件，由游戏里的 doll.gd 摆动。
用法：python girl.py xiu 输出.bin"""
import sys
from kit import *
def on(az,el,r): d=np.array([math.sin(az)*math.cos(el),-math.cos(az)*math.cos(el),math.sin(el)]); return d*r,d
def face_R(d): y=-d; x=np.cross(y,[0,0,1]); x/=np.linalg.norm(x); return np.stack([x,y,np.cross(x,y)],1)
HR=np.array([.235,.215,.225]); EYE=(.36,.02)
def head(t,style):
    h=ell((0,0,0),HR,t+'_skin',seg=56)
    for s in(-1,1):
        ell((s*.232,.01,-.02),(.03,.045,.055),t+'_skin'); p,d=on(s*.62,-.32,HR); ell(p*.985,(.045,.012,.03),t+'_blush',face_R(d))
        p,d=on(s*EYE[0],EYE[1],HR); R=face_R(d); ell(p*.99,(.062,.02,.070),'eye_white',R)
    p,d=on(0,-.12,HR); ell(p,(.017,.017,.014),t+'_skin')
    seg=96;n=60;th=np.linspace(1e-3,math.pi*.86,n);ph=np.linspace(0,2*math.pi,seg,endpoint=False);T,P=np.meshgrid(th,ph,indexing='ij')
    d=np.stack([np.sin(T)*np.cos(P),np.sin(T)*np.sin(P),np.cos(T)],-1); az=np.arctan2(d[...,0],-d[...,1]); el=np.arcsin(np.clip(d[...,2],-1,1))
    hl=.62-.10*np.abs(np.sin(az*4.5))-.42*np.clip((np.abs(az)-.5)/.6,0,1)**1.5
    face=(np.abs(az)<1.18)&(el<hl); r=HR*1.0+.035+.008*np.sin(az*26)[...,None]*np.clip(np.sin(T),0,1)[...,None]
    o=make((d*r).reshape(-1,3),[f for f in grid_faces(n,seg) if not face.reshape(-1)[list(f)].any()],'hair'); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.045; q.offset=-1; q=o.modifiers.new('m','SMOOTH'); q.iterations=3; bake(o); H=[o]
    if style=='braid':
        for s in(-1,1): H.append(ell((s*.225,.02,-.045),(.055,.05,.05),'hair'))
    else:
        for s in(-1,1):
            H.append(ell((s*.205,.03,.262),(.088,.082,.076),'hair',rot('Y',s*.4))); H.append(tube([(s*.135,.02,.27),(s*.17,-.045,.30),(s*.225,-.045,.30),(s*.275,.02,.27)],[.02,.03,.03,.02],'hair',n=16)); R0=rot('Y',s*.55)
            for k in(-1,1): ell((s*.175,-.045,.205)+R0@np.array([k*.050,-.045,0]),(.050,.024,.038),t+'_tie',R0@rot('Y',-k*.5))
            ell((s*.175,-.100,.205),(.020,.016,.020),t+'_tie')
    fuzz(H,'hair_fz',3400,.012,.0009,.7); fuzz([h],t+'_skin_fz',4200,.007,.0008,.8)
def face(t):
    """以 0 为中心，正面朝 -Y；游戏里放到眼睛、嘴的位置"""
    I=np.eye(3)
    with part(t+'_iris'):
        ell((0,-.013,0),(.049,.014,.055),'eye_iris'); ell((0,-.020,0),(.031,.011,.036),'eye_black'); ell((.014,-.030,.018),(.014,.006,.015),'eye_glint'); ell((-.013,-.029,-.018),(.006,.004,.007),'eye_glint')
    with part(t+'_lash'):
        tube([(-.075,-.012,.05),(-.03,-.022,.083),(.03,-.022,.083),(.075,-.012,.05)],[.006,.011,.011,.006],'hair',n=14,k=8)
        if t=='mei':
            for s in(-1,1): tube([(s*.066,-.012,.058),(s*.090,-.016,.080)],[.006,.003],'hair',n=5,k=6)
    with part(t+'_shut'):   # 闭眼：一块布盖住，缝一道弯线
        ell((0,.006,0),(.088,.032,.092),t+'_skin'); tube([(-.062,-.024,.006),(-.03,-.036,-.018),(.03,-.036,-.018),(.062,-.024,.006)],[.005,.009,.009,.005],'hair',n=16,k=8)
    with part(t+'_joy'):    # 笑眯眯
        ell((0,.006,0),(.088,.032,.092),t+'_skin'); tube([(-.058,-.026,-.018),(-.028,-.037,.012),(.028,-.037,.012),(.058,-.026,-.018)],[.005,.010,.010,.005],'hair',n=16,k=8)
    with part(t+'_brow'): tube([(-.055,.006,-.008),(0,0,.009),(.055,.006,-.008)],[.006,.013,.006],'hair',n=12,k=8)
    with part(t+'_m_o'): ell((0,0,0),(.026,.012,.032),'mouth')
    with part(t+'_m_smile'): tube([(-.045,.004,.014),(0,-.004,-.008),(.045,.004,.014)],[.004,.008,.004],'mouth',n=12,k=8)
    with part(t+'_m_flat'): tube([(-.035,0,0),(0,-.004,.004),(.035,0,0)],[.004,.008,.004],'mouth',n=12,k=8)
    with part(t+'_m_sad'): tube([(-.042,.004,-.012),(-.014,-.004,.006),(.014,-.004,.004),(.042,.004,-.012)],[.004,.008,.008,.004],'mouth',n=14,k=8)
    with part(t+'_m_wow'): ell((0,0,-.006),(.048,.014,.050),'mouth'); ell((0,-.009,-.030),(.030,.009,.020),'tongue')
    with part(t+'_m_grin'):
        n=18; a=np.linspace(math.pi,2*math.pi,n); v=[(.056*math.cos(q),-.006,.020+.058*math.sin(q)) for q in a]+[(.056*math.cos(q),-.006,.022+.004*math.sin(q)) for q in a]; o=make(v,grid_faces(2,n,False),'mouth'); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.012; bake(o); ell((0,-.012,-.020),(.028,.007,.014),'tongue')
    with part(t+'_m_tongue'):
        tube([(-.050,.004,.016),(0,-.006,.002),(.050,.004,.016)],[.005,.011,.005],'mouth',n=12,k=8); tube([(.006,-.004,-.002),(.008,-.030,-.030),(.010,-.032,-.066)],[.020,.024,.017],'tongue',n=14,k=12,flat=.5)
def stitches(fn,n,m,r=.0035,gap=.5):
    for i in range(n): a=fn(i/n); b=fn((i+gap)/n); tube([a,(np.asarray(a)+b)/2,b],r,m,n=5,k=6)
def girl(t,style,S):
    J={'body':(0,0,.40),'chest':(0,0,.60),'hem':(0,0,.34)}
    for i,s in enumerate((-1,1)): J.update({'au%d'%i:(s*.128,0,.712),'af%d'%i:(s*.232,0,.585),'ah%d'%i:(s*.300,0,.465),'lu%d'%i:(s*.075,0,.40),'lf%d'%i:(s*.080,0,.235),'lh%d'%i:(s*.085,0,.075)})
    RIGS[t]={k:tuple(np.array(v)*S) for k,v in J.items()}; B=t+'_body'; V=lambda k:np.array(J[k])
    with at((0,0,0),s=S):
        for i,s in enumerate((-1,1)):
            with part(B,'leg%d'%i): L=tube([V('lu%d'%i)+[0,0,.03],V('lf%d'%i),V('lh%d'%i)-[0,0,.02]],[.066,.060,.052],t+'_pants',n=20); fuzz([L],t+'_pants_fz',500,.008,.0008,.7)
            with part(B,'lh%d'%i): c=V('lh%d'%i); o=ell((c[0],-.035,.046),(.062,.105,.048),t+'_shoe'); fuzz([o],t+'_shoe_fz',260,.008,.0009,.7); tube([(c[0]-.05,-.03,.062),(c[0],-.062,.088),(c[0]+.05,-.03,.062)],.006,t+'_trim',n=10,k=6)
        prof=[(.245,.30),(.238,.34),(.205,.46),(.172,.60),(.150,.70),(.118,.765),(.062,.80)]; R=lambda z:np.interp(z,[p[1] for p in prof],[p[0] for p in prof])
        with part(B,'torso'):
            ins=[lathe(prof,t+'_coat',sy=.82,fold=.055,nf=8)]; band=lambda z0,z1,k:[(R(z0)*k,z0),(R((z0+z1)/2)*k+.006,(z0+z1)/2),(R(z1)*k,z1)]
            ins.append(lathe(band(.302,.35,1.045),t+'_trim',sy=.82,fold=.05,nf=8,n=8))
            # 裙摆里面垫一层，抬腿时看不到空的
            lathe([(.232,.312),(.12,.345),(.0,.35)],t+'_pants',sy=.82,fold=.05,nf=8,n=8)
            def hem(u): a=2*math.pi*u; w=1+.05*math.sin(8*a+.7*math.sin(2*a)); r=(R(.326)*1.045+.010)*w; return np.array([r*math.cos(a),r*math.sin(a)*.82,.326])
            stitches(hem,34,'thread_red'); lap=[]
            for u in np.linspace(0,1,9): z=.79-.27*u**1.2; a=-math.pi/2+1.25*u**1.1; r=R(z)+.010; lap.append((r*math.cos(a),r*math.sin(a)*.84,z))
            ins.append(tube(lap,.020,t+'_trim',n=24,k=10,flat=.55)); L=spline(lap,60); stitches(lambda u:L[min(int(u*59),59)]*[1.03,1.045,1],11,'thread_red',r=.003)
            for u in(.28,.62,.95): ell(L[int(u*59)]*[1.08,1.1,1],(.017,.017,.017),'button')
            ins.append(lathe([(.070,.785),(.078,.81),(.068,.835)],t+'_trim',n=9,sy=.95))
            # 口袋：一块歪歪的补丁
            a=-2.15; z=.47; r=R(z)+.006; c=np.array([r*math.cos(a),r*.82*math.sin(a),z]); d=np.array([math.cos(a),math.sin(a),.22]); d/=np.linalg.norm(d); Q=face_R(d)@rot('Y',.10); box(c,(.105,.014,.095),t+'_trim',.010,Q)
            for k in range(9): u=k/9*3; e=int(u); w=(u-e)-.5+.08; q=[(-.5,-w),(w,-.5),(.5,w)][e]; g=c+Q@np.array([q[0]*.088,-.010,q[1]*.078]); f=Q@(np.array([0,0,.007]) if e!=1 else np.array([.007,0,0])); tube([g-f,g+f],.003,'thread_red',n=4,k=6)
            fuzz(ins,t+'_coat_fz',6500,.011,.0009,.75)
        for i,s in enumerate((-1,1)):
            sh,el,ha=V('au%d'%i),V('af%d'%i),V('ah%d'%i); d=(ha-el)/np.linalg.norm(ha-el)
            with part(B,'arm%d'%i): a=tube([sh,el,ha],[.064,.061,.066],t+'_coat',n=28); q=tube([ha-d*.022,ha+d*.020],[.074,.076],t+'_trim',n=6); fuzz([a,q],t+'_coat_fz',1700,.011,.0009,.75)
            with part(B,'ah%d'%i): c=ha+d*.062; o=ell(c,(.043,.043,.050),t+'_skin'); ell(c+[0,-.036,.012],(.015,.018,.028),t+'_skin'); fuzz([o],t+'_skin_fz',300,.007,.0008,.8)
    K=S if t=='xiu' else .92
    with at((0,0,0),s=K):
        with part(t+'_head'): head(t,style)
        face(t)
        if t=='xiu':
            for k,(n,z) in enumerate(((3,1),(3,.94),(2,.86))):
                with part('xiu_braid%d'%k):
                    H=[ell(((-1)**(i+k)*.010,0,-.022-.040*i),(.052*z,.046*z,.036),'hair',rot('Y',(-1)**(i+k)*.5)) for i in range(n)]
                    if k==2: ell((0,0,-.092),(.037,.037,.02),'tie'); H.append(tube([(0,0,-.10),(0,0,-.165)],[.026,.030,.004][:2],'hair',n=8)); [ell((q*.040,-.030,-.092),(.040,.018,.028),'tie',rot('Y',-q*.5)) for q in(-1,1)]
                    fuzz(H,'hair_fz',420,.011,.0009,.7)
    return K
t=sys.argv[1]; K=girl(t,'braid' if t=='xiu' else 'bun',1.0 if t=='xiu' else .74)
eye,_=on(EYE[0],EYE[1],HR); mp,md=on(0,-.47,HR)
pack(sys.argv[2],{'face':{t:{'k':K,'eye':[float(q*K*.99) for q in eye],'eye_az':EYE[0],'eye_el':EYE[1],'mouth':[float(q*K) for q in mp],'mouth_el':-.47,'neck':[0,.80*(1.0 if t=='xiu' else .74),0],'head_up':.225*K}}})
