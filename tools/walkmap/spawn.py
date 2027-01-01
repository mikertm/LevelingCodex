import gzip,re,numpy as np,os,sys
s=gzip.open('/tmp/ref/db.gz','rt',errors='replace').read()
i=s.index('INSERT INTO `creature` VALUES'); e=s.index('UNLOCK TABLES',i)
A=np.array([tuple(map(float,m)) for m in re.findall(r'\((\d+),(\d+),(\d+),\d+,(-?[\d.e-]+),(-?[\d.e-]+),(-?[\d.e-]+),',s[i:e])])
np.save('spawn.npy',A); print(A.shape)
