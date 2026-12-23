"""把 tests/icon.gd 画的熊头拼成程序图标：python icon.py 熊头.png 输出文件夹"""
import sys
from PIL import Image, ImageDraw, ImageFilter
b=Image.open(sys.argv[1]).convert('RGBA'); b=b.crop((520,140,1400,1020)).resize((960,960),Image.LANCZOS); N=1024
o=Image.new('RGBA',(N,N)); m=Image.new('L',(N,N),0); ImageDraw.Draw(m).rounded_rectangle((16,16,N-16,N-16),210,fill=255)
bg=Image.new('RGBA',(N,N),(29,38,74,255)); g=Image.new('RGBA',(N,N)); ImageDraw.Draw(g).ellipse((150,70,874,794),fill=(255,238,196,255)); h=g.filter(ImageFilter.GaussianBlur(50)); bg.alpha_composite(h); bg.alpha_composite(g)
bg.alpha_composite(b,(32,70)); o.paste(bg,(0,0),m); d=ImageDraw.Draw(o)
import math   # 一圈针脚
def pt(t):
    L=N-116; r=160; s=L-2*r; q=math.pi*r/2; P=4*(s+q); u=(t%1)*P
    for k in range(4):
        if u<s: x,y=-s/2+u,-L/2; break
        u-=s
        if u<q: a=u/r-math.pi/2; x,y=s/2+r*math.cos(a),-s/2+r*math.sin(a); break
        u-=q
    for _ in range(k): x,y=-y,x
    return N/2+x,N/2+y
for i in range(44): d.line([pt((i+j/6*.56)/44) for j in range(7)],fill=(244,226,184,255),width=13)
o.save(sys.argv[2]+'/icon.png'); o.save(sys.argv[2]+'/icon.ico',sizes=[(s,s) for s in(16,24,32,48,64,128,256)])
o.resize((360,360),Image.LANCZOS).save(sys.argv[2]+'/splash.png')   # 开机画面
