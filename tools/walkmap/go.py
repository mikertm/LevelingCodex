import gzip,re
s=gzip.open('/tmp/ref/db.gz','rt',errors='replace').read()
def rows(t):
    i=0
    while True:
        i=s.find(f'INSERT INTO `{t}` VALUES',i)
        if i<0: return
        e=s.find(';\n',i); yield s[i:e]; i=e
T={}
for b in rows('gameobject_template'):
    for m in re.finditer(r"\((\d+),(\d+),(\d+),'((?:[^'\\]|\\.)*)'",b): T[int(m[1])]=(int(m[2]),m[4])
G=[]
for b in rows('gameobject'):
    for m in re.finditer(r"\((\d+),(\d+),(\d+),(-?\d+),(-?[\d.]+),(-?[\d.]+),(-?[\d.]+),",b): G.append((int(m[2]),int(m[3]),*[float(m[i]) for i in(5,6,7)]))
print(len(T),len(G))
import pickle; pickle.dump((T,G),open('go.pkl','wb'))
for e,mp,x,y,z in G:
    t=T.get(e,(0,''))
    if mp in(0,1) and (t[0]==11 or re.search('lift|elevator|portal|Portal|telep',t[1],re.I)): print(mp,e,t,x,y,z)
i=s.find('CREATE TABLE `areatrigger_teleport`'); print(s[i:i+900])
for b in rows('areatrigger_teleport'): print('\n'.join(x for x in re.findall(r"\(\d+,'[^)]*\)",b) )[:9000])
