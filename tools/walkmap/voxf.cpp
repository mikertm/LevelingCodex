// Solid-span voxeliser: one 512x512 map tile, triangles in tile space (x east, y south, in cells; z yards).
#include <vector>
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstring>
using namespace std;
struct Sp{float lo,hi;uint8_t f;}; // f:1 walkable 2 indoor 4 object
static const int N=1024;
static const float TOL=0.6f;
static void add(vector<Sp>&c,Sp s){
  size_t i=0; while(i<c.size()&&c[i].hi<s.lo) i++;
  while(i<c.size()&&c[i].lo<=s.hi){
    Sp&o=c[i]; 
    if(fabsf(s.hi-o.hi)<=TOL){ uint8_t w=(s.f|o.f)&1; uint8_t rest=(s.hi>o.hi?s.f:o.f)&~1; s.f=rest|w; }
    else if(o.hi>s.hi) s.f=o.f;
    s.lo=min(s.lo,o.lo); s.hi=max(s.hi,o.hi); c.erase(c.begin()+i);
  }
  c.insert(c.begin()+i,s);
}
static int clip(const float*in,int n,float*out,int ax,float v,bool below){
  int m=0; for(int i=0;i<n;i++){const float*a=in+3*i,*b=in+3*((i+1)%n); float da=below?v-a[ax]:a[ax]-v,db=below?v-b[ax]:b[ax]-v;
    if(da>=0){memcpy(out+3*m,a,12);m++;}
    if((da>0&&db<0)||(da<0&&db>0)){float t=da/(da-db);for(int k=0;k<3;k++)out[3*m+k]=a[k]+(b[k]-a[k])*t;m++;}}
  return m;}
extern "C" int vox(const float*T,const uint8_t*F,int nt,const float*liq,const uint8_t*lk,const uint8_t*road,
   uint8_t*cnt,float*Z,float*CE,uint8_t*FL,float*BO,int cap){
  // liq per cell height (NaN none), lk 1 water 2 lava. out flags:1 water 2 road 4 indoor 8 object
  vector<vector<Sp>> col(N*N);
  const float CS=533.33333f/N;
  for(int t=0;t<nt;t++){
    const float*p=T+9*t; float x0=min({p[0],p[3],p[6]}),x1=max({p[0],p[3],p[6]}),y0=min({p[1],p[4],p[7]}),y1=max({p[1],p[4],p[7]});
    if(x1<0||y1<0||x0>=N||y0>=N)continue;
    float ux=(p[3]-p[0])*CS,uy=(p[4]-p[1])*CS,uz=p[5]-p[2],vx=(p[6]-p[0])*CS,vy=(p[7]-p[1])*CS,vz=p[8]-p[2];
    float nx=uy*vz-uz*vy,ny=uz*vx-ux*vz,nz=ux*vy-uy*vx,l=sqrtf(nx*nx+ny*ny+nz*nz); if(l<1e-9)continue;
    bool walk=fabsf(nz)/l>=0.6428f;
    uint8_t f=(walk?1:0)|(F[t]&1?2:0)|(F[t]&2?4:0);
    int iy0=max(0,(int)floorf(y0)),iy1=min(N-1,(int)floorf(y1));
    float a[60],b[60],c[60],d[60];
    for(int y=iy0;y<=iy1;y++){
      int m=clip(p,3,a,1,(float)y,false); if(m<3)continue; m=clip(a,m,b,1,y+1.f,true); if(m<3)continue;
      float mx=1e9,Mx=-1e9; for(int i=0;i<m;i++){mx=min(mx,b[3*i]);Mx=max(Mx,b[3*i]);}
      int ix0=max(0,(int)floorf(mx)),ix1=min(N-1,(int)floorf(Mx));
      for(int x=ix0;x<=ix1;x++){
        int k=clip(b,m,c,0,(float)x,false); if(k<3)continue; k=clip(c,k,d,0,x+1.f,true); if(k<3)continue;
        float lo=1e9,hi=-1e9; for(int i=0;i<k;i++){lo=min(lo,d[3*i+2]);hi=max(hi,d[3*i+2]);}
        add(col[y*N+x],{lo,hi,f});
      }}
  }
  int o=0;
  for(int i=0;i<N*N;i++){
    auto&c=col[i]; int n=0; float L=liq[i]; int top=-1;
    if(!std::isnan(L)) for(int k=0;k<(int)c.size();k++) if(c[k].hi<L) top=k;
    for(int k=0;k<=(int)c.size();k++){
      if(k==(int)c.size()){ if(!(top<0&&!std::isnan(L)&&lk[i]==1&&(c.empty()||c[0].lo>L+0.5f)))break; }
      float z,ce; uint8_t f;
      if(k==(int)c.size()){ if(o>=cap)return -1; Z[o]=L;BO[o]=-3000;CE[o]=c.empty()?1e9f:c[0].lo;FL[o]=1;o++;n++;break; }
      z=c[k].hi; ce=k+1<(int)c.size()?c[k+1].lo:1e9f; f=c[k].f;
      bool w=f&1; uint8_t g=(road[i]&&!(f&4)?2:0)|(f&2?4:0)|(f&4?8:0)|(k<top&&lk[i]==1&&ce<L&&L-z>1.6f?32:0);
      if(k==top&&ce>L){ if(lk[i]==2){w=false;} else if(L-z>1.6f){ float b0=z; z=L; w=ce-z>0.7f; g=1|(g&4); if(w){ if(o>=cap)return -1; Z[o]=z;BO[o]=b0;CE[o]=ce;FL[o]=g;o++;n++; } continue; } }
      if(w&&ce-z>=2.0f&&n<250){ if(o>=cap)return -1; Z[o]=z;BO[o]=z;CE[o]=ce;FL[o]=g;o++;n++; }
    }
    cnt[i]=n;
  }
  return o;
}
