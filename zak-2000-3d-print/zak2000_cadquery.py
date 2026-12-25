"""ZAK-2000 case v3 for a FNIRSI GC-02 board + SBM-20. mm. x right, y up, z toward the face. Both halves PRINT STANDING on the bottom end
(y is up on the printer): nothing seen touches the bed or a support, every inside part has a 45 degree chin under it. Side fins in the
print files hold them upright and snap off the hidden rim. Board data from photos, +-0.4; SCR_H and SW_H are estimates."""
import cadquery as cq, math
W,L,F=52.0,115.0,11.0
WALL,BACKW=1.8,1.7
SCR_H,SW_H=2.6,2.5
REC=1.0; FR=.7                                # window recess, black frame thickness
PF=6.0; PT=1.6; PB=PF-PT
TR=5.5; TX,TY=14.6,-1.0; TZ=PB-1.7-TR
B=round(TZ-TR-.2-BACKW,2); SEAM=1.0
CLK={-1:-5.5,1:0.0}; CLKL=14.0                 # click ridges: middle, length; they catch 0.45 mm
KIN=F-1.25                                    # inside face behind the keys
RF,RB=3.8,7.0                                 # edge radius face / back
YC=lambda d:40.6-d
SW={'left':(-9.9,YC(48.2)),'right':(10.2,YC(48.6)),'mid':(0.2,YC(61.8)),'back':(-10.2,YC(61.8)),'set':(10.1,YC(62.0))}
KEY={'left':(-16.5,-10.5),'right':(16.5,-10.5),'mid':(0,-16.5),'back':(-16.5,-23.5),'set':(16.5,-23.5)}
LED=(0.1,YC(47.75)); USBY=YC(31.2); USBZ=PB-1.6; SW6Y=YC(59.4)
BATX,BATY,BATW,BATL,BATH=-8.2,-21.6,27.0,50.5,6.4        # battery label 602648: 6.0 x 26 x 48 + its little board
SCREW=[(0,51.6),(0,-51.9)]
P=lambda z:cq.Workplane('XY',origin=(0,0,z))
def box(x,y,w,h,z0,z1,r=0):
    b=P(z0).center(x,y).rect(w,h).extrude(z1-z0); return b.edges('|Z').fillet(r) if r else b
def cyl(x,y,r,z0,z1): return P(z0).center(x,y).circle(r).extrude(z1-z0)
def slot(x,y,l,d,z0,z1,a=0): return P(z0).center(x,y).slot2D(l,d,a).extrude(z1-z0)
def bar(p,q,w,z0,z1):
    dx,dy=q[0]-p[0],q[1]-p[1]; n=math.hypot(dx,dy)
    return slot((p[0]+q[0])/2,(p[1]+q[1])/2,n+w,w,z0,z1,math.degrees(math.atan2(dy,dx)))
def yz(x,w,pts):      # prism along x: pts (y,z)
    return cq.Workplane('YZ',origin=(x-w/2,0,0)).polyline(pts).close().extrude(w)
def key2(n,g,z0,z1,t=0):
    x,y=KEY[n]; q=P(z0).center(x,y)
    q=q.slot2D(16.5+2*g,10+2*g) if n=='mid' else q.circle((4 if n in('left','right') else 2.4)+g)
    return q.extrude(z1-z0,taper=t) if t else q.extrude(z1-z0)
def trefoil(x,y,z0,z1):
    t=cyl(x,y,1.0,z0,z1)
    for k in range(3):
        a=[math.radians(120*k+d) for d in (0,30,60)]; q=lambda r,i:(x+r*math.cos(a[i]),y+r*math.sin(a[i]))
        t=t.union(P(z0).moveTo(*q(1.7,0)).lineTo(*q(4.6,0)).threePointArc(q(4.6,1),q(4.6,2)).lineTo(*q(1.7,2)).threePointArc(q(1.7,1),q(1.7,0)).close().extrude(z1-z0))
    return t
def usb(x0,x1): return cq.Workplane('YZ',origin=(x0,0,0)).center(USBY,USBZ).rect(13.6,8.2).extrude(x1-x0).edges('|X').fillet(3.2)
def pin(): return cq.Workplane('YZ',origin=(-27,0,0)).center(SW6Y,PB-1.1).circle(1.1).extrude(5)
def body(i,bot):
    """the whole outside, i mm further in; bot = flat bottom end at y. Runs straight down to the bed, ends in a 45 degree edge"""
    w,l,r=W/2-i,L/2-i,12-i; k=1-math.sqrt(.5); lo=-L/2-20
    s=(P(B+i).moveTo(-w,lo).lineTo(w,lo).lineTo(w,l-r).threePointArc((w-r*k,l-r*k),(w-r,l)).lineTo(-w+r,l).threePointArc((-w+r*k,l-r*k),(-w,l-r)).close().extrude(F-B-2*i))
    s=s.faces('>Z').edges('not <Y').fillet(RF-min(i,2.4)).faces('<Z').edges('not <Y').fillet(RB-i)
    m=box(0,(l+bot)/2,2*w,l-bot,-40,40); s=s.intersect(m)
    if i==0:
        a=5*(2-math.sqrt(2)); b=5*k                                    # bottom corners: round, the last bit 45 degrees
        pr=(P(-40).moveTo(-w+a,bot).lineTo(w-a,bot).lineTo(w-b,bot+b).threePointArc((w-5*(1-math.cos(math.pi/8)),bot+5*(1-math.sin(math.pi/8))),(w,bot+5)).lineTo(w,l+1)
            .lineTo(-w,l+1).lineTo(-w,bot+5).threePointArc((-w+5*(1-math.cos(math.pi/8)),bot+5*(1-math.sin(math.pi/8))),(-w+b,bot+b)).close().extrude(80))
        s=s.intersect(pr)
        c=2.0; s=s.cut(yz(0,80,[(bot-1,F+1),(bot-1,F-c-1),(bot+c+1,F+1)])).cut(yz(0,80,[(bot-1,B-1),(bot-1,B+c+1),(bot+c+1,B-1)]))
    return s
def half(s,z0,z1): return s.intersect(box(0,0,200,300,z0,z1))
_o=body(0,-L/2); _i=body(WALL,-L/2+1.8)
INN=body(.6,-L/2+.6)                          # keeps inside parts inside
def roof(z0,z1,face):      # 45 degree roof under the top end: thick at the face, nothing at the rim
    y=L/2-WALL+.1; d=abs(z1-z0)
    return yz(0,60,[(y,z0),(y+.8,z0),(y+.8,z1),(y-d,z1)]) if face else yz(0,60,[(y,z1),(y+.8,z1),(y+.8,z0),(y-d,z0)])
def rim(s,f):      # both halves are rounded where they meet, so the joint is a soft curve and not a flat wall
    return s.faces(f).edges().fillet(1.1)
def front():
    iw=F-WALL
    s=rim(half(_o,SEAM,F),'<Z').cut(half(_i,SEAM-1,iw))
    s=s.union(half(_i,F-REC-1.8,iw+.1).intersect(box(0,27.4,60,53,0,20)))
    s=s.cut(box(0,-18.4,47.6,40.2,iw-1.2,KIN)).cut(yz(0,48,[(1.6,KIN),(1.6,iw-1.2),(3.4,iw-1.2)]))                          # room for the key plate
    s=s.union(roof(SEAM,iw+.05,True).intersect(half(INN,SEAM,F)))
    s=s.cut(box(0,27,42,50,F-REC,F+1,3.5)).cut(box(0,22.2,34.4,38.4,F-REC-FR,F+1,.8))
    s=s.cut(box(0,20.9,32.5,35.3,0,F+1,.5))                                                    # the screen block stands in the opening
    for x in (-14,14): s=s.cut(cyl(x,47.4,1.6,0,F+1)).cut(cyl(x,47.4,2.1,0,F-REC-1.2))
    for k in ('left','right','mid'): s=s.union(key2(k,2.0,F-.2,F+.6,45))
    s=s.union(P(F-.2).center(0,-40).rect(16.4,30).extrude(.8,taper=45)).union(trefoil(0,-37,F+.4,F+.95))
    for k in KEY: s=s.cut(key2(k,.5,5,F+3))
    s=s.cut(slot(LED[0],LED[1],4.6,2.0,5,F+1,90))
    def chin(x,w,y0,y1,z):      # from the face down to z, tip y0..y1, 45 degrees underneath
        return yz(x,w,[(y1,F-1.2),(y1,z),(y0,z),(y0-(F-1.2-z),F-1.2)])
    for x,y in SCREW:
        c=cyl(x,y,3.3,SEAM,iw+.1); s=s.union(c.union(box(x,-54.5,6.6,5,SEAM,iw+.1)) if y<0 else c.union(box(x,53.8,6.6,4.2,SEAM,iw+.1)).union(chin(x,6.6,y-1,y+3,SEAM).intersect(half(_i,SEAM,iw+.1))))
    s=s.cut(box(0,20.65,32.5,34.8,0,F-REC-1.7,.5)).cut(box(0,20,36,42.4,0,PF-.01))
    for x,y in SCREW: s=s.cut(cyl(x,y,1.3,0,F-WALL-.4 if y<0 else F-REC-1.0))
    for x in (-11,14): s=s.union(yz(x,5,[(42.2,F-REC-1.7),(42.2,PF),(40.2,PF),(38.75,F-REC-1.7)]))   # pads under the board's top edge
    for x in (-11,11): s=s.union(yz(x,6,[(43.0,F-REC-1.7),(43.0,PB+.2),(40.95,PB+.2),(40.95,F-REC-1.7)]).intersect(yz(x,6,[(43.5,20),(43.5,PF-1.7),(40.8,PF+.3),(40.8,20)])))   # end stop
    for x in (-10.5,10.5):
        y=YC(86.55); s=s.union(cyl(x,y,2.4,PF,iw+.1)).union(chin(x,4.0,y-1.2,y+1,PF)).cut(cyl(x,y,.85,PF-1,PF+3.0))
    for sx,y in ((-1,-41.5),(1,-41.5),(1,20),(-1,24.5)):
        w=3.4 if y<0 else 6.6; s=s.union(chin(sx*(17.7+w/2),w,y-.8,y+.8,PB+.2).intersect(half(INN,SEAM,F-1.05)))
    for sx in (-1,1):
        for y in (-1.5,-35.5): s=s.union(cyl(sx*21.4,y,1.0,KIN-1.5,KIN+.1))
    s=s.cut(P(F-REC-.6).center(0,47.2).text('ZAK-2000',4.4,2,font='Arial',kind='bold',combine=False))
    s=s.cut(usb(-27,-18.5)).cut(pin())
    for sx in (-1,1): s=s.cut(box(sx*(W/2-WALL+.2),CLK[sx],1.0,CLKL+3,SEAM+1.0,SEAM+2.3))                  # click grooves
    return s
def back():
    s=rim(half(_o,B,SEAM),'>Z').cut(half(_i,B+BACKW,SEAM+1))
    s=s.union(roof(B+BACKW-.1,SEAM,False).intersect(half(INN,B+.3,SEAM)))
    s=s.cut(cq.Workplane('XZ',origin=(0,54.2,0)).center(TX,TZ).circle(TR+.35).extrude(20)).cut(box(TX,49,2*TR+.7,10.4,TZ,SEAM+1)).cut(box(9,48,7,11.4,TZ-3,SEAM+1))   # the tube's upper end
    # two lips along the sides, with a long click ridge
    for sx in (-1,1):
        x=sx*(W/2-WALL-.3-.6); lip=box(x,-1,1.2,84,SEAM-2.5,SEAM+3).union(box(sx*(W/2-WALL-.4),-1,1.4,84,SEAM-3,SEAM-.4))
        lip=lip.cut(yz(x,6,[(-44,SEAM-.4),(-44,20),(-36,20),(-43.4,SEAM-.4)]))
        if sx<0: lip=lip.cut(yz(x,6,[(-20.6,20),(-20.6,SEAM-.4),(-16.6,SEAM-.4),(-12.6,SEAM+3.1),(-12.6,20)]))
        for y in ((20,) if sx>0 else (24.5,)): lip=lip.cut(box(x,y-2.5,4,12,SEAM,20))
        y=CLK[sx]; rid=yz(sx*(W/2-WALL+.45-.6),1.2,[(y-CLKL/2,SEAM+1.15),(y-CLKL/2,SEAM+2.15),(y+CLKL/2,SEAM+2.15),(y+CLKL/2,SEAM+1.15)])
        s=s.union(lip).union(rid.edges('|Y').chamfer(.4))
    # grill
    G=TZ-TR-.15; s=s.union(box(TX,-1,13.8,92,B+.5,G,3).intersect(INN))
    for i in range(20):
        y=-1+(i-9.5)*4.3
        s=s.cut(P(B-.01).center(TX,y).slot2D(13.0,3.5).extrude(1.0,taper=math.degrees(math.atan(.75/1.0)))).cut(slot(TX,y,11.5,2.0,B+.9,G+1))
    def chin(x,w,y0,y1,z): return yz(x,w,[(y1,B+1),(y1,z),(y0,z),(y0-(z-B-1),B+1)])
    for y in (-30,37.5): s=s.union(chin(TX,13.6,y-1.2,y+1.2,TZ+1.8).cut(cq.Workplane('XZ',origin=(0,60,0)).center(TX,TZ).circle(TR+.2).extrude(120)).cut(box(TX,y-6,2*(TR+.1),20,TZ,TZ+5)))
    for x in (-6.2,): s=s.union(chin(x,2.0,37.4,40.2,PB-.15))                                    # presses the board's top edge onto its pads
    s=s.union(chin(5.2,1.8,37.4,40.2,PB-.15))
    # battery bed: two springy rails with a click lip over the battery (the battery itself is never squeezed), a stop below and above
    zb=B+BACKW+.9; zt=zb+BATH+.35
    for sx in (-1,1):
        x=BATX+sx*(BATW/2+.6); r=box(x,BATY,1.2,30,B+1,zt+1.5)
        r=r.union(cq.Workplane('XZ',origin=(0,BATY+15,0)).polyline([(x,zt),(x-sx*1.5,zt+.55),(x-sx*1.5,zt+.85),(x-sx*.6,zt+1.5),(x,zt+1.5)]).close().extrude(30))
        s=s.union(r.cut(yz(x,6,[(BATY-15.1,zb+.3),(BATY-15.1,zt+9),(BATY-15.1+(zt+9-zb),zt+9)])).intersect(INN))
    for x in (-18,-8,2): s=s.union(yz(x,1.6,[(BATY+22,B+1),(BATY+22,zb),(BATY-22,zb),(BATY-24,B+1)]))
    s=s.union(chin(BATX,12,BATY-BATL/2-1.6,BATY-BATL/2-.1,B+BACKW+2.4).intersect(INN))
    for x,y in SCREW:
        s=s.union(cyl(x,y,3.6,B+.5,SEAM)).union(box(x,-54.2 if y<0 else 53.6,7.2,5.2,B+.6,SEAM).intersect(INN))
        if y>0: s=s.union(chin(x,7.2,y-1.5,y+3,SEAM).intersect(INN))
        s=s.cut(cyl(x,y,3.1,B-1,SEAM-3.4)).cut(cyl(x,y,1.7,-20,20))
    for i in range(-2,2):
        for j in range(-1,2): s=s.cut(cyl(.6+i*2.6,25+j*2.6,.7,B-1,B+BACKW+1))
    s=s.cut(usb(-27,-18.5)).cut(pin())
    for t,h,y in (('SBM-20',6.2,36.5),):
        s=s.cut(cq.Workplane('XY').text(t,h,.6,font='Arial',kind='bold',combine=False).rotate((0,0,0),(0,1,0),180).translate((-7.5,y,B+.5)))
    return s
def keys():
    z0=PF+SW_H+.15; za=z0+1.0; z1=KIN-.05; s=None
    def u(a):
        nonlocal s; s=a if s is None else s.union(a)
    for sx in (-1,1):
        for y in (-1.5,-35.5): u(box(sx*21.4,y,4.4,4.4,z0,z1,.8))
        u(box(sx*22.6,-18.5,1.9,34,z0,z1))
        n='right' if sx>0 else 'left'; m='set' if sx>0 else 'back'
        u(bar((sx*21.0,-1.8),(sx*16.8,-8),3.0,z0,za)); u(key2(n,1.0,z0,z1)); u(bar(KEY[n],SW[n],4.2,z0,za))
        u(bar((sx*20.6,-35),(sx*16.8,-25.5),2.6,z0,za)); u(key2(m,1.2,z0,z1)); u(bar(KEY[m],SW[m],3.4,z0,za))
        u(bar((sx*4.4,-1.0),(sx*4.4,-13),3.0,z0,za))
    u(box(0,-.6,41,1.8,z0,z1)); u(key2('mid',1.0,z0,z1).cut(box(0,-9.5,3.2,2.4,0,20))); u(bar((0,-18),SW['mid'],4.2,z0,za))
    for k in KEY: u(key2(k,0,z0,F+(1.5 if k in('left','right','mid') else .5)).faces('>Z').edges().fillet(.7 if k in('left','right','mid') else .4))
    for sx in (-1,1):
        for y in (-1.5,-35.5): s=s.cut(cyl(sx*21.4,y,1.25,0,20))
    return s
def screen_frame(): return box(0,0,34.0,38.0,0,FR,.7).cut(box(0,.4,28.2,28.2,-1,2,.4))
def fins(zr,d):       # braces for printing: d=-1 the open side is toward -z (front), +1 (back). They touch only the rim
    s=None; bot=-L/2
    for sx in (-1,1):
        x=sx*24.5; g=zr+d*.5
        f=yz(x,.9,[(bot,g),(bot,g+d*30),(bot+12,g+d*30),(38,g+d*4),(38,g)])
        for y in range(-50,40,11): f=f.union(box(x,y,.45,.36,min(zr-d*.05,g+d*.3),max(zr-d*.05,g+d*.3)))
        f=f.union(box(x-sx*3.5,bot+.2,8,.4,min(g+d*3,g+d*31),max(g+d*3,g+d*31)))
        s=f if s is None else s.union(f)
    return s.union(box(0,bot+5,50,10,min(g+d*28,g+d*28.9),max(g+d*28,g+d*28.9)))
def pcb():
    o=[(-13.7,0),(17.3,0),(17.3,84),(13.3,84),(13.3,89),(-13.3,89),(-13.3,84),(-17.3,84),(-17.3,8.8),(-13.7,8.8)]
    b=P(PB).polyline([(x,YC(d)) for x,d in o]).close().extrude(PT)
    b=b.union(box(-18.4,YC(31.2),2.4,10.9,PB,PF)).union(box(-18.4,YC(59.4),2.4,6.4,PB,PF))
    for x,d in ((-11,1.95),(14,1.95),(2.2,53.5),(-10.5,86.55),(10.5,86.55)): b=b.cut(cyl(x,YC(d),1.1,-20,20))
    return b
def parts():
    d={'pcb':pcb(),'screen':box(0,YC(19.95),31.6,33.9,PF,PF+3.1),'coil':box(-12.6,YC(73.1),6.2,6.2,PF,PF+3.0),
     'buzzer':box(5.1,YC(15.6),8.6,8.6,PB-4,PB),'usb':box(-16,YC(31.2),7.3,9.0,PB-3.2,PB),'plug':box(-12,YC(12.1),8.6,4.6,PB-5.5,PB),
     'crystal':box(-9.6,YC(40.6),5,11.0,PB-3.6,PB),'side_switch':box(-17.6,YC(59.4),3.8,5,PB-2,PB),'chip':box(3.5,YC(42.5),9,9,PB-1.6,PB),
     'battery':box(BATX,BATY,26,50,B+BACKW+.9,B+BACKW+.9+6.0),
     'tube':cq.Workplane('XZ',origin=(0,TY+54,0)).center(TX,TZ).circle(TR).extrude(108),
     'screws_bottom':cyl(-10.5,YC(86.55),1.7,PB-1.5,PB).union(cyl(10.5,YC(86.55),1.7,PB-1.5,PB))}
    # wiring room: a clip tab on the inner side of each tube end, both high-voltage wires (2 mm with sleeve), the battery lead
    X=TX-TR
    for n,y in (('top',TY+54-6),('bot',TY-54+6)): d['cliptab_'+n]=box(X-1.45,y,2.9,8,TZ-2.5,TZ+2.5)
    d['wire_top']=box(X-1.6,(TY+42-41)/2,2.0,TY+42+41,TZ+1.0,TZ+3.0)
    d['wire_pads']=box(12,YC(80.3)-1.2,9.5,2.4,PB-1.6,PB)
    d['wire_bot']=box(X-1.6,-44.4,2.0,5.5,TZ+2.6,PB-1.7)
    d['bat_lead']=box(-12,14.6,5,22,-6.0,-2.2).union(box(-12,YC(12.1)-4.5,4,4,-6,PB-2.5))
    for k,(x,y) in SW.items(): d['sw_'+k]=box(x,y,3.6,6,PF,PF+SW_H) if k in('mid','back','set') else box(x,y,6,3.6,PF,PF+SW_H)
    return d

def click_test():     # a 28 mm slice through both halves at the click ridges: prints in a few minutes
    m=box(0,-2.5,80,27,-40,40); return front().intersect(m),back().intersect(m)
