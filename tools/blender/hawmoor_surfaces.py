"""Bake 4K layered surface maps. Run after exporting and sharing the two base GLBs.
Requires NumPy and OpenCV. All substrates are from assets/scans/SOURCES.md (CC0).
"""
from pathlib import Path
import sys
import cv2 as cv
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools'))
from share_scans import read, write

N = 4096
RNG = np.random.default_rng(907)
OUT = ROOT / 'assets/pbr/hawmoor'


def noise(x, y):
    field = RNG.standard_normal((y, x), dtype=np.float32)
    # Periodic interpolation avoids seams at both ends of a UV tile.
    border = np.pad(field, 2, mode='wrap')
    return cv.resize(border, ((x+4)*(N//x), (y+4)*(N//y)), interpolation=cv.INTER_CUBIC)[2*(N//y):2*(N//y)+N, 2*(N//x):2*(N//x)+N].copy()


def substrate(kind, channel):
    a = cv.imread(str(ROOT / 'assets/scans' / kind / (channel+'.jpg')))[:, :, ::-1]
    return np.tile(a, (N//a.shape[0], N//a.shape[1], 1)).astype(np.float32)


def bake(kind):
    path = OUT / kind
    path.mkdir(parents=True, exist_ok=True)
    broad = noise(8, 8)*.53 + noise(32, 32)*.29 + noise(128,128)*.18
    grit = noise(1024,1024)*.45 + noise(2048,2048)*.55
    color = substrate(kind,'color')
    orm = substrate(kind,'orm')
    if kind == 'bronze':
        # Copper salts collect along channels; small pits cut into the casting.
        mask = np.clip((broad+.21*noise(128,16)+.24*grit-.19)*2,0,1)
        pits = np.clip(-grit-1.05,0,1)
        height = .34*broad+.12*grit+.43*mask-.89*pits
        tint = [48,104,93]
        orm[:,:,2] *= 1-.84*mask
    elif kind == 'rough_wood':
        split = np.clip(noise(16,1024)-1.05,0,1)
        mask = np.clip(.33+.28*broad+.18*noise(32,256),0,1)
        height = .15*grit-.86*split+.31*noise(32,512)
        tint = [123,110,84]
    else:
        mask = np.clip((broad+.31*grit-.28)*1.52,0,1)
        chips = np.clip(noise(512,512)-1.02,0,1)
        height = .26*broad+.21*grit-.75*chips+.24*mask
        tint = [90,97,61]
    mix = mask*(.63 if kind=='bronze' else .38)
    for i in range(3):
        color[:,:,i] = (color[:,:,i]*(1-mix)+mix*tint[i])*(1+.11*height)
    orm[:,:,0] *= np.clip(1+.3*height,.56,1)
    orm[:,:,1] = np.clip(orm[:,:,1]+mask*43+grit*12,65,249)
    normal = substrate(kind,'normal')/127.5-1
    normal[:,:,0] += (np.roll(height,1,1)-np.roll(height,-1,1))*.58
    normal[:,:,1] += (np.roll(height,-1,0)-np.roll(height,1,0))*.58
    normal /= np.maximum(np.linalg.norm(normal,axis=2,keepdims=True),.001)
    for channel, value in [('color',color),('normal',(normal+1)*127.5),('orm',orm)]:
        pixels=np.uint8(np.clip(value[:,:,::-1],0,255))
        if not cv.imwrite(str(path/(channel+'.jpg')),pixels,[cv.IMWRITE_JPEG_QUALITY,91 if channel=="normal" else 86,cv.IMWRITE_JPEG_SAMPLING_FACTOR,cv.IMWRITE_JPEG_SAMPLING_FACTOR_444]):
            raise OSError(path)
    print(kind,N,flush=True)


def bind(gate, kinds):
    file=ROOT / 'assets/models/hawmoor' / ('gate_'+gate+'.glb')
    doc,blob=read(file)
    for image in doc['images']:
        uri=Path(image['uri'])
        if uri.parent.name in kinds:
            image['uri']='../../pbr/hawmoor/'+uri.parent.name+'/'+uri.name
    write(file,doc,blob)


if __name__=='__main__':
    for name in ['bronze','rough_wood','rock']:
        bake(name)
    bind('saltgrave',{'bronze','rock','rough_wood'})
    bind('wispmire',{'bronze','rough_wood'})
