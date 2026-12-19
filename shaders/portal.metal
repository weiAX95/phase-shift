// PHASE SHIFT  /  II · Gyroscopic confinement
namespace Gate {
constant float tau = 6.28318530718;
constant float3 cold=float3(.09,.61,1.0), hot=float3(1.,.18,.024), white=float3(.77,.89,1.0);
float2 rot(float2 p,float a){return float2(p.x*cos(a)-p.y*sin(a),p.y*cos(a)+p.x*sin(a));}
float sq(float x){return x*x;}
float ga(float x){return exp(-x*x);}
float hash(float2 p){
 uint2 q=uint2(int2(floor(p)))*uint2(0x37632db3u,0x83f3661bu);
 uint i=q.x+q.y;i=(i^(i>>16))*0x7feb352d;i=(i^(i>>15))*0x846ca68b;
 return float(i^(i>>16))*(1.f/4294967296.f);
}
float noise(float2 p){
 float2 k=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(k),hash(k+float2(1,0)),f.x),mix(hash(k+float2(0,1)),hash(k+1.),f.x),f.y);
}
float fb(float2 p){
 float z=0,k=.49;
 for(int j=0;j<6;j++){z+=k*noise(p);p=rot(p,.48)*2.08+17.;k*=.517;}
 return z;
}
float3 roll(float3 p,float x,float y,float z){p.xy=rot(p.xy,z);p.zy=rot(p.zy,x);p.xz=rot(p.xz,y);return p;}
float3 cloud(float2 p,float t){
 float3 col=.001*float3(1.,2.,4.);
 float2 u=rot(p,.48)*float2(2.9,6.2)+float2(5.,-1.);
 float f=fb(u+t*.031);
 float n=fb(u*1.93+f*2.7-.1*t);
 float gas=pow(saturate(1.69*f+.91*n-.79),3.4);
 col+=cold*gas*.135*ga((u.y+1.)*.38);
 col+=hot*pow(f,3.)*.16*ga((u.y+1.)*.9);
 col+=cold*ga(length(p)*1.85)*.026;
 for(int i=0;i<4;i++){
  float2 s=p*(39.+i*37.);float2 k=floor(s);float id=hash(k);
  float2 delta=fract(s)-.5+.8*(float2(hash(k+7.),hash(k+2.))-.5);
  float a=length(delta)*float(39.-i*9.);
  col+=mix(white,hot,hash(k+22.)*.78)*ga(a)*step(.938f,id)*(.26+.74*sq(sin(id*260+t*.87)))*(i==0?4.f:.72f);
 }
 return col;
}
// Textured accretion front on the surface of the seed star.
float3 solar(float3 n,float3 ray,float t,float ignition){
 float3 v=roll(n,.35*t,.14*t,-t*.47);
 v=.70*sin(v.zxy*2.2+.63*t)+v*2.8;
 float2 p=float2(v.x+.21*v.z,v.y-.57*v.z);
 float x=fb(p*2.6+.33*t), y=fb(4.*p+.18*t+float2(2.76*x,-2.5*x));
 float z=fb(p*12.+float2(y*4.,x*4.));
 float burn=.16+.89*pow(saturate(x+.35*y),2.)+.36*z;
 float vein=ga((y-.49)*27.)+.18*ga((z-.56)*36.);
 float rim=pow(saturate(1.+dot(n,ray)),3.);
 float3 solarCol=hot*pow(burn,4.)*1.34+float3(1.,.48,.058)*vein*burn*4.5+float3(1.,.56,.17)*rim*5.;
 float3 crust=float3(.004,.011,.021)+cold*pow(y,4.)*.25+hot*vein*1.45;
 return mix(crust,solarCol,ignition)+rim*cold*.53;
}
struct Strike {float distance;float3 color;};
float3 metal(float2 uv,float a,float radius,float id,float face,float3 p,float3 rd,float3 normal,float phase,float t,float scale){
 float3 light=normalize(float3(-.58,.78,.41));
 float3 dir=reflect(rd,normal);
 float fres=pow(1.-saturate(abs(dot(normal,rd))),4.);
 float ang=a*tau;
 float arc=.5+.5*cos(ang*5.+7.*id+t*.4);
 float strength=.19+.81*pow(arc,2.4);
 float3 base=mix(float3(.42,.58,.78),float3(.8,.45,.25),step(.65f,fract(id*.46)));
 float3 lamp=mix(cold,hot,step(.44f,fract(id*.573+.26)));
 lamp=mix(lamp,hot,.11*phase);
 float3 steel=base*(.012+.29*pow(saturate(dot(normal,light)),3.)+.17*saturate(-normal.y));
 steel+=cold*pow(saturate(dot(dir,light)),14.)*1.8;
 steel+=white*(.055+.55*fres)*strength;
 float soft=ga((dir.y-.41)*17.)+ga((dir.x+.69)*27.)+.54*ga((dir.z-.08)*47.);
 steel+=white*(.62+.5*cos(ang*9.+id))*soft*.51;
 steel+=hot*(.03+1.47*pow(saturate(dot(-normalize(p),normal)),2.8))*(.28+.72*arc);
 float b=uv.y;
 float block=uv.x;
 float k=hash(float2(block,id*43.));
 float2 cell=float2(block*3.,b*4.);
 float2 coord=fract(cell)-.5;
 float2 edge=.5-abs(coord);
 float bevel=min(min(edge.x,edge.y),.7*(edge.x+edge.y-.058));
 float seam=smoothstep(.004f,.027f,bevel);
 float n=hash(cell+id*17.);
 float groove=step(.58f,n)*(.5+.5*cos(165.*coord.x+24.*coord.y));
 float band=.33+.7*n+.15*hash(floor(cell*float2(12.,3.)));
 float3 result=steel*.26*band*(.35+.65*seam)*(.74+.28*groove);
 result+=white*ga((bevel-.032)*94.)*(.11+.41*strength)*step(.0f,coord.x+coord.y);
 result*=.27+.73*smoothstep(.009f,.027f,abs(fract(block+.5)-.5));
 result+=white*.32*ga((b-.99)*165.);
 float2 screw=(edge-float2(.071,.152))*float2(1.7,1.);
 result+=white*ga((length(screw)-.046)*64.)*.42;
 float broken=smoothstep(.02f,.065f,abs(fract(block+.5)-.5));
 float lightup=(.95+.41*sq(cos(t*6.283)))*strength;
 float dia=fract(uv.x*21.);
 float markings=step(.63f,dia)*step(.72f,b)*step(b,.81f);
 float arcPulse=pow(.5+.5*cos(ang*2.-t*.72+id*4.),4.);
 float filament=ga((b-.147)*57.)+ga((b-.21)*125.)*.42+.24*ga((b-.12)*9.);
 filament+=ga((b-.62)*81.)*step(.49f,k)+markings*.41;
 filament+=ga((b-.435)*20.)*step(.441f,abs(fract(block*3.4)-.5))*step(.74f,n);
 if(face>0.) filament+=ga((b-.91)*45.)+.081;
 result+=lamp*filament*broken*(.53+lightup*3.2+arcPulse*2.);
 result+=hot*ga((b-.017)*106.)*2.2;
 return result*(.53+.39*strength);
}
// Local finite annular solid: front cap, back cap and two cylindrical walls.
void ring(float3 ro,float3 rd,float r,float w,float h,float twist,float id,float phase,float t,thread Strike &hit){
 float b=dot(ro.xy,rd.xy),a=max(dot(rd.xy,rd.xy),.00001f),c=dot(ro.xy,ro.xy);
 float seg=12.+4.*floor(id);
 float zd=abs(rd.z)<1.e-5?.00001:rd.z;
 float faceT=(sign(-zd)*h-ro.z)/zd;
 float3 p=ro+rd*faceT;
 float xy=length(p.xy);
 float dist=1e4;
 float face=0;
 float coord=0;
 float3 nor=float3(0.);
 if(faceT>.001&&xy>r-w&&xy<r+w){
  dist=faceT;coord=(xy-r+w)/(2.*w);
  nor=float3(0,0,-sign(zd));
 }
 for(int i=0;i<2;i++){
  float side=i==0?1.f:-1.f;
  float rr=r+side*w;
  float disc=b*b-a*(c-rr*rr);
  if(disc<=0.)continue;
  float t0=(-b-side*sqrt(disc))/a;
  if(t0<.001||t0>=dist)continue;
  float3 hp=ro+rd*t0;
  if(abs(hp.z)>h)continue;
  dist=t0;coord=.5+.5*hp.z/h;face=1.;
  nor=float3(normalize(hp.xy)*side,0);
 }
 if(dist>=hit.distance)return;
 p=ro+rd*dist;
 float angle=atan2(p.y,p.x)/tau;
 float block=(angle+.5+twist)*seg;
 float seam=fract(block);
 if(seam<.018||((id==3.||id==6.)&&fract(block/4.)<.135))return;
 if(face<.5){
  float bevel=ga((coord-.03)*22.)-ga((coord-.962)*22.);
  nor=normalize(nor-.64*bevel*float3(normalize(p.xy),0));
 }
 hit.distance=dist;
 hit.color=metal(float2(block,coord),angle,r,id,face,p,rd,nor,phase,t,w);
}
float3 scene(float2 uv,float T){
 float t=max(0.f,T-10.);
 float align=smoothstep(5.15f,6.29f,t);
 float a=smoothstep(.0f,3.5f,t);
 float go=smoothstep(8.9f,9.57f,t);
 float launch=pow(smoothstep(9.46f,10.07f,t),4.);
 float orbit=-.76+.36*t;
 float3 ro=float3(0.,0.,6.55+1.05*a-1.8*exp(-t*4.5));
 float3 target=float3(0);
 if(t>3.99){
  float w=smoothstep(4.f,6.41f,t);
  ro=float3(mix(-.76,0.,w),.52*(1.-w),mix(3.72,7.23,w)-2.56*smoothstep(6.46f,9.5f,t)-4.4*launch);
  target.xy=float2(-.82,.33)*(1.-w);
 }
 ro=roll(ro,.33*sin(t*1.34)*(1.-align),orbit*(1.-align),0.);
 float3 f=normalize(target-ro),r=normalize(cross(f,float3(0,1,0))),u=cross(r,f);
 float2 screen=rot(uv,(.29*sin(.96*t)-.21)*(1.-align)+launch*.28);
 float3 rd=normalize(f*(.985-.18*launch)+r*screen.x+u*screen.y);
 float2 skyUV=rot(screen,.061*t)+float2(.051*t,.022*t);
 Strike hit={200.f,float3(0)};
 float radius=.79*(1.-go*.982)*(1.+.04*cos(t*12.566))*(1.-.16*smoothstep(6.f,8.f,t));
 float b=dot(ro,rd);
 float3 tang=ro-rd*b;
 float proj=length(tang);
 float disc=radius*radius-dot(tang,tang);
 float power=smoothstep(.06f,1.25f,t);
 if(disc>0.){
  float s=-b-sqrt(disc);float3 n=normalize(ro+rd*s);
  hit.distance=s;
  hit.color=solar(n,rd,t,power);
 }
 float ringlight=0.;
 float3 gas=0.;
 float spin=.38*t+.135*t*t;
 for(int i=0;i<9;i++){
  float j=float(i);
  float span=smoothstep(.065f*j,.065f*j+.86f,t);
  float lock=smoothstep(5.12f+.068f*j,5.86f+.073f*j,t);
  float radius0=(1.08+.235*j)*(.24+.76*span)+.31*go;
  if(span<.03)continue;
  float from=sin(t*(.6+.081*j)+j*1.94);
  float x=(.99*from+.24*cos(.84*j+t))*(1.-lock);
  float y=(1.15*cos(1.86*j-.62*t))*(1.-lock);
  float z=.31*sin(t*1.23+j)*(1.-lock)+spin*.056;
  float3 o=roll(ro,x,y,z),d=roll(rd,x,y,z);
  o.z-=(j-4.)*.114*lock+.31*(1.-lock)*sin(j+t*1.17);
  float w=(i%3==0?.108f:(i%3==1?.038f:.077f))*span;
  float h=(i%3==2?.15f:.084f)*span;
  float twist=(i%2==0?1.f:-1.f)*(.035*t+.018*spin*(.37+fract(.61*j))+.2*launch)+j*.129;
  ring(o,d,radius0,w,h,twist,j,align,t,hit);
  float dist=-o.z/d.z;
  if(dist>0.&&dist<12.){
   float3 k=o+dist*d;
   float delta=length(k.xy)-radius0-.121;
   float a1=atan2(k.y,k.x)+twist*tau;
   float peak=powr(saturate(.5+.5*cos(a1*2.+t+j)),7.f);
   gas+=mix(hot,cold,step(.5f,fract(.379*j)))*(.06+.94*peak)*
      (ga(delta*224.)*2.+ga(delta*26.)*.17)*span;
  }
 }
 float3 col=hit.distance>90.?cloud(skyUV,t):hit.color;
 float2 xy=uv;float l=length(xy);
 float ang=atan2(tang.y,tang.x);
 float particle=fb(float2(ang*11.,proj*3.-t*2.8));
 float shine=exp(-abs(proj-radius)*3.2);
 float star=exp(-abs(proj-radius)*(16.-8.*particle));
 float3 glow=hot*(.16*shine+star*(.19+1.15*particle))*(.4+power*.93);
 col+=glow*mix(.22,1.,step(-b-.81,hit.distance))*(1.-go);
 col+=gas*(.28+.5*step(100.f,hit.distance));
 // Shards and sparks in orbital shells. Arc length increases with angular speed.
 for(int i=0;i<7;i++){
  float j=float(i);
  float z=(i%2?1.f:-1.f);
  float2 s=rot(uv,.061*spin*z*(.6+.063*j)+j);
  float q=max(.00001f,length(s));
  float2 m=float2(atan2(s.y,s.x)*24./tau,q*(26.+j*5.)-.71*t+1.78*j-6.7*(1.-exp(-t*3.)));
  float2 id=floor(m);float random=hash(id+44.);
  float2 pos=fract(m)-.5+.65*(float2(hash(id-91.),hash(id+3.))-.5);
  float dist=length(pos*float2(12.*q,1.));
  float dust=ga(dist*21.)*smoothstep(.89f,.99f,random);
  col+=mix(white,hot,hash(id+76.))*dust*(.15+1.04*random)*smoothstep(.13f,.31f,q);
 }
 col+=hot*ga(uv.y*350.)*ga(l*3.2)*(.26+.21*sin(5.*t));
 col+=(hot+.18*white)*exp(-6.9*t)*(.64+ga(uv.y*42.)*4.+ga(l*4.1)*12.);
 col+=cold*go*ga(l*7.)*.25;
 col+=(cold+.7*white)*go*(ga(l*89.)*18.+ga(l*24.)*1.35+ga(uv.y*465.)*ga(uv.x*5.)*.72);
 return col;
}
}
