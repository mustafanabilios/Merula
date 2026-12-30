import math
def rounded(points, radius):
    """A closed polygon with round corners, as an SVG path. radius: one number or one per corner."""
    n=len(points); rs=radius if isinstance(radius,(list,tuple)) else [radius]*n; out=[]
    for i,(p,r) in enumerate(zip(points,rs)):
        a,b=points[i-1],points[(i+1)%n]
        def unit(q): d=math.hypot(q[0]-p[0],q[1]-p[1]); return (q[0]-p[0])/d,(q[1]-p[1])/d,d
        ua,ub=unit(a),unit(b); ang=math.acos(max(-1,min(1,ua[0]*ub[0]+ua[1]*ub[1]))); t=r/math.tan(ang/2)
        s=(p[0]+ua[0]*t,p[1]+ua[1]*t); e=(p[0]+ub[0]*t,p[1]+ub[1]*t)
        cross=ua[0]*ub[1]-ua[1]*ub[0]
        out.append(f"{'M' if i==0 else 'L'}{s[0]:.1f} {s[1]:.1f}A{r:.1f} {r:.1f} 0 0 {1 if cross<0 else 0} {e[0]:.1f} {e[1]:.1f}")
    return ''.join(out)+'Z'
def play(cx,cy,h,r,w=None,flip=False):
    """A play triangle around its centre of weight."""
    w=w or h*0.88; x0,x1=cx-w/3,cx+w*2/3
    if flip: x0,x1=cx+w/3,cx-w*2/3
    return rounded([(x0,cy-h/2),(x1,cy),(x0,cy+h/2)],r)
