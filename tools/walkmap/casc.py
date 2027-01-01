import os,struct,zlib,glob,mmap,re
D=os.environ.get('CASC',os.path.expanduser('~/mnt/Data'))
def cfg(h):
    r={}
    for l in open(f'{D}/config/{h[:2]}/{h[2:4]}/{h}',errors='replace'):
        if ' = ' in l: k,v=l.rstrip('\n').split(' = ',1); r[k]=v
    return r
def builds(prod='wowf'):
    out=[]
    for f in glob.glob(f'{D}/config/*/*/*'):
        c=cfg(os.path.basename(f))
        if c.get('build-product','').lower()==prod or c.get('build-uid')==prod: out.append((c.get('build-name'),c,os.path.getmtime(f)))
    return out
class Casc:
    def __init__(s,prod='wowf'):
        b=sorted(builds(prod),key=lambda x:int(re.sub(r'\D','',(re.search(r'(\d{5,})',x[0] or '') or ['0'])[0]) or 0))
        s.name,s.c,_=b[-1]
        s.idx={}
        for f in sorted(glob.glob(f'{D}/data/*.idx')):
            d=open(f,'rb').read()
            hs=struct.unpack_from('<I',d,0)[0]; p=(8+hs+15)&~15
            n=struct.unpack_from('<I',d,p)[0]; p+=8
            for i in range(p,p+n-17,18):
                hi=d[i+9]; lo=struct.unpack_from('>I',d,i+10)[0]
                s.idx[d[i:i+9]]=((hi<<2)|(lo>>30),lo&0x3fffffff,struct.unpack_from('<I',d,i+14)[0])
            q=(p+n+0xffff)&~0xffff
            while q+512<=len(d):
                any_=False
                for j in range(21):
                    e=d[q+j*24:q+j*24+24]
                    if e[:4]==b'\0\0\0\0': break
                    any_=True; k=e[4:13]
                    hi=e[13]; lo=struct.unpack_from('>I',e,14)[0]
                    if e[22]==0: s.idx[k]=((hi<<2)|(lo>>30),lo&0x3fffffff,struct.unpack_from('<I',e,18)[0])
                if not any_: break
                q+=512
        s.fh={}
        s.enc={}; s.load_enc(); s.load_root()
    def raw(s,ek):
        a,o,n=s.idx[ek[:9]]
        f=s.fh.get(a)
        if not f: f=s.fh[a]=open(f'{D}/data/data.{a:03d}','rb')
        f.seek(o+30); return f.read(n-30)
    def ek(s,ek):
        return blte(s.raw(ek))
    def load_enc(s):
        e=s.ek(bytes.fromhex(s.c['encoding'].split()[1]))
        assert e[:2]==b'EN'
        cp=struct.unpack_from('>H',e,5)[0]*1024; n=struct.unpack_from('>I',e,9)[0]; es=struct.unpack_from('>I',e,18)[0]
        p=22+es+n*32
        for i in range(n):
            q=p; end=p+cp
            while q<end and e[q]:
                k=e[q]; s.enc[e[q+6:q+22]]=e[q+22:q+38]; q+=22+16*k
            p=end
    def load_root(s):
        r=s.ek(s.enc[bytes.fromhex(s.c['root'])]); s.root={}
        v=0;p=0
        if r[:4] in(b'TSFM',b'MFST'):
            a,b=struct.unpack_from('<II',r,4)
            if a<100: v=b; p=a
            else: p=12; v=0
        while p<len(r):
            if v>=2:
                n,loc,f1,f2=struct.unpack_from('<IIII',r,p); f3=r[p+16]; p+=17; fl=f1|f2|(f3<<17)
            else:
                n,fl,loc=struct.unpack_from('<III',r,p); p+=12
            ds=struct.unpack_from(f'<{n}i',r,p); p+=4*n
            ks=p; p+=16*n
            if not fl&0x10000000: p+=8*n
            i=-1
            en=loc&2 or loc==0xffffffff
            for j,d in enumerate(ds):
                i+=d+1
                if en or i not in s.root: 
                    ck=r[ks+16*j:ks+16*j+16]
                    if i not in s.root or (en and not fl&0x80): s.root[i]=ck
    def file(s,fid):
        ck=s.root.get(fid)
        if ck is None: return None
        e=s.enc.get(ck)
        if e is None or e[:9] not in s.idx: return None
        return s.ek(e)
def blte(b):
    assert b[:4]==b'BLTE',b[:8]
    hs=struct.unpack_from('>I',b,4)[0]
    if hs==0: return chunk(b[8:])
    n=int.from_bytes(b[9:12],'big'); q=hs; o=[]
    for i in range(n):
        c,d=struct.unpack_from('>II',b,12+24*i); o.append(chunk(b[q:q+c],d)); q+=c
    return b''.join(o)
def chunk(c,d=0):
    t=c[:1]
    if t==b'N': return c[1:]
    if t==b'Z': return zlib.decompress(c[1:])
    if t==b'E': return b'\0'*d
    raise Exception(t)
def chunks(d,rev=True):
    p=0
    while p+8<=len(d):
        m=d[p:p+4]; n=struct.unpack_from('<I',d,p+4)[0]
        yield (m[::-1] if rev else m).decode('latin1'),d[p+8:p+8+n],p
        p+=8+n
