/* Phase Shift – annular dawn. Ocean and escarpments in metre scale. */
namespace Planet {
constant float3 ICE = float3(.24,.76,1.);
constant float3 AMBER = float3(1.,.31,.065);
constant float3 STAR = float3(1.,.52,.16);
constant float3 Z = float3(0.,.2756374,.9612617);
constant float3 U = float3(0.,.9612617,-.2756374);
constant float R = .227;
inline float sq(float a) {return a*a;}
inline float2 rot(float2 p, float a) {return float2(p.x*cos(a)-p.y*sin(a),p.x*sin(a)+p.y*cos(a));}
inline float2 m(float2 p) {return float2(.8*p.x-.6*p.y,.8*p.y+.6*p.x);}
inline float hash(float2 p){
    uint2 a=as_type<uint2>(int2(p))*uint2(0xd9c159a7u,0x76d12badu);
    uint b = (a.x+a.y); b ^= b>>16;b*=0x7feb352d;b ^= b>>15;b*=0x846ca68b;b ^= b>>16;
    return float(b)*(1.f/4294967296.f);
}
inline float noise(float2 p) {
    float2 f=fract(p); float2 i=floor(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+float2(1,0)),f.x),mix(hash(i+float2(0,1)),hash(i+1.),f.x),f.y);
}
inline float cloud(float2 p, int oct=5, float g=.525) {
   float z=0.,a=.5;
   for(int i=0;i<oct;i++) {z+=a*noise(p);p=m(p)*2.05+float2(12.,-3.);a*=g;}
   return z;
}
inline float stars(float2 p,float t,float s,float density) {
   float2 q=p*s, i=floor(q), f=fract(q)-.5;
   float r=hash(i);
   float2 u=f-.66*(float2(hash(i+8.),hash(i-28.))-.5);
   float w=(.00053*s)*(.80+.65*hash(i+122.));
   float illum=powr(max(0.f,(r-(1.-density))/density),3.f);
   return exp2(-dot(u,u)/(w*w))*illum*(.63+.37*sin(6.28*hash(i+5.)+t*5.2));
}
inline float3 sunPos(float a){return normalize(Z*sqrt(1.-R*R)+float3(a*.469,-a*.8832*U.y,-a*.8832*U.z));}
inline float3 sky(float3 d, float t, float power, float3 sol, bool reflected) {
   float2 p=d.xy/d.z;
   float2 q=float2(d.x,dot(d,U));float r=length(q), h=r-R;
   float2 v=q/max(.00001f,r);
   float seek=saturate(dot(v,float2(.469,-.8832))*.5+.5);
   float2 gal=rot(p,-.46)*float2(2.8,6.5)+float2(13.1,-2.4);
   float a=cloud(gal+cloud(gal*.77),6,.565);
   float b=cloud(gal*2.8+float2(1.8,.03*t)+a,5,.57);
   float3 col=float3(.002,.0055,.015)+float3(.028,.09,.135)*powr(max(0.f,1.55*a-.45),2.f)*(.27+b)*exp(-sq(gal.y*.76));
   col+=float3(.009,.022,.025)*b*b;
   if(!reflected){
      float lum=stars(p,t,29.,.135)*3.5+stars(p.yx,-t,65.,.26)*.92+stars(p,t,145.,.285)*.37;
      col+=mix(ICE,STAR,noise(p*67.))*lum;
   }
   float coronaAtt=exp(-max(0.f,h)*11.);
   float sunlight=powr(seek,6.f);
   float2 base=v*13.+float2(.11,-.26)*t;
   float chaos=cloud(base*.62+q*15.,4,.58);
   float rays=cloud(base*3.55+chaos+q*22.,5,.55);
   float3 corona=mix(float3(.011,.58,1.12),float3(1.,.161,.025),(.055+.945*powr(seek,1.6f))*(.35+.65*saturate(power*2.2)));
   col+=corona*coronaAtt*(.085+.24*sunlight)*(.3+.85*chaos+.2*rays)*(.5+power*.45);
   col+=corona*coronaAtt*coronaAtt*(.02+.52*sunlight)*(.18+3.*sq(chaos))*sq(rays*1.6);
   // Obscuring sphere, with an ice-blue secondary nightside rim.
   if(h<.001){
      float3 g=float3(q/R,sqrt(max(0.f,1.-sq(min(1.f,r/R)))));
      float2 px=rot(g.xy,-.21);
      float tex=cloud(px*float2(1.45,8.)+g.z*1.05+float2(-.045*t,0.),5,.55);
      float3 planet=float3(.001,.0025,.005)+float3(.003,.008,.015)*tex*(1.-seek)+float3(.006,.017,.028)*exp2(h*21.)*(1.-seek);
      col=mix(planet,col,smoothstep(-.00045f,.00045f,h));
   }
   float plasma=cloud(q*157.+float2(t*.6,t*.3),4);
   float dist=abs(h-.00145*plasma);
   float fire=exp(-dist*96./(.5+1.8*chaos));
   col+=corona*(.25+.68*seek+1.3*sunlight)*(.5+power*.66)*
        ((4.4+1.7*plasma)*exp(-dist*1020.)+.35*fire*sq(2.*plasma)+.058*exp(-dist*59.));
   // Fine rings; the nearer arc crosses the planetary disc.
   float2 rp=rot(q/dot(d,Z),-.28);
   float rr=length(rp*float2(1.,8.7));
   float bands=powr(noise(float2(rr*680.,41.)),2.1f)*noise(float2(rr*129.,.34));
   float orb=smoothstep(.282f,.33f,rr)*(1.-smoothstep(.45f,.53f,rr))*(.06+.3*bands);
   orb+=.22*exp(-abs(rr-.53)*115.)+.04*exp(-abs(rr-.604)*160.);
   orb*=1.-.92*exp(-abs(rr-.42)*165.);
   orb*=(rp.y<0.?1.:smoothstep(.00f,.001f,h));
   orb*=smoothstep(-.60f,.28f,rp.x);
   col+=orb*mix(ICE,STAR,saturate(.48+rp.x))*(.62+.32*power);
   float ds=length(d-sol);
   col+=power*(2.5*AMBER*exp(-ds*32.)+.64*STAR*exp(-ds*9.));
   float cloudLayer=cloud(float2(p.x*3.8+.11*t,d.y*37.)+b*1.15,6,.56);
   float clouds=smoothstep(.4f,.84f,cloudLayer)*exp(-sq((d.y-.073)/.082));
   float scatter=exp(-max(d.y,.0f)*10.);
   float3 haze=float3(.022,.115,.205)+float3(1.,.177,.039)*exp(-abs(d.x-sol.x)*4.8)*(.068+power*1.75);
   col=col*(1.-saturate(.6*scatter+clouds*.78))+haze*(.9*scatter+clouds*(.25+power*.72)*(.7+b));
   // Photosphere.
   col+=power*(10.*STAR*exp(-ds*117.)+45.*float3(1.,.77,.47)*(1.-smoothstep(.006f,.008f,ds)))*smoothstep(-.002f,.001f,h);
   if(!reflected){
      float2 delta=p-sol.xy/sol.z;
      col+=power*STAR*.22*exp(-abs(delta.y)*345.-abs(delta.x)*3.);
      col+=power*STAR*.32*exp(-abs(delta.x)*800.-abs(delta.y)*16.);
      float2 spoke=rot(delta,.7);
      col+=power*STAR*.19*(exp(-abs(spoke.x)*940.-abs(spoke.y)*9.)+exp(-abs(spoke.y)*940.-abs(spoke.x)*10.));
   }
   float border=smoothstep(.105f,.265f,abs(p.x-.018f));
   float ridgeline=border*(.039+.073*cloud(float2(23.*p.x,13.))+abs(p.x-.19)*.049)+.0037*noise(float2(p.x*240.,.6));
   float3 mist=mix(float3(.032,.145,.28),float3(1.2,.25,.052),exp(-abs(d.x-sol.x)*3.55)*(.0+.9*power));
   float3 farPeak=mix(mist*.284,mist*.77,exp(-abs(d.y)*24.))*.85;
   if(!reflected && d.y<ridgeline) col=mix(col,farPeak,smoothstep(.0f,.0016f,ridgeline-d.y)*smoothstep(.11f,.20f,abs(p.x-.01)));
   return col;
}
inline float terrain(float2 p, int oct) {
   float scale=26.+p.y*.485;
   float2 slope=float2(p.x/scale,2.45*log(scale))*2.03;
   float valley=abs(p.x-.014*p.y)-(.232*p.y+7.-.07*min(79.f,p.y));
   float sum=0.,amp=.53;
   for(int i=0;i<oct;i++){
      float ridge=1.-abs(2.*noise(slope)-1.);
      sum+=amp*(ridge-.70);
      amp*=.473;
      slope=m(slope)*2.06+3.1;
   }
   float terrainH=min(valley*.60,.38*scale)+sum*scale*.52;
   float axis=abs(p.x-.014*p.y);
   return min(terrainH,(axis-(.071*p.y+4.3)+1.1*noise(slope*.04))*2.2);
}
inline float intersect(float3 ro,float3 dir,float limit){
   float l=.1;
   for(int i=0;i<256;i++){
      float3 p=ro+l*dir;
      float margin=.060*p.z+3.-abs(p.x-.014*p.z);
      float gap=p.y-terrain(p.xz,5);
      if(gap<max(.009f,l*.0015))return l;
      l+=max(max(margin*.55,gap*.15),.0016*l+.008);
      if(l>limit)break;
   }
   return 9999.;
}
inline float3 mountain(float3 p,float3 d,float dist,float3 sol,float power){
   float eps=.00085*dist+.002;
   float2 stepX=float2(eps,0.);
   float3 n=normalize(float3(terrain(p.xz-stepX,8)-terrain(p.xz+stepX,8),eps*2.,terrain(p.xz-stepX.yx,8)-terrain(p.xz+stepX.yx,8)));
   float3 ldir=normalize(float3(-sign(p.x)*.31,.25,.92));
   float shade=.04+.96*saturate(dot(n,ldir));
   float rock=noise(p.xz*1.45);
   float fog=1.-exp(-.0021*dist);
   float fog2=exp(-max(p.y,0.f)*.048);
   float sheen=powr(saturate(dot(n,normalize(sol-d))),9.f);
   float3 lit=float3(.008,.037,.057)*(.14+.44*n.y+.43*shade)+(.005+.18*power)*AMBER*shade*sheen;
   float3 mtn=lit*(.29+.61*rock);
   float3 mist=mix(float3(.032,.145,.28),float3(1.2,.25,.052),exp(-abs(d.x-sol.x)*3.55)*(.0+.9*power));
   mist*=.35+fog2*.92;
   mtn=mix(mtn,mist,fog*.7);
   return mtn;
}
inline float3 seaWaves(float2 p,float t,float l) {
   float2 k=float2(.786,.618);
   float h=0.,sum=0.;
   float2 g=float2(0.);
   float freq=.954;
   for(int i=0;i<11;i++){
      float phase=freq*dot(p,k)-sqrt(9.8*freq)*t+float(i)*2.;
      float amp=.026/(1.+sq(.00069*freq*l));
      float c=cos(phase),s=sin(phase);
      h+=amp*s/freq;
      g+=amp*c*k;
      p+=k*amp*3.*c/freq;
      k=float2(-.737*k.x-.676*k.y,.676*k.x-.737*k.y);
      freq*=1.67;
   }
   return float3(g,h);
}
float3 scene(float2 uv, float T) {
   float t=T-28.;
   float progress=saturate(t*.1);
   float power=smoothstep(3.16f,4.5f,t)*.83+1.1*exp(-sq((t-4.16)*3.3));
   float3 sol=sunPos(R-.031+.061*smoothstep(2.f,6.f,t));
   float pitch=.039+.089*smoothstep(.5f,8.f,t)+.026*progress;
   float yaw=.175-.253*progress-.036*sin(progress*4.2);
   float roll=.174*exp(-t*.47)*cos(t*.93)-.037*progress;
   float f=.719+.461*progress;
   float3 d=normalize(float3(rot(uv,roll),f));
   d.zy=rot(d.zy,pitch);
   d.zx=rot(d.zx,yaw);
   float3 ro=float3(-2.7+7.7*progress+.7*sin(t*.47),.72+9.*smoothstep(1.f,9.99f,t),t*10.);
   float seaT=d.y<-.0001?-ro.y/d.y:99999.;
   float l=intersect(ro,d,min(seaT,1250.f));
   float3 color;
   if(l<1250.){color=mountain(ro+d*l,d,l,sol,power);}
   else if(seaT>1250.){color=sky(d,t,power,sol,false);}
   else{
      float3 W=seaWaves(ro.xz+d.xz*seaT,t*.87,seaT);
      float3 n=normalize(float3(-W.x,1.,-W.y));
      float3 p=ro+d*seaT;
      float3 ref=reflect(d,n);
      ref.y=max(ref.y,.002f);
      float3 refl=sky(ref,t,power,sol,true);
      float len2=intersect(p+float3(0.,.35,0.),ref,880.);
      if(len2<880.)refl=mountain(p+ref*len2,ref,len2+seaT,sol,power)*.66;
      float fresn=.08+.87*powr(saturate(1.+dot(n,d)),4.f);
      color=float3(.001,.012,.022)+fresn*refl*.87;
      float2 bisec=normalize(sol-d).xz;
      color+=STAR*power*.34*exp(-dot(bisec,bisec)*25.);
   }
   return color + float3(1.,.78,.61)*6.*exp(-t*15.);
}
}
