import pickle,zlib,struct,os,sys,ctypes,json,time
import numpy as np
from functools import lru_cache
from multiprocessing import Pool
G='geo/'; TS=533.3333333; C=17066.6666667; N=512; CS=TS/N
LQ={int(k):v for k,v in json.load(open('liq.json')).items()}
lib=ctypes.CDLL('./so/vox.so')
def load(n):
    try: return pickle.loads(zlib.decompress(open(G+n,'rb').read()))
    except FileNotFoundError: return None
M2=None
def m2(f):
    global M2
    if M2 is None: M2=load('m2')
    return M2.get(f)
def qmat(q):
    x,y,z,w=q; n=x*x+y*y+z*z+w*w or 1; s=2/n
    return np.array([[1-s*(y*y+z*z),s*(x*y-z*w),s*(x*z+y*w)],[s*(x*y+z*w),1-s*(x*x+z*z),s*(y*z-x*w)],[s*(x*z-y*w),s*(y*z+x*w),1-s*(x*x+y*y)]])
@lru_cache(300)
def wmo(f,dset):
    """tris (n,3,3) in WMO space, flags, liquids"""
    w=load(f'w{f}')
    if not w: return None
    T=[];F=[];L=[]
    for g in w['G']:
        fl=struct.unpack_from('<I',g['h'],8)[0]
        inside=(fl&0x2000) and not (fl&0x8)
        if 'i' in g and len(g['i']):
            i=g['i'].astype('i8'); i=i[(i<len(g['v'])).all(1)]
            T.append(g['v'][i]); F.append(np.full(len(i),2|(1 if inside else 0),'u1'))
        if 'l' in g:
            l=g['l']; xv,yv,xt,yt=struct.unpack_from('<4i',l,0); cx,cy,cz=struct.unpack_from('<3f',l,16)
            if xt<=0 or yt<=0 or len(l)<30+xv*yv*8+xt*yt: continue
            h=np.frombuffer(l,'<f4',xv*yv*2,30).reshape(yv,xv,2)[...,1]; t=np.frombuffer(l,'u1',xt*yt,30+xv*yv*8).reshape(yt,xt)
            lt=struct.unpack_from('<I',g['h'],0x34)[0]
            k=LQ.get(lt)
            if k is None: k=0
            k=2 if k in(2,3) else 1
            for y in range(yt):
                for x in range(xt):
                    if t[y,x]&0xf==0xf: continue
                    if k==1 and lt==0 and (t[y,x]&0xf) in (2,3,6,7): kk=2
                    else: kk=k
                    L.append((cx+(x+.5)*4.1666625,cy+(y+.5)*4.1666625,float(h[y:y+2,x:x+2].mean()),kk))
    if 'MODD' in w and 'MODI' in w and 'MODS' in w:
        ids=struct.unpack(f"<{len(w['MODI'])//4}I",w['MODI']); sets=[struct.unpack_from('<II',w['MODS'],32*i+20) for i in range(len(w['MODS'])//32)]
        for s in {0,dset}:
            if s>=len(sets): continue
            for j in range(sets[s][0],sets[s][0]+sets[s][1]):
                if 40*j+40>len(w['MODD']): break
                n,*r=struct.unpack_from('<I3f4ff',w['MODD'],40*j); n&=0xffffff
                m=m2(ids[n]) if n<len(ids) else None
                if not m: continue
                v=m[0]@(qmat(r[3:7]).T)*r[7]+np.array(r[:3]); i=m[1].astype('i8'); i=i[(i<len(v)).all(1)]
                T.append(v[i].astype('f4')); F.append(np.full(len(i),2,'u1'))
    if not T: return None
    return np.concatenate(T).astype('f4'),np.concatenate(F),L
def rot(r):
    a,b,c=np.radians(r[0]),np.radians(r[1]-90),np.radians(r[2])
    def Ry(t): s,c=np.sin(t),np.cos(t); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
    def Rz(t): s,c=np.sin(t),np.cos(t); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
    def Rx(t): s,c=np.sin(t),np.cos(t); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
    K=np.array([[1,0,0],[0,0,1],[0,-1,0]])  # (x,y,z)->(x,z,-y)
    return Ry(b)@Rz(-a)@Rx(c)@K
def place(v,pos,r,s):
    """local verts (...,3) -> tile-grid global (gx east, gy south in cells, z)"""
    p=v@(rot(r).T)*s+np.array(pos)   # noggit: x = C-wy (east), y up, z = C-wx (south)
    return np.stack([p[...,0]/CS,p[...,2]/CS,p[...,1]],-1)
@lru_cache(12)
def tile(m,x,y): return load(f'a{m}_{x}_{y}')
VI=None
def terrain(t):
    global VI
    if VI is None:
        q=[]
        for r in range(8):
            for c in range(8):
                a=r*17+c; b=a+1; m=a+9; d=a+17; e=d+1; q.append([[a,b,m],[b,e,m],[e,d,m],[d,a,m]])
        VI=np.array(q)
        lx=[];ly=[]
        for r in range(17):
            n=9 if r%2==0 else 8
            for c in range(n): lx.append(c+(0 if n==9 else .5)); ly.append(r/2)
        VI=(VI,np.array(lx)*4,np.array(ly)*4)
    I,lx,ly=VI; out=[]
    for k in range(256):
        cy,cx=divmod(k,16); z=t['H'][k]+t['P'][k][2]
        v=np.stack([lx+cx*32,ly+cy*32,z],-1)
        ho=int(t['ho'][k]); keep=[j for j in range(64) if not ho>>j&1]
        out.append(v[I[keep].reshape(-1,3)])
    return np.concatenate(out).astype('f4')
def mh2o(t,L,K):
    b=t.get('w')
    if not b: return
    for k in range(256):
        oi,n,oa=struct.unpack_from('<3I',b,12*k)
        cy,cx=divmod(k,16)
        for j in range(n):
            ty,lo,mn,mx,xo,yo,w,h,oe,ov=struct.unpack_from('<HHff4BII',b,oi+24*j)
            kd=LQ.get(ty,0); kd=2 if kd in(2,3) else 1
            bits=int.from_bytes(b[oe:oe+(w*h+7)//8],'little') if oe else (1<<64)-1
            lvf=lo if lo<42 else (0 if ov else 2)
            H=None
            if ov and lvf in(0,1,3) and ov+4*(w+1)*(h+1)<=len(b):
                H=np.frombuffer(b,'<f4',(w+1)*(h+1),ov).reshape(h+1,w+1)
                if not (np.isfinite(H).all() and H.min()>=mn-2 and H.max()<=mx+2): H=None
            for y in range(h):
                for x in range(w):
                    if not bits>>(y*w+x)&1: continue
                    z=float(H[y:y+2,x:x+2].mean()) if H is not None else mx
                    Y=cy*32+(y+yo)*4; X=cx*32+(x+xo)*4
                    s=L[Y:Y+4,X:X+4]; q=np.isnan(s)|(s<z); s[q]=z; K[Y:Y+4,X:X+4][q]=kd
def objs(m,x,y):
    seen=set()
    for dx in(-1,0,1):
        for dy in(-1,0,1):
            t=tile(m,x+dx,y+dy)
            if not t: continue
            for e in t['W']:
                if ('w',e[1]) in seen: continue
                seen.add(('w',e[1])); yield 'w',e,t
            for e in t['M']:
                if ('m',e[1]) in seen: continue
                seen.add(('m',e[1])); yield 'm',e,t
def gather(a):
    m,x,y=a
    t=tile(m,x,y); T=[terrain(t)]; F=[np.zeros(len(T[0]),'u1')]
    L=np.full((N,N),np.nan,'f4'); K=np.zeros((N,N),'u1'); mh2o(t,L,K)
    off=np.array([x*N,y*N,0.])
    for kind,e,tt in objs(m,x,y):
        if kind=='m':
            g=m2(e[0])
            if not g: continue
            v,i=g; i=i.astype('i8'); i=i[(i<len(v)).all(1)]
            s=e[8]/1024; 
            rad=(np.abs(v).max()*1.8*s)/CS+1; px=e[2]/CS-off[0]; py=e[4]/CS-off[1]
            if px+rad<0 or py+rad<0 or px-rad>N or py-rad>N: continue
            p=place(v.astype('f8'),e[2:5],e[5:8],s)-off; tr=p[i]; f=np.full(len(tr),2,'u1'); lq=[]
        else:
            ex=e[8:14]
            if ex[3]/CS-off[0]<-40 or ex[0]/CS-off[0]>N+40 or ex[5]/CS-off[1]<-40 or ex[2]/CS-off[1]>N+40: continue
            g=wmo(e[0],e[15] if not e[14]&0x80 else 0)
            if not g: continue
            s=e[17]/1024 if e[14]&4 else 1
            tr=place(g[0].astype('f8'),e[2:5],e[5:8],s)-off; f=g[1]; lq=g[2]
            if lq:
                q=place(np.array([l[:3] for l in lq]),e[2:5],e[5:8],s)-off
                for (gx,gy,z),l in zip(q,lq):
                    for Y in range(int(gy-2.5),int(gy+2.6)):
                        for X in range(int(gx-2.5),int(gx+2.6)):
                            if 0<=X<N and 0<=Y<N and (np.isnan(L[Y,X]) or L[Y,X]<z): L[Y,X]=z; K[Y,X]=l[3]
        k=(tr[:,:,0].max(1)>=0)&(tr[:,:,0].min(1)<=N)&(tr[:,:,1].max(1)>=0)&(tr[:,:,1].min(1)<=N)
        if k.any(): T.append(tr[k].astype('f4')); F.append(f[k])
    T=np.ascontiguousarray(np.concatenate(T),'f4'); F=np.concatenate(F); R=np.unpackbits(t['R']).astype('u1')
    return t,T,F,L,K,R
def build(a):
    m,x,y=a; fn=f'vx/{m}_{x}_{y}.npz'
    if os.path.exists(fn): return
    t,T,F,L,K,R=gather(a)
    cap=N*N*6; cnt=np.zeros(N*N,'u1'); Z=np.zeros(cap,'f4'); CE=np.zeros(cap,'f4'); FL=np.zeros(cap,'u1'); BO=np.zeros(cap,'f4')
    p=lambda a:a.ctypes.data_as(ctypes.c_void_p)
    n=lib.vox(p(T),p(F),len(T),p(L),p(K),p(R),p(cnt),p(Z),p(CE),p(FL),p(BO),cap)
    assert n>=0
    np.savez(fn+'.tmp.npz',cnt=cnt,Z=Z[:n],CE=CE[:n],FL=FL[:n],B=BO[:n],ar=t['ar']); os.rename(fn+'.tmp.npz',fn)
if __name__=='__main__':
    os.makedirs('vx',exist_ok=True); t0=time.time()
    if len(sys.argv)>1: J=[tuple(map(int,a.split('_'))) for a in sys.argv[1:]]
    else: J=sorted(tuple(map(int,f[1:].split('_'))) for f in os.listdir(G) if f[0]=='a')
    with Pool(4) as P:
        for i,_ in enumerate(P.imap(build,J,8)):
            if i%100==0: print(i,len(J),time.time()-t0,flush=True)
    print('done',time.time()-t0)
