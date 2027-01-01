import numpy as np,ctypes,os,sys,time
import prep,conn
from multiprocessing import Pool
V=ctypes.c_void_p; p=lambda a:a.ctypes.data_as(V)
LF=ctypes.CDLL('./so/voxf.so'); LR=ctypes.CDLL('./so/rescue.so')
def one(j):
    m,x,y,b0=j; d=np.load(f'vx/{m}_{x}_{y}.npz'); n0=len(d['Z']); r=ROOT[b0:b0+n0]; big=(SIZE[b0:b0+n0]>=40).astype('u1')
    u=np.unique(r[big>0])
    if len(u)<2: return 0
    t,T,F,L,K,R=prep.gather((m,x,y)); T=np.ascontiguousarray(T*np.array([2,2,1],'f4'),'f4'); up=lambda a:np.ascontiguousarray(np.repeat(np.repeat(a.reshape(512,512),2,0),2,1))
    L,K,R=up(L),up(K),up(R); M=1024; cap=M*M*6; cnt=np.zeros(M*M,'u1'); Z=np.zeros(cap,'f4'); CE=np.zeros(cap,'f4'); FL=np.zeros(cap,'u1'); BO=np.zeros(cap,'f4')
    n=LF.vox(p(T),p(F),len(T),p(L),p(K),p(R),p(cnt),p(Z),p(CE),p(FL),p(BO),cap); assert n>=0
    oc=np.zeros(400000,'i4'); oz=np.zeros(400000,'f4'); oe=np.zeros(400000,'f4'); of=np.zeros(400000,'u1')
    a=[np.ascontiguousarray(d[k]) for k in('cnt','Z')]; r=np.ascontiguousarray(r)
    o=LR.rescue(p(a[0]),p(a[1]),p(r),p(big),p(cnt),p(Z),p(CE),p(FL),n,p(oc),p(oz),p(oe),p(of),400000); assert o>=0
    if not o: return 0
    # insert the opened cells
    ce=np.repeat(np.arange(512*512),d['cnt']); C=np.concatenate([ce,oc[:o]]); ZZ=np.concatenate([d['Z'],oz[:o]]); EE=np.concatenate([d['CE'],oe[:o]]); FF=np.concatenate([d['FL'],of[:o]]); BB=np.concatenate([d['B'],oz[:o]])
    q=np.lexsort((ZZ,C)); C,ZZ,EE,FF,BB=C[q],ZZ[q],EE[q],FF[q],BB[q]
    keep=np.ones(len(C),bool); same=(C[1:]==C[:-1])&(ZZ[1:]-ZZ[:-1]<1.0)
    # keep the original when an opened one sits on it, else the first opened
    o1=(FF&16)>0; 
    for i in np.where(same)[0]:
        if o1[i+1]: keep[i+1]=False
        elif o1[i]: keep[i]=False
    C,ZZ,EE,FF,BB=C[keep],ZZ[keep],EE[keep],FF[keep],BB[keep]
    np.savez(f'vy/{m}_{x}_{y}.npz',cnt=np.bincount(C,minlength=512*512).astype('u1'),Z=ZZ,CE=EE,FL=FF,B=BB,ar=d['ar'])
    return int((o1[keep]).sum()) if False else o
if __name__=='__main__':
    m=int(sys.argv[1]); os.makedirs('vy',exist_ok=True); t0=time.time()
    J=conn.load(m); J=[(m,x,y,conn.L.baseof(x,y)) for _,x,y in J]; conn.L.reset()
    ROOT=np.load(f'roots{m}.npy'); SIZE=np.bincount(ROOT)[ROOT]
    if len(sys.argv)>2: J=[j for j in J if f'{j[1]}_{j[2]}' in sys.argv[2:]]
    with Pool(4) as P: R=P.map(one,J,4)
    print(m,len(J),sum(1 for r in R if r),sum(R),time.time()-t0)
