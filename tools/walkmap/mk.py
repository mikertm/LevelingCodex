import sys; m=int(sys.argv[1]); sys.argv=['x',str(m),'fixed']
import numpy as np,ctypes,conn,time,zlib,pickle,os
V=ctypes.c_void_p; p=lambda a:a.ctypes.data_as(V)
L=conn.L=ctypes.CDLL('./so/nav.so'); L.joinall.restype=ctypes.c_uint32; L.baseof.restype=ctypes.c_uint32; L.gap.argtypes=[ctypes.c_uint32,ctypes.c_uint32,ctypes.c_int,ctypes.c_int,V]; L.where.restype=ctypes.c_int
CS=533.3333333/512; G=lambda x,y,z:(int((17066.6666667-y)/CS),int((17066.6666667-x)/CS),int(z*10))
# hand-made: kind, label, cost in yards, (x,y,z),(x,y,z)
HAND={1:[('lift','The Great Lift',170,(-4665.4,-1827.7,85.5),(-4665.4,-1827.7,-44)),('lift','The Great Lift',170,(-4670.8,-1849.6,85.5),(-4670.8,-1849.6,-44)),
 ('lift','Freewind Post lift',170,(-5399.2,-2504.6,89),(-5399.2,-2504.6,-40.5)),('lift','Freewind Post lift',170,(-5382.5,-2489.4,89),(-5382.5,-2489.4,-40.5)),
 ('lift','Thunder Bluff lift',140,(-1286.2,189.7,130),(-1286.2,189.7,68.6)),('lift','Thunder Bluff lift',140,(-1308.4,185.3,130),(-1308.4,185.3,68.6)),
 ('lift','Thunder Bluff lift',140,(-1028,-28.4,140.5),(-1028,-28.4,69)),('lift','Thunder Bluff lift',140,(-1037.3,-49.2,140.5),(-1037.3,-49.2,69)),
 ('portal',"Rut'theran portal",60,(9946.25,2613,1316.5),(8785.8,967,30.2)),
 ('gap','',32,(6211,-1100,368),(6219.3,-1085.4,368))], # a Felwood cave the model closes
 0:[('lift','Undercity lift',150,(1597,282.5,55.2),(1596.2,291.8,-43)),('lift','Undercity lift',150,(1554,240.8,55.2),(1544.2,240.8,-43)),('lift','Undercity lift',150,(1595.3,198,55.2),(1595.3,188.6,-43)),
 ('lift','Gnomeregan lift',170,(-5174,650,390),(-5164.4,649.5,248)),('portal','Wizard\'s Sanctum portal',30,(-9014.9,873.3,148.6),(-9017.5,885.9,29.6))],2991:[]}[m]
if __name__=='__main__':
    t=time.time(); J=conn.load(m); n=L.joinall(); r=np.load(f'roots{m}f.npy'); S=np.bincount(r); big=int(S.argmax())
    sr=np.load(f'sr{m}.npy') if m<2 else np.zeros(0,'i8')
    u=[int(a) for a in np.unique(sr[sr>=0]) if S[a]>=40]; 
    if big not in u: u.append(big)
    links=[(k,l,c,G(*a),G(*b)) for k,l,c,a,b in HAND]; o=np.zeros(6,'i4')
    for a in u:
        if a!=big and S[a]<300000:
            g=L.gap(a,big,7,35,p(o))
            if g<0 and (sr==a).sum()>=20: g=L.gap(a,big,20,40,p(o)) # Jaedenar: a door the model closes
            if g<0 and (sr==a).sum()>=20: g=L.gap(a,big,7,120,p(o)) # Blackfathom's stairs, which the model leaves out
            if g>=0: 
                links.append(('gap','',max(3,g//5),tuple(int(v) for v in o[:3]),tuple(int(v) for v in o[3:])))
    print(len(u),'keep; links',len(links),time.time()-t,flush=True)
    k=np.array(u,'u4'); L.setkeep(p(k),len(k)); L.ocean(18); st=np.zeros(5,'i8'); L.build(p(st))
    for it in range(1):
        r2=np.zeros(n,'u4'); L.roots2(p(r2)); S2=np.bincount(r2); good={int(S2.argmax())}
        if m<2:
            A=np.load('spawn.npy'); A=A[A[:,2]==m]
            for a,s in zip(A,sr):
                if s>=0: good.add(L.where(*G(a[3],a[4],a[5])))
            for l in links: good.add(L.where(*l[3])); good.add(L.where(*l[4]))
        good.discard(-1); good=[g for g in good if S2[g]>=30]; k=np.array(sorted(good),'u4'); L.rekeep(p(k),len(k)); L.build(p(st))
    print('had kept seams sheets sheetarea',st.tolist(),time.time()-t,flush=True)
    lk=np.array([v for l in links for v in (*l[3],*l[4])] or [0],'i4'); ng=L.gates(p(lk),len(links)); print('gates',ng,time.time()-t,flush=True)
    sz=L.graph(); b=np.zeros(sz,'u1'); L.take(p(b)); gz=zlib.compress(b.tobytes(),9); print('graph',sz,len(gz))
    tiles={}; tot=0; raw=0
    for _,x,y in J:
        sz=L.tileblob(x,y); b=np.zeros(sz,'u1'); L.take(p(b)); 
        if not b[:262144].any() and sz<262160: continue
        z=zlib.compress(b.tobytes(),9); tiles[y*64+x]=z; tot+=len(z); raw=max(raw,sz)
    print('tiles',len(tiles),tot,'largest raw',raw,time.time()-t)
    pts=[]
    if m<2:
        import itertools; B=np.load('spawn.npy'); B=B[B[:,2]==m][:,3:6]; go=pickle.load(open('go.pkl','rb'))[1]; B=np.concatenate([B,np.array([q[2:5] for q in go if q[1]==m],float)])
        o5=np.zeros(5,'i4'); best=int(S2.argmax())
        for a in B: pts.append((a[0],a[1],a[2],*(o5.tolist() if L.spot(*G(*a),p(o5)) else (0,0,-1,0,-1))))
        print('spots',len(pts),'off',sum(q[5]<0 for q in pts),'other storey',sum(q[5]!=q[7] for q in pts))
    pickle.dump(dict(map=m,pts=pts,ng=ng,links=links,graph=gz,tiles=tiles),open(f'map{m}.pkl','wb'))
