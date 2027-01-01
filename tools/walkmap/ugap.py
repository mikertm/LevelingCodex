import sys; m=int(sys.argv[1]); sys.argv=['x',str(m),'fixed']
import numpy as np,ctypes,conn,json
from collections import Counter
V=ctypes.c_void_p; p=lambda a:a.ctypes.data_as(V); CS=1600/3/512
M=ctypes.CDLL('./so/mgap.so'); conn.L=M; M.joinall.restype=ctypes.c_uint32; M.baseof.restype=ctypes.c_uint32
r=np.load(f'roots{m}f.npy'); S=np.bincount(r); big=int(S.argmax()); sr=np.load(f'sr{m}.npy'); A=np.load('spawn.npy'); A=A[A[:,2]==m]
Nm=json.load(open('names.json'))
conn.load(m); M.joinall(); W=np.array([a for a in np.unique(sr[sr>=0]) if a!=big],'u4'); O=np.zeros((len(W),8),'i4'); M.mgap(p(np.ascontiguousarray(r)),ctypes.c_uint32(big),p(W),len(W),16,300,p(O))
for w,o in sorted(zip(W.tolist(),O.tolist()),key=lambda t:-(sr==t[0]).sum()):
    k=sr==w; v=A[k]; c,x,y,z,X,Y,Z,size=o
    print(k.sum(),np.round(np.median(v[:,3:6],0)).tolist(),'cells',size,'cost',c if c<1<<29 else '-', 'N%.0f W%.0f z%.1f to %d,%d z%.1f'%(17066.67-y*CS,17066.67-x*CS,z/10,X-x,Y-y,Z/10) if c<1<<29 else '',Counter(Nm.get(str(int(e)),'?') for e in v[:,1]).most_common(3))
