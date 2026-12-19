// Afterimage · diffracted light around the edge of a dark planet
namespace End {
float2 rot(float2 p,float a){return float2(cos(a)*p.x-sin(a)*p.y,sin(a)*p.x+cos(a)*p.y);}
float hash(float2 p){
 uint2 q=uint2(int2(floor(p)))*uint2(0x37632db3u,0x83f3661bu);
 uint i=q.x+q.y;i=(i^(i>>16))*0x7feb352d;i=(i^(i>>15))*0x846ca68b;
 return float(i^(i>>16))*(1.f/4294967296.f);
}
float noise(float2 p){
 float2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+float2(1,0)),f.x),mix(hash(i+float2(0,1)),hash(i+1.),f.x),f.y);
}
float fb(float2 p){
 float v=.0,a=.5;for(int i=0;i<6;i++){v+=a*noise(p);p=rot(p,1.75)*2.12+5.2;a*=.49;}return v;
}
float ga(float x){return exp(-x*x);}
float3 scene(float2 uv,float T){
 float t=max(.0f,T-38.f);
 float2 p=uv*float2(1.,1.);
 float3 cold=float3(.16,.68,1.),hot=float3(1.,.26,.062);
 float3 col=float3(.00032,.00065,.00157);
 float r=length(p);
 float2 unit=p/(r+.00001);
 float rad=.348+.071*exp(-2.72*t)+.015*t;
 float h=r-rad;
 float2 v=rot(p,.39);
 float2 u=rot(unit,.17*t);
 float air=fb(v*6.3+.03*t);
 float neb=fb(v*17.4+air*3.9-t*.074);
 float3 cool=mix(cold,hot,smoothstep(-.14f,.14f,-v.x-v.y*1.83));
 float field=pow(saturate(.14+.77*air+.43*neb),6.);
 float lit=pow(abs(dot(unit,normalize(float2(.67,1.)))),7.);
 float texture=fb(u*11.+1.9*air);
 col+=cool*(field*.038+lit*ga(h*9.)*texture*.27)*smoothstep(-.002f,.001f,h);
 col+=cool*(.04+.96*lit)*(.015*ga(h*22.)+.32*ga(h*186.)+.68*ga(h*890.))*texture;
 col+=cool*(.009+air*.013)*ga((v.y+.16*air-.08)*9.)*smoothstep(.17f,.84f,r);
 for(int i=0;i<5;i++){
  float2 s=(p+float2(.013,.006)*t*(i+1)*.23)*(31.+i*23.)*(1.-.08*exp(-5.*t));
  float2 k=floor(s),f=fract(s)-.5;float a=hash(k);
  float val=ga(length(f+.62*float2(hash(k+7.)-.5,hash(k+2.)-.5))*(i==0?15.:24.));
  val*=smoothstep(.871f,.998f,a)*(.55+.45*cos(a*160.+t*1.6));
  col+=mix(hot,cold,hash(k+6.2))*val*(i==0?1.4:.76)*smoothstep(.16f,.51f,r);
 }
 float reveal=exp(-t*3.8);
 col+=mix(cold,hot,smoothstep(-.04f,.05f,p.x))*reveal*(18.*ga(r*8.)+ga(p.y*295.)*ga(p.x*2.)*6.+.106);
 float2 where=rot(float2(.62,.78)*rad,.48-.26*t);
 float2 s=p-where; float amp=ga((t-1.55)*1.21);
 col+=cold*amp*(ga(length(s)*34.)*.56+ga(length(s)*238.)*6.+ga(s.y*740.)*ga(s.x*4.)*.40);
 return col;
}
}
