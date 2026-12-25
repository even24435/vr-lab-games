"""ZAK-2000 case for a real FNIRSI GC-02 board + SBM-20 tube. mm. x right, y up, z toward the face (seen from the front).
Outside = the game's Zach 2000 (52 x 115, window 42 x 50, screen 34.1 x 37.4, keys, tongue), but 22 thick: an 11 mm tube has to lie
behind a real board. Board sizes measured from public teardown photos (radpro discussion 214, Elektor review): scale from the
2.54 mm header holes and the 0.5 mm chip pins; +-0.4 mm. Heights of screen and switches are ESTIMATES (SCR_H, SW_H)."""
import cadquery as cq, math, sys, json
W,L,F,B=52.0,115.0,11.0,-12.0
WALL,BACKW=1.8,1.7
SCR_H,SW_H=2.6,2.5            # screen face / switch top above the board: check with the gauge
BEZ=8.4                       # inside face of the window floor
PF=BEZ-SCR_H-0.6; PT=1.6; PB=PF-PT      # board front / back (0.6 = foam)
SEAM=1.0
YC=lambda d:40.6-d            # distance from the board's top edge -> y
SW={'left':(-9.9,YC(48.2)),'right':(10.2,YC(48.6)),'mid':(0.2,YC(61.8)),'back':(-10.2,YC(61.8)),'set':(10.1,YC(62.0))}
KEY={'left':(-16.5,-10.5),'right':(16.5,-10.5),'mid':(0,-16.5),'back':(-16.5,-23.5),'set':(16.5,-23.5)}
LED=(0.1,YC(47.75)); USBY=YC(31.2); USBZ=PB-1.6; SW6Y=YC(59.4)
TX,TY,TZ,TR=14.6,-1.2,PB-1.8-5.6,5.5
BATX,BATY,BATW,BATL=-8.8,-22.0,27.0,50.5
SCREW=[(0,52.3),(0,-52.4)]
P=lambda z:cq.Workplane('XY',origin=(0,0,z))
def outline(ins,z0,z1):
    w,l=W/2-ins,L/2-ins; rt,rb=max(12-ins,.5),max(5-ins,.5)
    k=1-math.sqrt(.5)
    return (P(z0).moveTo(-w+rb,-l).lineTo(w-rb,-l).threePointArc((w-rb*k,-l+rb*k),(w,-l+rb)).lineTo(w,l-rt)
      .threePointArc((w-rt*k,l-rt*k),(w-rt,l)).lineTo(-w+rt,l).threePointArc((-w+rt*k,l-rt*k),(-w,l-rt)).lineTo(-w,-l+rb)
      .threePointArc((-w+rb*k,-l+rb*k),(-w+rb,-l)).close().extrude(z1-z0))
def box(x,y,w,h,z0,z1,r=0):
    b=P(z0).center(x,y).rect(w,h).extrude(z1-z0)
    return b.edges('|Z').fillet(r) if r else b
def cyl(x,y,r,z0,z1): return P(z0).center(x,y).circle(r).extrude(z1-z0)
def slot(x,y,l,d,z0,z1,a=0): return P(z0).center(x,y).slot2D(l,d,a).extrude(z1-z0)
def bar(p,q,w,z0,z1):
    dx,dy=q[0]-p[0],q[1]-p[1]; n=math.hypot(dx,dy)
    return slot((p[0]+q[0])/2,(p[1]+q[1])/2,n+w,w,z0,z1,math.degrees(math.atan2(dy,dx)))
def key2(n,g,z0,z1):
    x,y=KEY[n]
    if n=='mid': return slot(x,y,16.5+2*g,10+2*g,z0,z1)
    return cyl(x,y,(4 if n in('left','right') else 2.4)+g,z0,z1)
def trefoil(x,y,z0,z1):
    t=cyl(x,y,1.0,z0,z1)
    for k in range(3):
        a=[math.radians(120*k+d) for d in (0,30,60)]; q=lambda r,i:(x+r*math.cos(a[i]),y+r*math.sin(a[i]))
        t=t.union(P(z0).moveTo(*q(1.7,0)).lineTo(*q(4.6,0)).threePointArc(q(4.6,1),q(4.6,2)).lineTo(*q(1.7,2)).threePointArc(q(1.7,1),q(1.7,0)).close().extrude(z1-z0))
    return t
def usb(x0,x1): return cq.Workplane('YZ',origin=(x0,0,0)).center(USBY,USBZ).rect(13.6,8.2).extrude(x1-x0).edges('|X').fillet(3.2)
# ---------------------------------------------------------------- front
def front():
    s=outline(0,SEAM,F).faces('>Z').edges().fillet(2.2)
    s=s.cut(outline(WALL,SEAM-1,F-WALL))
    s=s.union(outline(WALL-.1,BEZ,F-WALL+.1).intersect(box(0,27.8,48.4,52.2,BEZ,F)))            # thicker behind the recess
    s=s.cut(box(0,27,42,50,F-1.4,F+1,3.5))
    s=s.cut(box(0,22.6,34.3,37.6,F-2.0,F+1,.8)).cut(box(0,22.6,28.6,28.6,BEZ-1,F+1,.5))        # Zak-size screen frame, lit opening
    for x in (-14,14): s=s.cut(cyl(x,47.4,1.6,BEZ-1,F+1))                                      # 3 mm lamps
    for k in ('left','right','mid'): s=s.union(key2(k,1.6,F-1,F+.8))
    s=s.union(box(0,-40,15,29,F-.5,F+.8,2.5)).union(trefoil(0,-37,F+.5,F+1.5))
    for k in KEY: s=s.cut(key2(k,.35,F-WALL-1,F+3))
    s=s.cut(slot(LED[0],LED[1],4.6,2.0,F-WALL-1,F+1,90))                                       # the board's three lamps
    for x,y in SCREW: s=s.union(cyl(x,y,3.2,SEAM,F-WALL+.1))
    for x,y in SCREW: s=s.cut(cyl(x,y,1.3,SEAM-1,F-WALL-.4 if y<0 else F-2.0-.7))
    # board: two pads + two hooks at the top edge, two screw posts at the bottom, side guides
    for x in (-11,14):
        s=s.union(box(x,39.95,5,3.9,PF,BEZ+.1)).union(box(x,42.9,5,3.8,PB-.35-1.3,BEZ+.1))
        s=s.union(box(x,41.85,5,5.9,PB-.35-1.3,PB-.35).cut(box(x,37,6,4.4,-20,20)))
    for x in (-10.5,10.5):
        s=s.union(cyl(x,YC(86.55),2.4,PF,F-WALL+.1)).cut(cyl(x,YC(86.55),.85,PF-1,PF+3.6))
    for sx,y in ((-1,-40.8),(1,-40.8),(1,20),(-1,24.5)):
        w=3.7 if y<0 else 6.8                                                                  # (clear of the key plate's rail)
        s=s.union(box(sx*(17.3+.35+w/2),y,w,1.6,PB+.2,F-WALL+.1).intersect(outline(.5,-20,F-.5)))
    for sx in (-1,1):
        for y in (-1.5,-35.5): s=s.union(cyl(sx*21.4,y,1.0,F-WALL-1.7,F-WALL+.1))              # key plate pegs
    s=s.cut(usb(-27,-18.5)).cut(cq.Workplane('YZ',origin=(-27,0,0)).center(SW6Y,PB-1.1).circle(1.1).extrude(5))
    for sx in (-1,1): s=s.cut(box(sx*(W/2-WALL+.05),14 if sx>0 else -8,.9,12.6,SEAM+.9,SEAM+2.1))      # snap grooves
    return s
# ---------------------------------------------------------------- back
def back():
    s=outline(0,B,SEAM).faces('<Z').edges().chamfer(1.6)
    s=s.cut(outline(WALL,B+BACKW,SEAM+1))
    lip=outline(WALL+.2,SEAM-3,SEAM+3).cut(outline(WALL+1.2,SEAM-4,SEAM+4)).union(
        outline(WALL-.3,SEAM-3,SEAM-.8).cut(outline(WALL+1.2,SEAM-4,SEAM+4)))
    s=s.union(lip.cut(box(18,42.9,14,6,SEAM,20)).cut(box(-14,42.9,14,6,SEAM,20)))
    lipc=[box(x,y,7.2,7.2,SEAM,20) for x,y in SCREW]+[box(23.5,20,3,2.4,SEAM,20),box(-23.5,24.5,3,2.4,SEAM,20)]+[box(14.9,y,13.4,7,SEAM-3.1,20) for y in (-54.5,54.5)]
    for c in lipc: s=s.cut(c.intersect(outline(WALL+.01,-20,20)))
    for sx in (-1,1): s=s.union(box(sx*(W/2-WALL-.1),14 if sx>0 else -8,.9,12,SEAM+1.1,SEAM+1.9))
    # grille over the tube: the wall is 2.7 thick here and every slot slopes inwards like a funnel (3.5 wide outside, 2.0 inside: no finger
    # gets through). The bars reach the print bed, so it prints without supports.
    G=-9.3; s=s.union(box(TX,-1,13.8,92,B+.5,G,3).intersect(outline(.5,-20,20)))
    for i in range(20):
        y=-1+(i-9.5)*4.3
        s=s.cut(P(B-.01).center(TX,y).slot2D(13.0,3.5).extrude(1.7,taper=math.degrees(math.atan(.75/1.7)))).cut(slot(TX,y,11.5,2.0,B+1.6,G+1))
    # tube saddles (open toward the board) and end stops
    for y in (-37.9,37.0):
        r=box(TX,y,13.6,2.4,B+BACKW-.1,TZ+1.8).cut(cq.Workplane('XZ',origin=(0,y+3,0)).center(TX,TZ).circle(TR+.2).extrude(6)).cut(box(TX,y,2*(TR+.05),4,TZ,TZ+5))
        s=s.union(r.intersect(outline(.5,-20,20)))
    # battery tray
    bz=B+BACKW-.1
    t=box(BATX,BATY,BATW+2.4,BATL+2.4,bz,bz+3.6).cut(box(BATX,BATY,BATW,BATL,bz-1,20)).cut(box(BATX,BATY+BATL/2,12,6,bz-1,20)).cut(box(BATX,BATY,40,26,bz-1,20))
    s=s.union(t.intersect(outline(.5,-20,20)))
    for x,y in SCREW:
        s=s.union(cyl(x,y,3.6,B+.5,SEAM)).cut(cyl(x,y,3.05,B-1,SEAM-3.6)).cut(cyl(x,y,1.65,-20,20))
    for i in range(-2,3):
        for j in range(-1,2): s=s.cut(cyl(1.5+i*2.6,25+j*2.6,.7,B-1,B+BACKW+1))                # sounder holes
    s=s.cut(usb(-27,-18.5)).cut(cq.Workplane('YZ',origin=(-27,0,0)).center(SW6Y,PB-1.1).circle(1.1).extrude(5))
    tx=(cq.Workplane('XY').text('ЗАК-2000',5.4,.6,font='Arial',kind='bold',combine=False).rotate((0,0,0),(0,1,0),180).translate((-9,38.5,B+.5)))
    s=s.cut(tx)
    tx=(cq.Workplane('XY').text('СБМ-20',4.0,.6,font='Arial',kind='bold',combine=False).rotate((0,0,0),(0,1,0),180).translate((-9,31.0,B+.5)))
    return s.cut(tx)
# ---------------------------------------------------------------- keys: one springy plate
def keys():
    z1=F-WALL-.05; z0=PF+SW_H+.15; za=z0+1.0; s=None       # flat underneath: prints without supports
    def u(a):
        nonlocal s; s=a if s is None else s.union(a)
    for sx in (-1,1):
        for y in (-1.5,-35.5): u(box(sx*21.4,y,4.6,4.4,z0,z1,.8))
        u(box(sx*22.85,-18.5,1.9,34,z0,z1))
        n='right' if sx>0 else 'left'; m='set' if sx>0 else 'back'
        u(bar((sx*21.0,-1.8),(sx*16.8,-8),3.0,z0,za)); u(key2(n,.75,z0,z1)); u(bar(KEY[n],SW[n],4.2,z0,za))
        u(bar((sx*20.6,-35),(sx*16.8,-25.5),2.6,z0,za)); u(key2(m,1.0,z0,z1)); u(bar(KEY[m],SW[m],3.4,z0,za))
        u(bar((sx*4.4,-1.0),(sx*4.4,-13),3.0,z0,za))
    u(box(0,-.6,42,1.8,z0,z1)); u(key2('mid',.75,z0,z1).cut(box(0,-9.5,3.2,2.4,0,20))); u(bar((0,-18),SW['mid'],4.2,z0,za))
    for k in KEY:
        top=F+(1.8 if k in('left','right','mid') else .5)
        c=key2(k,0,z0,top); u(c.faces('>Z').edges().fillet(.5))
    # room to bend: free the arms from each other
    for sx in (-1,1):
        for y in (-1.5,-35.5): s=s.cut(cyl(sx*21.4,y,1.15,0,20))
    return s
def screen_frame():
    return box(0,0,34.0,37.3,0,.6,.7).cut(box(0,0,28.2,28.2,-1,2,.4))
# ---------------------------------------------------------------- the board, to check against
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
     'battery':box(BATX,BATY,26,50,B+BACKW,B+BACKW+6.5),
     'tube':cq.Workplane('XZ',origin=(0,TY+54,0)).center(TX,TZ).circle(TR).extrude(108),
     'screws_bottom':cyl(-10.5,YC(86.55),1.7,PB-1.5,PB).union(cyl(10.5,YC(86.55),1.7,PB-1.5,PB))}
    # wiring room: a clip tab on the inner side of each tube end, both high-voltage wires (2 mm with sleeve), the battery lead
    X=TX-TR
    for n,y in (('top',TY+54-6),('bot',TY-54+6)): d['cliptab_'+n]=box(X-1.45,y,2.9,8,TZ-2.5,TZ+2.5)
    d['wire_top']=box(X-1.6,(TY+42-41)/2,2.0,TY+42+41,TZ+2.2,TZ+4.2)
    d['wire_pads']=box(12,YC(80.3)-1.2,9.5,2.4,PB-1.6,PB)
    d['wire_bot']=box(X-1.6,-44.4,2.0,5.5,TZ+2.6,PB-1.7)
    d['bat_lead']=box(-12,14.6,5,22,-6.0,-2.2).union(box(-12,YC(12.1)-4.5,4,4,-6,PB-2.5))
    for k,(x,y) in SW.items(): d['sw_'+k]=box(x,y,3.6,6,PF,PF+SW_H) if k in('mid','back','set') else box(x,y,6,3.6,PF,PF+SW_H)
    return d
def fit_test():
    s=front(); t=s.intersect(box(0,0,48.2,100,-20,F-WALL+.0)).union(outline(2.4,F-WALL-.1,F-.9).intersect(box(0,-3.5,47,93,-20,20)))
    t=t.cut(box(0,22.6,28.6,28.6,-20,20,.5)).cut(slot(LED[0],LED[1],4.6,2.0,F-6,F+1,90))
    for k,(x,y) in SW.items(): t=t.cut(cyl(x,y,1.5,F-6,F+1))
    for x in (-14,14): t=t.cut(cyl(x,47.4,1.6,-20,F+1))
    for x,y in SCREW: t=t.cut(cyl(x,y,3.4,-20,F-WALL-.1))
    for sx in(-1,1):
        for y in(-1.5,-35.5): t=t.cut(cyl(sx*21.4,y,1.2,-20,F-WALL-.1))
    return t.intersect(outline(2.4,-20,20)).intersect(box(0,-3.5,47,93,-20,20))
def gauge():      # stairs 1.5 .. 5.0 in 0.5 steps
    s=None
    for i in range(8):
        h=1.5+.5*i; b=box(i*7,0,7.02,12,0,h).union(P(h-.05).center(i*7,0).text('%.1f'%h,3.6,.45,font='Arial',combine=False))
        s=b if s is None else s.union(b)
    return s
def tube_test():
    s=box(0,0,18,14,0,2); r=box(0,0,14,8,1.9,2+7.4).cut(cq.Workplane('XZ',origin=(0,9,0)).center(0,2+TR+.1).circle(TR+.2).extrude(18)).cut(box(0,0,2*(TR+.05),20,2+TR+.1,20))
    return s.union(r)
def shim(h): return cq.Workplane('XY').circle(2.6).circle(1.15).extrude(h)
