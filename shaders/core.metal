// PHASE SHIFT   /   I. mixed phase
namespace Core {
constant float PI=3.14159265;
constant float3 ice=float3(.29,.76,1.0), ember=float3(1.0,.215,.037),pearl=float3(.84,.93,1);
float2 rot(float2 p,float a){return float2(p.x*cos(a)-p.y*sin(a),p.y*cos(a)+p.x*sin(a));}
float hash(float2 p){
 float3 s=fract(float3(p.xyx)*float3(.1031,.1030,.0973));
 s+=dot(s,s.yzx+33.33);return fract((s.x+s.y)*s.z);
}
float noise(float2 p){
 float2 i=floor(p), f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+float2(1,0)),f.x),mix(hash(i+float2(0,1)),hash(i+1.),f.x),f.y);
}
float fb(float2 p){
 float f=0,k=.5;for(int i=0;i<6;i++){f+=k*noise(p);p=rot(p,.71)*2.05+4.31;k*=.5;}return f;
}
float sat(float x){return clamp(x,0.f,1.f);}
float sq(float x){return x*x;}
float ga(float x){return exp(-x*x);}
float rise(float t){return .42+.78*smoothstep(-1.6f,3.55f,t)+.37*smoothstep(2.f,5.95f,t)+.035*sin(t*2.31);}
float3 sky(float3 d,float t){
 float2 p=float2(atan2(d.x,-d.z),asin(clamp(d.y,-1.f,1.f)));
 float2 u=p*float2(2.7,5.6)+float2(t*.045,-t*.025);
 float m=fb(u+fb(u*.6)*1.65);
 float n=fb(u*2.43+float2(t*.1,m));
 float h=d.y+.11*(m-.5);
 float bright=pow(sat((.99-m*.75-n*.41)),3.);
 float3 color=float3(.0016,.004,.009)+float3(.034,.12,.189)*(m*.4+.2+n*.3)*ga((h-.22)*3.7);
 color+=float3(.16,.46,.62)*bright*ga((h-.06)*3.2)*1.65;
 float a=dot(d,normalize(float3(-.46,.128,-1.)));
 color+=(ice*.6+.4*pearl)*(pow(sat(a),9.)*.29+pow(sat(a),90.)*1.7)*bright;
 float b=dot(d,normalize(float3(.75,.065,-1.)));
 color+=ember*pow(sat(b),8.)*(bright+.04)*ga((h-.06)*9.);
 float2 skycell=p*410.;
 float2 id=floor(skycell);
 float st=hash(id*2.59);
 color+=pearl*step(.994f,st)*ga(length(fract(skycell)-.5)*4.)*.8*smoothstep(.12f,.37f,d.y);
 color+=float3(.112,.195,.23)*ga(h*27.);
 float rim=.032*(fb(float2(p.x*17.,0.))-.27)+.047*(fb(float2(p.x*3.,15.))-.23);
 color=mix(float3(.008,.018,.029)+float3(.003,.006,.009)*n,color,smoothstep(rim-.002,rim+.002,d.y));
 float2 sunpos=normalize(float3(.92,.102,-.42)).xy;
 float3 axis=normalize(float3(.94,.108,-.31));
 float rr=length(d-axis);
 float rays=smoothstep(.0f,.13f,d.y)*(.61+.39*fb(float2(p.x*112+p.y*5,p.y*4)));
 color*=.35+.34*ga(h*8.);
 color+=ember*(ga(rr*5.)*1.4+ga(rr*14.)*5.5+ga(rr*48.)*24.)*rays;
 color+=float3(1.,.75,.33)*ga(rr*97.)*56.;
 color+=ember*ga((d.y-axis.y)*310.)*ga(rr*2.)*.3;
 return color;
}
float3 environment(float3 d,float t,float rough){
 float s=.002+rough*.04;
 float3 c=float3(.002,.003,.005)+float3(.043,.078,.116)*pow(sat(d.y),.68);
 float3 key=normalize(float3(-.58,.78,-.21));
 c+=(.64*ice+.36*pearl)*(.32*pow(sat(dot(d,key)),8.)+6.*pow(sat(dot(d,key)),66.));
 c+=pearl*1.3*ga((d.y-.24)*19.)*(.4+.6*smoothstep(-.3f,.5f,d.x));
 float q=dot(d,normalize(float3(-.35,.72,.55)));
 float bar=dot(d,normalize(float3(.52,.81,-.38)));
 c+=(ice*.16+pearl*.84)*smoothstep(.88f,.93f,q)*(1.-smoothstep(.016+s,.045+s,abs(bar-.14)))*10.;
 float3 rim=normalize(float3(.94,.108,-.31));
 c+=ember*(.8*pow(sat(dot(rim,d)),6.)+13.*pow(sat(dot(rim,d)),75.));
 c+=(.72*pearl+.28*ice)*ga((d.x+.88)*36.)*smoothstep(-.3f,.2f,d.y)*7.5;
 c+=ice*ga((d.y+.48+d.x*.18)*43.)*smoothstep(.0f,.6f,-d.z)*2.2;
 c+=pearl*.054*ga((d.y-.0)*7.);
 c+=ice*ga((d.y-.05+d.x*.42)*180.)*smoothstep(.0f,.8f,d.z)*2.8;
 return c;
}
// Scalar potential on a rotating 3D fluid. High harmonics steepen as the core charges.
float flow(float3 p,float t){
 float3 x=p;
 x.xz=rot(x.xz,t*.39);
 x.xy=rot(x.xy,-.32*t+x.z*.47);
 x*=3.15;
 x+=.62*sin(x.yzx*1.18+t*.58)+.31*cos(x.zxy*1.65-t*.55);
 return dot(sin(x+float3(t*.62,-t*.54,.66*t)),cos(x.zxy+2.37))*.47+
   .185*dot(sin(x*2.17-.56*t),cos(x.yzx*1.63+t*.43));
}
float shape(float3 p,float t){
 float f=flow(p,t);
 float mx=.62+.33*smoothstep(1.f,6.f,t)+.27*smoothstep(7.7f,9.7f,t);
 return length(p)-.875-mx*(.14*f+.027*sin(7.*f+t)+.018*cos(p.y*18+t*3.+f*4.));
}
float3 grad(float3 p,float t){
 float2 e=float2(.0016,0);
 return normalize(float3(shape(p+e.xyy,t)-shape(p-e.xyy,t),shape(p+e.yxy,t)-shape(p-e.yxy,t),shape(p+e.yyx,t)-shape(p-e.yyx,t)));
}
float hit(float3 o,float3 d,float t){
 float b=dot(o,d),h=b*b-dot(o,o)+1.58;
 if(h<0.)return 100.;
 float s=max(.0f,-b-sqrt(h)),limit=-b+sqrt(h);
 for(int i=0;i<72;i++){
  float z=shape(o+d*s,t);
  if(z<.00055)return s;
  s+=z*.48;
  if(s>limit)break;
 }
 return 100.;
}
float3 shade(float3 p,float3 d,float t){
 float3 n=grad(p,t);
 float f=flow(p,t);
 float3 a=p; a.xy=rot(a.xy,.9);a.yz=rot(a.yz,.72);
 float filament=dot(sin(a*19.+float3(0,t*.45,-t*.47)),cos(a.yzx*8.+f*1.7));
 float g=f+.026*filament;
 float rib=sin(g*170+t*1.4)*.5+.5;
 n=normalize(n+.014*float3(sin(f*36.+p.z*25+t),cos(g*72.),rib));
 float fr=pow(sat(1.+dot(d,n)),3.);
 float3 ref=reflect(d,n);
 float3 col=environment(ref,t,.12)*(.35+.46*fr+.06*rib+.16*smoothstep(-.3f,.6f,g));
 col+=.028*float3(.22,.5,.68)*sq(1.+sin(g*33+t))*.4;
 float delay=smoothstep(1.12f,4.9f,t);
 float molten=sin(g*7.1-.93*t+.24*filament+.12*cos(g*21.))*.5+.5;
 float cut=ga((molten-.58)*37.);
 float zone=smoothstep(.17f,.74f,fb(a.xy*3+p.z+float2(t*.38,-t*.19))+.16*p.x);
 float power=(.09+3.8*delay+4.*smoothstep(8.5f,10.f,t))*(1.+.34*sq(sq(sin(t*PI*2.))));
 col+=mix(ember,ice,smoothstep(-.06f,.43f,-p.x+.4*p.z))*(cut+.093*ga((molten-.58)*10.)+.018*molten)*zone*power;
 col+=fr*ice*(.08+.14*delay);
 return max(col,0.);
}
float waves(float2 p,float t){
 float r=length(p);
 float z=.0;
 float2 x=p*.93;float a=.049;
 for(int i=0;i<6;i++){
   float w=dot(x,float2(.63,1.73))+t*float(1+i)*.72;
   z+=a*sin(w+.49*sin(x.x*1.74-t*.74));
   x=rot(x,.92)*1.88+.12*cos(w);
   a*=.48;
 }
 z+=.033*sin(r*14.-t*5.+sin(r*3.5-t*2.))*exp(-r*.57);
 z+=.09*ga((r-1.12)*2.7)*ga((t-1.15)*1.4);
 return z;
}
float3 sea(float3 o,float3 d,float3 c,float t){
 float dist=-o.y/d.y;
 if(dist>80.)return float3(.019,.047,.061);
 for(int i=0;i<4;i++){
  float3 p=o+d*dist;
  dist+=.86*(waves(p.xz,t)-p.y)/d.y;
 }
 float3 p=o+dist*d;
 float2 e=float2(.003+.00085*dist,0.);
 float3 n=normalize(float3(waves(p.xz-e.xy,t)-waves(p.xz+e.xy,t),e.x*2.8,waves(p.xz-e.yx,t)-waves(p.xz+e.yx,t)));
 float3 r=reflect(d,n);
 float ph=length(p.xz);
 float3 col=float3(.003,.010,.014)+environment(r,t,.35)*(.044+.119*pow(sat(1.+dot(d,n)),3.));
 float angle=dot(r,normalize(c-p));
 if(angle>0.6&&ph<5.2){
  float closest=hit(p-c,r,t);
  if(closest<20.)col=mix(col,shade(p+r*closest-c,r,t)*.31,.82);
 }
 col+=ice*(.18+.2*smoothstep(.0f,4.f,t))*pow(sat(angle),24.)*exp(-ph*.69);
 col+=ember*pow(sat(dot(r,normalize(c+float3(.52,-.6,.2)-p))),16.)*exp(-ph*.49)*1.02*smoothstep(1.f,3.f,t);
 col+=ice*(.44+.18*sin(t*6.))*ga((ph-1.2-.34*t)*26.)*smoothstep(-.3f,.6f,r.y);
 return mix(col,float3(.008,.018,.029),smoothstep(6.f,48.f,dist));
}
float3 motes(float2 uv,float t){
 float3 outc=0;
 for(int i=0;i<5;i++){
  float layer=float(i);
  float2 v=uv*(13.+layer*6.)+float2(-.3*sin(t+layer)+layer*3.-t*.29,-t*(.38+.08*layer));
  float2 cid=floor(v);float id=hash(cid+2.31);
  float2 d=fract(v)-.5-.28*sin(float2(id*6.283+t,21.*id+t*.21));
  float sz=(.044+id*.058)/(1.+.45*layer);
  float val=ga(length(d)/sz)*smoothstep(.93f,1.f,id)*(.5+.5*sin(t*2+id*62+layer));
  outc+=val*(i<1?.23:1.95)*mix(ember,ice,hash(cid+11.3));
 }
 return outc;
}
float3 scene(float2 uv,float t){
 float3 c=float3(0,rise(t),0);
 float u=smoothstep(.0f,5.97f,t);
 float a=-.71+.155*t;
 float range=5.15-1.48*u;
 float ht=.78+.82*u;
 float3 target=float3(.14-.14*u,.73+.62*u,0.);
 if(t>5.99166667){
   float k=smoothstep(6.f,8.6f,t),l=smoothstep(8.58f,9.33f,t);
   range=1.57+.49*k+2.78*l-.75*smoothstep(9.3f,10.f,t);
   a=.43+.39*(t-6.);
   target=c+mix(float3(.31,.27,-.23),float3(0),l);
   ht=c.y+.62-.62*k+.79*l;
 }
 float3 o=float3(sin(a)*range,ht,cos(a)*range);
 float3 w=normalize(target-o),right=normalize(cross(w,float3(0,1,0))),up=normalize(cross(right,w));
 uv=rot(uv,(t<5.99166667?.0f:(.14-.31*smoothstep(6.f,8.8f,t))*(1.-smoothstep(8.55f,9.35f,t))));
 float3 d=normalize(w*(1.08-.08*smoothstep(6.f,7.9f,t))+right*uv.x+up*uv.y);
 float dist=hit(o-c,d,t);
 float3 col;
 if(dist<50.&&(o+d*dist).y>.00)col=shade(o+d*dist-c,d,t);
 else {
  col=d.y<-.0001?sea(o,d,c,t):sky(d,t);
  float near=length(c-o-d*dot(c-o,d));
  col+=ice*ga((near-.85)*3.1)*.104*smoothstep(.1f,1.f,t);
 }
 // Levitated fragments spiral into two bands and contract before the cut.
 float3 att=0;
 float near=min(dist,d.y<-.0001?-o.y/d.y:100.f);
 for(int i=0;i<64;i++){
  float h=fract(i*.618033989f),j=fract(i*.41421356f);
  float l=smoothstep(.42f+1.9f*h,3.32f+1.52f*h,t)*(1.-smoothstep(5.7f,6.35f,t)) + smoothstep(8.61f,9.02f,t)*(1.-smoothstep(9.45f,9.95f,t));
  float th=j*6.2831853f+t*(.94f+.3f*h)+1.6f*smoothstep(8.55f,9.88f,t);
  float rad=.65f+l*(.57f+.79f*h);
  float3 k=float3(cos(th)*rad, .25*sin(th*3.+t*.4f),sin(th)*rad);
  k.xy=rot(k.xy,(i%3==0?-.57f:.49f)+.12*sin(t*.5));
  k.zy=rot(k.zy,.14+.18*cos(h*6.+t*.42));
  float3 rel=c+k-o;
  float sz=(.016f+.061*pow(fract(float(i)*.718f),5.))*l;
  float along=dot(rel,d);
  if(along>near+sz||sz<.002)continue;
  float3 r=rel-d*along;
  float proj=dot(r,r);
  if(proj<sz*sz){
   float z=sqrt(sz*sz-proj);
   near=along-z;
   float3 nor=normalize(-d*z-r);
   float3 rf=reflect(d,nor);
   col=environment(rf,t,.0)*.76 + (.15+.4*h)*mix(ember,ice,j)*(.21+pow(1.+dot(nor,d),2.));
   if(i%7==1)col+=1.9*mix(ember,ice,step(.5f,h));
  }
 }
 col+=motes(uv,t)*(.67+.29*sin(uv.y));
 float blast=smoothstep(9.62f,10.f,t);
 col+=mix(ice,ember,smoothstep(-.07f,.08f,uv.x))*blast*blast*(.07f+ga(length(uv)*5.)*13.+ga(uv.y*225.)*6.);
 return col;
}
}
