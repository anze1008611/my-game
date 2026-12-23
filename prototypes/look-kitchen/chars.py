from kit import *
def on(R,az,el,r):  # 头表面上的点：正面朝 -Y
    d=np.array([math.sin(az)*math.cos(el),-math.cos(az)*math.cos(el),math.sin(el)]); return d*r, d
def face_R(d):      # 让局部 -Y 朝外
    y=-d; x=np.cross(y,[0,0,1]); x/=np.linalg.norm(x); z=np.cross(x,y); return np.stack([x,y,z],1)
def head(tag,style,look=(0,0),wide=1.0,mouth='o',brow=0):
    hr=np.array([.235,.215,.225]); parts=[]
    h=ell((0,0,0),hr,tag+'_skin',seg=48); parts.append(h)
    for s in(-1,1):
        ell((s*.232,.01,-.02),(.03,.045,.055),tag+'_skin')
        p,d=on(0,s*.62,-.32,hr); ell(p*.985,(.045,.012,.03),tag+'_blush',face_R(d))
        p,d=on(0,s*.36,.02,hr); R=face_R(d); ell(p*.99,(.062*wide,.02,.070*wide),'eye_white',R)
        off=R@np.array([look[0]*.022,-.013,look[1]*.022]); ell(p*.99+off,(.049,.014,.055),'eye_iris',R)
        ell(p*.99+off+R@np.array([0,-.007,0]),(.031,.011,.036),'eye_black',R); ell(p*.99+off+R@np.array([.014,-.017,.018]),(.014,.006,.015),'eye_glint',R)
        a=[(-.075,-.012,.05),(-.03,-.022,.083*wide),(.03,-.022,.083*wide),(.075,-.012,.05)]; tube([p*.99+R@np.array(q) for q in a],[.006,.011,.011,.006],'hair',n=14,k=8)
        a=[(-.055,-.01,.125+brow*s*-.0),(0,-.016,.142),(.055,-.01,.125)]; a=[(x,y,z+brow*(-s*x)*.35) for x,y,z in a]; tube([p*.99+R@np.array(q) for q in a],[.006,.012,.006],'hair',n=12,k=8)
    p,d=on(0,0,-.12,hr); ell(p,(.017,.017,.014),tag+'_skin')
    p,d=on(0,0,-.47,hr); R=face_R(d)
    if mouth=='o': ell(p*.985,(.026,.012,.032),'mouth',R)
    elif mouth=='smile': tube([p+R@np.array(q) for q in[(-.045,.004,.014),(0,-.004,-.008),(.045,.004,.014)]],[.004,.008,.004],'mouth',n=12,k=8)
    else: tube([p+R@np.array(q) for q in[(-.035,.0,.0),(0,-.004,.006),(.035,.0,.0)]],[.004,.008,.004],'mouth',n=12,k=8)
    # 头发：比头大一圈的壳，挖出脸
    seg=96; n=60; v=[];th=np.linspace(1e-3,math.pi*.86,n); ph=np.linspace(0,2*math.pi,seg,endpoint=False); T,P=np.meshgrid(th,ph,indexing='ij')
    d=np.stack([np.sin(T)*np.cos(P),np.sin(T)*np.sin(P),np.cos(T)],-1); az=np.arctan2(d[...,0],-d[...,1]); el=np.arcsin(np.clip(d[...,2],-1,1))
    hl=.62-.10*np.abs(np.sin(az*4.5))-.42*np.clip((np.abs(az)-.5)/.6,0,1)**1.5  # 刘海线
    face=(np.abs(az)<1.18)&(el<hl); r=hr*1.0+.035+.008*np.sin(az*26)[...,None]*np.clip(np.sin(T),0,1)[...,None]
    V=(d*r).reshape(-1,3); F=[f for f in grid_faces(n,seg) if not face.reshape(-1)[list(f)].any()]
    o=make(V,F,'hair',tag+'_hair'); md=o.modifiers.new('s','SOLIDIFY'); md.thickness=.045; md.offset=-1; sm=o.modifiers.new('m','SMOOTH'); sm.iterations=3
    dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=me; me.shade_smooth(); H=[o]
    if style=='braid':
        for s in(-1,1):
            c=spline([(s*.23,.02,-.05),(s*.285,-.02,-.17),(s*.27,-.06,-.30),(s*.24,-.08,-.42)],9)
            for i,q in enumerate(c[:-1]): H.append(ell(q+np.array([(-1)**i*.010,0,0]),(.05-.002*i,.045-.002*i,.040),'hair',rot('Y',(-1)**i*.5)))
            ell(c[-1]+[0,0,.012],(.037,.037,.02),'tie'); H.append(tube([c[-1],c[-1]+[0,-.005,-.06]],[.028,.03,.006],'hair',n=10))
    else:
        for s in(-1,1): H.append(ell((s*.205,.03,.262),(.088,.082,.076),'hair',rot('Y',s*.4))); H.append(tube([(s*.135,.02,.27),(s*.17,-.045,.30),(s*.225,-.045,.30),(s*.275,.02,.27)],[.02,.03,.03,.02],'hair',n=16)); [ell((s*.175,-.045,.205)+R0@np.array([k*.050,-.045,.0]),(.050,.024,.038),tag+'_tie',R0@rot('Y',-k*.5)) for R0 in [rot('Y',s*.55)] for k in(-1,1)]; ell((s*.175,-.100,.205),(.020,.016,.020),tag+'_tie')
    fuzz(H,'hair_fz',3000,.012,.0009,.7); fuzz([h],tag+'_skin_fz',4200,.007,.0008,.8); return H
def stitches(fn,n,m,L=.02,r=.0035,gap=.5):
    for i in range(n):
        a=fn((i)/n); b=fn((i+gap)/n); tube([a,(np.asarray(a)+b)/2,b],r,m,n=5,k=6)
def girl(tag,style,h,pose):
    """pose: crouch, arms[(肘,手)*2], head(rz,rx,ry), 其他表情"""
    c=pose.get('crouch',0); lean=pose.get('lean',0)
    for s,(kx,ky) in zip((-1,1),pose.get('feet',((0,0),(0,0)))):
        x=s*.085+kx; tube([(s*.075,0,.40-c),(x+(s*.03 if c else 0),ky*.6-(.10 if c else 0),.22-c*.25),(x,ky,.06)],[.066,.058,.052],tag+'_pants',n=14); o=ell((x,ky-.035,.045),(.062,.105,.048),tag+'_shoe'); fuzz(o,tag+'_shoe_fz',250,.008,.0009,.7)
    with at((0,0,-c),rx=lean):
        prof=[(.245,.30),(.238,.34),(.205,.46),(.172,.60),(.150,.70),(.118,.765),(.062,.80)]
        coat=lathe(prof,tag+'_coat',sy=.82,fold=.055,nf=8); ins=[coat]
        R=lambda z:np.interp(z,[p[1] for p in prof],[p[0] for p in prof])
        band=lambda z0,z1,k=1.03:[(R(z0)*k,z0),(R((z0+z1)/2)*k+.006,(z0+z1)/2),(R(z1)*k,z1)]
        b=lathe(band(.302,.35,1.045),tag+'_trim',sy=.82,fold=.05,nf=8,n=8); ins.append(b)
        def hem(t):
            a=2*math.pi*t; w=1+.05*math.sin(8*a+.7*math.sin(2*a)); r=(R(.326)*1.045+.010)*w; return np.array([r*math.cos(a),r*math.sin(a)*.82,.326])
        stitches(hem,34,'thread_red')
        lap=[]; 
        for t in np.linspace(0,1,9): z=.79-.27*t**1.2; a=-math.pi/2+1.25*t**1.1; r=R(z)+.010; lap.append((r*math.cos(a),r*math.sin(a)*.84,z))
        ins.append(tube(lap,.020,tag+'_trim',n=24,k=10,flat=.55)); L=spline(lap,60); stitches(lambda t:L[min(int(t*59),59)]*[1.03,1.045,1],11,'thread_red',r=.003)
        for t in(.28,.62,.95): q=L[int(t*59)]*[1.08,1.1,1]; ell(q,(.017,.017,.017),'button')
        ins.append(lathe([(.070,.785),(.078,.81),(.068,.835)],tag+'_trim',n=9,sy=.95))
        # 口袋补丁
        for s,(el,ha) in zip((-1,1),pose['arms']):
            sh=np.array([s*.135,0,.715]); el=np.array(el);ha=np.array(ha); a=tube([sh,(sh+el)/2+[s*.012,0,.01],el,ha],[.066,.064,.060,.066],tag+'_coat',n=26); ins.append(a)
            d=(ha-el)/np.linalg.norm(ha-el); ins.append(tube([ha-d*.022,ha+d*.022],[.074,.076],tag+'_trim',n=6)); hd=ell(ha+d*.065,(.042,.042,.050),tag+'_skin',None); th=np.cross(d,[0,-1,0]); ell(ha+d*.055+np.array([0,-.035,.018]),(.015,.018,.028),tag+'_skin')
        fuzz(ins,tag+'_coat_fz',9000,.011,.0009,.75)
        with at((0,-.01,1.03),rz=pose['head'][0],rx=pose['head'][1],ry=pose['head'][2]): head(tag,style,**pose.get('face',{}))
def bear(p):
    B=[ell((0,.02,1.02),(.50,.46,.60),'bear'),ell((0,0,.62),(.52,.48,.42),'bear'),ell((0,-.05,1.45),(.36,.34,.32),'bear')]
    for s in(-1,1): B+= [tube([(s*.24,.02,.55),(s*.27,-.02,.26),(s*.27,-.04,.10)],[.21,.18,.17],'bear'),ell((s*.27,-.12,.085),(.165,.23,.09),'bear')]
    body=fuse(B,'bear',.03,6,'bear_body'); legs=lambda P:P[:,2]<.62
    fuzz(body,'bear_fz',26000,.075,.0032,.35,(0,0,-.55),keep=legs)
    prof=[(.575,.42),(.57,.50),(.56,.72),(.545,1.0),(.48,1.28),(.40,1.48),(.27,1.62)]
    coat=lathe(prof,'bear_coat',sy=.94,fold=.05,nf=10,n=50); tr=lathe([(.60,.425),(.612,.47),(.60,.53)],'bear_trim',sy=.94,fold=.05,nf=10,n=8); I=[coat,tr]
    stitches(lambda t:np.array([.622*(1+.045*math.sin(20*math.pi*t+.7*math.sin(4*math.pi*t)))*math.cos(2*math.pi*t),.622*(1+.045*math.sin(20*math.pi*t+.7*math.sin(4*math.pi*t)))*.94*math.sin(2*math.pi*t),.478]),52,'thread_red',r=.006)
    # 几块补丁，缝得歪歪扭扭
    for a,z,s in((-1.9,.86,.13),(-1.15,1.12,.10),(-2.6,.64,.11)):
        r=np.interp(z,[q[1] for q in prof],[q[0] for q in prof])+.012; c=np.array([r*math.cos(a),r*.94*math.sin(a),z]); d=np.array([math.cos(a),math.sin(a),.12]); d/=np.linalg.norm(d); R=face_R(d)@rot('Y',.2); box(c,(s*1.9,.02,s*1.7),'patch',.012,R)
        for k in range(16):
            t=k/16*4; e=int(t); u=t-e-.5+.06; q=[(u,.5),(.5,-u),(-u,-.5),(-.5,u)][e]; n=[(0,1),(1,0),(0,-1),(-1,0)][e]; P=np.array([q[0]*s*1.9,-.014,q[1]*s*1.7]); K=np.array([n[0],0,n[1]])*.022; tube([c+R@(P-K),c+R@(P+[0,-.006,0]),c+R@(P+K)],.0045,'thread_cream',n=5,k=6)
    for s,(el,ha) in zip((-1,1),p['arms']):
        sh=np.array([s*.40,-.03,1.36]); el=np.array(el);ha=np.array(ha); I.append(tube([sh,(sh+el)/2+[s*.03,0,.02],el,ha],[.20,.19,.175,.19],'bear_coat',n=30)); d=(ha-el)/np.linalg.norm(ha-el); I.append(tube([ha-d*.04,ha+d*.04],[.205,.21],'bear_trim',n=6))
        pw=ell(ha+d*.13,(.135,.135,.135),'bear'); fuzz(pw,'bear_fz',3500,.055,.003,.4,d*.8)
        x=np.cross(d,[0,0,1.]); x/=np.linalg.norm(x); y=np.cross(x,d)
        for k in(-1.5,-.5,.5,1.5): b=ha+d*.225+x*k*.055; tube([b,b+d*.05-y*.01,b+d*.095-y*.045],[.020,.015,.003],'claw',n=10,k=10)
    fuzz(I,'bear_coat_fz',16000,.016,.0013,.7)
    with at((0,-.10,1.86),rz=p['head'][0],rx=p['head'][1],ry=p['head'][2]):
        hd=fuse([ell((0,.02,0),(.33,.31,.31),'bear'),ell((0,-.24,-.07),(.20,.24,.165),'bear'),ell((0,-.42,-.085),(.135,.13,.115),'bear'),ell((-.17,-.12,-.10),(.16,.16,.15),'bear'),ell((.17,-.12,-.10),(.16,.16,.15),'bear')],'bear_face',.018,6,'bear_head')
        m=np.linalg.inv(STACK[-1]); L=lambda P:P@m[:3,:3].T+m[:3,3]
        g=STACK[-1][:3,:3]@np.array([0,.55,-.35]); fuzz(hd,'bear_face_fz',26000,.050,.0024,.35,g,keep=lambda P:L(P)[:,1]>-.44)
        ell((0,-.545,-.035),(.062,.045,.045),'nose'); tube([(-.13,-.44,-.155),(-.06,-.53,-.165),(0,-.545,-.135),(.06,-.53,-.165),(.13,-.44,-.155)],.007,'mouth',n=24,k=8)
        for s,x in((-1,-.085),(-1,-.045),(1,.045),(1,.085)): lathe([(.017,0),(.012,-.028),(.001,-.055)],'claw',c=(x,-.505+abs(x)*.35,-.160),n=6,seg=10)
        for s in(-1,1):
            d=np.array([s*.52,-1,.22]); d/=np.linalg.norm(d); c=np.array([s*.150,-.262,.085]); R=face_R(d); ell(c,(.052,.03,.052),'bear_eye',R); ell(c+d*.024,(.015,.010,.030),'eye_black',R); ell(c+d*.03+R@np.array([.014,0,.016]),(.008,.006,.008),'eye_glint',R)
            tube([c+R@np.array(q) for q in[(-.068,-.012,.012+s*-.012),(0,-.036,.034),(.068,-.012,.012+s*.012)]],[.016,.027,.016],'bear_face',n=12,k=10)  # 半垂的眼皮
            er=ell((s*.23,.02,.29),(.095,.055,.095),'bear'); fuzz(er,'bear_face_fz',1500,.045,.0022,.4,(0,0,0)); ell((s*.225,-.035,.285),(.055,.02,.055),'ear_in')
        # 花布头巾：从头顶包到下巴
        seg=80;n=44;th=np.linspace(1e-3,math.pi,n);ph=np.linspace(0,2*math.pi,seg,endpoint=False);T,P=np.meshgrid(th,ph,indexing='ij'); d=np.stack([np.sin(T)*np.cos(P),np.sin(T)*np.sin(P),np.cos(T)],-1); r=np.array([.375,.365,.355])+.010*np.sin(9*P+3*T)[...,None]
        V=(d*r+[0,.045,-.01]).reshape(-1,3); cut=(V[:,1]<-.145+.10*(V[:,2]>.2)*(V[:,2]-.2)/.15)
        o=make(V,[f for f in grid_faces(n,seg) if not cut[list(f)].any()],'scarf','scarf'); md=o.modifiers.new('s','SOLIDIFY'); md.thickness=.022; dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=me; me.shade_smooth()
        rim=[]; 
        for a in np.linspace(0,2*math.pi,33)[:-1]: rim.append((.335*math.cos(a),-.135+.03*(math.sin(a)>.5),.335*math.sin(a)*.97-.01))
        rim.append(rim[0]); e=tube(rim,.022,'scarf_edge',n=90,k=10); fuzz([o,e],'scarf_fz',6000,.013,.0012,.7)
        for i in range(70):  # 头巾上的小白花
            a=rng.uniform(0,2*math.pi); t=rng.uniform(.15,2.4); dd=np.array([math.sin(t)*math.cos(a),math.sin(t)*math.sin(a),math.cos(t)]); q=dd*(np.array([.375,.365,.355])+.014+.010*math.sin(9*a+3*t))+[0,.045,-.01]
            if q[1]<-.10: continue
            R=face_R(dd)
            for k in range(5): w=k*2*math.pi/5; ell(q+R@np.array([math.cos(w)*.019,0,math.sin(w)*.019]),(.012,.005,.012),'flower',R,seg=10)
            ell(q+R@np.array([0,-.003,0]),(.009,.006,.009),'button',R,seg=10)
        ell((0,-.16,-.365),(.055,.05,.045),'scarf'); 
        for s in(-1,1): tube([(0,-.16,-.365),(s*.09,-.20,-.40),(s*.15,-.20,-.50)],[.03,.055,.07],'scarf',n=14,flat=.3)
