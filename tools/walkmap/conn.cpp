// Floors of one map joined by what a player can walk, step or swim between.
#include <cstdint>
#include <cstdlib>
#include <cmath>
#include <vector>
#include <algorithm>
#include <cstring>
using namespace std;
static const int N=512;
struct Tile{bool on=false; vector<uint32_t> st; vector<int16_t> z,c,b; vector<uint8_t> f; uint32_t base=0;};
static Tile T[64][64]; static vector<uint32_t> par; static uint32_t tot;
static uint32_t find(uint32_t a){while(par[a]!=a){par[a]=par[par[a]];a=par[a];}return a;}
extern "C" void reset(){for(auto&r:T)for(auto&t:r)t=Tile();par.clear();tot=0;}
extern "C" void put(int x,int y,const uint8_t*cnt,const float*Z,const float*C,const uint8_t*F,const float*B,int n){
  Tile&t=T[y][x];t.on=true;t.st.resize(N*N+1);uint32_t s=0;for(int i=0;i<N*N;i++){t.st[i]=s;s+=cnt[i];}t.st[N*N]=s;
  t.z.resize(n);t.c.resize(n);t.f.assign(F,F+n);t.b.resize(n);for(int i=0;i<n;i++)t.b[i]=(int16_t)max(-32000.f,min(32000.f,B[i]*10));
  for(int i=0;i<n;i++){t.z[i]=(int16_t)max(-32000.f,min(32000.f,Z[i]*10));t.c[i]=(int16_t)max(-32000.f,min(32000.f,C[i]*10));}
  t.base=tot;tot+=n;}
static inline bool pass(const Tile&a,uint32_t i,const Tile&b,uint32_t j){
  if(((a.f[i]|b.f[j])&32)&&(a.f[i]&33)&&(b.f[j]&33)){ // diving: open water or a flooded cave beside a flooded cave
    int ta=a.f[i]&1?a.z[i]:a.c[i],tb=b.f[j]&1?b.z[j]:b.c[j]; if(min(ta,tb)-max(a.b[i],b.b[j])>=18)return true;}
  int dz=abs(a.z[i]-b.z[j]); uint8_t g=a.f[i]|b.f[j]; if(dz>(g&16?25:g&1?21:14))return false; if(g&16)return min(a.c[i],b.c[j])-max(a.z[i],b.z[j])>=8;
  return min(a.c[i],b.c[j])-max(a.z[i],b.z[j])>=18;}
extern "C" uint32_t joinall(){
  par.resize(tot);for(uint32_t i=0;i<tot;i++)par[i]=i;
  for(int ty=0;ty<64;ty++)for(int tx=0;tx<64;tx++){Tile&t=T[ty][tx];if(!t.on)continue;
    for(int y=0;y<N;y++)for(int x=0;x<N;x++){int c=y*N+x;
      for(int k=0;k<2;k++){int X=x+(k==0),Y=y+(k==1);Tile*u=&t;if(X==N){X=0;u=tx<63?&T[ty][tx+1]:nullptr;}if(Y==N){Y=0;u=ty<63?&T[ty+1][tx]:nullptr;}
        if(!u||!u->on)continue;int d=Y*N+X;
        for(uint32_t i=t.st[c];i<t.st[c+1];i++)for(uint32_t j=u->st[d];j<u->st[d+1];j++)if(pass(t,i,*u,j)){
          uint32_t a=find(t.base+i),b=find(u->base+j);if(a!=b){if(a<b)par[b]=a;else par[a]=b;}}}}}
  return tot;}
extern "C" void roots(uint32_t*out){for(uint32_t i=0;i<tot;i++)out[i]=find(i);}
extern "C" uint32_t baseof(int x,int y){return T[y][x].base;}
