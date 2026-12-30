import bpy, math, sys, time
import numpy as np
from mathutils import Vector
rng=np.random.default_rng(7)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'
    s.view_settings.view_transform='AgX'
    try: s.view_settings.look='AgX - Medium High Contrast'
    except Exception as e: print(e)
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True
    return s
def noise2(x,y,seed=0):
    """Gradient noise on arrays."""
    r=np.random.default_rng(seed); p=r.permutation(256); p=np.concatenate([p,p,p]); ang=r.random(256)*2*np.pi; gx,gy=np.cos(ang),np.sin(ang)
    xi=np.floor(x).astype(int); yi=np.floor(y).astype(int); xf=x-xi; yf=y-yi; xi&=255; yi&=255
    f=lambda t:t*t*t*(t*(t*6-15)+10)
    def g(ix,iy,dx,dy): h=p[p[ix%256]+iy%256]; return gx[h]*dx+gy[h]*dy
    a=g(xi,yi,xf,yf); b=g(xi+1,yi,xf-1,yf); c=g(xi,yi+1,xf,yf-1); d=g(xi+1,yi+1,xf-1,yf-1); u,v=f(xf),f(yf)
    return (a*(1-u)+b*u)*(1-v)+(c*(1-u)+d*u)*v
def fbm(x,y,o=5,seed=0,ridged=False):
    t=0;a=1;n=0
    for i in range(o):
        v=noise2(x*2**i,y*2**i,seed+i)
        t=t+a*((1-np.abs(v)*2)**2 if ridged else v); n+=a; a*=.5
    return t/n
def grid(name,X,Y,Z,mat,smooth=True):
    ny,nx=X.shape; v=np.stack([X,Y,Z],-1).reshape(-1,3); i=np.arange(nx*ny).reshape(ny,nx)
    f=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4)
    m=bpy.data.meshes.new(name); m.vertices.add(len(v)); m.vertices.foreach_set('co',v.ravel().astype(np.float32)); m.loops.add(f.size); m.loops.foreach_set('vertex_index',f.ravel().astype(np.int32))
    m.polygons.add(len(f)); m.polygons.foreach_set('loop_start',np.arange(0,f.size,4,dtype=np.int32)); m.update(calc_edges=True)
    if smooth: m.polygons.foreach_set('use_smooth',np.ones(len(f),dtype=bool))
    o=bpy.data.objects.new(name,m); bpy.context.collection.objects.link(o); m.materials.append(mat); return o
def mat(name,color=(.8,.8,.8),rough=.8,emit=None,strength=0,metal=0,spec=.3,trans=0):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value=(*color,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    b.inputs['Specular IOR Level'].default_value=spec; b.inputs['Transmission Weight'].default_value=trans
    if emit: b.inputs['Emission Color'].default_value=(*emit,1); b.inputs['Emission Strength'].default_value=strength
    return m
def cam(loc,look,lens=35,dof=None,fstop=2.8):
    c=bpy.data.cameras.new('c'); o=bpy.data.objects.new('c',c); bpy.context.collection.objects.link(o); o.location=loc
    o.rotation_euler=(Vector(look)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); c.lens=lens; c.clip_end=20000
    if dof: c.dof.use_dof=True; c.dof.focus_distance=dof; c.dof.aperture_fstop=fstop
    bpy.context.scene.camera=o; return o
def sun(elev,az,strength,color,angle=1):
    l=bpy.data.lights.new('s','SUN'); l.energy=strength; l.color=color; l.angle=math.radians(angle); o=bpy.data.objects.new('s',l); bpy.context.collection.objects.link(o)
    d=Vector((math.sin(az)*math.cos(elev),math.cos(az)*math.cos(elev),math.sin(elev))); o.rotation_euler=d.to_track_quat('Z','Y').to_euler(); return o
def sky(stops,az=0,elev=0,glow=(1,.7,.4),power=60,gain=3,disc=None,discsize=.02,stars=0,strength=1,moon=False):
    """A painted sky: colours by height, a glow around the sun, an optional disc, optional stars."""
    n=bpy.context.scene.world.node_tree; N=n.nodes; N.clear(); L=n.links
    out=N.new('ShaderNodeOutputWorld'); bg=N.new('ShaderNodeBackground'); L.new(bg.outputs[0],out.inputs[0]); bg.inputs[1].default_value=strength
    tc=N.new('ShaderNodeTexCoord'); sep=N.new('ShaderNodeSeparateXYZ'); nrm=N.new('ShaderNodeVectorMath'); nrm.operation='NORMALIZE'
    L.new(tc.outputs['Generated'],nrm.inputs[0]); L.new(nrm.outputs[0],sep.inputs[0])
    mp=N.new('ShaderNodeMapRange'); mp.inputs[1].default_value=-.1; mp.inputs[2].default_value=.9; L.new(sep.outputs[2],mp.inputs[0])
    cr=N.new('ShaderNodeValToRGB'); L.new(mp.outputs[0],cr.inputs[0]); e=cr.color_ramp.elements
    while len(e)>1: e.remove(e[-1])
    for i,(p,c) in enumerate(stops):
        x=e[0] if i==0 else e.new(p); x.position=p; x.color=(*c,1)
    d=(math.sin(az)*math.cos(elev),math.cos(az)*math.cos(elev),math.sin(elev))
    dot=N.new('ShaderNodeVectorMath'); dot.operation='DOT_PRODUCT'; dot.inputs[1].default_value=d; L.new(nrm.outputs[0],dot.inputs[0])
    mx=N.new('ShaderNodeMath'); mx.operation='MAXIMUM'; mx.inputs[1].default_value=0; L.new(dot.outputs['Value'],mx.inputs[0])
    def add(prev,fac,col,g):
        s=N.new('ShaderNodeVectorMath'); s.operation='SCALE'; s.inputs[0].default_value=[c*g for c in col]; L.new(fac,s.inputs['Scale'])
        a=N.new('ShaderNodeVectorMath'); a.operation='ADD'; L.new(prev,a.inputs[0]); L.new(s.outputs[0],a.inputs[1]); return a.outputs[0]
    cur=cr.outputs[0]
    for p,g in ((power,gain),(power*12,gain*1.6)):
        w=N.new('ShaderNodeMath'); w.operation='POWER'; w.inputs[1].default_value=p; L.new(mx.outputs[0],w.inputs[0]); cur=add(cur,w.outputs[0],glow,g)
    if disc:
        r=N.new('ShaderNodeMapRange'); c0=math.cos(discsize); r.inputs[1].default_value=c0-.00006; r.inputs[2].default_value=c0+.00006; L.new(dot.outputs['Value'],r.inputs[0]); fac=r.outputs[0]
        if moon:
            t=N.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=17; t.inputs['Detail'].default_value=7; t.inputs['Roughness'].default_value=.55; L.new(nrm.outputs[0],t.inputs['Vector'])
            q=N.new('ShaderNodeMapRange'); q.inputs[1].default_value=.36; q.inputs[2].default_value=.62; q.inputs[3].default_value=.42; q.inputs[4].default_value=1.12; L.new(t.outputs[0],q.inputs[0]); z=N.new('ShaderNodeMath'); z.operation='MULTIPLY'; L.new(fac,z.inputs[0]); L.new(q.outputs[0],z.inputs[1]); fac=z.outputs[0]
        cur=add(cur,fac,disc[:3],disc[3])
    if stars:
        v=N.new('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value=170; L.new(nrm.outputs[0],v.inputs['Vector'])
        r=N.new('ShaderNodeMapRange'); r.inputs[1].default_value=.055; r.inputs[2].default_value=.015; L.new(v.outputs['Distance'],r.inputs[0])
        h=N.new('ShaderNodeMath'); h.operation='MULTIPLY'; L.new(r.outputs[0],h.inputs[0]); L.new(mp.outputs[0],h.inputs[1]); cur=add(cur,h.outputs[0],(.8,.9,1),stars)
    L.new(cur,bg.inputs[0])
def fog(density,color=(1,1,1),size=(400,400,60),loc=(0,150,20),aniso=.5):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc); o=bpy.context.object; o.scale=size
    m=bpy.data.materials.new('fog'); m.use_nodes=True; n=m.node_tree; n.nodes.clear(); out=n.nodes.new('ShaderNodeOutputMaterial'); v=n.nodes.new('ShaderNodeVolumeScatter')
    v.inputs['Color'].default_value=(*color,1); v.inputs['Density'].default_value=density; v.inputs['Anisotropy'].default_value=aniso; n.links.new(v.outputs[0],out.inputs['Volume']); o.data.materials.append(m); return o
def prim(kind,mat_,loc=(0,0,0),scale=(1,1,1),rot=(0,0,0),smooth=False,**k):
    getattr(bpy.ops.mesh,f'primitive_{kind}_add')(location=loc,rotation=rot,**k); o=bpy.context.object; o.scale=scale; o.data.materials.append(mat_)
    if smooth: bpy.ops.object.shade_smooth()
    return o
def render(path,w,h,samples,exposure=0):
    s=bpy.context.scene; s.render.resolution_x=w; s.render.resolution_y=h; s.render.resolution_percentage=100; s.cycles.samples=samples; s.cycles.use_adaptive_sampling=True; s.cycles.adaptive_threshold=.03
    s.cycles.use_denoising=True; s.cycles.denoiser='OPENIMAGEDENOISE'; s.cycles.max_bounces=6; s.cycles.volume_bounces=0; s.view_settings.exposure=exposure; s.render.image_settings.file_format='PNG'; s.render.filepath=path
    t=time.time(); bpy.ops.render.render(write_still=True); print(path,round(time.time()-t),'s',flush=True)
