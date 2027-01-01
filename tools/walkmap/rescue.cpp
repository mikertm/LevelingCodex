// Doorways and stairs the 1 yd grid closed: find them on a 0.5 yd grid and open the cells they run through.
#include <cstdint>
#include <cstdlib>
#include <cmath>
#include <vector>
#include <deque>
#include <unordered_map>
#include <unordered_set>
#include <algorithm>
using namespace std;
static const int M=1024,N=512;
extern "C" int rescue(const uint8_t*cc,const float*cz,const uint32_t*cr,const uint8_t*big,
   const uint8_t*fc,const float*fz,const float*fe,const uint8_t*ff,int nf,
   int*oc,float*oz,float*oe,uint8_t*of,int cap){
  vector<uint32_t> cs(N*N+1),fs(M*M+1); uint32_t s=0; for(int i=0;i<N*N;i++){cs[i]=s;s+=cc[i];}cs[N*N]=s; s=0; for(int i=0;i<M*M;i++){fs[i]=s;s+=fc[i];}fs[M*M]=s;
  vector<int> map(nf,-1),cell(nf),prev(nf,-1); vector<uint32_t> par(nf);
  for(int c=0;c<M*M;c++)for(uint32_t i=fs[c];i<fs[c+1];i++){cell[i]=c;par[i]=i;int q=(c/M/2)*N+(c%M)/2;float b=1.0f;for(uint32_t k=cs[q];k<cs[q+1];k++){float e=fabsf(cz[k]-fz[i]);if(e<b){b=e;map[i]=k;}}}
  auto pass=[&](int i,int j){float d=fabsf(fz[i]-fz[j]);bool w=(ff[i]|ff[j])&1;return d<=(w?2.1f:1.25f)&&min(fe[i],fe[j])-max(fz[i],fz[j])>=1.8f;};
  auto find=[&](uint32_t a){while(par[a]!=a){par[a]=par[par[a]];a=par[a];}return a;};
  for(int c=0;c<M*M;c++)for(int k=0;k<2;k++){int d=k?c+M:c+1;if(k?d>=M*M:c%M==M-1)continue;for(uint32_t i=fs[c];i<fs[c+1];i++)for(uint32_t j=fs[d];j<fs[d+1];j++)if(pass(i,j)){uint32_t a=find(i),b=find(j);if(a!=b)par[max(a,b)]=min(a,b);}}
  // fine component -> coarse roots in it
  unordered_map<uint32_t,unordered_map<uint32_t,int>> R; 
  for(int i=0;i<nf;i++)if(map[i]>=0&&big[map[i]])R[find(i)][cr[map[i]]]++;
  unordered_map<uint32_t,vector<int>> mem; for(auto&p:R)if(p.second.size()>1)mem[p.first]; for(int i=0;i<nf;i++){auto it=mem.find(find(i));if(it!=mem.end())it->second.push_back(i);}
  int o=0; vector<uint8_t> dist_done(nf,0); vector<int> D(nf,1<<30);
  for(auto&p:mem){auto&rs=R[p.first]; uint32_t best=0;int bn=-1;for(auto&q:rs)if(q.second>bn){bn=q.second;best=q.first;}
    unordered_set<uint32_t> in{best}; deque<int> Q; unordered_map<uint32_t,vector<int>> by; for(int i:p.second)if(map[i]>=0&&big[map[i]])by[cr[map[i]]].push_back(i);
    for(int i:by[best]){D[i]=0;Q.push_back(i);}
    while(!Q.empty()&&in.size()<rs.size()){int i=Q.front();Q.pop_front();if(dist_done[i])continue;dist_done[i]=1;
      if(map[i]>=0&&big[map[i]]&&!in.count(cr[map[i]])){uint32_t r=cr[map[i]];in.insert(r);
        for(int k=prev[i];k>=0;k=prev[k]){ if(map[k]>=0&&big[map[k]])break; if(o>=cap)return -1; int c=cell[k];oc[o]=(c/M/2)*N+(c%M)/2;oz[o]=fz[k];oe[o]=fe[k];of[o]=(ff[k]&~2)|16;o++; }
        for(int j:by[r])if(!dist_done[j]){D[j]=0;prev[j]=-1;Q.push_front(j);} prev[i]=-1; }
      int c=cell[i];int nb[4]={c%M?c-1:-1,c%M<M-1?c+1:-1,c-M,c+M<M*M?c+M:-1};
      for(int d:nb)if(d>=0)for(uint32_t j=fs[d];j<fs[d+1];j++)if(!dist_done[j]&&D[j]>D[i]+1&&pass(i,j)){D[j]=D[i]+1;prev[j]=i;Q.push_back(j);}
    }}
  return o;}
