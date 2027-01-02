"""Hollow King grey study. Centimetres along X. Use bpy 5.3 and pass an output directory."""
from math import sin, cos, pi, tau
from clay_forms import horn, skin, fuse, cut, egg
from sword_studies import study, turn, collar, bevel, pin

def wing(side):
    # Scalloped inner rail and continuous outer sweep. Each section has
    # a raised rib, hollow ground cheek and a separate cutting bevel.
    stations=[(56,30,30.3,.12),(62,27,35,1.8),(67,22,38,2.65),
              (70,14,40,3.45),(74,7,42,4.28),(79,4,44,4.6),
              (83,6,45,4.8),(86,13,45.6,4.45),(88,18,46,4.15),
              (93,22,46.3,3.99),(99,23,46.25,4.01),(103,21,46,4.05),
              (106,15,45.5,4.4),(109,13,45,4.2),(113,19,44.2,3.92),
              (118,22,43,3.68),(124,22,40.9,3.55),(130,19,38,3.2),
              (134,16,35.5,2.75),(138,12,32.7,2.42),(142,10,29,2.1),
              (146,12,24.2,1.64),(149,14,20,.96),(151,16,16.25,.09)]
    rings=[]
    for x,a,b,w in stations:
        if side<0:
            x+=1.3*sin(.126*x)
            b+=.48*sin(.24*x)*(b-a)/24
        ring=[]
        for f in [1,-1]:
            section=[(0,.4),(.054,.86),(.13,1),(.18,.82),(.56,.70),(.75,.75),(.78,.78),(.985,.07),(1,.018)]
            for t,h in (section if f==1 else section[::-1]):
                ring.append((x,f*h*w,side*(a+t*(b-a))))
        rings.append(ring if side>0 else ring[::-1])
    blade=skin('Crescent',rings)
    for p in blade.data.polygons: p.use_smooth=False
    bevel(blade,.19)
    # Arch of the socket branches into the blade on each cheek.
    for f in [-1,1]:
        horn([(67,2*f,0,3.7),(76,4*f,7*side,3.65),(82,4*f,19*side,2.7),
              (94,3*f,28*side,1.45),(112,3*f,32*side,.77),(131,2*f,29*side,.08)],'Yoke',.53)
        horn([(74,3*f,8*side,2.1),(75,3*f,20*side,1.63),
              (71,2.65*f,28*side,.9),(64,2*f,32*side,.06)],'Spur',.67)
    for x,z in [(79,12),(84,21),(94,28),(109,32)]:
        pin(x,4.3 if x<90 else 3.35,z*side,1.18)
    # Stagger the broken iron teeth around the void.
    for x,z,h,lean in [(84,11,6,5),(92,24,8,4),(101,24,8,-2),(108,18,8,-1),
                        (115,22,9,5),(123,23,9,-1),(139,15,10,-7)]:
        horn([(x,0,side*z,3.2),(x+.25*lean,0,side*(z-h*.5),2.23),
              (x+lean,0,side*(z-h+.7*side),.04)],'Iron tooth',.66)

def reliquary():
    parts=[egg('Vault',(115,0,0),(13.6,10.1,11.65)),
           egg('Visage',(108,-4,0),(10,8.6,10.7)),
           egg('Maxilla',(101,-8,0),(5.5,5.8,7.7))]
    for f in [-1,1]:
        parts.extend([egg('Temple',(105,-7,9.1*f),(3.7,4.8,3.1),-.21*f),
                      horn([(102,-8,6*f,2.8),(105,-9,10*f,2.45),(109,-5,10.5*f,1.9),
                            (110,0,10*f,1.85)],'Arch'),
                      horn([(110,-11,0,1.96),(113,-11,4*f,2.2),(114,-8,9*f,1.72),
                            (111,-6,11*f,1.14)],'Brow')])
    skull=fuse('Captive',parts,.265)
    for f in [-1,1]:
        cut(skull,egg('Orbit',(109,-10,5.55*f),(4.1,7.6,4.69),-.28*f))
        cut(skull,egg('Nasal',(103,-12,1.12*f),(3.18,4.48,1.23),.24*f))
    cut(skull,egg('Palate',(96,-11,0),(2.7,6,6.8)))
    bevel(skull,.12)
    for f in [-1,1]:
        horn([(105,-2,10*f,2.37),(100,-2,10*f,1.95),(92,-3,8*f,1.66),
              (87,-6,5*f,1.71),(86,-7,0,2.18)],'Jaw')
        for j in range(5):
            z=(.84+j*1.57)*f
            y=-12.1+.105*z*z
            horn([(99,y+1,z,1.04),(97.5,y,z,.86),(95.1+(j%2)*.73+.18*f,y,z,.46)],'Upper tooth',1.22,10)
            horn([(87,-7+.07*z*z,z,.96),(88,-7.6+.07*z*z,z,.78),
                  (90.2+.45*sin(j+f),-7.9+.07*z*z,z,.26)],'Lower tooth',1.14,10)
        horn([(107,0,10*f,1.16),(108,0,14*f,1.42),(108,0,18*f,.78)],'Temple pin')
        # Swept crown rises behind the skull, tapering to a broken point.
        horn([(117,2,7*f,2.13),(124,1,9*f,1.81),(130,0,8*f,1.1),(135,0,5*f,.07)],'Diadem')
    horn([(120,0,0,3.9),(127,-2,0,3.1),(131,-1,0,2.15),(141,0,0,.09)],'Finial',.65)

def build():
    turn('Blackwood',[(-40,3.5),(-32,3.16),(-24,2.69),(-8,2.88),(8,2.7),(16,3.4),(55,3.7),(66,4.4),(77,4.86),(82,2.8)],48,10)
    turn('Counterweight',[(-47,1.65),(-46,3.7),(-43,5.23),(-39,5.33),(-35,3.55)],32,8)
    for x,r in [(-37,4.8),(-31,3.95),(-11,3.5),(11,3.89),(16,4.2),(55,4.54),(62,5.28),(68,6.1)]:
        collar(x,r)
    for j in range(10):
        a=j*tau/10
        horn([(x,.92*r*cos(a),r*sin(a),w) for x,r,w in
              [(14,3.47,.32),(21,3.7,.52),(48,3.91,.49),(60,4.39,.31)]],'Flute',sides=9)
    for i in range(2):
        horn([(x,2.79*cos(x*.66+pi*i),3.02*sin(x*.66+pi*i),.38)
              for x in range(-30,12)],'Cross binding',sides=9)
    for side in [1,-1]: wing(side)
    reliquary()

study('hollow_king',build,[('profile',52,(0,-1,.055),216,1000),
                           ('skull',108,(-.13,-1,.27),105,1640)])
