import struct
def read(d):
    """rows {id:[col...]} (arrays as tuples; ints raw u32), plus string getter"""
    assert d[:4]==b'WDC5'
    p=4+4+128
    rc,fc,rs,sts,th,lh,mn,mx,loc=struct.unpack_from('<9I',d,p); p+=36
    flags,idx=struct.unpack_from('<HH',d,p); p+=4
    tfc,bpo,lcc,fsi,cds,pds,sc=struct.unpack_from('<7I',d,p); p+=28
    secs=[struct.unpack_from('<Q8I',d,p+40*i) for i in range(sc)]; p+=40*sc
    p+=4*tfc
    fs=[struct.unpack_from('<HHIIIII',d,p+24*i) for i in range(fsi//24)]; p+=fsi
    pal=d[p:p+pds]; p+=pds; com=d[p:p+cds]; p+=cds
    po=co=0; info=[]
    for f in fs:
        o,sz,ads,t,a,b,c=f; e=None
        if t==2: e={struct.unpack_from('<I',com,co+8*i)[0]:struct.unpack_from('<I',com,co+8*i+4)[0] for i in range(ads//8)}; co+=ads
        if t in(3,4): e=(po,ads); po+=ads
        info.append((o,sz,t,a,b,c,e))
    rows={}; strs=b''; rel={}
    allrc=rc; recbase=0
    for s in secs:
        key,off,n,ss,ore,ils,rds,omc,ctc=s
        if flags&1: raise Exception('sparse')
        rb=off; sb=rb+n*rs; ib=sb+ss
        ids=struct.unpack_from(f'<{ils//4}I',d,ib) if ils else None
        cb=ib+ils; rdb=cb+ctc*8+omc*6
        rl={}
        if rds:
            cnt=struct.unpack_from('<I',d,rdb)[0]
            for i in range(cnt):
                v,ri=struct.unpack_from('<II',d,rdb+12+8*i); rl[ri]=v
        for i in range(n):
            r=d[rb+i*rs:rb+i*rs+rs]; big=int.from_bytes(r,'little'); row=[]; 
            rid=ids[i] if ids else None
            for o,sz,t,a,b,c,e in info:
                v=(big>>o)&((1<<sz)-1)
                if t==0:
                    if sz>32: v=tuple((v>>(32*k))&0xffffffff for k in range(sz//32))
                elif t==2: v=('c',e,a)
                elif t==3: v=struct.unpack_from('<I',pal,e[0]+4*v)[0]
                elif t==4: v=struct.unpack_from(f'<{c}I',pal,e[0]+4*v*c)
                row.append(v)
            if rid is None: rid=row[idx]
            row=[ (v[1].get(rid,v[2]) if isinstance(v,tuple) and v and v[0]=='c' else v) for v in row]
            # strings: absolute = field pos + value
            def st(col,row=row,i=i):
                o=info[col][0]//8; v=row[col]
                if isinstance(v,tuple): v=v[0]
                q=recbase*0+ (i+recbase)*rs+o+v-allrc*rs   # offset in whole string table
                return q
            row.append(rl.get(i)); rows[rid]=(row,(i+recbase)*rs)
        for i in range(ctc):
            new,src=struct.unpack_from('<II',d,cb+8*i)
            if src in rows: rows[new]=rows[src]
        strs+=d[sb:sb+ss]; recbase+=n
    def S(rid,col):
        row,base=rows[rid]; v=row[col]
        if isinstance(v,tuple): v=v[0]
        if not v: return ''
        q=base+info[col][0]//8+v-allrc*rs
        e=strs.find(b'\0',q); return strs[q:e].decode('utf8','replace')
    return {k:v[0] for k,v in rows.items()},S,info
