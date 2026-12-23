"""可以无缝平铺的立体噪声：rgb 是坡度，a 是高低。给布料、砖、木头的着色器用。"""
import sys,numpy as np
N=64; rng=np.random.default_rng(3)
def value(c):
    g=rng.random((c,c,c)); x=np.arange(N)*c/N; i=x.astype(int); f=x-i; f=f*f*(3-2*f); j=(i+1)%c
    a=g[i][:,i][:,:,i]*0
    for wx,ix in((1-f,i),(f,j)):
        for wy,iy in((1-f,i),(f,j)):
            for wz,iz in((1-f,i),(f,j)): a=a+wx[:,None,None]*wy[None,:,None]*wz[None,None,:]*g[np.ix_(ix,iy,iz)]
    return a
v=sum(w*value(c) for w,c in((.50,8),(.27,16),(.15,32),(.08,64))); G=[(np.roll(v,-1,a)-np.roll(v,1,a))/2*N/8 for a in(0,1,2)]
o=np.stack([np.clip(g*.5+.5,0,1) for g in G]+[np.clip(v,0,1)],-1); o=o.transpose(2,1,0,3)   # x 变化最快
(o*255+.5).astype(np.uint8).tofile(sys.argv[1]); print('noise',v.min(),v.max(),v.std())
