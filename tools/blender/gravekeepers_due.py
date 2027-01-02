"""Original Gravekeeper's Due clay study. Run with bpy 5.3 and an output folder."""
from math import cos, sin, tau
from clay_forms import V
from clay_forms import horn, skin, egg, smooth
from sword_studies import turn, collar, bevel, pin, study

def bone(a,b,r):
    a,b=V(a),V(b)
    horn([(*a.lerp(b,t),r*w) for t,w in [(0,.86),(.15,1.13),(.53,.72),(.87,1.06),(1,.84)]],
         'Phalanx',.89,12)

def claw(f):
    # Long wrist forks into metacarpals across the blunt spine.
    for j in range(2):
        bone((63,f*3,3+j*4),(86+j*2,f*5,19+j*4),3.1-j*.6)
    for x,z in [(86,19),(89,24),(92,20)]:
        egg('Carpal',(x,f*5,z),(4,3.6,3.4))
    for i in range(4):
        x=94+i*5.9
        z=22+2.4*sin(i*.87)
        chain=[(89+i*.7,f*5,19+i*1.8),(x,f*7,z),(x+4-i*.48,f*10,z-8),
               (x+4.8-i*.43,f*8,z-16+(i-1)**2),(x+3,f*5.1,z-21+(i-1)**2)]
        for k in range(4):
            bone(chain[k],chain[k+1],2.17-k*.19)
    bone((87,5*f,20),(83,8*f,12),2.64)
    bone((83,8*f,12),(86,5*f,5),2.04)
    # The second hand curls back around the broken heel.
    for i in range(4):
        x=93+5.65*i
        z=-41-.085*(x-93)
        chain=[(110,0,-33),(x,f*3,z+3),(x-2,f*6,z+9),
               (x-5,f*6.3,z+15-i*.72),(x-10,f*4,z+19-i+2*sin(i))]
        for k in range(4):
            bone(chain[k],chain[k+1],1.87-k*.14)

def build():
    turn('Yew',[(-46,2.7),(-40,3.6),(-33,3.15),(1,2.95),(39,3.44),(68,4.67),(96,4.4)],28,7)
    turn('Seal',[(-47,1),(-45,5),(-41,5.9),(-37,4)],28,7)
    for x in [-38,-34,11,15,62,68]:
        collar(x,4.7 if x<20 else 6.3)
    for j in range(2):
        horn([(x,3.1*cos(x*.48+j*3.14),3.1*sin(x*.48+j*3.14),.55) for x in range(-34,13)],'Binding',sides=8)
    for j in range(7):
        x=[19,25.4,32.7,38.8,46.2,53,59.8][j]
        bend=sin(j*1.8)
        turn('Vertebra',[(x-3,4.7),(x-2,5.8),(x,5.2),(x+2,6.1),(x+3,4.5)],16,4)
        horn([(x,0,3,3.3),(x-2,0,8,2.2),(x-5+2*bend,0,10+j*.74+2*bend,.48)],'Spine')
        for f in [-1,1]:
            horn([(x,2*f,5,2.6),(x-1,6*f,2,2.2),(x-4,6*f,-4,1.4),(x-6+bend,4*f,-7-j*.84+2.4*bend,.24)],'Rib')
    # Curved grind, heavy shoulder and a curled toe beyond the crescent.
    rows=[(51,-39,-38.8,.13),(60,-39.7,-31,1.5),(70,-41,-21,3),
          (76,-41.8,-12,4),(78,-42,1,4.6),(82,-42.3,11,5),(90,-42.5,17,5.4),
          (101,-42,20,5.6),(113,-39,18,5)]
    sections=[(x,a,x,b,r) for x,a,b,r in rows]
    sections.extend([(123,-35,120,13,4.9),(134,-27,128,10,4.5),
                     (144,-14,133,11,3.8),(149,2,136,14,3.32),
                     (149,16,138,19,2.67),(144,29,136,25,1.94),
                     (133,36,130,30,1.18),(120,33,120,32.8,.07)])
    rings=[]
    for x,a,u,b,r in smooth(sections,3):
        sec=[(0,.015),(.14,.52),(.18,.59),(.5,.82),(.81,1),(.95,.92),(1,.5)]
        rings.append([(x+t*(u-x),f*r*w,a+t*(b-a)) for f in [1,-1] for t,w in (sec if f>0 else sec[::-1])])
    blade=skin('Cleaver',rings)
    for p in blade.data.polygons: p.use_smooth=False
    bevel(blade,.22)
    for f in [-1,1]:
        claw(f)
        horn([(53,f*3,0,2.8),(76,f*5,-3,3),(89,f*5,-13,2.1),(109,f*4,-16,1.36),(132,f*3,-7,.12)],'Tang',.55)
    for x,z in [(77,-4),(86,-11),(98,-15)]:
        pin(x,6.3,z,1.45)

study('gravekeepers_due',build,[('profile',51,(0,-1,.04),213,1000),('detail',100,(.3,-1,.19),117,1590)])
