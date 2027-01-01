import os,pickle,zlib,struct,sys,time
import numpy as np
ROAD=set(map(int,"""186765 186766 186801 186802 186810 186811 186838 186839 186882 186883 186917 186918 186938 186939 186961 186962 186974 186975 187034 187035 187045 187046 187049 187065 187066 187071 187072 187073 187074 187099 187100 187101 187102 187103 187104 187105 187106 187107 187108 187109 188477 188478 188507 188508 188541 188542 188565 188566 188583 188584 188585 188586 188587 188588 188597 188598 188609 188610 188611 188634 188664 188665 188697 188726 188727 188762 188763 188766 188795 188796 188817 188818 188853 188854 188910 188911 188935 188936 188963 188964 188965 188981 188982 189025 189026 189060 189061 189070 189071 242678 242680 242688 250462 251625 251667 304622 304623 304639 304640 304662 304663 304664 304665 316180 316181 316182 316183 317813 317814 321676 321677 321703 321704 329440 329441 342680 365791 365792 397421 397422 187230 187231""".split()))
part=int(sys.argv[1]); used={}
def alpha(L,A,i):
    t,f,o,_=struct.unpack_from('<4I',L,i)
    if f&0x200:
        out=bytearray(); p=o
        while len(out)<4096 and p<len(A):
            c=A[p]; p+=1; n=c&127
            if c&128: out+=bytes([A[p]])*n; p+=1
            else: out+=A[p:p+n]; p+=n
        b=np.frombuffer(bytes(out[:4096]).ljust(4096,b'\0'),'u1')
    else: b=np.frombuffer(A[o:o+4096].ljust(4096,b'\0'),'u1')
    return b.reshape(64,64).astype('f4')/255
for k,f in enumerate(sorted(x for x in os.listdir('out') if x[0]=='a')):
    if k%4!=part or os.path.exists('slim/'+f): continue
    a=pickle.loads(zlib.decompress(open('out/'+f,'rb').read())); t=a.pop('T',None); R=np.zeros((512,512),bool)
    if t:
        D=struct.unpack(f"<{len(t['D'])//4}I",t['D'])
        for c in range(256):
            L=t['L'][c]; A=t['A'][c] or b''
            if not L: continue
            ids=[D[struct.unpack_from('<I',L,i)[0]] for i in range(0,len(L),16)]
            if not any(x in ROAD for x in ids): continue
            W=[None]+[alpha(L,A,i) for i in range(16,len(L),16)]
            W[0]=np.clip(1-sum(W[1:],np.zeros((64,64),'f4')),0,1)
            r=sum((w for w,x in zip(W,ids) if x in ROAD),np.zeros((64,64),'f4'))
            y,x=divmod(c,16); R[y*32:y*32+32,x*32:x*32+32]=r.reshape(32,2,32,2).mean((1,3))>0.45
    a['R']=np.packbits(R)
    open('slim/'+f+'.t','wb').write(zlib.compress(pickle.dumps(a,4),6)); os.rename('slim/'+f+'.t','slim/'+f)
