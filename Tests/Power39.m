#include "src/Tests/Tint35/mocks.h"
#include <dlfcn.h>
@class NSException;
static BOOL enabled=YES,onMain=YES;
static id CCActive(void){return enabled?(id)NSObject.class:nil;}
@interface UIViewController (PowerUI)
-(UIView*)viewIfLoaded;
-(BOOL)isSelected;
@end
@interface CCUIButtonModuleViewController:UIViewController {
 @public UIControl *native;
}
@end
@implementation CCUIButtonModuleViewController
-(UIView*)viewIfLoaded{return native;}
-(BOOL)isSelected{return self.selected;}
@end
CLASS(CCUIMenuModuleViewController,CCUIButtonModuleViewController)
CLASS(CCUILowPowerModuleViewController,CCUIMenuModuleViewController)
@interface OtherController:CCUIButtonModuleViewController @end
@implementation OtherController
-(void)setSelected:(BOOL)state {assert(0 && "specialized setter must never be called");}
@end
static double mockTime;
typedef struct {uint64_t ticket;unsigned step;double due;} Pending;
static Pending pending[64];
static int count,actions;
static BOOL useController,accept;
@class NSError;
CLASS(CCUILowPowerModule,NSObject)
@interface CCUIToggleViewController:CCUIButtonModuleViewController { @public id item; }
-(id)module;
@end
@implementation CCUIToggleViewController
-(id)module{return item;}
@end
#define NOTIFY_STATUS_OK 0
static uint64_t notifyValue;
static int mockStatus;
static int notify_get_state(int token,uint64_t *v) {*v=notifyValue;return mockStatus;}
static void CCVRefreshPowerTint(void) {}
#define dispatch_async(q,work) (work)()
// Exercise the production ABI and selector checks with the GNU runtime.
// Substitute only the method installation, no MobileSubstrate on the host.
#define CCIsGridEncoding(x) NO
#define CCPGridRectEncoding(x) NO
typedef CGSize CGPoint;
static NSUInteger installedHooks;
static void MSHookMessageEx(Class cls,SEL sel,IMP impl,IMP *original) {
    Method m=class_getInstanceMethod(cls,sel);
    *original=method_getImplementation(m);
    if(!class_addMethod(cls,sel,impl,method_getTypeEncoding(m)))method_setImplementation(m,impl);
}
#define HOOK(cls,sel,ret,fn) CCHook(cls,NO,sel,ret,(IMP)fn,(IMP *)&fn##Original)
#include "power.inc"
static void appear(UIViewController *vc,SEL cmd,BOOL animated){}
static void tap(UIViewController *vc,SEL cmd,id sender) {
    assert(sender==vc.viewIfLoaded);actions++;
    BOOL starting=useController?[vc isSelected]:[sender selected];
    if(accept) mockSaving=!starting;
}
static void drain(void){
    while(count){Pending p=pending[--count];mockTime=fmax(mockTime,p.due);checkDue(p.ticket,p.step);}
}
static CCUIButtonModuleViewController *make(Class cls) {
    CCUIButtonModuleViewController *vc=[cls new];
    vc->native=[CCUIButtonModuleView new];return vc;
}
#include "src/Tests/Rapid40.inc"
#include "src/Tests/Power41.inc"
int main(void){
  setbuf(stdout,NULL);
  powerAppearOriginal=powerDisappearOriginal=appear;powerTapOriginal=tap;
  CCUIButtonModuleViewController *vc=make(CCUILowPowerModuleViewController.class);
  assert(canReflect(vc));
  CCUIButtonModuleViewController *wrapped=make(CCUILowPowerModuleViewController.class);
  wrapped->native=[UIControl new];
  assert(!nativeButton(wrapped));
  UIControl *inside=[CCUIButtonModuleView new];[wrapped->native add:inside];
  assert(nativeButton(wrapped)==inside);
  mockSaving=YES;reflectPower(wrapped);assert(inside.selected);
  [wrapped->native add:[CCUIButtonModuleView new]];
  assert(!nativeButton(wrapped));
  mockSaving=NO;reflectPower(wrapped);assert(inside.selected);
  puts("PASS direct/unique wrapped power view, ambiguous sibling controls excluded");
  for(int i=0;i<20000;i++) {
    mockSaving=(i&1)!=0;
    powerAppear(vc,NULL,NO);
    assert(vc.selected==mockSaving && vc->native.selected==mockSaving);
    vc.selected=!!(i&2);vc->native.selected=!!(i&4);
    useController=!!(i&8);
    accept=!!(i&16);
    BOOL before=mockSaving;
    powerTap(vc,NULL,vc->native);
    assert(mockSaving==(accept?!before:before));
    assert(actions==i+1 && count==!accept);
    drain();
    assert(vc.selected==mockSaving && vc->native.selected==mockSaving);
  }
  mockSaving=NO;accept=YES;useController=YES;int prior=actions;
  for(int j=0;j<6;j++){
    vc.selected=vc->native.selected=NO;
    powerTap(vc,NULL,vc->native);assert(mockSaving==!(j%2));
  }
  assert(count==0 && actions-prior==6);
  drain();assert(!vc.selected && !vc->native.selected && !mockSaving);
  powerTap(vc,NULL,vc->native);assert(mockSaving);
  powerDisappear(vc,NULL,YES);vc->native.selected=NO;drain();
  assert(!vc->native.selected && !owner);
  CCUIButtonModuleViewController *other=make(OtherController.class);
  assert(!canReflect(other));powerAppear(other,NULL,YES);
  assert(other->native.selected);
  useController=NO;powerTap(other,NULL,other->native);assert(!mockSaving);
  assert(!other->native.selected);other->native.selected=YES;powerAppear(vc,NULL,YES);drain();assert(other->native.selected);
  assert(!vc->native.selected && !vc.selected);
  vc->native.window=nil;mockSaving=YES;reflectPower(vc);assert(!vc.selected);
  vc->native.window=vc;vc.hidden=YES;reflectPower(vc);assert(!vc.selected);
  vc.hidden=NO;enabled=NO;prior=actions;powerTap(vc,NULL,vc->native);
  assert(actions==prior+1 && !count && !vc->native.selected);
  enabled=YES;onMain=NO;powerTap(vc,NULL,vc->native);assert(!count && !vc.selected);
  puts("PASS 20000 forwarded native action mocks (accept/refuse, controller/button disagree), 6 synchronous rapid presses, detached/replaced/hidden, alternate setter, disabled & off-main");
  onMain=YES;rapidSuite();eventSuite();
}
