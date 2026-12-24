#include "mocks.inc"
#include "src/Common/SliderThemePolicy.h"
#define NSDictionary NSObject
#define NSException NSObject
#define UIViewContentModeScaleAspectFit 1
@interface NSObject(Alloc)
+(id)alloc;
+(BOOL)isSubclassOfClass:(Class)c;
+(BOOL)instancesRespondToSelector:(SEL)s;
-(id)copy;
@end
@implementation NSObject(Alloc)
+(id)alloc{return [self new];}
+(BOOL)isSubclassOfClass:(Class)c{for(Class i=self;i;i=class_getSuperclass(i))if(i==c)return YES;return NO;}
+(BOOL)instancesRespondToSelector:(SEL)s{return class_respondsToSelector(self,s);}
-(id)copy{return self;}
@end
@interface NSString(Equality)
-(BOOL)isEqual:(NSString *)key;-(NSUInteger)length;
@end
@implementation NSString(Equality)
-(BOOL)isEqual:(NSString *)key{return key && !strcmp(self.UTF8String,key.UTF8String);}
-(NSUInteger)length{return strlen(self.UTF8String);}
@end
@interface NSHashTable<T>:NSMutableArray
+(id)weakObjectsHashTable;
-(void)removeObject:(id)v;-(NSMutableArray *)allObjects;
@end
@implementation NSHashTable
+(id)weakObjectsHashTable{return [self new];}
-(void)removeObject:(id)v{for(int i=0;i<size;i++)if(items[i]==v){items[i]=items[--size];break;}}
-(NSMutableArray*)allObjects{return self;}
@end
@interface NSThread:NSObject
+(BOOL)isMainThread;
@end
@implementation NSThread
+(BOOL)isMainThread{return YES;}
@end
@interface UIView(Mock)
-(instancetype)initWithFrame:(CGRect)f;-(void)layoutSubviews;-(void)setNeedsLayout;
-(void)addSubview:(UIView *)v;-(void)removeFromSuperview;-(void)setValue:(id)v forKey:(NSString*)key;
@property CGRect frame;
@property BOOL userInteractionEnabled,accessibilityElementsHidden,opaque,clipsToBounds;
@property int contentMode;
@end
@implementation UIView(Mock)
@dynamic userInteractionEnabled,accessibilityElementsHidden,opaque,clipsToBounds,contentMode;
-(void)setUserInteractionEnabled:(BOOL)v{assert(!v);}
-(void)setAccessibilityElementsHidden:(BOOL)v{assert(v);}
-(void)setOpaque:(BOOL)v{assert(!v);}
-(void)setClipsToBounds:(BOOL)v{assert(v);}
-(void)setContentMode:(int)v{assert(v==1);}
-(void)layoutSubviews{}
-(void)setNeedsLayout{}
-(void)setValue:(id)v forKey:(NSString*)k{assert(0);}
-(instancetype)initWithFrame:(CGRect)f{self.frame=f;return self;}
-(CGRect)frame{return self.layer.frame;}
-(void)setFrame:(CGRect)f{self.layer.frame=f;self.layer.bounds=f;}
-(void)addSubview:(UIView*)v{[self add:v];}
-(void)removeFromSuperview{UIView *host=self.superview;if(host){assert(host.subviews.count==1);[host.subviews removeAllObjects];}self.superview=nil;}
@end
CLASS(UIImage,NSObject)
@interface UIImageView:UIView { UIImage *img; }
@property(assign)UIImage *image;
@end
@implementation UIImageView
@synthesize image=img;
@end
@interface CCUICAPackageView:UIView { id desc;NSString *name; }
@property(assign) id packageDescription;
@property(assign) NSString *stateName;
@end
@implementation CCUICAPackageView
@synthesize packageDescription=desc,stateName=name;
-(void)setValue:(id)v forKey:(NSString*)k{
 if([k isEqual:@"packageDescription"])self.packageDescription=v;
 else if([k isEqual:@"stateName"])self.stateName=v;
 else assert(0);
}
@end
@interface Track:UIView { CCUICAPackageView *glyph;NSString *parentState; }
@property(assign)NSString *glyphState;
@property(assign)CCUICAPackageView *activeGlyphView;
-(id)glyphPackageDescription;
@end
@implementation Track
@synthesize activeGlyphView=glyph,glyphState=parentState;
-(id)glyphPackageDescription{return glyph.packageDescription;}
@end
static NSMutableArray *keys(void){NSMutableArray *a=[NSMutableArray new];[a addObject:@"activeGlyphView"];return a;}
static id CCField(id v,NSString *k) {
 if(!v)return nil;
 SEL s=NSSelectorFromString(k);return ((id(*)(id,SEL))objc_msg_lookup(v,s))(v,s);
}
static int rev=1,hasCA=1,hasDIY=1,loads;
static UIImage *images[6];
static id theme;
static NSDictionary *CCActive(void){return theme;}
static BOOL CCFlag(id p,NSString *k){return [k isEqual:@"ccbMountlessEnabled"]?hasCA:hasDIY;}
static id CCSafeName(id p){return p;}
static NSUInteger CCLevelThemeGeneration(void){return rev;}
static void CCRefreshThemeView(id v){}
static char stateKey;
#define objc_getAssociatedObject CCPTestAssociatedObject
static id objc_getAssociatedObject(id source,void *key){assert(key==&stateKey);return source?@"oldSetter":nil;}
#include "state.inc"
static BOOL CCLevelThemePackage(id desc){return desc && desc==theme;}
static UIImage *CCLevelThemeImage(CCPLevelIcon i){loads++;return images[i];}
static UIView *heldTrack;
static BOOL CCVHoldVolumeArtwork(UIView *v){return v && v==heldTrack;}
static int queued;
static void CCLevelQueueArtworkUpdate(UIView *v){assert(v);queued++;}
#include "subject.inc"
int main(void){
 theme=[NSObject new];
 assert([CCLevelPackageState([UIView new]) isEqual:@"oldSetter"]);
 assert(!CCLevelPackageState([CCUICAPackageView new]));
 assert(!CCLevelPackageState(nil));
 CCPLevelArtwork *art=[[CCPLevelArtwork alloc] initWithFrame:CGRectMake(0,0,32,32)];
 Track *track=[Track new];
 CCUICAPackageView *source=[CCUICAPackageView new];
 track.activeGlyphView=source;[track add:source];
 source.packageDescription=theme;source.stateName=@"A";
 assert(![art displayTrack:track state:CCPDim covered:NO]);
 assert([art displayTrack:track state:CCPDim covered:YES]);
 CCUICAPackageView *copy=art.subviews.lastObject;
 assert(copy!=source && copy.packageDescription==theme && [copy.stateName isEqual:@"A"]);
 assert(source.superview==track && art.subviews.count==1 && mirrors.count==1);
 source.stateName=@"B";CCLevelThemeStateChanged(source);
 assert([copy.stateName isEqual:@"B"]);
 assert([art displayTrack:track state:CCPBright covered:YES] && copy==art.subviews.lastObject);
 assert(!loads);
 assert(![art displayTrack:track state:CCPBright covered:NO] && !art.subviews.count && !mirrors.count);
 source.packageDescription=[NSObject new];rev++;
 for(int i=0;i<6;i++){
   assert(CCPLevelName(i).length);
   images[i]=[UIImage new];
   for(int cover=0;cover<=1;cover++){
     assert([art displayTrack:track state:i covered:cover]);
     UIImageView *v=art.subviews.lastObject;
     assert(v.image==images[i] && art.subviews.count==1);
   }
 }
 assert(loads==6);
 images[5]=[UIImage new];rev++;
 assert([art displayTrack:track state:CCPBright covered:YES]);
 assert([(UIImageView*)art.subviews.lastObject image]==images[5]);
 images[5]=nil;rev++;
 assert(![art displayTrack:track state:CCPBright covered:YES] && !art.subviews.count);
 for(int i=0;i<100;i++){
   source.packageDescription=theme=[NSObject new];rev++;
   assert([art displayTrack:track state:CCPQuiet covered:YES]);
   assert([(CCUICAPackageView*)art.subviews.lastObject packageDescription]==theme);
   hasCA=0;rev++;
   assert([art displayTrack:track state:CCPQuiet covered:YES] && !mirrors.count);
   assert([(UIImageView*)art.subviews.lastObject image]==images[1]);
   hasDIY=0;rev++;
   assert(![art displayTrack:track state:CCPQuiet covered:YES] && !art.subviews.count);
   hasCA=hasDIY=1;
 }
 assert([art displayTrack:nil state:CCPMuted covered:YES]);
 [art clearArtwork];assert(!art.subviews.count && !mirrors.count);
 // Two independent sliders using one description and the same level.
 Track *left=[Track new], *right=[Track new];
 CCUICAPackageView *v1=[CCUICAPackageView new],*v2=[CCUICAPackageView new];
 left.activeGlyphView=v1;right.activeGlyphView=v2;[left add:v1];[right add:v2];
 v1.packageDescription=theme;v2.packageDescription=theme;
 v1.stateName=@"left";v2.stateName=@"right";
 CCPLevelArtwork *other=[[CCPLevelArtwork alloc] initWithFrame:art.frame];
 assert([art displayTrack:left state:CCPDim covered:YES]);
 assert([other displayTrack:right state:CCPQuiet covered:YES]);
 assert(mirrors.count==2);
 for(int i=0;i<1000;i++){
   v1.stateName=i%2?@"leftA":@"leftB";
   CCLevelThemeStateChanged(v1);
   assert([[(CCUICAPackageView*)art.subviews.lastObject stateName] isEqual:v1.stateName]);
   assert([[(CCUICAPackageView*)other.subviews.lastObject stateName] isEqual:@"right"]);
   assert([other matchesArtworkForTrack:right] && [art matchesArtworkForTrack:left]);
 }
 [art clearArtwork];[other clearArtwork];assert(!mirrors.count);
 puts("PASS 1000 independent state updates on two slider mirrors, getter priority and write-only fallback");
 puts("PASS mock slider view: live CA states, same-value reload, six DIY states, native restoration, missing assets, 100 theme cycles, trackless fallback");
}
