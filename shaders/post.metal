struct FilmParams {float t;int n;int id;float scale;};
constexpr sampler lensSmp(coord::normalized,address::clamp_to_edge,filter::linear);
kernel void filmPass(texture2d<float,access::read_write> dst [[texture(0)]],constant FilmParams &u [[buffer(0)]],uint2 gid [[thread_position_in_grid]]){
 float2 xy=float2(gid)+0.5;
 float2 jit=fract((float(u.id)-.5*(u.n-1))*float2(.75487767,.569840296)+.5)-.5;
 if(u.n>1)xy+=jit;
 float2 uv=(xy-float2(dst.get_width(),dst.get_height())*.5)/float(dst.get_height());uv.y=-uv.y;
 float3 c=TARGET_SCENE(uv,u.t);
 c=select(clamp(c,0.f,70.f),float3(0),!isfinite(c));
 if(u.id>0)c+=dst.read(gid).rgb;
 if(u.id==u.n-1)c/=float(u.n);
 dst.write(float4(c,1),gid);
}
kernel void down(texture2d<float,access::write> dst [[texture(0)]],texture2d<float> src [[texture(1)]],constant FilmParams &u [[buffer(0)]],uint2 gid [[thread_position_in_grid]]){
 float2 uv=(float2(gid)+.5)/float2(dst.get_width(),dst.get_height());
 float2 dx=float2(1.f/src.get_width(),0),dy=float2(0,1.f/src.get_height());
 float3 c = .25*src.sample(lensSmp,uv).rgb;
 c+=.125*(src.sample(lensSmp,uv+dx).rgb+src.sample(lensSmp,uv-dx).rgb+src.sample(lensSmp,uv+dy).rgb+src.sample(lensSmp,uv-dy).rgb);
 c+=.0625*(src.sample(lensSmp,uv+dx+dy).rgb+src.sample(lensSmp,uv+dx-dy).rgb+src.sample(lensSmp,uv-dx-dy).rgb+src.sample(lensSmp,uv-dx+dy).rgb);
 if(u.id==0){float v=max(c.r,max(c.g,c.b));c*=smoothstep(.10f,1.60f,v);}
 dst.write(float4(c,1),gid);
}
kernel void up(texture2d<float,access::write> dst [[texture(0)]],texture2d<float> small [[texture(1)]],texture2d<float> wide [[texture(2)]],constant FilmParams &u [[buffer(0)]],uint2 gid [[thread_position_in_grid]]){
 float2 uv=(float2(gid)+.5)/float2(dst.get_width(),dst.get_height());
 float2 d=.60/float2(wide.get_width(),wide.get_height());
 float3 c=.25*(wide.sample(lensSmp,uv+d).rgb+wide.sample(lensSmp,uv-d).rgb+wide.sample(lensSmp,uv+float2(d.x,-d.y)).rgb+wide.sample(lensSmp,uv+float2(-d.x,d.y)).rgb);
 float3 b=small.read(gid).rgb;
 dst.write(float4(b+.94*c,1),gid);
}
float3 filmicOut(float3 x){return saturate(x*(2.51*x+.03)/(x*(2.43*x+.59)+.14));}
kernel void finalizeImage(texture2d<float,access::write> dst [[texture(0)]], texture2d<float> raw [[texture(1)]],texture2d<float> glow [[texture(2)]],constant FilmParams &u [[buffer(0)]],uint2 gid [[thread_position_in_grid]]){
 float2 uv=(float2(gid)+.5)/float2(dst.get_width(),dst.get_height());
 float2 d=uv-.5;float r2=dot(d,d);
 float2 ca=d*r2*.0027;
 float3 c=float3(raw.sample(lensSmp,uv+ca).r,raw.read(gid).g,raw.sample(lensSmp,uv-ca).b);
 c+=glow.sample(lensSmp,uv).rgb*.034;
 c*=1.-.65*r2;
 c=pow(filmicOut(c),float3(1.f/2.20f));
 float3 q=fract(float3(float2(gid),floor(u.t*60+.5))*float3(.1031f,.11369f,.13787f));
 q+=dot(q,q.yzx+19.19);
 float n=fract((q.x+q.y)*q.z)-.5;
 c+=.015*n;
 dst.write(float4(saturate(c),1),gid);
}
