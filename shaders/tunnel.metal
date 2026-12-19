namespace Warp {
constant float tau = 6.28318530718;
constant float unit=5.0;
constant float3 ice = float3(.068,.55,1.);
constant float3 gold = float3(1.,.125,.019);
constant float3 blue = float3(.084,.27,.53);
constant float3 dark = float3(.0013,.0022,.0042);
float2 turn(float2 p,float a){float c=cos(a),s=sin(a); return float2(c*p.x-s*p.y, s*p.x+c*p.y);}
float hash(float x) {uint a=as_type<uint>(x+923.f); a=(a^(a>>16)) * 0x7feb352du; a=(a^(a>>15))*0x846ca68bu;a=a^(a>>16);return float(a)*(1.f/4294967296.f);}
float hash2(float2 v){return hash(v.x+v.y*357.97);}
float ramp(float a,float b,float t){return smoothstep(a,b,t);}
float pulse(float x,float a){return exp2(-x*x*a);}
float wrap(float x,float p){return p*(fract(x/p+.5)-.5);}
float wdist(float x,float p){return abs(wrap(x,p));}
float lobe(float x,float r,float a) {return 1.-smoothstep(r-a,r+a,abs(x));}
float line(float x,float r,float aa){return lobe(x,max(aa*.5f,r),aa)*min(1.f,2*r/aa);}
float3 cold(float f){return mix(gold,ice,f);}
float3 stripe(float u,float d,float aa,float3 tint){
 float blur=exp2(-abs(u)*5.0/(d+.012));
 float core=line(u,d,aa);
 return tint*(core*2.8+blur*.24)+core*core*.21*tint*tint;
}

struct Cam {
 float2 origin,ray;
 float z, a,b,c;
};
float depth(Cam cam,float r){
 return max(0.f,(sqrt(max(0.f,cam.b*cam.b+cam.a*(r*r-cam.c)))-cam.b)/cam.a);
}
struct Hit{
 float d; float layer; float variant; float f;
};
void gate(Cam C,thread Hit &hit,float rim,float base,float dz,float width,float span,float kind,float height,float rot,float segmentation){
 float s=depth(C,rim);
 if(s>=hit.d) return;
 float q=C.z+s-base;
 float ringid=floor(q/span);
 float rel=q-span*ringid;
 bool side=rel<dz;
 float d=side?s:s+span-rel;
 if(d>=hit.d)return;
 ringid+=side?0.:1.;
 float2 xy=C.origin+C.ray*d;
 float r=length(xy);
 if(!side && r>rim+width) return;
 float a=atan2(xy.y,xy.x)/tau;
 float phase=a+rot+.116*ringid;
 if(segmentation>0.f && abs(fract(phase*segmentation)-.5)>.452) return;
 hit=Hit{d,kind,side?(rel/dz-1.00001f):saturate((r-rim)/width),phase};
}

float3 panel(float2 q, float gl, float3 light, float aa) {
 float2 id=floor(q);
 float n=hash2(id),n2=hash2(id+79.14);
 float2 p=fract(q)-.5;
 float2 b=.5-abs(p);
 float cut=min(min(b.x,b.y), (b.x+b.y-.046)*.707);
 float seam=ramp(.006-aa,.021+aa,cut);
 float bevel=line(cut-.024,.004,aa)*(.3+.7*step(0.f,p.x+p.y));
 float k=floor(n*6.);
 float2 x=fract(q*float2(3.,2.))-.5;
 float plate=saturate(1.-aa*3.);
 float box=max(abs(p.x)-.39,abs(p.y)-.34);
 float vent=lobe(box+.42,.4,aa)*step(.75f,n);
 float grate=lobe(wrap(p.y+.1*p.x,.052),.016,aa);
 float2 rivet=(b-float2(.072,.092))*float2(1.,1.5);
 float pin=length(rivet);
 float detail=lobe(pin,.017,aa)-.68*lobe(pin,.01,aa);
 float inc=length(x*float2(1.,1.6));
 float rivet2=step(.55f,n2)*line(inc-.16,.015,aa);
 float cage=line(max(abs(x.x)-.474,abs(x.y)-.442),.004,aa);
 float value=.15+.55*n+.29*n2;
 value*=mix(1.,.35+.28*grate,vent);
 value*=.89+.11*seam+.06*hash2(floor(q*float2(30,5)));
 value*=1.-.5*plate*(.6*cage+.95*line(box,.005,aa));
 value*=mix(1.,.11+.89*seam,plate);
 value+=plate*(1.65*bevel+.9*detail+.3*rivet2);
 float3 mat=light*value+dark;
 float2 u=float2(p.x+.19,p.y-.28);
 float orange=step(.75f,n2)*line(u.y,.009,aa)*lobe(u.x,.13,aa)*step(.23f,fract((u.x+.05)*22.));
 mat+=orange*gl*gold*.98;
 return mat;
}

float3 renderHit(Cam C,Hit h,float t,float phase,float speed){
 float d=h.d,z=C.z+d; float2 xy=C.origin+C.ray*d;
 float r=length(xy);
 float a=atan2(xy.y,xy.x)/tau;
 float pixel=max(.00036f,d*1.5f/RENDER_H);
 float za=wdist(z,unit);
 float3 color=float3(0.);
 float3 key=cold(phase);
 float3 fill=cold(1.-phase);
 float3 bronze=float3(.57,.41,.26);
 float3 steel=float3(.27,.39,.55);
 float3 steelLight=mix(steel,bronze,.35+.25*sin(11.*tau*a+z*.22));
 float vis=saturate(1.-d*.033);
 float3 spill=fill*exp(-za*.9);
 float fan=.5+.5*cos(tau*6.*a+sin(z*1.16)*.62);
 float lobe1=pow(fan,7.f);
 float lobe2=pow(.5+.5*cos(13.*tau*a+z*.64),5.f);
 float3 env=steelLight*(.046+.17*lobe1+.074*lobe2);
 float coolSide=.5+.5*cos(2.*tau*a+.84+z*.13);
 float3 copperReflection=float3(1.,.159,.032)*pow(1.-coolSide,6.);
 float3 tealReflection=float3(.217,.63,.79)*pow(coolSide,4.);
 float3 reflectance=copperReflection+tealReflection;
 float3 surfaceFlares=reflectance*(.25+1.77*lobe1+.35*lobe2);
 float specOcc=pow(.5+.5*cos(5.*tau*a+.77-z*.25),2.1);
 env+=surfaceFlares*(.11+.055*specOcc);
 float arcDim=.07+.93*pow(.5+.5*cos(3.*tau*a+h.layer+z*.111),.89);
 float lengthDim=.24+.76*pow(.5+.5*cos(4.*tau*a+.4),2.);
 float visibility=.40+.6*ramp(.0,.85,sin(a*tau*5.+.7)+.15);
 
 float3 goldLight=key*(.013+.16*lobe2+.04*lobe1);
 if(h.layer<.5) {
   // Exterior pressure hull, longitudinal armored conduits.
   float f=fract(a*12.+.5)-.5;
   float x=abs(f);
   float g=ramp(.10,.22,x);
   float3 spec=env*(.11+.38*g)+goldLight*(.11+.31*lobe1)+spill*.02;
   spec*=.43+.57*ramp(.18,.67,za);
   color=panel(float2(a*48.,z*2.+.5),vis,spec,pixel*2.);
   float stripA=.46+.54*ramp(.09,.14,wdist(z,1.25));
   float stripB=.25+.75*ramp(.06,.09,wdist(z,.32));
   float3 lighting=stripe(x-.125,.008,pixel*.9,fill)*stripA;
   lighting+=stripe(x-.083,.0035,pixel,fill)*stripB*.56;
   lighting+=stripe(x-.444,.0025,pixel,key)*lobe(wrap(z+.25,unit),.85,pixel)*.9;
   color+=lighting*(.32+.10*sin(t*5.+z))*lengthDim;
   color+=ramp(.34,.42,x)*.026*key;
   color+=lobe(x-.27,.018,pixel)*spec*1.4;
   color*=.31+.69*ramp(.006,.018,x);
 } else if(h.layer<1.5) {
   // Raised ribs and tracer ports.
   float x=h.variant;
   color=panel(float2(a*72.,z*.82+.5),vis,env*.91+goldLight*.23+fill*.05,pixel*2.);
   color+=stripe(x-.056,.009,pixel*2.,fill)*(.38+step(.33f,fract(z*.5+.22)))*lengthDim;
   color+=stripe(x-.013,.002,pixel*2.,fill)*lengthDim*.39;
   color*=(.28+.72*ramp(.06,.39,za))*.52;
 } else {
   bool interior=h.variant<0;
   float ax=abs(h.variant);
   float phaseA=h.f;
   float radius=r;
   float n=abs(fract(phaseA*12.)-.5);
   float seg=floor(phaseA*12.);
   float u=hash(seg+51.);
   float v=hash(seg+9.);
   float f=fract(phaseA*96.);
   float3 rim=key;
   float aa=pixel;
   if(h.layer>3.5){rim=fill; n=abs(fract(phaseA*20.)-.5);}
   float3 shaft=mix(env*(.24+.18*cos(n*6.28)),goldLight,.2);
   float part=saturate((.47-n)/.06);
   float3 light=shaft+steelLight*(.018+.05*u)+rim*(.017+.042*v);
   float3 bezel=reflectance*(.3+specOcc*.7)*(.07+.43*lobe2);
   float power=.32+.68*v*v;
   float lightMask=(.12+.88*arcDim*power);
   if(h.layer>3.5)lightMask*=.39;
   float3 lamp=rim*lightMask;
   float3 opposite=fill*lightMask;
   if(interior){
     // Recessed electrical stator, filaments and concentric gaskets.
     float ax2=wdist(ax-.5,.5);
     float bar=.4+.6*ramp(.02,.08,wdist(phaseA*16.,1.));
     float gl=exp(-ax2*12.)*bar;
     color=panel(float2(phaseA*80.,ax*3.65),vis,light*(.46+gl*1.4)+bezel*gl,aa*7.);
     color+=stripe(ax-.15,.018,aa*1.7,lamp)*bar;
     color+=stripe(ax-.78,.013,aa*1.7,lamp)*part*.55;
     color+=stripe(ax-.85,.006,aa*1.7,lamp)*part*.35;
     color+=stripe(n-.25,.037,aa*2.1,opposite)*lobe(ax-.46,.11,aa)*.5;
     color+=.046*gl*lamp;
     color*=.35+.65*ramp(.0,.009,wdist(phaseA*40.,1.));
   } else {
     float arc=fract(phaseA*12.);
     float cover=(.45+.55*part)*(.68+.22*cos(ax*22.-u*3.));
     float gl=exp(-ax*12.)*part+exp(-abs(ax-.63)*15.)*.41;
     float bevel=exp(-abs(ax-.20)*90.)+exp(-abs(ax-.686)*99.);
     float3 ambient=light*(cover*.41+.18*gl+bevel*1.15);
     ambient+=lamp*gl*.185+bezel*(.21+.21*pow(1.-ax,4.)+.29*bevel);
     color=panel(float2(phaseA*48.,ax*4.77),vis,ambient,aa*4.2);
     color+=stripe(ax-.053,.009,aa,lamp)*part;
     color+=stripe(ax-.096,.003,aa,lamp)*part*.47;
     color+=stripe(ax-.574,.006,aa,lamp)*(.15+.85*step(.37f,u))*part*.47;
     color+=stripe(ax-.613,.003,aa,lamp)*part*.48;
     color+=stripe(ax-.66,.004,aa,lamp)*lobe(f-.5,.19,aa*10.)*.42;
     color+=stripe(n-.317,.009,aa*2.7,opposite)*lobe(ax-.36,.071,aa)*.41;
     color+=stripe(n-.392,.008,aa*2.7,opposite)*lobe(ax-.36,.071,aa)*.41;
     color+=stripe(arc-.5,.046,aa*1.7,opposite)*lobe(ax-.857,.018,aa)*step(.36f,v);
     color*=.19+.81*ramp(.006,.023,wdist(phaseA*12.,1.));
     color*=.73+.27*ramp(.008,.037,wdist(ax+.047,.25));
     color+=bevel*bezel*(.48+1.6*lobe1);
   }
 }
 return color;
}

float3 field(Cam C,float d,float t,float shift,float accel){
 float3 col=float3(0);
 // Volumetric streak shells.
 for(int i=0;i<11;i++){
   float layer=float(i),r=.57+.151*layer;
   float p=depth(C,r);
   if(p>d||p<.035)continue;
   float2 xy=C.origin+C.ray*p;
   float a=atan2(xy.y,xy.x)/tau;
   float z=C.z+p;
   float cells=37.+2.*layer;
   float idx=floor(a*cells)+73.*layer;
   float rnd=hash(idx+21.235);
   float q=a*cells-floor(a*cells)-.12-.76*hash(idx);
   float x=q*tau*r/cells;
   float span=4.2+4.*hash(idx+123.02);
   float b=abs(wrap(z+13.56*rnd,span));
   float s=.3+.55*hash(idx+66.);
   float blur=s*(.055+.25*rnd+accel*.53);
   float dust=line(x,.00042+.0009*rnd,.0001+p*.0017)*exp(-b/blur)*ramp(.01,.10,p);
   float3 hue=cold(mix(shift,1.-shift,step(.5f,hash(idx+512.))));
   col+=dust*hue*(.17+.39*rnd+accel*1.15)*(1.+s);
 }
 return col;
}
float3 scene(float2 uv,float t){
 float jitter=fract(52.982f*fract(dot(float2(floor(uv*RENDER_H)),float2(.06711056,.00583715))));
 float u=t-20.+(fract(jitter+fract(t*4873.231f))-.5)*.00137;
 float shift=ramp(3.55,4.33,u);
 float boost=ramp(3.87,4.29,u);
 float rush=ramp(6.45,7.9,u);
 float accel=boost+.8*rush;
 float out=ramp(7.42,8.,u);
 float z=-1.12+u*10.+max(u-4.,0.f)*7.+15.*pow(max(0.f,u-6.8),2.);
 float roll=.1-.45*u+.43*sin(2.12*u)-2.7*ramp(3.5,4.7,u)-1.15*max(u-4.,0.f);
 float2 drift=float2(.37*sin(u*2.55),.32*sin(1.8*u+.32))*ramp(.0,.66,u)*(1.-rush);
 float2 tilt=float2(.165*sin(2.33*u),.123*sin(3.1*u+.52))*ramp(.05,.55,u)*(1.-rush);
 float focus=.62-.085*shift-.13*rush+.045*sin(u*2.7);
 float2 p=uv*(1.+.087*dot(uv,uv));
 float2 ray=turn((p-tilt)/focus,roll);
 Cam C=Cam{drift,ray,z,max(dot(ray,ray),1.e-8f),dot(drift,ray),dot(drift,drift)};
 Hit h=Hit{min(60.f,depth(C,2.31)),0,0,0};
 float2 xy=C.origin+C.ray*h.d;
 float a=atan2(xy.y,xy.x)/tau;
 for(int i=0;i<2;i++){
   float r=1.909+.186*i;
   float d=depth(C,r);
   if(d>=h.d)continue;
   xy=C.origin+C.ray*d;
   float q=wdist(atan2(xy.y,xy.x)*12./tau,1.);
   if(q<.092)h=Hit{d,1,q,0};
 }
 gate(C,h,1.037,0.,.68,1.14,unit,2.,0.,u*.042,0.);
 gate(C,h,.927,.17,.31,.19,unit,3.,0.,u*.041,12.);
 gate(C,h,1.234,-.284,.31,.79,unit,3.,0.,u*.031,12.);
 gate(C,h,1.327,2.,.27,.96,unit,4.,0.,-u*.026,20.);
 gate(C,h,1.246,2.034,.18,.12,unit,4.,0.,-u*.026,20.);
 float3 col=renderHit(C,h,t,shift,accel);
 float3 center=mix(cold(1.-shift),cold(shift),.27);
 float fog=1.-exp(-pow(h.d*.052,1.91));
 col*=1.-fog;
 float rad=length(p-tilt);
 col+=center*fog*(.117+4.8*exp(-rad*59.f));
 col+=center*.056*exp(-abs((p-tilt).y)*310.-rad*3.);
 col+=field(C,h.d,t,shift,accel);
 col+=float3(.25,.68,1.)*4.*pulse(rad,18000.);
 col*=.87+.14*pow(.5+.5*cos(u*12.56637),4.);
 col+=float3(1.,.58,.34)*22.*out*out*exp(-rad*10.*(1.-out));
 return col;
}
}
