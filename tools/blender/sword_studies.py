"""Blender 5.3. Run with an output directory. All distances in centimetres.
The socket is at zero, the second palm at -21.4. +X is the blade axis.
"""
from math import sin, cos, tau
from pathlib import Path
import sys
import bpy as b
from mathutils import Vector as V
from clay_forms import initialize, egg, select, fuse, cut, skin, horn

out=Path(sys.argv[-1]).resolve()
out.mkdir(parents=True,exist_ok=True)

def bevel(o,r=.25):
    select([o])
    m=o.modifiers.new('Rolled shoulders','BEVEL')
    m.width=r
    m.segments=3
    m.angle_limit=.39
    m.use_clamp_overlap=True
    m.harden_normals=True
    b.ops.object.modifier_apply(modifier=m.name)
    return o

def ridge(name,rows,side=1,depth=0,crystal=False):
    # x, inner spine, outer lip, raised cheek depth. Broader inside than at cutting edge.
    rings=[]
    for x,lo,hi,w in rows:
        section=[(0,.24),(.08,.64),(.36,1),(.72,.81),(.94,.26),(1,.032)]
        if crystal: section=[(0,.035),(.25,.78),(.57,1.05),(.8,.73),(1,.03)]
        ring=[]
        for f in [1,-1]:
            for t,k in (section if f==1 else section[::-1]):
                ring.append((x,depth+f*w*k,side*(lo+(hi-lo)*t)))
        rings.append(ring if side>0 else ring[::-1])
    obj=skin(name,rings)
    for p in obj.data.polygons: p.use_smooth=False
    return bevel(obj,.28)

def turn(name,profile,n=24,lobes=0):
    rings=[]
    for x,r in profile:
        ring=[]
        for i in range(n):
            a=tau*i/n
            rr=r*(1+.063*cos(lobes*a) if lobes else 1.)
            ring.append((x,.92*rr*cos(a),rr*sin(a)))
        rings.append(ring)
    return bevel(skin(name,rings),.12)

def collar(x,r):
    turn('Ferrule',[(x-1.1,r*.78),(x-.8,r),(x-.44,r),(x,r*.89),(x+.51,r),(x+.8,r),(x+1.1,r*.78)])

def pin(x,y,z,r):
    for side in (1,-1):
        egg('Peened fastener',(x,y*side,z),(r,r*.58,r))

def ember():
    # Pinched octagonal grip, rails over a fluted core, open cage pommel.
    turn('Eight flutes',[(-34,2.9),(-30,3.43),(-24,2.93),(-14,2.54),(-7,2.92),(4,2.78),(10,3.55),(18,4.2)],48,8)
    for i in range(8):
        a=tau*i/8
        horn([(x,cos(a)*r*.92,sin(a)*r,.32) for x,r in
              [(-31,3.55),(-23,3.09),(-14,2.68),(-5,3.07),(4,2.94),(12,4)]],'Grip rail',sides=8)
    for x in [-32,-11,10]: collar(x,4.16 if x!=-11 else 3.16)
    for f in [-1,1]:
        ridge('Pommel fang',[(-49,2.3,2.52,.18),(-44,1.74,5.89,2.2),(-40,3,6.8,2.65),(-36,1.72,5.8,2.27),(-32,0,3.35,1.56)],f)
    pin(-34,2.53,0,1.4)
    # A pair of forged jaws, with separate scallops and broken corners along each edge.
    for f in [1,-1]:
        bite=3 if f<0 else 0
        rows=[(9,27,27.2,.15),(14,20,26,2.45),(18,11,25,4.2),(23,2,24.8,5.6),
              (29,2,25.8,5.75),(37,5.5,22.5,5.48),(48,8,19.5,4.85),(60,8.5,18.4,4.62)]
        for x,z in [(67,18.4),(70,18.9),(72,17.4),(74,19),(85,20),(89,20.8),
                (90,17.6),(93,16.6),(94,18.3),(97,18.7),(99,21.9),(111,24.6),
                (116,26.3),(118,24.4),(120,26.9),(125,28.7),(128,28.1),(129,29.8),
                (135,32.5),(140,34),(142,31),(145,30),(147,34),(154,36.1)]:
            y=(x-67)/87
            rows.append((x+bite*sin(x*.07),8.7+8*y*y,z+(.3 if f==1 else 1.4*sin(x*.13)),4.65+y*.85))
        rows += [(159,17,36.7,5.26),(162,17.8,35.4,4.65),(166,19,34.2,4.18),
                 (170,22,33.6,3.54),(174,26.3,33.8,2.45),(179-bite,34.35,34.6,.12)]
        ridge('Scalloped cutting cheek',rows,f)
        ridge('Inward barb',[(125,15,21,3),(141,10,24,4),(148,6,23,4.4),(153,5,18,3),(158,6.5,17.8,1.9),(164,9.2,9.55,.19)],f)
        ridge('Swept quillon',[(5,31,31.4,.2),(12,20,29.45,2.2),(19,7,24,3.5),(25,4,17,4.65),(33,2,11,5)],f)
        for side in [-1,1]:
            horn([(23,5*side,7*f,2.7),(44,4.8*side,13*f,1.85),(72,4.1*side,12*f,1.3),
                  (101,4.7*side,14*f,1.4),(137,5.3*side,19*f,2.16),(153,4.7*side,22*f,1.64),
                  (168,2.8*side,28*f,.14)],'Stepped back rail',.7)
        for x,z in [(36,12),(62,12),(106,15),(139,19),(152,22)]:
            pin(x,6.12,z*f,1.64)
    ridge('Buried cinder',[(14,-3,3,4),(37,-6,6,3),(78,-3.8,3.8,2),(106,-5,5,3),
            (129,-8,8,3.6),(143,-6,6,3),(155,-.2,.2,.19)],crystal=True)
    for f in [1,-1]:
        for side in [1,-1]:
            horn([(46,3*side,f*3,1),(69,2*side,f*2,.94),(94,2*side,f*3,.84),
                  (124,3*side,f*4,1.25),(146,2*side,f*.5,.16)],'Spine lip')
        for x,z in [(82,12),(113,16),(146,21)]:
            ridge('Locking tooth',[(x-6,z,z+2,5),(x,z-5,z+3,6),(x+5,z,z+2,5)],f)
    # Load-bearing arches meet the central spine instead of repeated crossed bars.
    for f in [-1,1]:
        for x,w,h in [(36,28,10),(64,37,11),(101,40,15)]:
            horn([(x,0,h*f,2.6),(x+w*.32,0,h*.69*f,1.68),(x+w*.57,0,.88*f,1.43),
                  (x+w*.83,0,h*.75*f,1.74),(x+w,0,(h+2)*f,3)],'Fire bridge',1.77)
    for side in [-1,1]:
        for f in [-1,1]:
            horn([(12,3*side,0,1.75),(23,6*side,9*f,2.38),(31,6*side,10*f,2.54),
                  (44,5*side,2*f,1.34),(55,3*side,0,.1)],'Heart clamp')
    ridge('Wedge keystone',[(12,-1,1,4),(27,-7,7,7.6),(42,-.32,.32,4)],crystal=True)


def sunshard():
    turn('Twisted leather bed',[(-35,2.44),(-31,3.26),(-17,2.57),(-4,2.53),(10,3.7),(17,5)])
    for j in range(5):
        rows=[]
        for i in range(18):
            t=i/17
            a=t*4.9+j*tau/5
            r=2.51+3.73*(t-.46)**2
            rows.append((-32+43*t,.92*r*cos(a),r*sin(a),.56))
        horn(rows,'Twisted welt',sides=9)
    for x in [-33,10]: collar(x,4.25)
    egg('Solar seed',(-41,0,0),(5.3,4.8,4.8))
    for f in [1,-1]:
        horn([(-32,0,0,2.8),(-37,0,f*4,2.15),(-42,0,f*5.7,1.35),(-48,0,f*4,.92),(-52,0,f*.8,.08)],'Seed husk',1.6)
    # The long upper snout and open lower jaw surround the base of the crystal.
    head=fuse('Wyrm',[
        egg('Neck',(20,0,1),(11,7,8),-.57),
        egg('Cranium',(27,0,8),(13,9.6,10),.14),
        egg('Bridge',(40,0,9),(13,6.4,4.45),.12),
        egg('Nose',(51,0,8),(6.3,6,4.35),-.32),
        horn([(19,0,1,5),(24,0,-5,5.2),(38,0,-10,2.8),(47,0,-10,2.45),(51,0,-8,1.37)],'Jaw',1.61)
    ],.31)
    cut(head,egg('Socket',(32,0,10),(5.65,16,3.28),.41))
    cut(head,egg('Nostril',(51,0,9),(2.3,12,1.21),-.5))
    bevel(head,.13)
    for f in [-1,1]:
        horn([(39,4*f,9,1.1),(32,7*f,14,2.16),(22,7*f,17,3.54),(11,9*f,22,2.81),
              (6,10*f,30,1.5),(8,10*f,38,.06)],'Crown horn',.95)
        horn([(38,5*f,6,1.12),(28,9*f,5,2.7),(19,8*f,8,3.23),(10,6*f,14,1.48),
              (1,6*f,16,.07)],'Cheek crest',.63)
        horn([(31,6*f,4,1.5),(21,8*f,1,3.5),(16,7*f,-7,3.0),
              (11,5*f,-18,1.8),(2,4*f,-22,.08)],'Gorget',.68)
        for i,x in enumerate([37,41,45,50,53]):
            h=[3,4,2,6,3][i]
            horn([(x,3*f,6,1.6),(x-.12,3.6*f,4.6,1.2),(x-1,3*f,5-h,.06)],'Fang')
        for x in [34,39,44,48]:
            horn([(x,3*f,-10,1.7),(x+.3,3.7*f,-8,1.2),(x-1,3*f,-4,.08)],'Tooth')
        horn([(51,5*f,6,.8),(44,6*f,8,1.13),(38,6*f,11,1.5),(31,8*f,16,2.05),
              (23,9*f,21,.1)],'Orbital ridge',.71)
        for i in range(3):
            horn([(24+i*3,7*f,3-i,1.8),(20+i*3,10*f,-2-i,1.83),
                  (14+i*3,10*f,-5-i*3,.12)],'Gill blade',.56)
        horn([(26,7*f,-5,2.5),(22,7*f,-17,3.54),(11,9*f,-22,2.81),
              (6,10*f,-30,1.5),(8,10*f,-38,.06)],'Jaw tusk',.95)
    for x,h in [(23,31),(31,25),(39,19),(46,15)]:
        horn([(x,0,11,3.8),(x-1,0,h-5,2.3),(x-5,0,h,.06)],'Crest')
    ridge('Sun heart',[(23,-2,2,3),(47,-3,3,3),(65,-8,8,4),(85,-12,12,6),
           (105,-10,10,5),(129,-15,15,6.5),(146,-13,13,5),(162,-8,8,4),(180,-.22,.22,.17)],crystal=True)
    for f in [1,-1]:

        ridge('Forked flare',[(54,1,2,1),(71,4,17,4),(90,9,26,5),(99,13,26,4.2),
              (105,15,31,3.5),(135,20,20.4,.13)],f,crystal=True)
        ridge('Blade satellite',[(101,7,8,.4),(123,9,19,3.5),(136,12,22,4),
              (140,15,21,3),(143,14,24,3),(158,12,12.42,.21)],f,crystal=True)
        horn([(18,0,f*6,4),(21,0,f*24,3.3),(35,0,f*32,2.6),(49,0,f*30,2),
              (58,0,f*21,1.65),(55,0,f*15,.1)],'Crescent guard',1.54)
        for x,z in [(23,23),(35,32),(49,30)]: pin(x,2.94,z*f,2.05)
        ridge('Sun ray',[(18,5,8,2),(27,10,19,4),(34,14,24,3.1),(42,16,20,2.6),
              (48,16,24,2.18),(72,10,10.3,.11)],f)
        horn([(39,0,f*31,1.4),(44,0,f*31,2.4),(58,0,f*27,2.05),(67,0,f*18,1.76),(80,0,f*14,.34)],'Outer talon',1.49)
        for x,z in [(31,32),(43,31),(59,26)]:
            horn([(x,0,z*f,2.43),(x+3,0,(z+3)*f,1.79),(x+4,0,(z+10)*f,.08)],'Corona')

def study(name,build,views=None):
    b.ops.wm.read_factory_settings(use_empty=True)
    initialize()
    sc=b.context.scene
    sc.unit_settings.scale_length=.01
    build()
    meshes=list(sc.objects)
    sc.render.engine='CYCLES'
    sc.cycles.samples=8
    sc.cycles.use_denoising=True
    sc.render.resolution_percentage=100
    sc.world=b.data.worlds.new('Studio')
    sc.world.color=(.066,)*3
    sc.view_settings.look='AgX - Medium High Contrast'
    for pos,power,size in [((0,-125,130),340000,110),((110,70,50),210000,90),((170,-90,-60),95000,100)]:
        b.ops.object.light_add(type='AREA',location=pos)
        lamp=b.context.object
        lamp.data.energy=power*.36
        lamp.data.size=size
        lamp.rotation_euler=(V((62,0,0))-lamp.location).to_track_quat('-Z','Y').to_euler()
    b.ops.object.camera_add()
    cam=b.context.object
    sc.camera=cam
    cam.data.type='ORTHO'
    sc.render.resolution_x=1800
    for label,x,d,width,h in views or [('profile',64,(0,-1,0 if name=="sunshard" else .045),246,742),('joint',34,(.45,-1,.32),125,1340)]:
        cam.location=V((x,0,0))+V(d)*410
        cam.rotation_euler=(-V(d)).to_track_quat('-Z','Y').to_euler()
        cam.data.ortho_scale=width
        sc.render.resolution_y=h
        sc.render.filepath=str(out/(name+'-'+label+'.png'))
        b.ops.render.render(write_still=True)
    b.ops.wm.save_as_mainfile(filepath=str(out/(name+'.blend')))
    select(meshes)
    b.ops.object.join()
    o=b.context.object
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    # Half-turn about the grip puts the dragon eye on the right in the Knight view.
    roll = -1 if name == 'sunshard' else 1
    for v in o.data.vertices:
        x,y,z=v.co
        v.co=V((-z*roll,y*roll,x))*.01
    sc.unit_settings.scale_length=1
    b.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),use_selection=True,export_materials='NONE')

if __name__ == '__main__':
    study('ember_sentence',ember)
    study('sunshard',sunshard)
