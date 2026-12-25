// Erosao hidraulica por gotas (droplets) - gcc -O3 -fopenmp -shared -fPIC
#include <math.h>
#include <stdlib.h>
#include <stdint.h>
static inline uint32_t rng(uint32_t*s){uint32_t x=*s;x^=x<<13;x^=x>>17;x^=x<<5;return *s=x;}
static inline float rf(uint32_t*s){return (rng(s)&0xFFFFFF)/16777216.0f;}
void erode(float*h,float*flow,int n,int drops,int radius,float inertia,float cap,float minslope,float ero,float dep,float evap,float grav,int life,uint32_t seed){
  int R=radius,W=2*R+1; float*br=malloc(sizeof(float)*W*W);float sum=0;
  for(int y=-R;y<=R;y++)for(int x=-R;x<=R;x++){float d=sqrtf(x*x+y*y);float w=fmaxf(0,R-d+0.01f);br[(y+R)*W+x+R]=w;sum+=w;}
  for(int i=0;i<W*W;i++)br[i]/=sum;
  #pragma omp parallel for schedule(dynamic,4096)
  for(int d=0;d<drops;d++){
    uint32_t s=seed+d*2654435761u; if(!s)s=1; rng(&s);rng(&s);
    float x=rf(&s)*(n-2*R-4)+R+2,y=rf(&s)*(n-2*R-4)+R+2,dx=0,dy=0,sp=1,wat=1,sed=0;
    if(h[(int)y*n+(int)x]<0.0f)continue;
    for(int l=0;l<life;l++){
      int ix=(int)x,iy=(int)y;float u=x-ix,v=y-iy;float*p=h+iy*n+ix;
      float a=p[0],b=p[1],c=p[n],e=p[n+1];
      float gx=(b-a)*(1-v)+(e-c)*v,gy=(c-a)*(1-u)+(e-b)*u;
      float ho=a*(1-u)*(1-v)+b*u*(1-v)+c*(1-u)*v+e*u*v;
      dx=dx*inertia-gx*(1-inertia);dy=dy*inertia-gy*(1-inertia);
      float L=sqrtf(dx*dx+dy*dy);if(L<1e-6f){float t=rf(&s)*6.283f;dx=cosf(t);dy=sinf(t);}else{dx/=L;dy/=L;}
      x+=dx;y+=dy;
      if(x<R+1||y<R+1||x>=n-R-2||y>=n-R-2)break;
      int jx=(int)x,jy=(int)y;float U=x-jx,V=y-jy;float*q=h+jy*n+jx;
      float hn=q[0]*(1-U)*(1-V)+q[1]*U*(1-V)+q[n]*(1-U)*V+q[n+1]*U*V;
      float dh=hn-ho; flow[iy*n+ix]+=wat;
      float c2=fmaxf(-dh,minslope)*sp*wat*cap;
      if(sed>c2||dh>0){
        float am=dh>0?fminf(dh,sed):(sed-c2)*dep; sed-=am;
        p[0]+=am*(1-u)*(1-v);p[1]+=am*u*(1-v);p[n]+=am*(1-u)*v;p[n+1]+=am*u*v;
      }else{
        float am=fminf((c2-sed)*ero,-dh);
        for(int yy=-R;yy<=R;yy++)for(int xx=-R;xx<=R;xx++)h[(iy+yy)*n+ix+xx]-=am*br[(yy+R)*W+xx+R];
        sed+=am;
      }
      sp=sqrtf(fmaxf(0,sp*sp-dh*grav));wat*=1-evap;
      if(hn<-3)break;
    }
  }
  free(br);
}
// Erosao termica: desmorona encostas acima do angulo de repouso
void thermal(float*h,float*tal,int n,int it,float k){
  float*o=malloc(sizeof(float)*n*n);
  for(int t=0;t<it;t++){
    #pragma omp parallel for
    for(int i=0;i<n*n;i++)o[i]=0;
    for(int y=1;y<n-1;y++)for(int x=1;x<n-1;x++){
      int i=y*n+x;int nb[4]={i-1,i+1,i-n,i+n};float m=0;int bi=-1;
      for(int j=0;j<4;j++){float d=h[i]-h[nb[j]];if(d>m){m=d;bi=nb[j];}}
      if(bi>=0&&m>tal[i]){float a=(m-tal[i])*k;o[i]-=a;o[bi]+=a;}
    }
    #pragma omp parallel for
    for(int i=0;i<n*n;i++)h[i]+=o[i];
  }
  free(o);
}
static inline float lerpf(float a,float b,float t){return a+(b-a)*t;}
void gnoise(const float*x,const float*y,float*o,int n,const float*gx,const float*gy){
  #pragma omp parallel for
  for(int i=0;i<n;i++){
    float fx=floorf(x[i]),fy=floorf(y[i]);int xi=(int)fx,yi=(int)fy;float u=x[i]-fx,v=y[i]-fy;
    float U=u*u*u*(u*(u*6-15)+10),V=v*v*v*(v*(v*6-15)+10);
    #define G(a,b) (gx[((yi+(b))&255)*256+((xi+(a))&255)]*(u-(a))+gy[((yi+(b))&255)*256+((xi+(a))&255)]*(v-(b)))
    o[i]=1.5f*lerpf(lerpf(G(0,0),G(1,0),U),lerpf(G(0,1),G(1,1),U),V);
  }
}
