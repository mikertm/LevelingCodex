// From joined floors to the walking map: one base sheet a tile, extra sheets for other storeys, seams between them.
#include "conn.cpp"
#include <deque>
#include <omp.h>
#include <cstdio>
#include <map>
#include <array>
#include <tuple>
struct Sheet{int x0,y0,x1,y1,n;};
struct Nav{vector<int16_t> rg; vector<uint8_t> cls; vector<Sheet> sh;};
static Nav V[64][64]; static vector<uint8_t> keep;
// per column floor of a neighbour, across tile borders
static inline Tile* nb(int&tx,int&ty,int&x,int&y){ if(x<0){tx--;x+=N;}else if(x>=N){tx++;x-=N;} if(y<0){ty--;y+=N;}else if(y>=N){ty++;y-=N;} if(tx<0||ty<0||tx>63||ty>63||!T[ty][tx].on)return nullptr; return &T[ty][tx];}
static const int DX[8]={1,0,-1,0,1,1,-1,-1},DY[8]={0,1,0,-1,1,-1,1,-1};
extern "C" void setkeep(const uint32_t*rt,int n){ vector<uint32_t> r(rt,rt+n); sort(r.begin(),r.end()); keep.assign(tot,0);
  for(uint32_t i=0;i<tot;i++)keep[i]=binary_search(r.begin(),r.end(),find(i)); }
// nearest pair of floors between two components: out a-tile.. ; returns cost*10 or -1
extern "C" int gap(uint32_t from,uint32_t to,int R,int maxdz,int*out){
  int best=1<<30; for(int ty=0;ty<64;ty++)for(int tx=0;tx<64;tx++){Tile&t=T[ty][tx];if(!t.on)continue;
    for(int y=0;y<N;y++)for(int x=0;x<N;x++)for(uint32_t i=t.st[y*N+x];i<t.st[y*N+x+1];i++)if(find(t.base+i)==from)
      for(int dy=-R;dy<=R;dy++)for(int dx=-R;dx<=R;dx++){if(!dx&&!dy)continue; /* one of two floors so close in one cell may be dropped later */ int ux=tx,uy=ty,X=x+dx,Y=y+dy;Tile*u=nb(ux,uy,X,Y);if(!u)continue;
        for(uint32_t j=u->st[Y*N+X];j<u->st[Y*N+X+1];j++){int dz=abs(t.z[i]-u->z[j]);if(dz>maxdz)continue; int c=(int)(10*sqrt(dx*dx+dy*dy))+3*max(0,dz-12); if(c<best&&find(u->base+j)==to){best=c;int v[6]={tx*N+x,ty*N+y,t.z[i],ux*N+X,uy*N+Y,u->z[j]};memcpy(out,v,24);}}}}
  return best==1<<30?-1:best;}
extern "C" void ocean(int blocks){ // open sea farther than blocks*16 cells from land is left out
  const int S=2048; vector<uint8_t> g(S*S,0),d;
  for(int ty=0;ty<64;ty++)for(int tx=0;tx<64;tx++){Tile&t=T[ty][tx];if(!t.on)continue;for(int c=0;c<N*N;c++)for(uint32_t i=t.st[c];i<t.st[c+1];i++)if(keep[t.base+i]&&!(t.f[i]&1))g[(ty*32+c/N/16)*S+tx*32+c%N/16]=1;}
  for(int p=0;p<blocks;p++){d=g;for(int y=1;y<S-1;y++)for(int x=1;x<S-1;x++)if(!g[y*S+x]&&(g[y*S+x-1]|g[y*S+x+1]|g[(y-1)*S+x]|g[(y+1)*S+x]))d[y*S+x]=1;g=d;}
  for(int ty=0;ty<64;ty++)for(int tx=0;tx<64;tx++){Tile&t=T[ty][tx];if(!t.on)continue;for(int c=0;c<N*N;c++)if(!g[(ty*32+c/N/16)*S+tx*32+c%N/16])for(uint32_t i=t.st[c];i<t.st[c+1];i++)keep[t.base+i]=0;}}
static void sheets(int tx,int ty){
  Tile&t=T[ty][tx];Nav&v=V[ty][tx];int n=t.z.size();v.rg.assign(n,-1);v.sh.clear(); if(!n)return;
  vector<int> cell(n);for(int c=0;c<N*N;c++)for(uint32_t i=t.st[c];i<t.st[c+1];i++)cell[i]=c;
  vector<int> own(N*N,-1); deque<int> Q;
  auto fits=[&](int i,int r,bool&occ){int c=cell[i],x=c%N,y=c/N; for(uint32_t k=t.st[c];k<t.st[c+1];k++)if(v.rg[k]==r){occ=true;return false;} occ=false;
    for(int k=0;k<4;k++){int X=x+DX[k],Y=y+DY[k];if(X<0||Y<0||X>=N||Y>=N)continue;int d=Y*N+X;for(uint32_t j=t.st[d];j<t.st[d+1];j++)if(v.rg[j]==r&&!pass(t,i,t,j))return false;} return true;};
  auto grow=[&](int s,int r){Q.clear();Q.push_back(s);v.rg[s]=r;int m=0;while(!Q.empty()){int i=Q.front();Q.pop_front();m++;int c=cell[i],x=c%N,y=c/N;
    for(int k=0;k<4;k++){int X=x+DX[k],Y=y+DY[k];if(X<0||Y<0||X>=N||Y>=N)continue;int d=Y*N+X;for(uint32_t j=t.st[d];j<t.st[d+1];j++)if(v.rg[j]==-1&&keep[t.base+j]&&pass(t,i,t,j)){bool o;if(fits(j,r,o)){v.rg[j]=r;Q.push_back(j);}}}}return m;};
  for(int p=0;p<2;p++)for(int i=0;i<n;i++)if(v.rg[i]==-1&&keep[t.base+i]&&(p||!(t.f[i]&12))){bool o;if(fits(i,0,o))grow(i,0);}
  v.sh.push_back({0,0,N-1,N-1,0});
  for(int i=0;i<n;i++)if(v.rg[i]==-1&&keep[t.base+i]){int r=v.sh.size();vector<int> me; int m=grow(i,r); Sheet s{N,N,-1,-1,m}; v.sh.push_back(s);}
  int R=v.sh.size(); vector<uint8_t> need(R,0);
  for(int i=0;i<n;i++){int r=v.rg[i];if(r<1)continue;int x=cell[i]%N,y=cell[i]/N;Sheet&s=v.sh[r];s.x0=min(s.x0,x);s.x1=max(s.x1,x);s.y0=min(s.y0,y);s.y1=max(s.y1,y);
    if(t.f[i]&16||x==0||y==0||x==N-1||y==N-1)need[r]|=1; bool near=false;
    for(int k=0;k<4&&!near;k++){int X=x+DX[k],Y=y+DY[k];if(X<0||Y<0||X>=N||Y>=N)continue;int d=Y*N+X;for(uint32_t j=t.st[d];j<t.st[d+1];j++)if(v.rg[j]==0&&pass(t,i,t,j)){near=true;break;}} if(!near)need[r]|=2;}
  vector<int> to(R,-1);to[0]=0;vector<Sheet> ns{v.sh[0]};for(int r=1;r<R;r++)if((need[r]&&v.sh[r].n>=(need[r]&1?2:8))||v.sh[r].n>=3){to[r]=ns.size();ns.push_back(v.sh[r]);}
  for(int i=0;i<n;i++)if(v.rg[i]>0)v.rg[i]=to[v.rg[i]]; v.sh=ns;}
static vector<uint32_t> P2; 
static uint32_t f2(uint32_t a){while(P2[a]!=a){P2[a]=P2[P2[a]];a=P2[a];}return a;}
// does floor i reach column (x+dx,y+dy) in the finished map? returns floor or -1 (same sheet first)
static int step(int tx,int ty,int x,int y,int i,int k,int&ux,int&uy){ux=tx;uy=ty;int X=x+DX[k],Y=y+DY[k];Tile*u=nb(ux,uy,X,Y);if(!u)return -1;Tile&t=T[ty][tx];Nav&v=V[ty][tx],&w=V[uy][ux];int b=-1;
  for(uint32_t j=u->st[Y*N+X];j<u->st[Y*N+X+1];j++)if(w.rg[j]>=0){ if(u==&t&&w.rg[j]==v.rg[i])return j; if(b<0&&pass(t,i,*u,j))b=j;} return b;}
extern "C" void build(long long*st){
  #pragma omp parallel for schedule(dynamic) collapse(2)
  for(int ty=0;ty<64;ty++)for(int tx=0;tx<64;tx++)if(T[ty][tx].on)sheets(tx,ty);
  P2.resize(tot);for(uint32_t i=0;i<tot;i++)P2[i]=i; long long seams=0,kept=0,had=0,ns=0,sa=0;
  for(int ty=0;ty<64;ty++)for(int tx=0;tx<64;tx++){Tile&t=T[ty][tx];if(!t.on)continue;Nav&v=V[ty][tx];v.cls.assign(t.z.size(),0);
    for(size_t k=1;k<v.sh.size();k++){ns++;sa+=(v.sh[k].x1-v.sh[k].x0+1)*(v.sh[k].y1-v.sh[k].y0+1);}
    for(int y=0;y<N;y++)for(int x=0;x<N;x++)for(uint32_t i=t.st[y*N+x];i<t.st[y*N+x+1];i++){had+=keep[t.base+i];if(v.rg[i]<0)continue;kept++;
      int ux,uy; int open=0; bool q[4]; for(int k=0;k<4;k++){int j=step(tx,ty,x,y,i,k,ux,uy);q[k]=j>=0;open+=q[k];if(j>=0){if(k<2){uint32_t a=f2(t.base+i),b=f2(T[uy][ux].base+j);if(a!=b)P2[max(a,b)]=min(a,b);} if(ux==tx&&uy==ty&&V[uy][ux].rg[j]!=v.rg[i])seams++;}}
      v.cls[i]=(t.f[i]&1?3:(t.f[i]&2?2:1))|(open<4?8:0);}}
  // the water's edge (4): getting in and out takes you off your mount, so a dip costs more than its width
  #pragma omp parallel for schedule(dynamic) collapse(2)
  for(int ty=0;ty<64;ty++)for(int tx=0;tx<64;tx++){Tile&t=T[ty][tx];if(!t.on)continue;Nav&v=V[ty][tx];
    for(int y=0;y<N;y++)for(int x=0;x<N;x++)for(uint32_t i=t.st[y*N+x];i<t.st[y*N+x+1];i++){if(v.rg[i]<0||!(t.f[i]&1))continue;
      for(int k=0;k<4;k++){int ux,uy;int j=step(tx,ty,x,y,i,k,ux,uy);if(j>=0&&!(T[uy][ux].f[j]&1)){v.cls[i]=(v.cls[i]&8)|4;break;}}}}
  st[0]=had;st[1]=kept;st[2]=seams;st[3]=ns;st[4]=sa;}
extern "C" void roots2(uint32_t*o){for(uint32_t i=0;i<tot;i++)o[i]=f2(i);}
extern "C" void getcls(int tx,int ty,int16_t*rg,uint8_t*cls){Nav&v=V[ty][tx];memcpy(rg,v.rg.data(),2*v.rg.size());memcpy(cls,v.cls.data(),v.cls.size());}
extern "C" int nsheets(int tx,int ty,int*o){Nav&v=V[ty][tx];for(size_t k=0;k<v.sh.size();k++)memcpy(o+5*k,&v.sh[k],20);return v.sh.size();}

// --- gates -----------------------------------------------------------------
static const int CL=128; 
static inline bool wetc(uint8_t c){return (c&7)==3||(c&7)==4;}
static inline int mult(uint8_t c){if((c&7)==4)return 160; int b=(c&7)==3?30:(c&7)==2?8:10; return c&8?b*3/2:b;} // tenths
struct Local{vector<int> d; vector<int> stamp; int cur=0; vector<vector<int>> bk; };
// cheapest way from one floor to the others inside one cluster; visits call f(floor, cost)
template<class F> static void spread(Local&L,int tx,int ty,int cx,int cy,int src,const vector<int>&cell,int maxc,F f){
  Tile&t=T[ty][tx];Nav&v=V[ty][tx]; if(L.d.size()<t.z.size()){L.d.resize(t.z.size());L.stamp.resize(t.z.size(),0);} if(L.bk.empty())L.bk.resize(512);
  int s=++L.cur; for(auto&b:L.bk)b.clear(); L.d[src]=0;L.stamp[src]=s;L.bk[0].push_back(src);int left=1;
  int bx=cx*CL,by=cy*CL; static thread_local vector<int> done; if(done.size()<t.z.size())done.resize(t.z.size(),0); static thread_local int dc=0; dc++;
  for(int c=0;left>0&&c<=maxc;c++){auto&B=L.bk[c&511];for(size_t q=0;q<B.size();q++){int i=B[q];left--;if(done[i]==dc||L.d[i]!=c)continue;done[i]=dc;f(i,c);
      int x=cell[i]%N,y=cell[i]/N; int st[4]; int ux,uy;
      auto rel=[&](int j,int len){int nc=c+len*mult(v.cls[i])/10;if(L.stamp[j]!=s||nc<L.d[j]){L.stamp[j]=s;L.d[j]=nc;L.bk[nc&511].push_back(j);left++;}};
      for(int k=0;k<4;k++){int X=x+DX[k],Y=y+DY[k];st[k]=-1;if(X<bx||Y<by||X>=bx+CL||Y>=by+CL)continue;st[k]=step(tx,ty,x,y,i,k,ux,uy);if(st[k]>=0)rel(st[k],10);}
      for(int k=4;k<8;k++){int a=DX[k]>0?0:2,b=DY[k]>0?1:3;if(st[a]<0||st[b]<0)continue;int X=x+DX[k],Y=y+DY[k];int j1=step(tx,ty,x+DX[a],y,st[a],b,ux,uy);if(j1<0)continue;int j2=step(tx,ty,x,y+DY[b],st[b],a,ux,uy);if(j1==j2)rel(j1,14);}
    }B.clear();}}
struct Gate{int tx,ty,k; int a,b; int ax,ay; int btx,bty; int w;}; // a: floor west/north side, b: other side
static vector<Gate> G; static vector<vector<int>> CN; static vector<vector<uint8_t>> CC; static vector<vector<int>> CELL;
static int cid(int tx,int ty,int x,int y){return ((ty*4+y/CL)<<8)|(tx*4+x/CL);}
struct Pt{int tx,ty,x,y,f;}; static vector<Pt> LP; // link ends, after the gates
static bool locate(int gx,int gy,int z,Pt&p){int b=1<<30;for(int r=0;r<=4&&b>60;r++)for(int dy=-r;dy<=r;dy++)for(int dx=-r;dx<=r;dx++){int X=gx+dx,Y=gy+dy,tx=X/N,ty=Y/N;if(!T[ty][tx].on)continue;Tile&t=T[ty][tx];int c=(Y%N)*N+X%N;for(uint32_t i=t.st[c];i<t.st[c+1];i++)if(V[ty][tx].rg[i]>=0){int e=abs(t.z[i]-z)+5*(abs(dx)+abs(dy));if(e<b){b=e;p={tx,ty,X%N,Y%N,(int)i};}}}return b<80;}
extern "C" int gates(const int*lk,int nl){ // lk: gx gy z10 gx gy z10 per link
  G.clear();LP.clear();CELL.assign(4096,{});
  #pragma omp parallel for schedule(dynamic)
  for(int q=0;q<4096;q++){Tile&t=T[q>>6][q&63];if(!t.on)continue;CELL[q].resize(t.z.size());for(int c=0;c<N*N;c++)for(uint32_t i=t.st[c];i<t.st[c+1];i++)CELL[q][i]=c;}
  #pragma omp parallel
  {Local LA,LB;vector<Gate> mine;
  #pragma omp for schedule(dynamic)
  for(int q=0;q<4096;q++){int ty=q>>6,tx=q&63;Tile&t=T[ty][tx];if(!t.on)continue;Nav&v=V[ty][tx];
    for(int k=0;k<2;k++)for(int e=CL-1;e<N;e+=CL)for(int c0=0;c0<N;c0+=CL){ // border e, span c0..c0+CL
      vector<Gate> cand; map<pair<int,int>,array<int,4>> run; // (sheetA,sheetB)->start,last,fa,fb
      vector<vector<array<int,2>>> line(CL);
      auto wet=[&](int a,int b,int u){return wetc(v.cls[a])||wetc(V[u>>6][u&63].cls[b]);}; // a gate of its own for the bank beside the water
      auto flush=[&](vector<array<int,4>>&r){ if(r.empty())return; int n=r.size(),p=max(1,(n+20)/40); for(int s=0;s<p;s++){auto&m=r[(2*s+1)*n/(2*p)];Gate g;g.tx=tx;g.ty=ty;g.k=k;g.a=m[1];g.b=m[2];g.ax=k?m[0]:e;g.ay=k?e:m[0];g.btx=m[3]&63;g.bty=m[3]>>6;g.w=n/p+(wet(m[1],m[2],m[3])?0:CL);cand.push_back(g);} r.clear();};
      map<pair<int,int>,vector<array<int,4>>> rs;
      for(int o=0;o<CL;o++){int x=k?c0+o:e,y=k?e:c0+o;for(uint32_t i=t.st[y*N+x];i<t.st[y*N+x+1];i++){if(v.rg[i]<0)continue;int ux,uy;int j=step(tx,ty,x,y,i,k,ux,uy);if(j<0)continue;auto key=make_pair((int)v.rg[i],(int)V[uy][ux].rg[j]);auto&r=rs[key];if(!r.empty()&&(r.back()[0]!=(k?x:y)-1||wet(r.back()[1],r.back()[2],r.back()[3])!=wet(i,j,uy*64+ux)))flush(r);r.push_back({k?x:y,(int)i,j,uy*64+ux});}}
      for(auto&p:rs)flush(p.second);
      stable_sort(cand.begin(),cand.end(),[](const Gate&a,const Gate&b){return a.w>b.w;}); vector<Gate> ok;
      for(auto&g:cand){bool dup=false; vector<int> near;for(size_t h=0;h<ok.size();h++){int d=abs(g.ax-ok[h].ax)+abs(g.ay-ok[h].ay);if(d<=28)near.push_back(h);}
        if(!near.empty()){map<int,int> da,db; spread(LA,tx,ty,g.ax/CL,g.ay/CL,g.a,CELL[q],900,[&](int i,int c){for(int h:near)if(ok[h].a==i)da[h]=c;});
          int bx=CELL[g.bty*64+g.btx][g.b]; spread(LB,g.btx,g.bty,(bx%N)/CL,(bx/N)/CL,g.b,CELL[g.bty*64+g.btx],900,[&](int i,int c){for(int h:near)if(ok[h].b==i)db[h]=c;});
          double far=wet(g.a,g.b,g.bty*64+g.btx)?3:1.6; // one swims no faster to a gate further on
          for(int h:near){int d=10*(abs(g.ax-ok[h].ax)+abs(g.ay-ok[h].ay));if(da.count(h)&&db.count(h)&&da[h]<=d*far+60&&db[h]<=d*far+60)dup=true;}}
        if(!dup)ok.push_back(g);}
      mine.insert(mine.end(),ok.begin(),ok.end());}}
  #pragma omp critical
  G.insert(G.end(),mine.begin(),mine.end());}
  sort(G.begin(),G.end(),[](const Gate&a,const Gate&b){return tie(a.ty,a.tx,a.ay,a.ax,a.k,a.a)<tie(b.ty,b.tx,b.ay,b.ax,b.k,b.a);});
  for(int l=0;l<2*nl;l++){Pt p;if(!locate(lk[3*l],lk[3*l+1],lk[3*l+2],p)){printf("link end %d not on a floor: %d %d %d\n",l,lk[3*l],lk[3*l+1],lk[3*l+2]);p={0,0,0,0,-1};}LP.push_back(p);}
  CN.assign(65536,{});for(size_t i=0;i<G.size();i++){auto&g=G[i];CN[cid(g.tx,g.ty,g.ax,g.ay)].push_back(i);int b=CELL[g.bty*64+g.btx][g.b];CN[cid(g.btx,g.bty,b%N,b/N)].push_back(i);}
  for(size_t i=0;i<LP.size();i++)if(LP[i].f>=0)CN[cid(LP[i].tx,LP[i].ty,LP[i].x,LP[i].y)].push_back(G.size()+i);
  CC.assign(65536,{});
  #pragma omp parallel
  {Local L;
  #pragma omp for schedule(dynamic)
  for(int c=0;c<65536;c++){auto&ns=CN[c];int n=ns.size();if(n<1)continue;int tx=(c&255)/4,ty=(c>>8)/4,cx=(c&255)%4,cy=(c>>8)%4; vector<int> f(n);
    for(int i=0;i<n;i++){int id=ns[i];if(id>=(int)G.size())f[i]=LP[id-G.size()].f;else{auto&g=G[id];f[i]=cid(g.tx,g.ty,g.ax,g.ay)==c?g.a:g.b;}}
    map<int,vector<int>> at;for(int i=0;i<n;i++)at[f[i]].push_back(i); auto&M=CC[c];M.assign(n*(n-1)/2,255);auto&cell=CELL[ty*64+tx];
    for(int i=0;i<n-1;i++)spread(L,tx,ty,cx,cy,f[i],cell,1<<20,[&](int j,int cost){auto it=at.find(j);if(it==at.end())return;for(int h:it->second)if(h>i){
        int dx=abs(cell[j]%N-cell[f[i]]%N),dy=abs(cell[j]/N-cell[f[i]]/N);int oct=10*max(dx,dy)+4*min(dx,dy); int d=(int)lround((cost-oct*0.8)/20.0);M[i*(2*n-i-1)/2+h-i-1]=max(0,min(254,d));}});}}
  return G.size();}
static void w16(vector<uint8_t>&o,int v){o.push_back(v>>8&255);o.push_back(v&255);} static void w24(vector<uint8_t>&o,int v){o.push_back(v>>16&255);w16(o,v&65535);}
static vector<uint8_t> OUT;
extern "C" int graph(){OUT.clear();auto&o=OUT;w24(o,G.size()+LP.size());
  auto sh=[&](int tx,int ty,int f){return V[ty][tx].rg[f];};
  for(auto&g:G){w16(o,g.tx*N+g.ax);w16(o,g.ty*N+g.ay);o.push_back(g.k);w16(o,sh(g.tx,g.ty,g.a));w16(o,sh(g.btx,g.bty,g.b));}
  for(auto&p:LP){w16(o,p.tx*N+p.x);w16(o,p.ty*N+p.y);o.push_back(p.f<0?3:2);w16(o,p.f<0?0:sh(p.tx,p.ty,p.f));w16(o,0);}
  size_t idx=o.size();o.resize(idx+65536*3);int base=o.size();
  for(int c=0;c<65536;c++){if(CN[c].empty())continue;int off=o.size()-base+1;o[idx+3*c]=off>>16;o[idx+3*c+1]=off>>8;o[idx+3*c+2]=off;w16(o,CN[c].size());for(int i:CN[c])w24(o,i);o.insert(o.end(),CC[c].begin(),CC[c].end());}
  return o.size();}
extern "C" int tileblob(int tx,int ty){OUT.clear();auto&o=OUT;Tile&t=T[ty][tx];Nav&v=V[ty][tx];auto&cell=CELL[ty*64+tx];if(v.sh.empty())v.sh.push_back({0,0,N-1,N-1,0});int R=v.sh.size();vector<size_t> at(R);o.assign(N*N,0);at[0]=0;w16(o,R-1);
  for(int r=1;r<R;r++){auto&s=v.sh[r];w16(o,s.x0);w16(o,s.y0);w16(o,s.x1-s.x0+1);w16(o,s.y1-s.y0+1);at[r]=o.size();o.resize(o.size()+(s.x1-s.x0+1)*(s.y1-s.y0+1),0);}
  struct Rec{int r,c,k,to;};vector<Rec> rec; auto pos=[&](int i){auto&s=v.sh[v.rg[i]];int x=cell[i]%N,y=cell[i]/N;return at[v.rg[i]]+(y-s.y0)*(s.x1-s.x0+1)+x-s.x0;};
  for(size_t i=0;i<t.z.size();i++)if(v.rg[i]>=0){o[pos(i)]=(v.cls[i]&7)|(t.f[i]&4?8:0);}
  for(size_t i=0;i<t.z.size();i++)if(v.rg[i]>=0){int x=cell[i]%N,y=cell[i]/N;for(int k=0;k<4;k++){int ux,uy;int j=step(tx,ty,x,y,i,k,ux,uy);int X=x+DX[k],Y=y+DY[k];bool in=X>=0&&Y>=0&&X<N&&Y<N;
      int want=-1; // what the plain rule would give: the same sheet inside the tile, the base sheet across a border
      if(!in){int a=tx,b=ty;Tile*u=nb(a,b,X,Y);if(u)for(uint32_t q=u->st[Y*N+X];q<u->st[Y*N+X+1];q++)if(V[b][a].rg[q]==0)want=0;}
      int got=j<0?-1:V[uy][ux].rg[j]; if(in){ if(got<0||got==v.rg[i])continue; } else if(got==want)continue;
      rec.push_back({v.rg[i],cell[i],k,got<0?65535:got});o[pos(i)]|=16;}}
  sort(rec.begin(),rec.end(),[](const Rec&a,const Rec&b){return tie(a.r,a.c,a.k)<tie(b.r,b.c,b.k);}); w24(o,rec.size()); for(auto&r:rec){w16(o,r.r);w24(o,r.c);o.push_back(r.k);w16(o,r.to);}
  return o.size();}
extern "C" void take(uint8_t*o){memcpy(o,OUT.data(),OUT.size());}
extern "C" void zs(int tx,int ty,int16_t*o){Tile&t=T[ty][tx];memcpy(o,t.z.data(),2*t.z.size());}
extern "C" void rekeep(const uint32_t*rt,int n){vector<uint32_t> r(rt,rt+n);sort(r.begin(),r.end());for(uint32_t i=0;i<tot;i++)if(keep[i])keep[i]=V[0][0].rg.size()>=0&&binary_search(r.begin(),r.end(),f2(i));}
extern "C" int where(int gx,int gy,int z){Pt p;if(!locate(gx,gy,z,p))return -1;return f2(T[p.ty][p.tx].base+p.f);}
extern "C" int spot(int gx,int gy,int z,int*o){Pt p;if(!locate(gx,gy,z,p))return 0;Tile&t=T[p.ty][p.tx];o[0]=p.tx*N+p.x;o[1]=p.ty*N+p.y;o[2]=V[p.ty][p.tx].rg[p.f];o[3]=f2(t.base+p.f);int b=-1;int c=p.y*N+p.x;for(uint32_t i=t.st[c];i<t.st[c+1];i++){int r=V[p.ty][p.tx].rg[i];if(r>=0&&(b<0||r<b))b=r;}o[4]=b;return 1;}
