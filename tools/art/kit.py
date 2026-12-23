import bpy, bmesh, numpy as np, math
from mathutils import Matrix, Vector
rng = np.random.default_rng(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
STACK=[np.eye(4)]
def M(loc=(0,0,0), rz=0, rx=0, ry=0, s=1):
    m=Matrix.Translation(loc)@Matrix.Rotation(rz,4,'Z')@Matrix.Rotation(ry,4,'Y')@Matrix.Rotation(rx,4,'X')@Matrix.Scale(s,4)
    return np.array(m)
class at:
    def __init__(self,*a,**k): self.m=M(*a,**k)
    def __enter__(self): STACK.append(STACK[-1]@self.m)
    def __exit__(s,*a): STACK.pop()
def xf(v):
    v=np.asarray(v,float); m=STACK[-1]; return v@m[:3,:3].T+m[:3,3]
def mat(n):
    return bpy.data.materials.get(n) or bpy.data.materials.new(n)
OBJ=[]
# 现在做的东西算在哪个物件（mesh）、跟哪组骨头走（rig）
CUR={'mesh':'x','rig':''}
class part:
    def __init__(s,mesh,rig=''): s.n={'mesh':mesh,'rig':rig}
    def __enter__(s): s.o=dict(CUR); CUR.update(s.n)
    def __exit__(s,*a): CUR.update(s.o)
def tag(o): o['mesh']=CUR['mesh']; o['rig']=CUR['rig']; return o
def make(v,f,m,name=None,smooth=True,world=False):
    v=np.asarray(v) if world else xf(v)
    me=bpy.data.meshes.new(name or m); me.from_pydata([tuple(p) for p in v],[],[tuple(int(i) for i in q) for q in f]); me.validate()
    if smooth: me.shade_smooth()
    me.materials.append(mat(m)); o=bpy.data.objects.new(name or m,me); bpy.context.collection.objects.link(o); OBJ.append(o); tag(o)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    return o
def grid_faces(n,k,wrap=True):
    f=[]
    for i in range(n-1):
        for j in range(k if wrap else k-1):
            a=i*k+j; b=i*k+(j+1)%k; f.append((a,b,b+k,a+k))
    return f
def ell(c,r,m,R=None,seg=36,name=None):
    r=np.broadcast_to(r,3); n=seg//2+1; th=np.linspace(1e-3,math.pi-1e-3,n); ph=np.linspace(0,2*math.pi,seg,endpoint=False)
    T,P=np.meshgrid(th,ph,indexing='ij'); v=np.stack([np.sin(T)*np.cos(P)*r[0],np.sin(T)*np.sin(P)*r[1],np.cos(T)*r[2]],-1).reshape(-1,3)
    if R is not None: v=v@np.asarray(R).T
    return make(v+np.asarray(c),grid_faces(n,seg),m,name)
def spline(p,n):
    p=np.asarray(p,float)
    if len(p)==2: return p[0]+(p[1]-p[0])*np.linspace(0,1,n)[:,None]
    q=np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]]); out=[]
    for t in np.linspace(0,len(p)-1,n):
        i=min(int(t),len(p)-2); u=t-i; a,b,c,d=q[i:i+4]
        out.append(.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
    return np.array(out)
def tube(p,r,m,n=24,k=16,name=None,flat=1):
    c=spline(p,n); rr=np.interp(np.linspace(0,1,n),np.linspace(0,1,len(np.atleast_1d(r))),np.atleast_1d(r)) if np.ndim(r) else np.full(n,r)
    t=np.gradient(c,axis=0); t/=np.linalg.norm(t,axis=1)[:,None]; up=np.array([0,0,1.]) if abs(t[0][2])<.9 else np.array([1.,0,0]); v=[]
    # 两头收圆
    e=np.ones(n); 
    for i in range(n):
        x=np.cross(up,t[i]); x/=np.linalg.norm(x); y=np.cross(t[i],x); up=y
        for j in range(k):
            a=2*math.pi*j/k; v.append(c[i]+rr[i]*(math.cos(a)*x+flat*math.sin(a)*y))
    f=grid_faces(n,k); v+= [c[0]-t[0]*rr[0]*.45,c[-1]+t[-1]*rr[-1]*.45]; L=n*k
    f+=[(j,(j+1)%k,L) for j in range(k)]+[((n-1)*k+j,(n-1)*k+(j+1)%k,L+1) for j in range(k)]
    return make(v,f,m,name)
def lathe(prof,m,c=(0,0,0),seg=56,sy=1,fold=0,nf=9,n=40,name=None,smooth=True,sp=True):
    p=spline(prof,n) if sp else np.asarray(prof,float); n=len(p); a=np.linspace(0,2*math.pi,seg,endpoint=False); v=[]
    z0,z1=p[:,1].min(),p[:,1].max()
    for r,z in p:
        w=1+fold*((z1-z)/(z1-z0+1e-9))**2*np.sin(nf*a+.7*np.sin(2*a))
        v.append(np.stack([r*w*np.cos(a),r*w*np.sin(a)*sy,np.full(seg,z)],-1))
    return make(np.concatenate(v)+np.asarray(c),grid_faces(n,seg),m,name,smooth)
def box(c,s,m,bev=.02,R=None,name=None,jit=0):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=s,verts=bm.verts)
    if jit:
        for q in bm.verts: q.co+=Vector(rng.normal(0,jit,3))
    if bev: bmesh.ops.bevel(bm,geom=bm.edges[:],offset=min(bev,min(s)*.45),segments=3,profile=.6,affect='EDGES')
    bm.verts.index_update(); v=np.array([q.co for q in bm.verts]); f=[[q.index for q in g.verts] for g in bm.faces]; bm.free()
    if R is not None: v=v@np.asarray(R).T
    return make(v+np.asarray(c),f,m,name,smooth=bool(bev))
def rot(ax,ang): return np.array(Matrix.Rotation(ang,3,ax))
def fuse(objs,m,vox=.02,sm=8,name=None):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True); OBJ.remove(o)
    bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); o=bpy.context.view_layer.objects.active
    a=o.modifiers.new('r','REMESH'); a.mode='VOXEL'; a.voxel_size=vox; b=o.modifiers.new('s','SMOOTH'); b.factor=.6; b.iterations=sm
    dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o)
    me.materials.clear(); me.materials.append(mat(m)); me.shade_smooth(); q=bpy.data.objects.new(name or m,me); bpy.context.collection.objects.link(q); OBJ.append(q); return tag(q)
def tris(o):
    me=o.data; me.calc_loop_triangles(); V=np.array([v.co for v in me.vertices]); N=np.array([v.normal for v in me.vertices]); T=np.array([t.vertices for t in me.loop_triangles]); return V,N,T
def _fuzz(objs,m,count,L,w,lean=.5,grav=(0,0,-.3),keep=None,name=None,curl=.4):
    """在表面种短毛：每根是两段细三角带，法线用表面法线，受光才柔和"""
    VV=[];FF=[];NN=[];base=0
    A=[];D=[]
    for o in np.atleast_1d(objs):
        V,N,T=tris(o); ar=np.linalg.norm(np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),axis=1)/2; A.append(ar.sum()); D.append((V,N,T,ar))
    for (V,N,T,ar),a in zip(D,A):
        k=int(count*a/sum(A)); 
        if k<1: continue
        t=T[rng.choice(len(T),k,p=ar/ar.sum())]; u=rng.random((k,2)); s=u.sum(1)>1; u[s]=1-u[s]; b=np.stack([1-u.sum(1),u[:,0],u[:,1]],1)
        P=(V[t]*b[...,None]).sum(1); Q=(N[t]*b[...,None]).sum(1); Q/=np.linalg.norm(Q,axis=1)[:,None]+1e-9
        if keep is not None: g=keep(P); P,Q=P[g],Q[g]; k=len(P)
        d=Q+lean*rng.normal(0,1,(k,3))+np.asarray(grav); d/=np.linalg.norm(d,axis=1)[:,None]; l=L*rng.uniform(.5,1.25,(k,1))
        sd=np.cross(d,rng.normal(0,1,(k,3))); sd/=np.linalg.norm(sd,axis=1)[:,None]; d2=d+curl*rng.normal(0,1,(k,3))+np.asarray(grav)*.8; d2/=np.linalg.norm(d2,axis=1)[:,None]
        p1=P+d*l*.55; p2=p1+d2*l*.45
        v=np.stack([P-sd*w,P+sd*w,p1+sd*w*.7,p1-sd*w*.7,p2],1).reshape(-1,3); i=base+np.arange(k)*5
        VV.append(v); NN.append(np.repeat(Q,5,0)); FF+= [tuple(x) for x in np.stack([i,i+1,i+2,i+3],1)]+[tuple(x) for x in np.stack([i+3,i+2,i+4],1)]; base+=k*5
    v=np.concatenate(VV); me=bpy.data.meshes.new(name or m); me.from_pydata([tuple(map(float,p)) for p in v],[],[tuple(int(j) for j in f) for f in FF]); me.shade_smooth()
    me.normals_split_custom_set_from_vertices([tuple(map(float,p)) for p in np.concatenate(NN)]); me.materials.append(mat(m)); o=bpy.data.objects.new(name or m,me); bpy.context.collection.objects.link(o); o['hair']=1; return tag(o)
def fuzz(objs,m,count,*a,**k):
    for h in(0,1): _fuzz(objs,m,count//2,*a,**k)['half']=h
def drop(*objs):
    for o in objs:
        if o in OBJ: OBJ.remove(o)
        bpy.data.objects.remove(o)
def bake(o):
    """把修改器算进网格"""
    dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=me; me.shade_smooth(); return o
# ---------------------------------------------------------------- 骨骼权重
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
RIGS={}   # 前缀 -> {骨头名: 关节位置}
BONES=['body','chest','hem','au0','af0','ah0','au1','af1','ah1','lu0','lf0','lh0','lu1','lf1','lh1']
def weights(who,rig,P):
    J=RIGS[who]; n=len(P); W=np.zeros((n,len(BONES))); B={b:i for i,b in enumerate(BONES)}
    if rig=='torso':
        z=P[:,2]; h=J['hem'][2]; b=J['body'][2]; c=J['chest'][2]; wh=1-ss(h-.02,b+.12*(c-b),z); wc=ss(b+.3*(c-b),c+.1*(c-b),z)
        W[:,B['hem']]=wh; W[:,B['chest']]=wc*(1-wh); W[:,B['body']]=(1-wc)*(1-wh)
    elif rig[:-1] in('arm','leg'):
        k='a' if rig[:-1]=='arm' else 'l'; s=rig[-1]; a,b,c=[np.array(J[k+q+s]) for q in 'ufh']; L=np.linalg.norm(b-a); d=(b-a)/L; e=(c-b)/np.linalg.norm(c-b); m=d+e; m/=np.linalg.norm(m)
        f=ss(-.30*L,.30*L,(P-b)@m); up=1-ss(-.10*L,.30*L,(P-a)@d) if k=='a' else np.zeros(n)
        W[:,B[k+'f'+s]]=f; W[:,B[k+'u'+s]]=(1-f)*(1-up*.6); W[:,B['chest']]+=(1-f)*up*.6
    else: W[:,B[rig]]=1
    i=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,i,1); w/=w.sum(1)[:,None]; return i.astype(np.uint8),w.astype(np.float32)
# ---------------------------------------------------------------- 打包：给 godot/tools/pack.gd 读
def pack(path,extra=None):
    import json
    G={}
    for o in list(bpy.context.collection.objects):
        me=o.data; me.calc_loop_triangles(); nv=len(me.vertices); nt=len(me.loop_triangles)
        if not nt: continue
        V=np.empty(nv*3,np.float32); me.vertices.foreach_get('co',V); V=V.reshape(-1,3)
        T=np.empty(nt*3,np.int32); me.loop_triangles.foreach_get('vertices',T)
        nl=len(me.loops); LV=np.empty(nl,np.int32); me.loops.foreach_get('vertex_index',LV); CN=np.empty(nl*3,np.float32); me.corner_normals.foreach_get('vector',CN); N=np.zeros((nv,3),np.float32); N[LV]=CN.reshape(-1,3)
        if not me.polygons[0].use_smooth:   # 平面的板子：每个角各用各的法线
            TL=np.empty(nt*3,np.int32); me.loop_triangles.foreach_get('loops',TL); V=V[T]; N=CN.reshape(-1,3)[TL]; nv=nt*3; T=np.arange(nv,dtype=np.int32)
        C=np.zeros((nv,4),np.uint8); C[:,1]=255; C[:,2]=128; C[:,3]=255; mesh=o['mesh']; mt=me.materials[0].name.split('.')[0]
        if o.get('hair'):
            k=nv//5; C[:,0]=np.tile([0,0,150,150,255],k); C[:,2]=np.repeat(rng.integers(0,256,k),5); mesh+='_fz%d'%o['half']
        g=G.setdefault(mesh,{}).setdefault(mt,{'V':[],'N':[],'C':[],'T':[],'I':[],'W':[],'n':0})
        if o['rig']: i,w=weights(mesh.split('_')[0],o['rig'],V); g['I'].append(i); g['W'].append(w)
        g['V'].append(V); g['N'].append(N); g['C'].append(C); g['T'].append(T+g['n']); g['n']+=nv
    H={'meshes':{},'rigs':{k:{b:[p[0],p[2],-p[1]] for b,p in v.items()} for k,v in RIGS.items()},'bones':BONES,**(extra or {})}; out=[]; off=0
    def put(a):
        nonlocal off
        b=a.tobytes(); r=[off,len(b)]; out.append(b); off+=len(b); return r
    yz=lambda a:np.stack([a[:,0],a[:,2],-a[:,1]],1).astype(np.float32); tot=0
    for m,S in G.items():
        L=[]
        for mt,g in S.items():
            T=np.concatenate(g['T']).reshape(-1,3)[:,::-1].astype(np.int32); tot+=len(T)   # Godot 的正面是顺时针
            q={'mat':mt,'v':put(yz(np.concatenate(g['V']))),'n':put(yz(np.concatenate(g['N']))),'c':put(np.concatenate(g['C'])),'t':put(T)}
            if g['I']: q['b']=put(np.concatenate(g['I']).astype(np.int32)); q['w']=put(np.concatenate(g['W']))
            L.append(q)
        H['meshes'][m]=L
    h=json.dumps(H).encode(); h+=b' '*(-len(h)%4)
    with open(path,'wb') as f: f.write(np.array([len(h)],np.int32).tobytes()); f.write(h); f.write(b''.join(out))
    print(path,'%.1f MB'%(off/1e6),'三角形',tot,'物件',len(G))
