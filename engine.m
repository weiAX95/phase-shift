#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#import <ImageIO/ImageIO.h>
#import <CoreGraphics/CoreGraphics.h>
#include <stdlib.h>
#include <stdio.h>
#include <math.h>
#include <time.h>
typedef id<MTLTexture> Tex;
typedef id<MTLComputePipelineState> Pipe;
typedef id<MTLCommandBuffer> Cmd;
typedef struct {float t; int n; int id; float scale;} Uniforms;
id<MTLDevice> device;
id<MTLLibrary> library;
Pipe compile(NSString *s){
 NSError *e=nil;
 Pipe p=[device newComputePipelineStateWithFunction:[library newFunctionWithName:s] error:&e];
 if(!p){ NSLog(@"%@",e);exit(2); } return p;
}
Tex texture(int w,int h,int out){
 MTLTextureDescriptor *desc=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:out?MTLPixelFormatRGBA8Unorm:MTLPixelFormatRGBA16Float width:w height:h mipmapped:NO];
 desc.usage=MTLTextureUsageShaderRead|MTLTextureUsageShaderWrite;
 desc.storageMode=out?MTLStorageModeShared:MTLStorageModePrivate;
 return [device newTextureWithDescriptor:desc];
}
void process(Cmd cb, Pipe p, NSArray *tex, Uniforms u){
 id<MTLComputeCommandEncoder> e=[cb computeCommandEncoder];
 [e setComputePipelineState:p]; [e setBytes:&u length:sizeof(u) atIndex:0];
 for(int i=0;i<tex.count;i++) [e setTexture:tex[i] atIndex:i];
 Tex out=tex[0];
 [e dispatchThreads:MTLSizeMake(out.width,out.height,1) threadsPerThreadgroup:MTLSizeMake(8,8,1)];[e endEncoding];
}
void png(void *rgba,int w,int h,NSString *path){
 CGColorSpaceRef cs=CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
 CGDataProviderRef prov=CGDataProviderCreateWithData(NULL,rgba,w*h*4,NULL);
 CGImageRef img=CGImageCreate(w,h,8,32,w*4,cs,kCGImageAlphaNoneSkipLast|kCGBitmapByteOrder32Big,prov,NULL,false,kCGRenderingIntentDefault);
 CGImageDestinationRef dst=CGImageDestinationCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:path],CFSTR("public.png"),1,NULL);
 if(!dst){NSLog(@"Invalid output %@",path);exit(4);}
 CGImageDestinationAddImage(dst,img,NULL); if(!CGImageDestinationFinalize(dst))exit(5);
 CFRelease(dst);CGImageRelease(img);CGDataProviderRelease(prov);CGColorSpaceRelease(cs);
}
NSString *load(NSString *path){
 NSError *error=nil; NSString *str=[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&error];if(!str){NSLog(@"%@",error);exit(1);}return str;
}
int main(int argc,char**argv){@autoreleasepool{
 if(argc<5){fprintf(stderr,"film scene time width file.png|- [samples] [frames] [shutter] [fps]\n");return 1;}
 NSString *kind=@(argv[1]); double time=atof(argv[2]);int width=atoi(argv[3]),height=width*9/16, samples=argc>5?atoi(argv[5]):1, count=argc>6?atoi(argv[6]):1;
 double shutter=argc>7?atof(argv[7]):.48,fps=argc>8?atof(argv[8]):30; NSString *path=@(argv[4]);
 NSString *ns=@{@"coast":@"Planet",@"tunnel":@"Warp",@"core":@"Core",@"portal":@"Gate",@"end":@"End"}[kind];
 device=MTLCreateSystemDefaultDevice();if(!device||!ns)return 2;
 NSString *src=[NSString stringWithFormat:@"#include <metal_stdlib>\nusing namespace metal;\n#define RENDER_W %d\n#define RENDER_H %d\n%@\n#define TARGET_SCENE %@::scene\n%@",width,height,load([NSString stringWithFormat:@"shaders/%@.metal",kind]),ns,load(@"shaders/post.metal")];
 NSError *err=nil; library=[device newLibraryWithSource:src options:nil error:&err];if(!library){fprintf(stderr,"%s\n",[[err localizedDescription] UTF8String]);return 3;}
 Pipe pass=compile(@"filmPass"), reduce=compile(@"down"), combine=compile(@"up"), finish=compile(@"finalizeImage");
 id<MTLCommandQueue> q=[device newCommandQueue];
 Tex color=texture(width,height,0),output=texture(width,height,1);
 Tex small[7],wide[7];for(int i=0;i<7;i++){int w=MAX(2,width>>(i+1)),h=MAX(2,height>>(i+1));small[i]=texture(w,h,0);wide[i]=texture(w,h,0);}
 unsigned char *bytes=malloc(width*height*4);
 double start=clock_gettime_nsec_np(CLOCK_UPTIME_RAW)*1e-9;
 for(int f=0;f<count;f++){@autoreleasepool{
  Cmd cb=[q commandBuffer];
  Uniforms u={.n=samples};
  for(int s=0;s<samples;s++){
   u.id=s;u.t=time+(f+shutter*((s+.5)/samples-.5))/fps;
   process(cb,pass,@[color],u);
  }
  u.t=time+f/fps;
  for(int i=0;i<7;i++){
   u.id=i;
   process(cb,reduce,@[small[i],i==0?color:small[i-1]],u);
  }
  for(int i=5;i>=0;--i){
   u.id=i;
   process(cb,combine,@[wide[i],small[i],i==5?small[6]:wide[i+1]],u);
  }
  process(cb,finish,@[output,color,wide[0]],u);[cb commit];[cb waitUntilCompleted];
  if(cb.error){NSLog(@"%@",cb.error);return 4;}
  [output getBytes:bytes bytesPerRow:4*width fromRegion:MTLRegionMake2D(0,0,width,height) mipmapLevel:0];
  if([path isEqualToString:@"-"]){if(fwrite(bytes,1,width*height*4,stdout)!=width*height*4)return 6;}
  else png(bytes,width,height,count==1?path:[NSString stringWithFormat:@"%@%04d.png",path,f]);
  if(f%30==29||f==count-1){
   double dur=clock_gettime_nsec_np(CLOCK_UPTIME_RAW)*1e-9-start;
   fprintf(stderr,"%s %d/%d %.3fs (%.1fms/frame)\n",argv[1],f+1,count,dur,1000*dur/(f+1));
  }
 }}free(bytes);return 0;
}}
