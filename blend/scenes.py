from base import *
def caravan():
    reset(); az,el=math.radians(-9),math.radians(5.5)
    sky([(0,(.75,.20,.06)),(.13,(1.0,.36,.10)),(.25,(.62,.22,.20)),(.45,(.16,.10,.22)),(1,(.03,.035,.11))],az,el,(1,.55,.2),22,1.1,disc=(1,.72,.35,14),discsize=.030)
    sun(math.radians(11),math.radians(-58),5.2,(1,.50,.20),2)
    y=np.concatenate([np.linspace(2,90,1700),np.linspace(90.2,900,900)]); x=np.linspace(-1,1,2000)
    Y,X=np.meshgrid(y,x,indexing='ij'); X=X*(14+Y*1.05)
    wx=X+9*fbm(X/55,Y/55,3,3); wy=Y+16*fbm(X/70+4,Y/70,3,9)
    def dune(u,l): t=(u/l)%1; return np.where(t<.72,(t/.72)**1.5,((1-t)/.28)**.9)
    Z=8.5*dune(wy*.75+.95*wx+8,52)*(.6+.8*fbm(X/70,Y/70,2,5)+.35)*np.clip(Y/22,.25,1)+17*dune(wy*.8-.75*wx+60,190)*np.clip((Y-70)/160,0,1)+26*np.clip((Y-330)/300,0,1)*(.5+fbm(X/160,Y/160,3,2))+.5*fbm(X/14,Y/14,3,11)
    Z+=.035*np.sin((wx*.8+wy*2.2+2*fbm(X/3,Y/3,2,1))*3.2)*np.clip(1-Y/45,0,1)
    m=mat('sand',(.62,.28,.10),.92,spec=.12); grid('d',X,Y,Z,m)
    dark=mat('k',(.012,.008,.01),1)
    cz=float(Z[:60].max())+4.6
    # the caravan walks along the skyline of the near dunes, as the camera sees it
    band=(y>26)&(y<58); ys=y[band]
    for i,c in enumerate((590,655,712,775,828,890)):
        c=1000+(c-600); r=int(np.argmax((Z[band][:,c]-cz)/ys)); gx,gy,gz=float(X[band][r,c]),float(ys[r]),float(Z[band][r,c]); h=1.8+.2*math.sin(i*2.1)
        h*=.95; prim('cone',dark,(gx,gy,gz+h*.36),(1,.8,1),vertices=24,radius1=.36,radius2=.21,depth=h*.74,smooth=True); prim('uv_sphere',dark,(gx,gy,gz+h*.74),(.225,.17,.15),smooth=True); prim('uv_sphere',dark,(gx+.03,gy,gz+h*.91),(.125,.13,.16),smooth=True); prim('cone',dark,(gx-.03,gy,gz+h*.86),(1,1,1),vertices=16,radius1=.19,radius2=.09,depth=.26,smooth=True)
        if i in (0,3): prim('cylinder',dark,(gx+.40,gy,gz+h*.55),(.02,.02,h*.62))
    fog(.0011,(1,.62,.35),(1400,1000,40),(0,480,18),.75)
    cam((0,1.0,cz),(1.6,60,cz+.6),36)
def tide():
    reset(); az,el=math.radians(5),math.radians(9.5)
    sky([(0,(.02,.045,.10)),(.12,(.05,.10,.20)),(.3,(.015,.035,.09)),(1,(.003,.006,.02))],az,el,(.55,.7,1),40,.16,disc=(1,.90,.74,1.15),discsize=.085,stars=2.2,moon=True)
    sun(el,az,1.1,(.75,.86,1),4)
    y=np.concatenate([np.linspace(1.5,60,1000),np.linspace(60.2,1500,500)]); x=np.linspace(-1,1,1100); Y,X=np.meshgrid(y,x,indexing='ij'); X=X*(9+Y*1.0)
    Z=.10*fbm(X/2.2,Y/1.5,4,2)+.17*fbm(X/9,Y/5,3,8)+.012*fbm(X*3,Y*3,2,4)*np.clip(1-Y/25,0,1)
    grid('sea',X,Y,Z,mat('sea',(.004,.012,.022),.09,spec=.6))
    hull=mat('hull',(.16,.05,.03),.5); sail=mat('sail',(.85,.80,.70),.9); wood=mat('w',(.05,.03,.02),.7); bx,by=2.6,24
    import bmesh
    me=bpy.data.meshes.new('h'); bm=bmesh.new(); secs=[]
    for t in np.linspace(0,1,15):
        b=.72*math.sin(math.pi*min(1,t*1.02+.06))**.7; xx=(t-.5)*4.6; sheer=.30*(2*t-1)**2
        secs.append([bm.verts.new((xx,b*math.sin(a)*1.0,-.35+.72*(1-math.cos(a))+(sheer if abs(a)>1.4 else 0))) for a in np.linspace(-math.pi/2,math.pi/2,11)])
    for a,b in zip(secs,secs[1:]):
        for i in range(10): bm.faces.new((a[i],a[i+1],b[i+1],b[i]))
    bm.to_mesh(me); o=bpy.data.objects.new('h',me); bpy.context.collection.objects.link(o); me.materials.append(hull); o.location=(bx,by,0); o.rotation_euler=(0.03,0,math.radians(18)); [setattr(p,'use_smooth',True) for p in me.polygons]
    prim('cylinder',wood,(bx+.1,by+.03,2.7),(.035,.035,2.5))
    def tri(pts,belly):
        me=bpy.data.meshes.new('s'); n=16; V=[];F=[]
        A,B,C=map(np.array,pts)
        for i in range(n+1):
            for j in range(n+1-i):
                u,v=i/n,j/n; w=1-u-v; p=A*w+B*u+C*v; p[1]+=belly*(27*u*v*w)*.6; V.append(p)
        idx=lambda i,j: sum(n+1-k for k in range(i))+j
        for i in range(n):
            for j in range(n-i):
                F.append((idx(i,j),idx(i+1,j),idx(i,j+1)));
                if j<n-i-1: F.append((idx(i+1,j),idx(i+1,j+1),idx(i,j+1)))
        me.from_pydata([tuple(p) for p in V],[],F); o=bpy.data.objects.new('s',me); bpy.context.collection.objects.link(o); me.materials.append(sail); [setattr(p,'use_smooth',True) for p in me.polygons]
    tri(((bx+.05,by,5.1),(bx+.05,by,.95),(bx-2.0,by-.6,1.0)),.9); tri(((bx+.2,by,4.6),(bx+2.2,by+.6,.75),(bx+.35,by+.1,.95)),.7)
    l=bpy.data.lights.new('lamp','POINT'); l.energy=26; l.color=(1,.55,.2); l.shadow_soft_size=.08; o=bpy.data.objects.new('lamp',l); bpy.context.collection.objects.link(o); o.location=(bx-1.7,by-.6,.95)
    prim('uv_sphere',mat('lg',(1,.6,.3),.5,(1,.55,.2),30),(bx-1.75,by-.5,.85),(.07,.07,.09))
    cam((0,0,1.35),(1.6,24,3.3),36)
def harbour():
    reset(); az,el=math.radians(-28),math.radians(-2)
    sky([(0,(.10,.09,.12)),(.11,(.42,.22,.17)),(.2,(.20,.17,.24)),(.4,(.05,.08,.15)),(1,(.012,.022,.06))],az,el,(1,.55,.32),14,.35,stars=.7)
    y=np.concatenate([np.linspace(1.5,60,900),np.linspace(60.2,1400,420)]); x=np.linspace(-1,1,1000); Y,X=np.meshgrid(y,x,indexing='ij'); X=X*(9+Y*1.05)
    Z=.22*fbm(X/3,Y/2,5,2)+.30*fbm(X/11,Y/6,3,8); grid('sea',X,Y,Z,mat('sea',(.006,.014,.02),.12,spec=.55))
    lx,ly=6.5,44; g=np.linspace(-1,1,420); GX,GY=np.meshgrid(g,g); r=np.sqrt(GX**2+(GY*1.1)**2)
    H=6.2*np.clip(1-r**1.5,0,1)**.8*(1+.9*fbm(GX*3,GY*3,6,21,True))-.8; H=np.where(H>4.6,4.6+(H-4.6)*.15,H)+np.clip(1-((GX*17+0)**2+(GY*10)**2)**.5/9,-1,0)*1.1+.5*fbm(GX*7,GY*7,4,3)*np.clip(((GX*17)**2+(GY*10)**2)**.5/8-.55,0,1); grid('rock',lx+GX*17,ly+GY*10,H,mat('rock',(.035,.03,.032),.85,spec=.35))
    white=mat('wh',(.78,.76,.72),.6); red=mat('rd',(.42,.035,.025),.55); dk=mat('dk',(.02,.02,.025),.5); base=4.5
    for i in range(6):
        r0,r1=1.75-.13*i,1.75-.13*(i+1); prim('cone',white if i%2 else red,(lx,ly,base+1.0+2*i),(1,1,1),vertices=64,radius1=r0,radius2=r1,depth=2,smooth=False)
    prim('cylinder',dk,(lx,ly,base+12.15),(1.45,1.45,.14)); prim('cylinder',mat('gl',(1,.9,.7),.1,(1,.80,.46),26),(lx,ly,base+12.95),(.62,.62,.7)); prim('cone',red,(lx,ly,base+14.2),(1,1,1),vertices=48,radius1=1.15,radius2=.08,depth=1.1)
    prim('cube',white,(lx-4.6,ly+.5,base+.75),(1.7,1.2,.9)); prim('cube',mat('win',(1,.7,.4),.5,(1,.58,.2),9),(lx-4.6,ly-.72,base+.8),(.32,.02,.34))
    prim('cone',red,(lx-4.6,ly+.5,base+2.2),(1.75,1.3,.75),(0,0,math.radians(45)),vertices=4,radius1=1.45,radius2=0,depth=2)
    for a,e in ((math.radians(196),25000),(math.radians(16),14000)):
        l=bpy.data.lights.new('b','SPOT'); l.energy=e*9; l.color=(1,.83,.55); l.spot_size=math.radians(7.5); l.spot_blend=.5; l.shadow_soft_size=.25; o=bpy.data.objects.new('b',l); bpy.context.collection.objects.link(o)
        d=Vector((math.cos(a),math.sin(a)*.55,-.02)); o.location=Vector((lx,ly,base+12.95))+d*1.6; o.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
    fog(.006,(.82,.88,1),(500,300,60),(0,140,28),.35); cam((-2,0,1.9),(2.6,44,9.2),33)
def harbour2():
    harbour(); o=bpy.context.scene.camera; bpy.data.objects.remove(o); cam((1.2,24,1.4),(5.2,44,14.6),26)
def harbour3():
    harbour(); o=bpy.context.scene.camera; bpy.data.objects.remove(o); cam((-15,0,5.5),(6.5,44,10.2),42)
def north():
    reset(); az,el=math.radians(20),math.radians(24)
    sky([(0,(.02,.05,.09)),(.15,(.035,.08,.14)),(.4,(.012,.03,.07)),(1,(.003,.008,.025))],az,el,(.6,.8,1),30,.05,stars=2.6); sun(math.radians(28),math.radians(125),.55,(.72,.85,1),2)
    y=np.concatenate([np.linspace(1.5,80,800),np.linspace(80.3,900,700)]); x=np.linspace(-1,1,1200); Y,X=np.meshgrid(y,x,indexing='ij'); X=X*(12+Y*1.0)
    rid=fbm(X/210+3,Y/210,8,31,True); amp=np.clip((Y-110)/330,0,1)**1.3; Z=250*amp*np.clip(rid-.28,0,1)**1.25+2.0*fbm(X/30,Y/30,5,3)+.10*fbm(X/2,Y/2,3,7)
    m=mat('snow',(.80,.87,.95),.55,spec=.35); n=m.node_tree; geo=n.nodes.new('ShaderNodeNewGeometry'); s=n.nodes.new('ShaderNodeSeparateXYZ'); n.links.new(geo.outputs['Normal'],s.inputs[0]); r=n.nodes.new('ShaderNodeValToRGB'); n.links.new(s.outputs[2],r.inputs[0])
    r.color_ramp.elements[0].position=.52; r.color_ramp.elements[0].color=(.045,.05,.065,1); r.color_ramp.elements[1].position=.66; r.color_ramp.elements[1].color=(.80,.87,.95,1); n.links.new(r.outputs[0],n.nodes['Principled BSDF'].inputs['Base Color']); grid('m',X,Y,Z,m)
    # northern lights: hanging curtains that glow
    for k,(yy,xx,am,c,hh,st) in enumerate(((520,-60,120,(.10,1,.52),150,1.5),(640,90,170,(.10,.75,.85),190,1.0),(760,-20,240,(.42,.22,.95),230,.55))):
        t=np.linspace(-1,1,700); u=np.linspace(0,1,40); T,U=np.meshgrid(t,u); XX=xx+T*460; YY=yy+am*np.sin(T*3.1+k)+60*np.sin(T*8+k*2)+18*np.sin(T*23+k); ZZ=170+k*14+U*hh+26*np.sin(T*4+k)
        o=grid(f'a{k}',XX,YY,ZZ,bpy.data.materials.new(f'a{k}')); me=o.data; me.uv_layers.new(name='uv'); li=np.zeros(len(me.loops),np.int32); me.loops.foreach_get('vertex_index',li); uv=np.stack([T.ravel()[li]*.5+.5,U.ravel()[li]],-1); me.uv_layers[0].data.foreach_set('uv',uv.ravel().astype(np.float32))
        mm=me.materials[0]; mm.use_nodes=True; q=mm.node_tree; q.nodes.clear(); out=q.nodes.new('ShaderNodeOutputMaterial'); mix=q.nodes.new('ShaderNodeMixShader'); tr=q.nodes.new('ShaderNodeBsdfTransparent'); em=q.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value=(*c,1); em.inputs[1].default_value=st*2.2
        tc=q.nodes.new('ShaderNodeUVMap'); sp=q.nodes.new('ShaderNodeSeparateXYZ'); q.links.new(tc.outputs[0],sp.inputs[0]); fr=q.nodes.new('ShaderNodeValToRGB'); q.links.new(sp.outputs[1],fr.inputs[0]); e=fr.color_ramp.elements; e[0].color=(0,0,0,1); e[1].color=(0,0,0,1); p=e.new(.10); p.color=(.75,.75,.75,1); p=e.new(.42); p.color=(.24,.24,.24,1)
        no=q.nodes.new('ShaderNodeTexNoise'); mp=q.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(46,.6,1); q.links.new(tc.outputs[0],mp.inputs[0]); q.links.new(mp.outputs[0],no.inputs['Vector']); no.inputs['Detail'].default_value=3
        mu=q.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; q.links.new(fr.outputs[0],mu.inputs[0]); q.links.new(no.outputs[0],mu.inputs[1]); q.links.new(mu.outputs[0],mix.inputs[0]); q.links.new(tr.outputs[0],mix.inputs[1]); q.links.new(em.outputs[0],mix.inputs[2]); q.links.new(mix.outputs[0],out.inputs[0])
    hx,hy=-7.5,46; iz=float(Z[np.argmin(np.abs(y-hy)),np.argmin(np.abs(x-hx/(12+hy)))]); wood=mat('wd',(.10,.05,.028),.8); sn=mat('sn',(.82,.88,.95),.6); glow=mat('g',(1,.6,.3),.5,(1,.56,.2),16)
    prim('cube',wood,(hx,hy,iz+1.2),(2.3,1.7,1.3)); 
    for sgn in (-1,1): prim('cube',sn,(hx,hy+sgn*.98,iz+3.15),(2.7,1.42,.13),(sgn*-math.radians(39),0,0))
    for dx in (-1.1,.9): prim('cube',glow,(hx+dx,hy-1.71,iz+1.45),(.42,.03,.42))
    prim('cube',wood,(hx+1.4,hy+.5,iz+4),(.28,.28,.9))
    l=bpy.data.lights.new('l','AREA'); l.energy=260; l.color=(1,.55,.22); l.size=2.2; o=bpy.data.objects.new('l',l); bpy.context.collection.objects.link(o); o.location=(hx,hy-1.9,iz+1.4); o.rotation_euler=(math.radians(62),0,0)
    pine=mat('p',(.012,.026,.022),.9)
    r2=np.random.default_rng(4)
    for _ in range(46):
        px,py=r2.uniform(-46,52),r2.uniform(50,96); 
        if abs(px-hx)<6 and py<58: continue
        pz=float(Z[np.argmin(np.abs(y-py)),np.argmin(np.abs(x-px/(12+py)))]); h=r2.uniform(4.5,9)
        for q in range(4): prim('cone',pine if q else pine,(px,py,pz+h*(.28+.2*q)),(1,1,1),vertices=9,radius1=h*(.24-.05*q),radius2=0,depth=h*.38)
    cz=float(Z[0,600])+2.2; cam((0,0,cz),(1.5,60,cz+13),24)
def orbit():
    reset(); sky([(0,(.0004,.0006,.0014)),(1,(.0004,.0006,.0014))],0,0,(0,0,0),1,0,stars=3.2); az,el=math.radians(52),math.radians(14); sun(el,az,5.5,(1,.90,.78),.5)
    R=100; m=mat('pl',(.03,.10,.17),.45,spec=.5); n=m.node_tree; b=n.nodes['Principled BSDF']; tc=n.nodes.new('ShaderNodeTexCoord'); a=n.nodes.new('ShaderNodeTexNoise'); a.inputs['Scale'].default_value=.019; a.inputs['Detail'].default_value=12; a.inputs['Roughness'].default_value=.62; a.inputs['Distortion'].default_value=.5; n.links.new(tc.outputs['Object'],a.inputs['Vector'])
    r=n.nodes.new('ShaderNodeValToRGB'); n.links.new(a.outputs[0],r.inputs[0]); e=r.color_ramp.elements; e[0].position=.47; e[0].color=(.012,.05,.10,1); e[1].position=.60; e[1].color=(.34,.20,.10,1); q=e.new(.515); q.color=(.03,.13,.17,1); q=e.new(.53); q.color=(.22,.14,.07,1); n.links.new(r.outputs[0],b.inputs['Base Color'])
    prim('uv_sphere',m,(-30,150,-62),(1,1,1),radius=R,segments=256,ring_count=128,smooth=True)
    c=bpy.data.materials.new('cl'); c.use_nodes=True; n=c.node_tree; b=n.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(.9,.92,.95,1); b.inputs['Roughness'].default_value=1; tc=n.nodes.new('ShaderNodeTexCoord'); a=n.nodes.new('ShaderNodeTexNoise'); a.inputs['Scale'].default_value=.034; a.inputs['Detail'].default_value=14; a.inputs['Roughness'].default_value=.66; a.inputs['Distortion'].default_value=1.3; n.links.new(tc.outputs['Object'],a.inputs['Vector']); r=n.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.52; r.color_ramp.elements[1].position=.74; n.links.new(a.outputs[0],r.inputs[0]); n.links.new(r.outputs[0],b.inputs['Alpha'])
    prim('uv_sphere',c,(-30,150,-62),(1,1,1),radius=R*1.006,segments=256,ring_count=128,smooth=True)
    at=bpy.data.materials.new('at'); at.use_nodes=True; n=at.node_tree; n.nodes.clear(); out=n.nodes.new('ShaderNodeOutputMaterial'); mix=n.nodes.new('ShaderNodeMixShader'); tr=n.nodes.new('ShaderNodeBsdfTransparent'); em=n.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value=(.22,.55,1,1); lw=n.nodes.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value=.5; geo=n.nodes.new('ShaderNodeNewGeometry')
    d=(math.sin(az)*math.cos(el),math.cos(az)*math.cos(el),math.sin(el)); dt=n.nodes.new('ShaderNodeVectorMath'); dt.operation='DOT_PRODUCT'; dt.inputs[1].default_value=d; n.links.new(geo.outputs['Normal'],dt.inputs[0]); mr=n.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value=-.15; mr.inputs[2].default_value=.8; mr.inputs[4].default_value=5; n.links.new(dt.outputs['Value'],mr.inputs[0]); n.links.new(mr.outputs[0],em.inputs[1])
    f=n.nodes.new('ShaderNodeValToRGB'); n.links.new(lw.outputs['Facing'],f.inputs[0]); e=f.color_ramp.elements; e[0].position=.0; e[0].color=(0,0,0,1); e[1].position=1; e[1].color=(0,0,0,1); q=e.new(.72); q.color=(.07,.07,.07,1); q=e.new(.86); q.color=(.55,.55,.55,1); n.links.new(f.outputs[0],mix.inputs[0]); n.links.new(tr.outputs[0],mix.inputs[1]); n.links.new(em.outputs[0],mix.inputs[2]); n.links.new(mix.outputs[0],out.inputs[0])
    prim('uv_sphere',at,(-30,150,-62),(1,1,1),radius=R*1.022,segments=256,ring_count=128,smooth=True)
    hull=mat('hu',(.72,.72,.74),.35,metal=.35); dk=mat('dk',(.03,.03,.04),.4,metal=.6); gold=mat('go',(.75,.42,.10),.3,metal=.9); pan=mat('pa',(.012,.03,.10),.18,metal=.4,spec=.8); win=mat('wi',(1,.7,.4),.4,(1,.66,.30),20); em_=bpy.data.objects.new('ship',None); bpy.context.collection.objects.link(em_); parts=[]
    A=lambda *a,**k: parts.append(prim(*a,**k)); A('cylinder',hull,(0,0,0),(1.0,1.0,2.4),(0,math.radians(90),0),vertices=48); A('cylinder',dk,(2.6,0,0),(.72,.72,.35),(0,math.radians(90),0),vertices=48); A('cylinder',hull,(3.7,0,0),(.62,.62,.9),(0,math.radians(90),0),vertices=48); A('cone',gold,(-3.1,0,0),(1,1,1),(0,math.radians(90),0),vertices=48,radius1=.95,radius2=.5,depth=1.4); A('cone',dk,(-4.3,0,0),(1,1,1),(0,math.radians(90),0),vertices=48,radius1=.9,radius2=.35,depth=1.1)
    A('torus',hull,(0,0,0),(1,1,1),(0,math.radians(90),0),major_radius=4.3,minor_radius=.36,major_segments=96,minor_segments=20)
    for i in range(4): a=i*math.pi/2+.4; A('cylinder',hull,(0,2.4*math.cos(a),2.4*math.sin(a)),(.13,.13,1.9),(-(a-math.pi/2),0,0))
    for i in range(26): a=i*2*math.pi/26; A('cube',win,(-.30,4.36*math.cos(a),4.36*math.sin(a)),(.10,.12,.12),(a,0,0))
    for sg in (-1,1):
        for k in range(3): A('cube',pan,(3.7,sg*(2.3+2.15*k),0),(.85,1.0,.025),(0,.35,0))
        A('cylinder',dk,(3.7,sg*3.6,0),(.05,.05,3.3),(math.radians(90),0,0))
    for p in parts: p.parent=em_
    em_.location=(7.5,31,4.2); em_.rotation_euler=(math.radians(18),math.radians(-14),math.radians(152)); cam((0,0,0),(1.2,31,1.2),35)
def city():
    reset(); az,el=math.radians(4),math.radians(1)
    sky([(0,(.05,.03,.07)),(.12,(.20,.07,.10)),(.24,(.07,.045,.10)),(1,(.006,.008,.025))],az,el,(1,.38,.22),12,.18)
    r=np.random.default_rng(12); wins=[]
    def tower(name,base,cols,lit,scale):
        m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree; b=n.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*base,1); b.inputs['Roughness'].default_value=.35
        tc=n.nodes.new('ShaderNodeNewGeometry'); mp=n.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=scale; n.links.new(tc.outputs['Position'],mp.inputs[0])
        fr=n.nodes.new('ShaderNodeVectorMath'); fr.operation='FRACTION'; n.links.new(mp.outputs[0],fr.inputs[0]); sp=n.nodes.new('ShaderNodeSeparateXYZ'); n.links.new(fr.outputs[0],sp.inputs[0]); fl=n.nodes.new('ShaderNodeVectorMath'); fl.operation='FLOOR'; n.links.new(mp.outputs[0],fl.inputs[0]); wn=n.nodes.new('ShaderNodeTexWhiteNoise'); n.links.new(fl.outputs[0],wn.inputs[0])
        def band(o,lo,hi):
            g=n.nodes.new('ShaderNodeMath'); g.operation='GREATER_THAN'; g.inputs[1].default_value=lo; n.links.new(o,g.inputs[0]); l=n.nodes.new('ShaderNodeMath'); l.operation='LESS_THAN'; l.inputs[1].default_value=hi; n.links.new(o,l.inputs[0]); x=n.nodes.new('ShaderNodeMath'); x.operation='MULTIPLY'; n.links.new(g.outputs[0],x.inputs[0]); n.links.new(l.outputs[0],x.inputs[1]); return x.outputs[0]
        def mul(a,b_): x=n.nodes.new('ShaderNodeMath'); x.operation='MULTIPLY'; n.links.new(a,x.inputs[0]); n.links.new(b_,x.inputs[1]) if not isinstance(b_,float) else setattr(x.inputs[1],'default_value',b_); return x.outputs[0]
        # both faces: a window needs its floor band and one horizontal band
        hx=band(sp.outputs[0],.22,.78); hy=band(sp.outputs[1],.22,.78); mxn=n.nodes.new('ShaderNodeMath'); mxn.operation='MULTIPLY'; n.links.new(hx,mxn.inputs[0]); n.links.new(hy,mxn.inputs[1])
        nz=n.nodes.new('ShaderNodeSeparateXYZ'); n.links.new(tc.outputs['Normal'],nz.inputs[0]); ab=n.nodes.new('ShaderNodeMath'); ab.operation='ABSOLUTE'; n.links.new(nz.outputs[0],ab.inputs[0]); mix=n.nodes.new('ShaderNodeMix'); mix.data_type='FLOAT'; n.links.new(ab.outputs[0],mix.inputs[0]); n.links.new(hx,mix.inputs[2]); n.links.new(hy,mix.inputs[3])
        v=band(sp.outputs[2],.25,.75); on=n.nodes.new('ShaderNodeMath'); on.operation='LESS_THAN'; on.inputs[1].default_value=lit; n.links.new(wn.outputs['Value'],on.inputs[0]); s=mul(mul(mix.outputs[0],v),on.outputs[0]); s=mul(s,1.0)
        cr=n.nodes.new('ShaderNodeValToRGB'); n.links.new(wn.outputs['Color'],cr.inputs[0]); e=cr.color_ramp.elements; e[0].color=(*cols[0],1); e[1].color=(*cols[1],1); n.links.new(cr.outputs[0],b.inputs['Emission Color']); n.links.new(s,b.inputs['Emission Strength']); return m
    ms=[tower('t1',(.02,.02,.03),((1,.50,.18),(1,.72,.40)),.30,(.85,.85,.62)),tower('t2',(.03,.025,.03),((1,.62,.30),(.55,.75,1)),.22,(1.05,1.05,.70)),tower('t3',(.015,.02,.035),((.6,.8,1),(1,.7,.4)),.34,(.70,.70,.56))]
    for side in (-1,1):
        yy=8
        while yy<340:
            w=r.uniform(7,14); d=r.uniform(8,16); h=r.uniform(14,38)+ (r.random()<.3)*r.uniform(20,70)+yy*.10; off=8.6+r.uniform(0,1.5); prim('cube',ms[r.integers(3)],(side*(off+w/2),yy+d/2,h/2),(w/2,d/2,h/2),size=2)
            if r.random()<.7: prim('cube',ms[r.integers(3)],(side*(off+w+10),yy+d/2,h*.8),(8,d/2,h*.8+6),size=2)
            yy+=d+r.uniform(.4,3)
    for i in range(40): h=r.uniform(50,190); w=r.uniform(9,20); xx=r.uniform(-190,190); prim('cube',ms[r.integers(3)],(xx,r.uniform(350,520),h/2),(w/2,w/2,h/2),size=2)
    g=np.linspace(-1,1,900); yy=np.linspace(0,420,1600); Y,X=np.meshgrid(yy,g,indexing='ij'); X=X*20; Z=.006*fbm(X*1.2,Y*.5,3,5); road=mat('ro',(.012,.012,.016),.13,spec=.7); n=road.node_tree; no=n.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=.45; no.inputs['Detail'].default_value=5; gg=n.nodes.new('ShaderNodeNewGeometry'); n.links.new(gg.outputs['Position'],no.inputs['Vector']); rr=n.nodes.new('ShaderNodeMapRange'); rr.inputs[1].default_value=.4; rr.inputs[2].default_value=.62; rr.inputs[3].default_value=.04; rr.inputs[4].default_value=.38; n.links.new(no.outputs[0],rr.inputs[0]); n.links.new(rr.outputs[0],n.nodes['Principled BSDF'].inputs['Roughness']); grid('road',X,Y,Z,road)
    bx,by=2.3,22; body=mat('bus',(.42,.035,.02),.22,spec=.6); glass=mat('bg',(1,.8,.5),.3,(1,.62,.28),2.2); dk=mat('d',(.01,.01,.012),.4)
    prim('cube',body,(bx,by+5,1.75),(1.28,5.6,1.40)); prim('cube',glass,(bx,by-.62,2.28),(1.08,.03,.55)); prim('cube',glass,(bx-1.29,by+5,2.35),(.015,5.0,.42)); prim('cube',glass,(bx+1.29,by+5,2.35),(.015,5.0,.42)); prim('cube',mat('sg',(1,.6,.1),.4,(1,.55,.10),5),(bx,by-.63,2.98),(.62,.03,.11))
    for sx in (-.92,.92): prim('cylinder',mat('hl',(1,1,1),.2,(1,.90,.72),24),(bx+sx,by-.63,.95),(.15,.15,.03),(math.radians(90),0,0))
    for sx in (-.92,.92):
        l=bpy.data.lights.new('h','SPOT'); l.energy=1500; l.color=(1,.88,.68); l.spot_size=math.radians(46); l.spot_blend=.6; o=bpy.data.objects.new('h',l); bpy.context.collection.objects.link(o); o.location=(bx+sx,by-.8,.95); o.rotation_euler=Vector((0,-1,-.09)).to_track_quat('-Z','Y').to_euler()
    for sx in (-1,1):
        for wy in (1.2,8.4): prim('cylinder',dk,(bx+sx*1.18,by+wy,.5),(.5,.5,.14),(0,math.radians(90),0))
    lamp=mat('la',(1,.7,.4),.4,(1,.58,.22),46); pole=mat('po',(.02,.02,.02),.5)
    for i in range(14):
        for sx in (-1,1): yy=9+i*17; prim('cylinder',pole,(sx*7.4,yy,3.2),(.05,.05,3.2)); prim('cube',pole,(sx*6.8,yy,6.4),(.65,.04,.04)); prim('uv_sphere',lamp,(sx*6.2,yy,6.32),(.17,.17,.10))
    for i in range(9): prim('cube',mat('tl',(1,.1,.05),.4,(1,.06,.03),16),(-2.6-.75*(i%2),40+i*21,.85),(.18,.03,.09))
    fog(.0030,(1,.72,.62),(260,560,90),(0,260,44),.55); cam((-1.1,1.0,1.45),(1.0,24,3.6),30)
S={'caravan':(caravan,0),'tide':(tide,.6),'harbour':(harbour,.4),'north':(north,.7),'harbour2':(harbour2,.4),'harbour3':(harbour3,.5),'orbit':(orbit,.2),'city':(city,.15)}
if __name__=='__main__':
    w,h,sm=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3])
    for n in sys.argv[4:]: f,e=S[n]; f(); render(f'/home/claude/work/blend/{n}-{w}.png',w,h,sm,e)
