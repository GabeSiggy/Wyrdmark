"""Draws specs/salt-court/layout/map-*.jpg. Run tools/salt_court_map.sh, not this file."""
import json, sys
from PIL import Image,ImageDraw,ImageFont
D=json.load(open(sys.argv[1]))
F=lambda s,b=True: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'%('-Bold' if b else ''),s)
BOSS=[("Senan",183.4,-23.5,-21),("Morrigh",-77,-32.5,-21),("Oran",-56,-14,56),("Brannoc",-76,-14,0),("The Nine",78,-8,0),("Dahan",58,-6.5,-50),("Corran",0,-4,-80)]
def ramp(y,stops):
    for (a,c),(b,d) in zip(stops,stops[1:]):
        if y<=b:
            t=max(0,min(1,(y-a)/(b-a))); return tuple(int(c[i]+(d[i]-c[i])*t) for i in range(3))
    return stops[-1][1]
def draw(title,sub,lo,hi,stops,box,names,out,S=6,skip=lambda c:False,legend=[]):
    x0,z0,x1,z1=box; W=int((x1-x0)*S);H=int((z1-z0)*S); top=150
    im=Image.new('RGB',(W,H+top),(13,20,26)); d=ImageDraw.Draw(im)
    P=lambda x,z:((x-x0)*S,(z-z0)*S+top)
    for r in range(0,400,50):
        if r: 
            a=P(-r,-r);b=P(r,r); d.ellipse([a[0],a[1],b[0],b[1]],outline=(26,38,46),width=2)
    ps=[p for p in D['polys'] if lo<=sum(v[1] for v in p)/len(p)<=hi]
    for p in sorted(ps,key=lambda p:sum(v[1] for v in p)/len(p)):
        y=sum(v[1] for v in p)/len(p); c=ramp(y,stops)
        d.polygon([P(v[0],v[2]) for v in p],fill=c,outline=c)
    for n,x,y,z in D['packs']:
        if lo<=y<=hi:
            q=P(x,z); d.ellipse([q[0]-7,q[1]-7,q[0]+7,q[1]+7],fill=(214,84,64),outline=(20,10,10),width=2)
    for n,x,y,z in BOSS:
        if lo<=y<=hi:
            q=P(x,z); r=20; d.ellipse([q[0]-r,q[1]-r,q[0]+r,q[1]+r],fill=(240,196,90),outline=(30,20,0),width=3)
            t(d,(q[0],q[1]+36),n,F(30),(255,222,130))
    for n,x,z in names: t(d,P(x,z),n,F(25),(236,242,244))
    d.rectangle([0,0,W,top],fill=(13,20,26))
    d.text((40,24),title,font=F(52),fill=(240,244,246)); d.text((42,94),sub,font=F(26,False),fill=(160,178,186))
    # scale + legend
    bx=W-40-50*S; d.line([bx,60,bx+50*S,60],fill=(230,230,230),width=5); d.text((bx,72),'50 m',font=F(26),fill=(230,230,230))
    lx=40; ly=H+top-46
    for c,n in legend:
        d.rectangle([lx,ly,lx+28,ly+28],fill=c); d.rectangle([lx+34,ly-4,lx+50+d.textlength(n,font=F(22,False)),ly+32],fill=(13,20,26)); d.text((lx+38,ly),n,font=F(22,False),fill=(200,212,218)); lx+=60+d.textlength(n,font=F(22,False))
    im.save(out,quality=92); print(out,im.size,len(ps))
def t(d,p,s,f,c):
    d.text(p,s,font=f,fill=c,anchor='mm',stroke_width=5,stroke_fill=(10,16,20))
O = sys.argv[2] + '/'
draw('1. The Undercity','Drains on two levels, 9 m apart. Red dots are enemy packs.',-60,-17,[(-60,(20,40,50)),(-41,(30,60,74)),(-32.6,(44,98,118)),(-23.4,(150,190,190))],(-112,-92,212,216),
 [("Great Cistern",-21,70),("King's Well",0,0),("Drain from the beach",24,150),("South drains",21,-50),("To the sluice",128,-34),("Larder",-77,-42)],O+'map-1-undercity.jpg',
 legend=[((150,190,190),'upper drains, 23.5 m down'),((44,98,118),'lower drains, 32.5 m down')])
draw('2. The Drowned City','312 m from wall to wall. Lighter means higher. Red dots are enemy packs.',-16.8,2.7,[(-16.8,(52,74,84)),(-13.8,(70,98,108)),(-9.9,(120,140,136)),(-5.8,(176,164,124)),(-3.8,(204,184,132)),(2.2,(232,226,206))],(-178,-178,178,224),
 [("Long Market",0,106),("Fishmarket Steps",0,84),("King's Well",0,8),("Toll Yard",-56,76),("Harbour",-104,-14),("Singers' Bridge",130,14),("Bell Walk",0,-112),("Chapel",-52,-60),("Bell Tower",38,-92),("Wall street",-140,44),("Sea wall",-112,-118),("Wreckers' Cove",0,196)],O+'map-2-city.jpg',
 legend=[((70,98,108),'streets, 14 m down'),((120,140,136),'king\'s island, 10 m down'),((204,184,132),'market, choir, bells, roofs'),((232,226,206),'sea wall and cove')])
