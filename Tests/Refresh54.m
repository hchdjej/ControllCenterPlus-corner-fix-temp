#import "src/Tests/Tint35/mocks.h"
#define CCPSplitOrder @"ccbConnectivitySplitOrder"
@interface NSThread:NSObject
+(BOOL)isMainThread;
@end
@implementation NSThread
+(BOOL)isMainThread{return YES;}
@end
@interface NSString(Refresh)
-(BOOL)hasPrefix:(NSString *)prefix;
-(BOOL)containsString:(NSString *)s;
-(BOOL)isEqual:(id)other;
+(id)from:(const char*)s;
@end
@implementation NSString(Refresh)
-(BOOL)hasPrefix:(NSString *)prefix{return !strncmp(data,prefix.UTF8String,strlen(prefix.UTF8String));}
-(BOOL)containsString:(NSString *)s{return strstr(data,s.UTF8String)!=NULL;}
-(BOOL)isEqual:(id)other{return self==other || (other && !strcmp(data,[other UTF8String]));}
+(id)from:(const char*)s{NSString *v=[self new];v->data=s;return v;}
@end
#define NSStringFromClass(cls) [NSString from:class_getName(cls)]
@interface NSMutableArray(Refresh)
-(NSArray *)allObjects;
-(id)mutableCopy;
-(BOOL)containsObject:(id)v;
-(void)removeObjectIdenticalTo:(id)v;
@end
@implementation NSMutableArray(Refresh)
-(NSArray *)allObjects{return self;}
-(id)mutableCopy{
    NSMutableArray *a=[NSMutableArray array];
    for(id v in self)[a addObject:v];
    return a;
}
-(BOOL)containsObject:(id)v{
    for (NSUInteger i=0;i<size;i++)if(items[i]==v)return YES;
    return NO;
}
-(void)removeObjectIdenticalTo:(id)v{
    for (NSUInteger i=0;i<size;i++)if(items[i]==v){items[i]=items[--size];return;}
}
@end
@interface NSDictionary:NSMutableArray {id values[8];}
-(id)get:(id)key;
-(void)put:(id)key value:(id)value;
@end
@implementation NSDictionary
-(id)get:(id)key{
    for(NSUInteger j=0;j<size;j++)if(items[j]==key)return values[j];
    return nil;
}
-(void)put:(id)key value:(id)value{assert(size<8);values[size]=value;[self addObject:key];}
@end
static BOOL CCPUseSplit(id p){return p!=nil;}
#if LEGACY
typedef enum { EditNone, EditVideo, EditGlow, EditStack, EditCells, EditFull } CCEdit;
#endif
#include "edit.inc"
#if LEGACY
static CCEdit changedOptions(NSDictionary *a,NSDictionary *b){
    if (a==b) return EditNone;
    if(!a || !b)return EditFull;
    BOOL same=a.count==b.count;
    for(id k in a)if(![[a get:k] isEqual:[b get:k]])same=NO;
    if(same)return EditNone;
    if(videoOnly(a,b))return EditVideo;
    if(glowOnly(a,b))return EditGlow;
    if(stackEditOnly(a,b))return EditStack;
    return connectionEditOnly(a,b)?EditCells:EditFull;
}
#endif
static void checkEdits(void){
    NSString *keys[]={@"ccbVideoMain",@"ccbGlowStyle",@"ccbStackRow1",
                      @"ccbConnectivitySizeWifi",CCPSplitOrder,@"ccbTheme",@"ccbVideoSlot",@"ccbGlowWidth"};
    CCEdit groups[]={EditVideo,EditGlow,EditStack,EditCells,EditCells,EditFull,EditVideo,EditGlow};
    NSDictionary *a=[NSDictionary new],*b=[NSDictionary new];
    assert(changedOptions(nil,nil)==EditNone && changedOptions(a,nil)==EditFull &&
           changedOptions(nil,b)==EditFull && changedOptions(b,b)==EditNone);
    for (int i=0;i<65536;++i) {
        [a removeAllObjects];[b removeAllObjects];
        CCEdit wanted=EditNone;
        for (int k=0;k<8;k++) {
            int bits=(i>>(2*k))&3;
            if (bits!=1) [a put:keys[k] value:@"old"];
            if (bits!=2) [b put:keys[k] value:bits?@"new":@"old"];
            if (bits) wanted=wanted==EditNone || wanted==groups[k]?groups[k]:EditFull;
        }
        assert(changedOptions(a,b)==wanted);
    }
}
CLASS(CCUIContinuousSliderView,UISlider)
CLASS(MRUContinuousSliderView,UISlider)
CLASS(MediaControlsVolumeSliderView,UIView)
CLASS(MRUVolumeView,UIView)
static NSArray *liveSliders;
static UIView *local,*remote,*wrapper,*newSlider,*leaf;
static int visits,themes,updates,faces,video,cleaned;
@interface UIView(Refresh)
-(void)setNeedsLayout;
@end
@implementation UIView(Refresh)
-(void)setNeedsLayout{self.selected=YES;}
@end
static void CCRefreshThemeView(UIView *v){themes++;v.hidden=YES;}
static void CCLevelThemeRefreshFaces(void){faces++;}
static void update(UIView *v) {
    if(!LEGACY && v==local)assert(leaf.hidden);
    v.accessibilityTraits++;updates++;
}
static int role(id v){return 1;}
#define CCModuleVolume 1
static void CCVSliderLayout(UIView *v,BOOL a,BOOL b){video++;}
static void CCVSliderRemoved(UIView *v){cleaned++;}
#include "sliders.inc"
static void refreshPanel(UIView *panel){
#include "panel.inc"
}
int main(void){
    checkEdits();
    UIView *root=[UIView new],*parent=[CCUIButtonModuleView new],*external=[UIView new];
    [root add:parent];local=[CCUIContinuousSliderView new];[parent add:local];
    leaf=[UIImageView new];[local add:leaf];
    remote=[MRUContinuousSliderView new];[external add:remote];[remote add:[UIImageView new]];
    newSlider=[CCUIContinuousSliderView new];[root add:newSlider];
    wrapper=[MediaControlsVolumeSliderView new];[root add:wrapper];
    [root add:[MRUVolumeView new]];
    for (int k=0;k<93;k++) [root add:[FCUIActivityControl new]];
    liveSliders=[NSArray array];
    [liveSliders addObject:local];[liveSliders addObject:remote];[liveSliders addObject:wrapper];
    refreshPanel(root);
    assert(local.selected && parent.selected && leaf.hidden && remote.selected && external.selected);
    assert(root.selected && newSlider.selected && wrapper.selected && [(UIView*)root.subviews.lastObject selected]);
    assert(remote.accessibilityTraits==1 && newSlider.accessibilityTraits==1 && faces==1 && video==1);
    assert(local.accessibilityTraits==(LEGACY?2:1) && wrapper.accessibilityTraits==(LEGACY?2:1));
    assert(themes==(LEGACY?105:102) && visits==(LEGACY?207:103));
    printf("v%d: PASS 65536 edit combinations + 4 master/identity checks. Mock panel (100 views) and external track: visits=%d, theme calls=%d, slider updates=%d.\n",LEGACY?53:TEST_REVISION,visits,themes,updates);
    visits=themes=updates=faces=0;
    refreshPanel(nil);
    assert(themes==5 && updates==3 && faces==1);
    [wrapper add:[MRUContinuousSliderView new]];
    refreshPanel(root);
    assert(wrapper.accessibilityTraits==(LEGACY?4:3) && [(UIView*)wrapper.subviews.lastObject accessibilityTraits]==1);
    return 0;
}
