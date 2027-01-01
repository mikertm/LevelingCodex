import numpy as np,ctypes,os,sys,time
L=ctypes.CDLL('./so/conn.so'); L.joinall.restype=ctypes.c_uint32; L.baseof.restype=ctypes.c_uint32
USE=len(sys.argv)>2 and sys.argv[2]=='fixed'
C=17066.6666667; CS=533.3333333/512; V=ctypes.c_void_p
def src(m,x,y):
    f=f'vy/{m}_{x}_{y}.npz'
    return f if USE and os.path.exists(f) else f'vx/{m}_{x}_{y}.npz'
def load(m):
    L.reset(); J=sorted(tuple(map(int,f[:-4].split('_'))) for f in os.listdir('vx')); J=[j for j in J if j[0]==m]
    for _,x,y in J:
        d=np.load(src(m,x,y)); a=[np.ascontiguousarray(d[k]) for k in('cnt','Z','CE','FL','B')]; L.put(x,y,*[q.ctypes.data_as(V) for q in a],len(a[1]))
    return J
if __name__=='__main__':
    m=int(sys.argv[1]); t=time.time(); J=load(m); n=L.joinall(); r=np.zeros(n,'u4'); L.roots(r.ctypes.data_as(V)); np.save(f'roots{m}'+('f' if USE else '')+'.npy',r)
    u,c=np.unique(r,return_counts=True); o=np.argsort(-c); print(m,n,len(u),time.time()-t,flush=True)
    A=np.load('spawn.npy'); A=A[A[:,2]==m]; hit={}
    sr=np.zeros(len(A),'i8')-1
    for _,x,y in J:
        gx=(C-A[:,4])/CS-x*512; gy=(C-A[:,3])/CS-y*512; k=np.where((gx>=0)&(gx<512)&(gy>=0)&(gy<512))[0]
        if not len(k): continue
        d=np.load(src(m,x,y)); st=np.concatenate([[0],np.cumsum(d['cnt'].astype('i8'))]); b0=L.baseof(x,y); Z=d['Z']
        for i in k:
            b=(2.,-1); 
            for dy in(0,-1,1):
                for dx in(0,-1,1):
                    X,Y=int(gx[i])+dx,int(gy[i])+dy
                    if 0<=X<512 and 0<=Y<512:
                        q=Y*512+X
                        for s in range(st[q],st[q+1]):
                            e=abs(Z[s]-A[i,5])+.3*(abs(dx)+abs(dy))
                            if e<b[0]: b=(e,s)
            if b[1]>=0: sr[i]=r[b0+b[1]]
    np.save(f'sr{m}.npy',sr)
    k=sr>=0; us,cs=np.unique(sr[k],return_counts=True); oo=np.argsort(-cs); tot=k.sum(); print('spawns on floors',tot)
    for i in oo[:14]:
        s=sr==us[i]; p=A[s]; print(cs[i],round(cs[i]/tot,4),'cells',c[np.searchsorted(u,us[i])],np.round(np.median(p[:,3:6],0)).tolist())
    print('comps with spawns',len(us))
