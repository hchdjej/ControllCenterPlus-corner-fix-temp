"""Run the actual compact slider owner and artwork code against the small
GNU ABI doubles shared with face37. No on-device gestures are synthesized.
"""
from pathlib import Path
code=Path("src/Tests/Slider36/tests.m").read_text().split("int main(void)")[0]
code=code.replace('static BOOL CCFlag(id p,NSString *k){return [k isEqual:@"ccbMountlessEnabled"]?hasCA:hasDIY;}', r'''
static BOOL squareOn,landscape,openWide,percentage,showCaption,canHide,hidePlate;
static BOOL CCFlag(id p,NSString *k){
    if(!p)return NO;
    if([k isEqual:@"ccbHideModuleBackground"])return hidePlate;
    if([k isEqual:@"ccbSliderSquareEnabled"])return squareOn;
    if([k isEqual:@"ccbSliderLandscapeEnabled"])return landscape;
    if([k isEqual:@"ccbSliderLandscapeMode"])return openWide;
    if([k isEqual:@"ccbSliderPercentEnabled"])return percentage;
    if([k isEqual:@"ccbMountlessEnabled"])return hasCA;
    assert([k isEqual:@"ccbDIYIconEnabled"]);return hasDIY;
}''')
code=code.replace('assert(host.subviews.count==1);[host.subviews removeAllObjects];',
                  'NSMutableArray *k=host.subviews;id rest[20];int n=0;while(k.count){if(k.lastObject!=self)rest[n++]=k.lastObject;[k removeLastObject];}while(n)[k addObject:rest[--n]];')
s=Path("src/Runtime/Sliders.m").read_text()
fill=s[s.index("static CGRect readoutFill("):s.index("static BOOL dragging(")]
fill=fill.replace("result.origin.y","result.y").replace("slider.bounds.origin.y","slider.bounds.y")
apply=s[s.index("static BOOL useHorizontal("):s.index("@interface ControllCenterPlusSliderObserver")]
apply=apply.replace('p[CCTheme]','p')
expansion=s[s.index("static BOOL horizontalExpansion("):s.index("// Set the expanded size on each module controller")]
assert "applySlider(" in apply and "horizontalExpansion(" in expansion
mock=Path('mocks.inc').read_text().replace('double rad;', 'double rad,z;').replace('@property double cornerRadius;','@property double cornerRadius,zPosition;').replace('cornerRadius=rad,frame=box','cornerRadius=rad,zPosition=z,frame=box')
# Compile the symbol painting branch as well as the slider owner. Adapt
# collection subscripting to libobjc's legacy ABI, leaving mask logic intact.
readout=Path('src/Common/SliderReadout.m').read_text()
paint=readout[readout.index('    if (symbol) {'):readout.rindex('    [CATransaction commit];')]
paint=paint.replace('_symbols[i]','[_symbols at:i]').replace('[p[@"ccbHideModuleBackground"] boolValue]','CCFlag(p,@"ccbHideModuleBackground")')
mock=mock.replace('double rad,z;', 'double rad,z,sr;float so;CGSize off;')
mock=mock.replace('@property float opacity;', '@property float opacity,shadowOpacity;@property double shadowRadius;@property CGSize shadowOffset;')
mock=mock.replace('opacity=op,','opacity=op,shadowOpacity=so,shadowRadius=sr,shadowOffset=off,')
mock=mock.replace('+(UIColor*)whiteColor{return [self new];}', '+(UIColor*)whiteColor{static id white;return white?white:(white=[self new]);}')
code=code.replace('UIImage *img;', 'UIImage *img;UIColor *tint;').replace('@property(assign)UIImage *image;', '@property(assign)UIImage *image;@property(assign)UIColor *tintColor;').replace('@synthesize image=img;', '@synthesize image=img,tintColor=tint;')
Path("mocks.inc").write_text(mock)
code+=r'''
#include "src/Common/ModuleGIFPolicy.h"
static BOOL gifEnabled,gifMounted,gifFallback;
static int lastSlot;
static BOOL CCPGIFReady(int slot){return gifEnabled;}
static void CCPGIFSlider(UIView *host,int slot,CGRect box,BOOL show,BOOL fallback){
    gifFallback=fallback;gifMounted=show;lastSlot=slot;
    if(show)assert(box.size.width>0 && box.size.height>0);
}
#include "src/Common/SquareSlider.h"
#include "src/Common/ModuleIDs.h"
#define OBJC_ASSOCIATION_RETAIN_NONATOMIC 0
#define CGRectZero ((CGRect){0})
static char artworkKey,textKey,positionKey,originalGlyph,hiddenGlyphs;
static id retainedArt,retainedText;
static id associated(id v,void *key){
    return key==&artworkKey?retainedArt:key==&textKey?retainedText:nil;
}
#undef objc_getAssociatedObject
#define objc_getAssociatedObject associated
static void objc_setAssociatedObject(id v,void *key,id item,int how){
    assert(key==&textKey || key==&artworkKey);
    if(key==&textKey)retainedText=item;else retainedArt=item;
}
@interface UIView(Front)
-(void)bringSubviewToFront:(UIView*)other;
@end
@implementation UIView(Front)
-(void)bringSubviewToFront:(UIView*)other{[other removeFromSuperview];[self add:other];}
@end
static BOOL expanded,grouped,split,videoFace,gesture,wide,positioned,hidden;
static BOOL identity=YES,inside=YES;
static CCModuleKind kind;
#define CGAffineTransformIsIdentity(t) identity
#define CGRectGetMidX(r) ((r).x+.5*(r).size.width)
#define CGRectGetMidY(r) ((r).y+.5*(r).size.height)
static BOOL CGRectContainsRect(CGRect a,CGRect b){
    return a.x<=b.x && a.y<=b.y && a.x+a.size.width>=b.x+b.size.width && a.y+a.size.height>=b.y+b.size.height;
}
static BOOL CCInside(id v,NSString *name){return inside;}
static CCModuleKind role(id v){return kind;}
static double level;
static BOOL expandedSlider(id v){return expanded;}
static BOOL multipleTracks(id host){return split;}
static BOOL squareSplit(id host){return split;}
static BOOL CCPGroupedView(id v){return grouped;}
static BOOL CCHasWideTrack(id v){return wide;}
static BOOL dragging(id v){return gesture;}
static BOOL CCWideNeedsSymbol(id v){return wide;}
static BOOL CCWideGlyphClipped(id v){return wide;}
static BOOL CCVFrontReadout(id v,BOOL b){return videoFace;}
static BOOL CCVSliderMovie(id v,BOOL b){return videoFace;}
static double levelForSlider(id v,int kind){return level;}
static BOOL CCConfigureWideTrack(id v,BOOL enable,double n){wide=enable;return wide;}
static BOOL replaceGlyph(id v,BOOL enable){hidden=enable && canHide;return hidden;}
static void placeGlyph(id v,BOOL change,CCRect g){positioned=change;}
static NSString *CCSliderCaption(id p){return showCaption?@"saoqiang":nil;}
static CCSliderLayout CCPSquareForSize(CGSize s,id p){return CCPSquareContents(s.width,s.height,percentage,showCaption,0,0);}
static CGRect CCSliderRect(CCRect r){return CGRectMake(r.x,r.y,r.width,r.height);}
#define CGRectGetMinY(r) ((r).y)
static UIView *indicatorView;
@interface Track(Indicator)
-(UIView *)valueIndicatorClippingView;
@end
@implementation Track(Indicator)
-(UIView *)valueIndicatorClippingView{return indicatorView;}
@end
@interface UIView(Conversion)
-(CGRect)convertRect:(CGRect)r toView:(UIView*)view;
@end
@implementation UIView(Conversion)
-(CGRect)convertRect:(CGRect)r toView:(UIView*)view{return self.frame;}
@end
'''+fill+r'''
#define UIImageRenderingModeAlwaysTemplate 2
static CGSize CGSizeMake(double w,double h){return (CGSize){w,h};}
static CGRect CGRectInset(CGRect r,double x,double y){
    return CGRectMake(r.x+x,r.y+y,r.size.width-2*x,r.size.height-2*y);
}
@interface UIColor(Alpha)
+(id)colorWithWhite:(double)w alpha:(double)a;
@end
@implementation UIColor(Alpha)
+(id)colorWithWhite:(double)w alpha:(double)a{return [self new];}
@end
@interface UIImage(Symbol)
+(UIImage*)systemImageNamed:(NSString*)name;
-(UIImage*)imageWithRenderingMode:(int)mode;
@end
@implementation UIImage(Symbol)
+(UIImage*)systemImageNamed:(NSString*)name{
    for(int i=0;i<6;i++)if([name isEqual:CCPLevelName(i)])return images[i];
    assert(0);
}
-(UIImage*)imageWithRenderingMode:(int)mode{assert(mode==2);return self;}
@end
static int clips;
static void clip(UIView *v,CGRect r){clips++;v.layer.mask.frame=r;}
static void validatePainting(void){
    id p=theme;
    NSString *_lastSymbol=nil;
    NSMutableArray<UIImageView*> *_symbols=[NSMutableArray array];
    for(int i=0;i<2;i++){
        UIImageView *v=[UIImageView new];v.layer.mask=[CALayer layer];[_symbols addObject:v];
    }
    int cases=0;
    for(int bright=0;bright<=1;bright++)for(int n=0;n<=100;n++)for(int lines=0;lines<4;lines++){
        CCSliderLayout l=CCPSquareContents(72,72,lines&1,lines&2,13,0);
        CGRect fill=CCSliderRect(CCSliderFill(72,72,NO,n/100.));
        CGRect clear=CGRectMake(0,0,72,fill.y);
        for(int mode=0;mode<5;mode++){
            BOOL _square=mode!=3,_videoForeground=mode==2,symbol=mode!=4;
            hidePlate=mode!=1;clips=0;
'''+paint+r'''
            UIImageView *a=[_symbols at:0],*b=[_symbols at:1];
            if(!symbol){assert(a.hidden && b.hidden);continue;}
            assert(!a.hidden && a.image==images[CCPLevelState(bright,n)]);
            assert(CGRectEqualToRect(a.frame,CCSliderRect(l.glyph)));
            if(mode==0){
                assert(b.hidden && !clips && a.tintColor==UIColor.whiteColor);
                assert(a.layer.shadowOpacity>.9 && a.layer.shadowRadius>0);
                assert(CGRectContainsRect(a.layer.mask.frame,a.bounds));
            }else{
                assert(!b.hidden && clips==2 && a.image==b.image);
                assert(CGRectEqualToRect(a.layer.mask.frame,clear) && CGRectEqualToRect(b.layer.mask.frame,fill));
                assert((a.layer.shadowOpacity>0)==_videoForeground);
            }
            cases++;
        }
    }
    hidePlate=NO;
    printf("PASS %d symbol paints, full masks, transitions, clip and shadow behaviour with 0..2 labels\n",cases);
}

@interface ControllCenterPlusSliderReadout:UIView {BOOL fg,sq;@public BOOL stock;double current;}
@property BOOL videoForeground,square;
@end
@implementation ControllCenterPlusSliderReadout
@synthesize videoForeground=fg,square=sq;
-(void)render:(id)p brightness:(BOOL)b level:(double)v horizontal:(BOOL)horizontal dragging:(BOOL)d
       symbol:(BOOL)use scale:(double)factor fill:(CGRect)fill{
    assert(v==level && d==gesture && horizontal==wide);
    if(sq){
        assert((!use || (hidePlate && !gifEnabled)) && !horizontal && !fg);
        assert(fabs(fill.y+fill.size.height-72)<1e-6 && fill.size.width==72);
        assert(fabs(fill.size.height-72*v)<1e-6);
    }
    stock=use;current=v;
}
@end
'''+apply+expansion+r'''
int main(void){
    theme=[NSObject new];int cycles=0;
    Track *t=[Track new];[[UIView new] add:t];
    t.frame=CGRectMake(0,0,72,72);
    indicatorView=[UIView new];[t add:indicatorView];
    int edges=0;
    for(int i=3;i<=69;i++)for(int j=-6;j<=6;j++){
        double edge=i+j*.5;
        indicatorView.frame=CGRectMake(0,edge,72,72-edge);
        CGRect result=readoutFill(t,NO,1-i/72.);
        double expected=abs(j)<=4?edge:i;
        assert(fabs(result.y-expected)<1e-7 && fabs(result.size.height+expected-72)<1e-7);
        indicatorView.hidden=YES;result=readoutFill(t,NO,1-i/72.);
        assert(fabs(result.y-i)<1e-7);indicatorView.hidden=NO;
        edges++;
    }
    [indicatorView removeFromSuperview];indicatorView=nil;
    printf("PASS %d native fill boundaries, rounding, hidden and displaced indicators\n",edges);
    CCUICAPackageView *source=[CCUICAPackageView new];
    source.packageDescription=theme;source.stateName=@"A";[t add:source];t.activeGlyphView=source;
    for(int i=0;i<6;i++) images[i]=[UIImage new];
    validatePainting();
    // Native glyphs are punched into the original material. A transparent
    // 1x1 needs independent artwork even when both optional lines are off.
    int transparent=0;
    for(int flags=0;flags<32;flags++) for(int bright=0;bright<2;bright++) {
        percentage=!!(flags&1);showCaption=!!(flags&2);canHide=!!(flags&4);
        hasCA=!!(flags&8);hasDIY=!!(flags&16);rev++;
        squareOn=YES;kind=bright?CCModuleBrightness:CCModuleVolume;
        t.frame=CGRectMake(0,0,72,72);
        for(int n=0;n<=100;n++){
            level=n/100.;hidePlate=YES;gesture=(n%2);
            applySlider(t,theme,bright);
            ControllCenterPlusSliderReadout *v=retainedText;
            assert(v && v.square && !wide && !v.videoForeground && v->current==level);
            assert(v->stock==(!hasCA && !hasDIY) && hidden==canHide);
            assert(v.subviews.count==(hasCA || hasDIY));
            assert(t.subviews.count==2 && source.superview==t);
            if(n==30 || n==98 || n==0 || n==100){
                gifEnabled=YES;applySlider(t,theme,bright);
                assert(gifMounted && gifFallback==!canHide && !retainedArt);
                assert(!retainedText || !((ControllCenterPlusSliderReadout*)retainedText)->stock);
                gifEnabled=NO;videoFace=YES;applySlider(t,theme,bright);
                assert(!retainedArt && !retainedText && !hidden && !gifMounted);
                videoFace=NO;expanded=YES;applySlider(t,theme,bright);
                assert(!retainedText && !hidden && !wide);expanded=NO;
                split=YES;applySlider(t,theme,bright);assert(!retainedText && !hidden);split=NO;
                applySlider(t,theme,bright);assert([retainedText square]);
            }
            hidePlate=NO;applySlider(t,theme,bright);
            BOOL png=hasDIY && !hasCA && canHide;
            assert(hidden==png && (retainedText!=nil)==(percentage || showCaption || png));
            assert(!retainedText || !((ControllCenterPlusSliderReadout*)retainedText)->stock);
            transparent++;
        }
        applySlider(t,nil,bright);assert(!hidden && !retainedArt && !retainedText);
    }
    printf("PASS %d transparent 1x1 and restore cycles, 0..100, GIF, CA, PNG, video, expansion, split and disable\n",transparent);
    for(int flags=0;flags<256;flags++) for(int bright=0;bright<2;bright++){
        percentage=!!(flags&1); showCaption=!!(flags&2);
        hasCA=!!(flags&4);hasDIY=!!(flags&8);canHide=!!(flags&16);
        landscape=!!(flags&32);openWide=!!(flags&64);gesture=!!(flags&128);
        rev++;squareOn=YES;expanded=grouped=split=videoFace=NO;
        assert(horizontalExpansion(theme)==openWide && !horizontalExpansion(nil));
        CGRect req=CGRectMake(0,0,72,160);
        t.superview.frame=CGRectMake(0,0,72,72);
        kind=CCModuleOther;assert(CGRectEqualToRect(sliderRect(t,req),req));
        kind=bright?CCModuleBrightness:CCModuleVolume;
        identity=NO;assert(CGRectEqualToRect(sliderRect(t,req),req));identity=YES;
        inside=NO;assert(CGRectEqualToRect(sliderRect(t,req),req));inside=YES;
        split=YES;assert(CGRectEqualToRect(sliderRect(t,req),req));split=NO;
        assert(CGRectEqualToRect(sliderRect(t,req),t.superview.bounds));
        t.frame=sliderRect(t,req);
        BOOL png=hasDIY && !hasCA && canHide;
        BOOL text=percentage || showCaption;
        BOOL draws=text || png;
        for(int n=0;n<=100;n++) {
            level=n/100.;applySlider(t,theme,bright);
            ControllCenterPlusSliderReadout *v=retainedText;
            assert(!wide && hidden==png && positioned==(text && !png));
            assert((v!=nil)==draws);
            assert(source.superview==t && t.subviews.count==1+draws);
            if(!draws)continue;
            assert(v.square && !v.videoForeground && v->current==level);
            assert(!v.layer.zPosition && !v.layer.cornerRadius && !v->stock);
            assert(v.superview==t && v.subviews.count==png);
        }
        gifEnabled=YES;
        applySlider(t,theme,bright);
        assert(gifMounted && lastSlot==(bright?CCGIFBrightness:CCGIFVolume));
        assert(!retainedArt && hidden==canHide && gifFallback==!canHide);
        videoFace=YES;applySlider(t,theme,bright);assert(!gifMounted);
        gifEnabled=NO;
        videoFace=YES;applySlider(t,theme,bright);
        assert(!retainedText && !retainedArt && t.subviews.count==1 && !hidden && !positioned);
        videoFace=NO;applySlider(t,theme,bright);
        assert([retainedText square]==draws);
        expanded=YES;
        req=CGRectMake(0,0,92,250);
        t.superview.frame=CGRectMake(0,0,250,92);
        t.frame=sliderRect(t,req);
        assert(CGRectEqualToRect(t.frame,openWide?t.superview.bounds:req));
        t.superview.frame=CGRectMake(0,0,390,700);
        req=CGRectMake(149,175,92,350);
        CGRect oldHost=sliderRect(t,req);
        assert(openWide?(oldHost.size.width==300 && oldHost.size.height==120):CGRectEqualToRect(oldHost,req));
        applySlider(t,theme,bright);assert(!retainedText && wide==openWide && positioned==openWide);
        expanded=NO;t.frame=CGRectMake(0,0,72,72);
        applySlider(t,theme,bright);assert([retainedText square]==draws && !wide);
        split=YES;applySlider(t,theme,bright);assert(!retainedText && !positioned && !wide);
        split=NO;grouped=YES;t.superview.frame=CGRectMake(0,0,158,72);
        t.frame=sliderRect(t,CGRectMake(0,0,72,72));assert(CGRectEqualToRect(t.frame,t.superview.bounds));
        applySlider(t,theme,bright);assert(![retainedText square] && wide);
        grouped=NO;squareOn=NO;t.frame=landscape?CGRectMake(0,0,158,72):CGRectMake(0,0,72,158);
        applySlider(t,theme,bright);assert(![retainedText square] && wide==landscape);
        assert(horizontalExpansion(theme)==(landscape && openWide));
        applySlider(t,nil,bright);
        assert(!retainedText && !retainedArt && !hidden && !wide && !positioned && t.subviews.count==1);
        cycles++;
    }
    printf("PASS %d native compact cycles, %d level updates, native glyph, labels, theme/DIY, video takeover, horizontal/vertical expansion, group, split and disable\n",cycles,cycles*101);
}
'''
Path("audit.m").write_text(code)
