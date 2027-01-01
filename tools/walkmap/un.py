import sys; m=int(sys.argv[1]); sys.argv=['x',str(m),'fixed']
import numpy as np,pickle,re,collections
CS=1600/3/512
P=pickle.load(open(f'map{m}.pkl','rb')); L=P['links']
print(len(L),'links')
for l in L:
    if l[0]=='gap': print('gap N%.0f W%.0f z%.1f -> %d,%d z%.1f cost %d'%(17066.67-l[3][1]*CS,17066.67-l[3][0]*CS,l[3][2]/10,l[4][0]-l[3][0],l[4][1]-l[3][1],l[4][2]/10,l[2]))
