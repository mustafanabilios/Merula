import sys,re
src=open('/home/claude/work/blend/scenes.py').read().split("if __name__")[0]
W,H,SM,out=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]
src=src.replace("hx,hy=-7.5,46;","hx,hy=13.6,62;").replace("cam((0,0,cz),(1.5,60,cz+13),24)","cam((0,0,cz),(0,60,cz+7.6),%s)"%(sys.argv[5] if len(sys.argv)>5 else '24')).replace('uniform(-46,52)','uniform(-62,64)').replace('range(46)','range(64)')
src=src.replace('abs(px-hx)<6 and py<58','abs(px*62/py-hx)<7.5 and py<84').replace('T*460','T*1000').replace('(46,.6,1)','(96,.6,1)').replace('np.linspace(-1,1,700)','np.linspace(-1,1,1500)').replace('np.sin(T*3.1+k)','np.sin(T*6.6+k)').replace('np.sin(T*8+k*2)','np.sin(T*17+k*2)').replace('np.sin(T*23+k)','np.sin(T*48+k)').replace('np.sin(T*4+k)','np.sin(T*8.6+k)'); exec(compile(src,'scenes','exec')); north(); render(out,W,H,SM,.7)
