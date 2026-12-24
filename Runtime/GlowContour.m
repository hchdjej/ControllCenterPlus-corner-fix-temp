#import "Glow.h"
#import "GlowContour.h"

static NSCache *contours;
void CCGDropContourCache(void) { [contours removeAllObjects]; }

// Never snapshot user views. Only the top-left corner of a detached opaque
// layer is needed, once for each new geometry. A circular track is available
// immediately if the renderer cannot provide a usable continuous contour.
void CCGResolveContour(CCGTrack *p,CCGArc *storage) {
    if(!p || !p->samples || p->r<3.8 || p->radius>62) return;
    NSCache *cache=contours;
    if(!cache){contours=cache=[NSCache new];cache.countLimit=40;}
    NSString *k=[NSString stringWithFormat:@"%.4f:%.4f:%.4f:%.4f",p->w,p->h,p->radius,p->inset];
    NSData *data=[cache objectForKey:k];
    if(!data){
        CCGArc arc={0};
        BOOL ok=NO;
        const CGFloat res=4.;
        int dim=(int)ceil(p->radius*1.72*res)+4;
        CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
        CGContextRef ctx=space?CGBitmapContextCreate(NULL,dim,dim,8,dim*4,space,
            kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big):NULL;
        if(space)CGColorSpaceRelease(space);
        if(ctx){
            CALayer *probe=[CALayer layer];
            probe.bounds=CGRectMake(0,0,p->w,p->h);
            probe.contentsScale=res;probe.cornerRadius=p->radius;
            probe.cornerCurve=kCACornerCurveContinuous;
            probe.backgroundColor=UIColor.whiteColor.CGColor;
            probe.masksToBounds=YES;
            CGContextClearRect(ctx,CGRectMake(0,0,dim,dim));
            CGContextTranslateCTM(ctx,0,dim);
            CGContextScaleCTM(ctx,res,-res);
            [probe renderInContext:ctx];
            uint8_t *pixels=CGBitmapContextGetData(ctx);
            int stride=(int)CGBitmapContextGetBytesPerRow(ctx);
            // Normalise the row orientation for bitmap renderers that
            // preserve the Quartz lower-left coordinate system.
            if(pixels && pixels[3]>128 && pixels[(dim-1)*stride+3]<64){
                uint8_t tmp[512*4];
                for(int j=0;j<dim/2;j++){
                    uint8_t *a=pixels+j*stride,*b=pixels+(dim-j-1)*stride;
                    memcpy(tmp,a,dim*4);memcpy(a,b,dim*4);memcpy(b,tmp,dim*4);
                }
            }
            ok=CCGReadContour(*p,pixels,dim,stride,res,&arc);
            CGContextRelease(ctx);
        }
        data=ok?[NSData dataWithBytes:&arc length:sizeof(arc)]:[NSData data];
        [cache setObject:data forKey:k];
    }
    if(data.length==sizeof(CCGArc)) {
        // The cache owns this immutable geometry only during layer creation.
        // Copy it to the caller's stack before handing control to Core Animation.
        if(storage){[data getBytes:storage length:sizeof(*storage)];CCGUseArc(p,storage);}
    } else p->arc=NULL;
}
