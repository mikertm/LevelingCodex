import casc,db2,struct,pickle,zlib,os,sys,time
import numpy as np
C=casc.Casc(); os.makedirs('out',exist_ok=True)
def dump(n,o): open(f'out/{n}','wb').write(zlib.compress(pickle.dumps(o,4),6))
WDT={0:775971,1:782779,2991:7198644}
wm=set(); m2=set(); miss=[]
def adt(ids,i2):
    r={}
    d=C.file(ids[0])
    if d is None: miss.append(ids[0]); return None
    H=np.zeros((256,145),'f4'); P=np.zeros((256,3),'f4'); ho=np.zeros(256,'u8'); ar=np.zeros(256,'u4'); n=0; fl=np.zeros(256,'u4')
    for t,b,_ in casc.chunks(d):
        if t=='MCNK':
            f,ix,iy=struct.unpack_from('<III',b,0); k=iy*16+ix
            fl[k]=f; ar[k]=struct.unpack_from('<I',b,0x34)[0]; P[k]=struct.unpack_from('<3f',b,0x68)
            if f&0x10000: ho[k]=struct.unpack_from('<Q',b,0x14)[0]
            else:
                lo=struct.unpack_from('<H',b,0x3c)[0]; v=0
                for y in range(4):
                    for x in range(4):
                        if lo>>(y*4+x)&1: v|=(3<<(x*2)|3<<(x*2+8))<<(y*16)
                ho[k]=v
            for s,q,_ in casc.chunks(b[128:]):
                if s=='MCVT': H[k]=np.frombuffer(q[:580],'f4')
            n+=1
        elif t=='MH2O': r['w']=b
    r.update(H=H,P=P,ho=ho,ar=ar,fl=fl,n=n)
    W=[];M=[]
    o=C.file(ids[1]) if ids[1] else None
    if ids[1] and o is None: miss.append(ids[1])
    for t,b,_ in casc.chunks(o or b''):
        if t=='MDDF':
            for i in range(0,len(b)-35,36):
                e=struct.unpack_from('<II6fHH',b,i); M.append(e)
                if not e[9]&0x40: print('noid M',e)
                m2.add(e[0])
        elif t=='MODF':
            for i in range(0,len(b)-63,64):
                e=struct.unpack_from('<II12fHHHH',b,i); W.append(e)
                if not e[14]&8: print('noid W',e)
                wm.add(e[0])
        elif t in('MWDR','MWDS'): r[t]=b
    r['W']=W; r['M']=M
    # textures
    x=C.file(ids[3]) if ids[3] else None
    if x:
        T={'L':[None]*256,'A':[None]*256}; k=0
        for t,b,_ in casc.chunks(x):
            if t=='MDID': T['D']=b
            elif t=='MCNK':
                for s,q,_ in casc.chunks(b):
                    if s=='MCLY': T['L'][k]=q
                    if s=='MCAL': T['A'][k]=q
                k+=1
        r['T']=T
    if i2: r['i2']=i2
    return r
def wmo(f):
    d=C.file(f)
    if d is None: miss.append(f); return None
    r={}; g=[]
    for t,b,_ in casc.chunks(d):
        if t in('MOHD','MODS','MODI','MODD','MOGI','MODN','MOMT'): r[t]=b
        if t=='GFID': g=struct.unpack(f'<{len(b)//4}I',b)
    n=struct.unpack_from('<I',r['MOHD'],4)[0]
    G=[]
    if 'MODI' in r:
        m2.update(x for x in struct.unpack(f"<{len(r['MODI'])//4}I",r['MODI']) if x)
    for q in g[:n]:
        d=C.file(q)
        if d is None: miss.append(q); continue
        for t,b,_ in casc.chunks(d):
            if t!='MOGP': continue
            e={'h':b[:68]}
            for s,c,_ in casc.chunks(b[68:]):
                if s=='MOVT': e['v']=np.frombuffer(c,'f4').reshape(-1,3)
                elif s=='MOVI': e['i']=np.frombuffer(c,'u2').reshape(-1,3)
                elif s=='MOVX': e['i']=np.frombuffer(c,'u4').reshape(-1,3)
                elif s=='MOPY': e['p']=np.frombuffer(c,'u1').reshape(-1,2)[:,0].astype('u2')
                elif s=='MPY2': e['p']=np.frombuffer(c,'u2').reshape(-1,2)[:,0]
                elif s=='MLIQ': e['l']=c
            if 'i' in e and 'p' in e:
                p=e['p']; k=((p&8)!=0)|(((p&0x20)!=0)&((p&4)==0)); e['i']=e['i'][k[:len(e['i'])]]; del e['p']
            G.append(e)
    r['G']=G; return r
def mdl(f):
    d=C.file(f)
    if d is None: miss.append(f); return None
    if d[:4]==b'MD21': d=d[8:]
    if d[:4]!=b'MD20': return None
    n,o,nv,ov=struct.unpack_from('<4I',d,0xD8)
    if not n or not nv: return None
    return np.frombuffer(d,'f4',nv*3,ov).reshape(-1,3).copy(),np.frombuffer(d,'u2',n,o).reshape(-1,3).copy()
t0=time.time(); part=int(sys.argv[2]) if len(sys.argv)>2 else 0; LIM=160
def late(): return time.time()-t0>LIM
def tiles():
    for m,w in WDT.items():
        d={a:b for a,b,_ in casc.chunks(C.file(w))}
        X=struct.unpack('<32768I',d['MAID'])
        for i in range(4096):
            if X[8*i]: yield f'a{m}_{i%64}_{i//64}',X[8*i:8*i+8]
def need(fn): return not os.path.exists('out/'+fn)
if sys.argv[1]=='a':
    L=list(tiles())
    for k,(fn,x) in enumerate(L):
        if k%4!=part or not need('d'+fn): continue
        if late(): print('more'); break
        wm.clear(); m2.clear(); a=adt(x,None)
        if a: dump(fn,a)
        else: print('missing',fn)
        dump('d'+fn,(set(wm),set(m2)))
    else: print('ALL')
elif sys.argv[1]=='w':
    for fn,x in tiles():
        a,b=pickle.loads(zlib.decompress(open('out/d'+fn,'rb').read())); wm|=a
    for k,f in enumerate(sorted(wm)):
        if k%4!=part or not need(f'dw{f}'): continue
        if late(): print('more'); break
        m2.clear(); a=wmo(f)
        if a: dump(f'w{f}',a)
        else: print('missing',f)
        dump(f'dw{f}',set(m2))
    else: print('ALL',len(wm))
else:
    for fn in os.listdir('out'):
        if fn[:2]=='da': m2|=pickle.loads(zlib.decompress(open('out/'+fn,'rb').read()))[1]
        if fn[:2]=='dw': m2|=pickle.loads(zlib.decompress(open('out/'+fn,'rb').read()))
    MM={f:mdl(f) for f in sorted(m2)}
    dump('m2',{k:v for k,v in MM.items() if v}); print('m2',len(MM),sum(1 for v in MM.values() if v))
print('miss',len(miss),miss[:10],time.time()-t0)
