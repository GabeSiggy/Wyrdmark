"""Generate object-space wear, PBR data and game atlases from marrow_forge outputs.
Python 3.13 with numpy, opencv-python and Pillow. Args: bake folder, game folder.
"""
import sys
import numpy as np
from pathlib import Path
from PIL import Image
import cv2
N=4096
src,dst=map(Path,sys.argv[-2:])
dst.mkdir(parents=True,exist_ok=True)
due=src.name=='gravekeepers_due'
king=src.name=='hollow_king'
sun=src.name=='sunshard'
sword=sun or src.name=='ember_sentence'
data=np.load(src/'atlas.npz')
def atlas():
    pos=np.zeros((N,N,3),np.float32)
    group=np.full((N,N),255,np.uint8)
    uv=data['uv'].copy()
    uv[:,:,1]=1-uv[:,:,1]
    for tri,v,k in zip(uv*N-.5,data['pos'],data['ids']):
        a,b,c=tri
        u,vv=b-a,c-a
        det=u[0]*vv[1]-u[1]*vv[0]
        if abs(det)<.001: continue
        x0,y0=np.maximum(np.floor(tri.min(0)).astype(int),0)
        x1,y1=np.minimum(np.ceil(tri.max(0)).astype(int)+1,N)
        y,x=np.ogrid[y0:y1,x0:x1]
        h=((x-a[0])*vv[1]-(y-a[1])*vv[0])/det
        j=((y-a[1])*u[0]-(x-a[0])*u[1])/det
        ok=(h>=0)&(j>=0)&(h+j<=1)
        pos[y0:y1,x0:x1][ok]=v[0]+h[ok,None]*(v[1]-v[0])+j[ok,None]*(v[2]-v[0])
        group[y0:y1,x0:x1][ok]=k
    np.savez(src/'coverage.npz',pos=pos,group=group)
if not (src/'coverage.npz').exists(): atlas()
coverage=np.load(src/'coverage.npz')
pos,group=coverage['pos'],coverage['group']
used=group!=255
print('texels',np.bincount(group[used]))
ao=np.array(Image.open(src/'AO.png').convert('L'))
ao=cv2.GaussianBlur(ao,(7,7),1.65)
normal=np.array(Image.open(src/'NORMAL.png').convert('RGB'))
# Smooth ray misses on compact overlapping fittings.
bad=(normal[:,:,2]<112)
normal[bad]=[128,128,255]
rng=np.random.default_rng(705)
table=rng.random((128,128,128),dtype=np.float32)
def field(x,y,z):
    a,b,c=[np.floor(q).astype(np.int32) for q in (x,y,z)]
    i,j,k=[q-q0.astype('f') for q,q0 in zip((x,y,z),(a,b,c))]
    i,j,k=[q*q*(3-2*q) for q in (i,j,k)]
    def row(d,e):
        return table[a%128,(b+d)%128,(c+e)%128]*(1-i)+table[(a+1)%128,(b+d)%128,(c+e)%128]*i
    return ((row(0,0)*(1-j)+row(1,0)*j)*(1-k)+(row(0,1)*(1-j)+row(1,1)*j)*k)
def clamp(q): return q.clip(0,1)
base=np.zeros_like(normal)
orm=np.zeros_like(normal)
em=np.zeros_like(normal)
height=np.zeros_like(ao,dtype='f')
for start in range(0,N,128):
    sl=slice(start,start+128)
    mask=used[sl]
    x,y,z=pos[sl][mask].T
    g=group[sl][mask]
    a=ao[sl][mask]/255.
    cloud=field(x*.21,y*.24,z*.24)
    mottled=field(x*1.25,y*1.43,z*1.42)
    grain=field(x*6,y*6,z*6)
    grit=rng.random(len(g),dtype='f')
    seam=abs(field(x*.36+cloud*.9,y*.37,z*.37+mottled*.19)-.5)
    crack=clamp(1-seam*37)*clamp((cloud-.41)*6)
    pore=clamp((grain-.69)*5)
    stroke=field(x*.29,y*4,z*6+x*.84)
    scratch=clamp((stroke-.74)*6)
    wear=clamp((a-.49)*2+cloud*.56-.31)
    bright=clamp(1-abs(y)/2.8)*clamp((x-185)*.13)
    bevel=bright**.58
    leather=(g==3)|(g==6)
    polish=np.exp(-((x-48)/15)**2)+np.exp(-((x-99)/13)**2)
    folds=clamp(1-abs(np.sin(x*2.45+cloud*3+grain*.4))*5)
    colors=np.array([[48,55,63],[201,176,135],[48,16,3],[87,42,28],[154,101,52],[151,120,77],[98,47,26]],dtype='f')
    if sword:
        bevel=clamp(1-abs(y)/2.3)**.67*clamp((x-11)*.32)
        polish=np.exp(-((x+21)/6)**2)+np.exp(-(x/6)**2)
        colors=np.array([[128,67,21],[203,155,72],[131,42,4],[44,26,20],[236,164,60],[149,86,18],[65,35,17]]
                        if sun else [[47,46,51],[155,122,102],[71,8,3],[86,35,23],[158,82,39],[83,64,54],[111,37,21]],dtype='f')
    if king:
        bevel=clamp(1-abs(y)/2.45)**.78*clamp((abs(z)-17)/8)
        polish=np.exp(-((x+21)/6)**2)+np.exp(-(x/6)**2)
        colors=np.array([[34,37,45],[172,149,117],[5,14,25],[63,34,21],[215,150,65],[72,64,58],[92,41,17]],dtype='f')
    if due:
        bevel=clamp(1-abs(y)/2.25)**.56
        polish=np.exp(-((x+21)/6)**2)+np.exp(-(x/6)**2)
        colors=np.array([[53,56,57],[188,163,122],[9,32,16],[118,23,19],[159,110,57],[70,65,57],[138,25,20]],dtype='f')
    albedo=colors[g].copy()
    albedo*= ( (.5+.54*a)*(.68+.35*cloud+.21*mottled+.075*grit) )[:,None]
    albedo[g==1]+=((wear*35-(1-a)*52-crack*89-pore*47)[g==1,None])
    albedo[g==0]+=((bevel*131+scratch*64+grain*13-cloud*9)[g==0,None])
    albedo[leather]+=((folds*23-polish*24-pore*18)[leather,None])
    albedo[(g==4)|(g==5)]+=((wear*37+scratch*36-17-crack*35)[(g==4)|(g==5),None])
    metal=np.array([.99,.0,.0,.0,.91,.79,.0])[g]
    rough=np.array([.49,.61,.26,.76,.48,.53,.71])[g]+.29*(cloud-.5)+.17*(grain-.5)+.17*(1-a)
    rough-=(g==0)*(.26*bevel+.08*scratch)+(g==1)*(.19*wear)+leather*.25*polish
    core=(g==2)
    fissure=crack*(g==1)*clamp(1-abs(x-174)/32)
    em[sl][mask]=np.stack((core*(.48+.48*cloud+.17*grain)+fissure*.85,core*(z>4),g==6),axis=1).clip(0,1)*255
    if sword:
        if sun:
            metal[g==1]=.83
            rough[g==1]-=.14
        # Copper oxide settles in recesses. The outer temper band catches hard light.
        oxide=clamp((.69-a)*2+cloud*.5-.19)*((g==5)|(g==4))
        albedo+=oxide[:,None]*np.array([-34,7,14])
        albedo+=(bevel*(g==0))[:,None]*np.array([21,30,42])
        inner=clamp(1-abs(z)/18)*clamp((x-15)/12)
        coal=core*(.44+.43*cloud+.18*grain+.41*crack)
        split=clamp(1-seam*24)*clamp((mottled-.41)*7)
        coal+=split*(inner*(g==5)*.68+(g==0)*(.54 if sun else .16))
        ember_eye=core*(x<39)*(x>15)*(abs(y)>3)
        em[sl][mask]=np.stack((coal,ember_eye,g==6),axis=1).clip(0,1)*255
    if king:
        oxide=clamp(.8-a+.48*cloud-.3)*(g==4)
        albedo+=oxide[:,None]*np.array([-55,-23,13])
        soot=clamp((.73-a)*1.6+.15*cloud)
        albedo*=1-.4*soot[:,None]
        gold=(g==4)
        rough[gold]-=.11
        bone=(g==1)
        rough[bone]+=.07
        fissure=crack*bone*clamp(1-abs(x-108)/14)*clamp(-y/9)
        soul=core*(.71+.26*mottled)+.68*fissure
        em[sl][mask]=np.stack((soul,core*(x>102),g==6),axis=1).clip(0,1)*255
    if due:
        iron=g==0
        scale=iron*clamp((mottled-.46)*5)*clamp(1-bevel*2)
        albedo+=scale[:,None]*np.array([11,4,-3])
        pits=iron*clamp((grain-.61)*7)*clamp((cloud-.33)*4)
        albedo*=1-.48*pits[:,None]
        albedo*=1-.31*clamp((.71-a)*2)[:,None]
        rough+=.18*pits+.08*scale
        # Hairline splits run from points of pressure, branching through the iron.
        split=np.zeros_like(x)
        for x0,z0,x1,z1,w in [(86,6,76,-24,.42),(93,7,101,-11,.56),
                               (98,-29,106,-13,.46),(106,-13,144,8,.55),
                               (116,-7,121,9,.28),(126,-2,138,-17,.33),
                               (115,11,106,-13,.36),(93,-28,67,-36,.29),
                               (80,-12,94,-19,.28),(101,-11,112,-18,.39)]:
            dx,dz=x1-x0,z1-z0
            u=((x-x0)*dx+(z-z0)*dz)/(dx*dx+dz*dz)
            d=((x-x0)*dz-(z-z0)*dx)/np.hypot(dx,dz)
            d+=1.75*(cloud-.5)+.46*(mottled-.5)+.1*(grain-.5)
            edge=clamp(1-abs(d)/(w*clamp(1-u*.65)+.04))
            split=np.maximum(split,edge*clamp(u*13)*clamp((1-u)*9))
        glow=split*iron*clamp(1-bevel*3)+crack*.18*(g==1)
        albedo*=1-.64*split[:,None]*iron[:,None]
        em[sl][mask]=np.stack((glow,(g==1)*(x>81),g==6),axis=1).clip(0,1)*255
    base[sl][mask]=albedo.clip(5,245)
    orm[sl][mask]=np.stack((a,rough.clip(.16,.95),metal),axis=1)*255
    height[sl][mask]=(.13*grain+.08*grit+(g==1)*(-.59*crack-.31*pore)+(g==0)*(.19*stroke-.38*scratch)+leather*(.28*folds+.15*grain))
    if due:
        height[sl][mask]-=pits*.7+glow*.58
# Nearest-island padding keeps the texture filter away from empty UV space.
dist,labels=cv2.distanceTransformWithLabels((~used).astype('uint8'),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
pad=(~used)&(dist<14)
ix=labels[pad]-1
def extend(img):
    img[pad]=img[used][ix]
extend(height)
dy,dx=np.gradient(height)
n=normal.astype('f')/127.5-1
n[:,:,0]-=dx*.94
n[:,:,1]+=dy*.94
n/=np.maximum(np.linalg.norm(n,axis=2,keepdims=True),.001)
normal=((n+1)*127.5).astype('uint8')
for key,img in [('albedo',base),('normal',normal),('orm',orm),('heat',em)]:
    extend(img)
    tex=Image.fromarray(img)
    tex.save(src/(key+'_4096.png'),compress_level=2)
    tex.resize((2048,2048),Image.Resampling.LANCZOS).save(dst/(key+'.png'))
    print(key,flush=True)
for k,v in enumerate(['occlusion','roughness','metallic']):
    Image.fromarray(orm[:,:,k]).save(src/(v+'_4096.png'))
s=em[:,:,0:1].astype('f')/255
if due:
    Image.fromarray((s*np.array([65,255,133])).astype('uint8')).save(src/'emissive_4096.png')
elif king:
    Image.fromarray((s*np.array([35,147,255])).astype('uint8')).save(src/'emissive_4096.png')
else:
    Image.fromarray((s*np.where(em[:,:,1:2]>100,[255,221,114] if sword else [55,196,213],[255,145,19] if sun else [255,89,13])).astype('uint8')).save(src/'emissive_4096.png')
