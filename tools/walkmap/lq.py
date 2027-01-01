import casc,db2
C=casc.Casc()
R,S,I=db2.read(C.file(1371380)) # LiquidType
for k,v in sorted(R.items()): print(k,S(k,0),v[2:8],v[-5:])
