"""Exercise production symbol discovery and module routing on mock view trees."""
from pathlib import Path
from tempfile import TemporaryDirectory
import os,subprocess as sp
s=Path('Runtime/ModuleGIFRuntime.m').read_text()
symbols=s[s.index('static BOOL decoration('):s.index('BOOL CCPGIFRadioOwner')]
routing=s[s.index('static int buttonSlot('):s.index('// Use the actual icon position')]
mock=Path('Tests/Tint35/mocks.h').read_text().split('@interface ModuleSignals')[0]
mock=mock.replace('return v.owner;', 'return [v.owner isKindOfClass:UIViewController.class] && CCNamed(v.owner,key)?v.owner:nil;')
impl=r'''
#include "src/Common/ModuleGIFTargets.h"
static int identifiedSlot(NSString *name){return CCGIFTarget(name.UTF8String);}
#include "src/Common/ModuleGIFPolicy.h"
#define MAX(a,b) ((a)>(b)?(a):(b))
typedef struct {double x,y;} CGPoint;
#define CGPointMake(a,b) ((CGPoint){a,b})
#define CGRectGetMidX(r) ((r).x+(r).size.width/2)
#define CGRectGetMidY(r) ((r).y+(r).size.height/2)
static BOOL CGRectContainsPoint(CGRect r,CGPoint p) {
    return r.x<=p.x && r.y<=p.y && p.x<r.x+r.size.width && p.y<r.y+r.size.height;
}
@implementation UIView(Coordinates)
-(CGRect)convertRect:(CGRect)r toView:(id)v{return self.layer.frame;}
@end
@implementation NSString(Queries)
-(NSUInteger)length{return strlen(data);}
-(BOOL)isEqual:(NSString*)k{return !strcmp(data,k.UTF8String);}
-(BOOL)hasPrefix:(NSString*)k{return !strncmp(data,k.UTF8String,k.length);}
-(BOOL)hasSuffix:(NSString*)k{return self.length>=k.length && !strcmp(data+self.length-k.length,k.UTF8String);}
-(BOOL)containsString:(NSString*)k{return strstr(data,k.UTF8String)!=NULL;}
-(BOOL)localizedCaseInsensitiveContainsString:(NSString*)k{return [self containsString:k];}
-(NSString*)stringByDeletingPathExtension{
 NSString *t=[NSString new];char *p=strdup(data);*strrchr(p,'.')=0;t->data=p;return t;
}
@end
@implementation CALayer(Symbols)
-(id)delegate{return nil;}
-(NSArray*)sublayers{return nil;}
@end
@interface NSMutableArray(Symbols)
+(instancetype)arrayWithObjects:(const id *)objects count:(NSUInteger)n;
-(BOOL)containsObject:(id)v;
@end
@implementation NSMutableArray(Symbols)
+(instancetype)arrayWithObjects:(const id *)objects count:(NSUInteger)n{
 NSMutableArray *a=[self array];for(int k=0;k<n;k++)[a addObject:objects[k]];return a;
}
-(BOOL)containsObject:(id)v{for(int k=0;k<size;k++)if(items[k]==v)return YES;return NO;}
@end
CLASS(CCUIContentModuleContainerView,UIView)
CLASS(QRCodeController,UIViewController)
CLASS(FlashlightController,UIViewController)
CLASS(GlyphView,UIView)
CLASS(SelectedBackgroundView,UIImageView)
CLASS(MaterialView,UIView)
CLASS(CCPVideoPlate,UIView)
CLASS(CCVTileTint,UIView)
CLASS(DiscView,UIImageView)
CLASS(IconView,UIImageView)
CLASS(FillView,UIView)
@interface Radio:CCUIRoundButton {
 @public UIView *normal,*selectedIcon;
}
-(UIView*)glyphImageView;
-(UIView*)selectedGlyphView;
@end
@implementation Radio
-(UIView*)glyphImageView{return normal;}
-(UIView*)selectedGlyphView{return selectedIcon;}
@end
static id CCField(UIView *v,NSString *s){
 if ([v isKindOfClass:Radio.class]) {
    if ([s isEqual:@"glyphImageView"]) return ((Radio *)v)->normal;
    if ([s isEqual:@"selectedGlyphView"]) return ((Radio *)v)->selectedIcon;
 }
 return v.owner;
}
'''
tests=r'''
static UIView *add(UIView *root,Class type,int x,int y,int size) {
    UIView *v=[type new];v.layer.frame=CGRectMake(x,y,size,size);[root add:v];return v;
}
int main(void) {
 UIView *box=[CCUIContentModuleContainerView new],*host=add(box,CCUIButtonModuleView.class,0,0,76);
 host.layer.bounds=CGRectMake(0,0,76,76);
 box.owner=@"com.apple.control-center.QRCode";assert(buttonSlot(host)==CCGIFQR);
 box.owner=@"com.apple.control-center.CodeScanner";assert(buttonSlot(host)==CCGIFQR);
 box.owner=@"QRCodeModule.bundle";assert(buttonSlot(host)==CCGIFQR);
 box.owner=@"com.apple.control-center.Flashlight";assert(buttonSlot(host)==CCGIFFlashlight);
 box.owner=@"com.apple.control-center.Volume";assert(buttonSlot(host)==-1);
 box.owner=@"third.party.QRCodeModule";assert(buttonSlot(host)==-1);
 box.owner=@"third.party.QRCodeModule.bundle";assert(buttonSlot(host)==-1);
 box.owner=nil;host.owner=[QRCodeController new];assert(buttonSlot(host)==CCGIFQR);
 host.owner=[FlashlightController new];assert(buttonSlot(host)==CCGIFFlashlight);host.owner=nil;
 add(host,UIImageView.class,0,0,76);add(host,UILabel.class,20,20,36);
 add(host,SelectedBackgroundView.class,12,12,52);add(host,DiscView.class,12,12,52);
 add(host,UIImageView.class,2,2,12);
 add(add(host,CCPVideoPlate.class,0,0,76),IconView.class,20,20,36);
 add(add(host,CCVTileTint.class,0,0,76),UIImageView.class,20,20,36);
 add(add(host,MaterialView.class,0,0,76),IconView.class,20,20,36);
 add(add(host,FillView.class,0,0,76),UIImageView.class,20,20,36);
 assert(!glyphs(host).count);
 UIView *anonymous=add(host,UIImageView.class,22,22,32);
 NSArray *targets=glyphs(host);
 assert(targets.count==1 && [targets containsObject:anonymous.layer]);
 add(host,UIImageView.class,21,21,34);assert(!glyphs(host).count);
 UIView *group=add(host,GlyphView.class,0,0,76);
 add(group,SelectedBackgroundView.class,0,0,76);add(group,UILabel.class,0,50,26);
 UIView *icon=add(group,IconView.class,22,22,32);
 targets=glyphs(host);assert(targets.count==1 && [targets containsObject:icon.layer]);
 Radio *radio=[Radio new];radio.layer.bounds=CGRectMake(0,0,62,62);
 UIView *disc=add(radio,SelectedBackgroundView.class,0,0,62);
 radio->normal=add(radio,UIImageView.class,16,16,30);
 radio->selectedIcon=add(disc,UIImageView.class,16,16,30);
 for(int round=0;round<1000;round++) {
   radio.selected=round%2;
   if (!(round%100)) radio->selectedIcon=add(disc,UIImageView.class,14,14,34);
   targets=glyphs(radio);
   assert(targets.count==2 && [targets containsObject:radio->normal.layer]);
   assert([targets containsObject:radio->selectedIcon.layer] && ![targets containsObject:disc.layer]);
 }
 puts("PASS 1000 selected/normal changes with replaced selectedGlyphView inside the round button background.");
 puts("PASS QR, flashlight, unknown vendor, named and anonymous symbols, nested glyphs, video, material, fill, text and ambiguous artwork.");
}
'''
with TemporaryDirectory() as tmp:
    root=Path(tmp)
    (root/'src').symlink_to(Path.cwd())
    path=root/'glyphs.m'
    path.write_text((mock+impl+symbols+routing+tests).replace('#define NSArray NSMutableArray','').replace('NSMutableArray','NSArray'))
    exe=root/'glyphs'
    inc=os.getenv('OBJC_INCLUDE') or sp.check_output(['gcc','-print-file-name=include'],text=True).strip()
    lib=os.getenv('OBJC_LIB') or sp.check_output(['gcc','-print-file-name=libobjc.so'],text=True).strip()
    sp.run([os.getenv('CC_OBJC','clang'),'--ld-path=/usr/bin/ld','-std=gnu11','-O1','-fobjc-runtime=gcc','-fconstant-string-class=NSString','-Werror','-Wno-shadow-ivar','-I'+str(root),'-I'+inc,str(path),'-o',str(exe),lib,'-Wl,-rpath,'+str(Path(lib).parent),'-lm'],check=True)
    sp.run([exe],check=True)
