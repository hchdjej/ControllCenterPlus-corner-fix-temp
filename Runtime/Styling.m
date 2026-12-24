#import "ModuleGIFRuntime.h"
#import "ModuleGlow.h"
#import "VideoBackdrop.h"
#import "Runtime.h"
#import "Split.h"

// Store only the attributes the tweak owns. Revert them on the next layout when disabled.
@interface ControllCenterPlusCorners : NSObject
@property(nonatomic) CGFloat radius;
@property(nonatomic) BOOL clip;
@property(nonatomic,copy) NSString *curve;
@end
@implementation ControllCenterPlusCorners
@end
static char styleKey,maskKey,tintKey,titleKey,buttonKey;
CGFloat CCPSplitSystemRadius(UIView *view) {
    // Settings notifications can reach the grid before style() restores
    // the live layer. Do not carry a disabled override into the new grid.
    ControllCenterPlusCorners *saved=objc_getAssociatedObject(view,&styleKey);
    return saved?saved.radius:view.layer.cornerRadius;
}
static void style(UIView *v) {
    NSDictionary *p=CCActive();
    ControllCenterPlusCorners *saved=objc_getAssociatedObject(v,&styleKey);
    BOOL round=CCFlag(p,@"ccbRadiusEnabled");
    if (!saved && !round) return;
    CALayer *l=v.layer;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    if (round) {
        if (!saved) {
            saved=[ControllCenterPlusCorners new];
            saved.radius=l.cornerRadius; saved.curve=l.cornerCurve; saved.clip=l.masksToBounds;
            objc_setAssociatedObject(v,&styleKey,saved,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        CGFloat radius=MIN(CCNumber(p[@"ccbRadiusValue"],19,0,38),MIN(v.bounds.size.width,v.bounds.size.height)/2);
        if (![l.cornerCurve isEqual:kCACornerCurveContinuous]) l.cornerCurve=kCACornerCurveContinuous;
        if (l.cornerRadius!=radius) l.cornerRadius=radius;
        if (!l.masksToBounds) l.masksToBounds=YES;
    } else {
        l.cornerRadius=saved.radius; l.cornerCurve=saved.curve; l.masksToBounds=saved.clip;
        objc_setAssociatedObject(v,&styleKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [CATransaction commit];
}
static char sliderRadiusKey;
void CCStyleSlider(UIView *v) {
    style(v); CCPGroupStyle(v); CCPModuleBackground(v,YES);
    NSNumber *saved=objc_getAssociatedObject(v,&sliderRadiusKey);
    NSDictionary *p=CCActive();
    BOOL round=CCFlag(p,@"ccbRadiusEnabled");
    if (!round && !saved) return;
    SEL get=sel_registerName("continuousSliderCornerRadius");
    SEL set=sel_registerName("setContinuousSliderCornerRadius:");
    NSMethodSignature *getter=[v methodSignatureForSelector:get], *setter=[v methodSignatureForSelector:set];
    if (getter.numberOfArguments!=2 || setter.numberOfArguments!=3 ||
        strcmp(getter.methodReturnType,@encode(CGFloat)) || strcmp([setter getArgumentTypeAtIndex:2],@encode(CGFloat))) return;
    CGFloat current=((CGFloat(*)(id,SEL))objc_msgSend)(v,get);
    if (!saved) objc_setAssociatedObject(v,&sliderRadiusKey,@(current),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CGFloat desired=round?v.layer.cornerRadius:saved.doubleValue;
    if (current!=desired) ((void(*)(id,SEL,CGFloat))objc_msgSend)(v,set,desired);
    if (!round) objc_setAssociatedObject(v,&sliderRadiusKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void (*buttonLayoutOriginal)(UIView *,SEL);
static void buttonLayout(UIView *v,SEL cmd) {
    buttonLayoutOriginal(v,cmd);
    if (CCInside(v,@"CCUIContentModule") || objc_getAssociatedObject(v,&styleKey)) { style(v); CCPGroupStyle(v); }
    CCVButtonLayout(v);
    if (CCFlag(CCActive(),@"ccbHideModuleBackground") && CCInside(v,@"CCUIContentModule")) CCPModuleBackground(v,NO);
    CCPGIFButtonLayout(v);
}
static void (*buttonStateOriginal)(UIView *,SEL);
static void buttonState(UIView *v,SEL cmd) {
    buttonStateOriginal(v,cmd);
    if (CCFlag(CCActive(),@"ccbHideModuleBackground") && CCInside(v,@"CCUIContentModule")) CCPModuleBackground(v,NO);
    CCPGIFButtonLayout(v);
}
static void (*containerOriginal)(UIView *,SEL);
static void container(UIView *v,SEL cmd) {
    containerOriginal(v,cmd); style(v); CCPGroupStyle(v); CCPSplitMaterialLayout(v); CCPModuleBackground(v,NO);
    CCPGlowLayout();
}
static void (*contentOriginal)(UIView *,SEL);
static void content(UIView *v,SEL cmd) {
    contentOriginal(v,cmd);
    // Keep the system content container unclipped. Applying the module's
    // custom radius here creates a second, nested rounded clip inside the
    // outer platter; during Control Center's pull/expand animations the two
    // masks can desynchronise and expose dark backing pixels. The outer
    // CCUIContentModuleContainerView and its material/background surfaces are
    // styled separately. If this view was styled by an earlier layout, style
    // still runs when explicitly restoring it below.
    if (!CCFlag(CCActive(),@"ccbRadiusEnabled") && objc_getAssociatedObject(v,&styleKey)) style(v);
    CCPGroupStyle(v); CCPSplitMaterialLayout(v); CCPModuleBackground(v,NO);
    for (UIView *child in v.subviews) {
        if (CCNamed(child,@"MaterialView") || CCNamed(child,@"BackgroundView")) { style(child); CCPGroupStyle(child); }
        CCPSplitMaterialLayout(child);
    }
    CCVContentLayout(v);
    CCPGIFButton(v);
    CCPGlowLayout();
}
static void (*backgroundStyleOriginal)(UIView *,SEL);
static void backgroundStyle(UIView *v,SEL cmd) { backgroundStyleOriginal(v,cmd); style(v); CCPGroupStyle(v); CCPSplitMaterialLayout(v); CCPModuleBackground(v,NO); CCPGlowLayout(); }

static NSString *connectivityKind(UIView *v) {
    UIViewController *owner=CCController(v,@"CCUIConnectivity");
    if (!owner) return nil;
    NSString *name=NSStringFromClass(owner.class);
    if (!name) return nil;
    if ([name containsString:@"Wifi"] || [name containsString:@"WiFi"]) return @"WiFi";
    for (NSString *s in @[@"Airplane",@"Cellular",@"Bluetooth",@"AirDrop",@"Hotspot"])
        if ([name containsString:s]) return s;
    return nil;
}
static void mask(UIView *v,BOOL hidden,UIColor *color) {
    NSNumber *was=objc_getAssociatedObject(v,&maskKey);
    if (hidden) {
        if (!was) objc_setAssociatedObject(v,&maskKey,@(v.hidden),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!v.hidden) v.hidden=YES;
    } else if (was) {
        v.hidden=was.boolValue;
        objc_setAssociatedObject(v,&maskKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    id original=objc_getAssociatedObject(v,&tintKey);
    if (color) {
        if (!original) objc_setAssociatedObject(v,&tintKey,v.backgroundColor ?: NSNull.null,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (![v.backgroundColor isEqual:color]) v.backgroundColor=color;
    } else if (original) {
        v.backgroundColor=original==NSNull.null?nil:original;
        objc_setAssociatedObject(v,&tintKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}
static void updateButton(UIView *v) {
    NSDictionary *p=CCActive();
    BOOL tracked=objc_getAssociatedObject(v,&buttonKey)!=nil;
    if (!tracked && !CCFlag(p,@"ccbHideFocusMaskEnabled") && !CCFlag(p,@"ccbConnectivityHideMaskEnabled") && !CCFlag(p,@"ccbConnColorEnabled")) return;
    NSString *key=connectivityKind(v);
    BOOL focus=CCInside(v,@"FCUI") || CCController(v,@"FCCC")!=nil;
    if (!focus && !key && !CCController(v,@"CCUIConnectivity")) {
        if (!tracked) return;
        p=nil;
    }
    BOOL hide=CCFlag(p,focus?@"ccbHideFocusMaskEnabled":@"ccbConnectivityHideMaskEnabled");
    BOOL keep=CCFlag(p,focus?@"ccbHideFocusMaskMode":@"ccbConnectivityHideMaskMode");
    UIColor *color=nil;
    if (key && CCFlag(p,@"ccbConnColorEnabled")) {
        NSString *fallback=[key isEqual:@"Airplane"]?@"#FF9500":([key isEqual:@"Hotspot"]||[key isEqual:@"Cellular"])?@"#34C759":@"#007AFF";
        color=CCColor(CCStoredColor(p,[NSString stringWithFormat:@"ccbConnColor%@Hex",key],fallback),nil);
    }
    if (!tracked && !hide && !color) return;
    objc_setAssociatedObject(v,&buttonKey,(hide || color)?@YES:nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (NSString *field in @[@"normalStateBackgroundView",@"selectedStateBackgroundView",
                              @"alternateSelectedStateBackgroundView",@"highlightStateBackgroundView"]) {
        if (![v respondsToSelector:NSSelectorFromString(field)]) continue;
        BOOL selected=[field isEqual:@"selectedStateBackgroundView"] || [field isEqual:@"alternateSelectedStateBackgroundView"];
        UIView *layer=CCField(v,field);
        if ([layer isKindOfClass:UIView.class]) mask(layer,hide && !(keep && selected),selected?color:nil);
    }
}
static void (*roundLayoutOriginal)(UIView *,SEL);
static void roundLayout(UIView *v,SEL cmd) { roundLayoutOriginal(v,cmd); updateButton(v); CCPSplitControlChanged(v,NO); CCPGIFRound(v); }
static void (*roundStateOriginal)(UIView *,SEL);
static void roundState(UIView *v,SEL cmd) { roundStateOriginal(v,cmd); updateButton(v); CCPSplitControlChanged(v,YES); CCVConnectionChanged(); CCPGIFRoundChanged(v); }

// Only substitute the system title, never a user's named activity.
static BOOL isFocusTitle(NSString *s,UILabel *label) {
    if (!s.length) return NO;
    static NSSet *names;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        names=[NSSet setWithArray:@[@"Tập trung",@"Tập trung cá nhân",@"Focus",@"专注模式",@"專注模式",
            @"集中モード",@"집중 모드",@"Concentration",@"Fokus",@"Concentración",@"Enfoque",
            @"Foco",@"Full immersion",@"Фокусирование",@"โฟกัส",@"التركيز",@"Odak",
            @"Concentração",@"专注",@"專注",@"Skupienie",@"Keskittyminen",@"Συγκέντρωση"]];
    });
    if ([names containsObject:s]) return YES;
    UIViewController *controller=CCController(label,@"FCCCModule");
    if (!controller) return NO;
    NSBundle *bundle=[NSBundle bundleForClass:controller.class];
    for (NSString *key in @[@"FOCUS_TITLE",@"FOCUS",@"Focus"]) {
        NSString *title=[bundle localizedStringForKey:key value:@"__unavailable__" table:nil];
        if (![title isEqual:@"__unavailable__"] && [s isEqual:title]) return YES;
    }
    return NO;
}
static void focusText(UILabel *label,NSDictionary *p) {
    NSArray *saved=objc_getAssociatedObject(label,&titleKey);
    // The same label may be repurposed when iOS enters another Focus mode.
    if (saved && ![label.text isEqual:saved.lastObject]) {
        objc_setAssociatedObject(label,&titleKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        saved=nil;
    }
    if (!CCFlag(p,@"ccbFocusTitleEnabled")) {
        if (saved) {
            label.text=saved.firstObject;
            objc_setAssociatedObject(label,&titleKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return;
    }
    if (!saved && !isFocusTitle(label.text,label)) return;
    NSString *title=[p[@"ccbFocusTitle"] description];
    if (!title.length) title=CCChinese84()?@"专注模式":@"Tập trung";
    if ([label.text isEqual:title]) return;
    objc_setAssociatedObject(label,&titleKey,@[saved.firstObject ?: label.text,title],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    label.text=title;
}
static void (*focusLayoutOriginal)(UIView *,SEL);
static void focusLayout(UIView *v,SEL cmd) {
    focusLayoutOriginal(v,cmd);
    CCPSplitNoteFocus(v);
    CCVFocusLayout(v,NO);
    CCPGIFButtonLayout(v);
    NSDictionary *p=CCActive();
    CCVisit(v,5,^(UIView *item){
        if ([item isKindOfClass:UILabel.class]) focusText((UILabel *)item,p);
        if (CCNamed(item,@"CCUIRoundButton")) updateButton(item);
    });
}
static void (*addActivityOriginal)(UIView *,SEL);
static void addActivity(UIView *v,SEL cmd) {
    addActivityOriginal(v,cmd);
    if (!CCInside(v,@"CCUIContentModule") && !CCController(v,@"FCCC")) return;
    CCVisit(v,4,^(UIView *child) {
        if (CCNamed(child,@"CCUIRoundButton")) updateButton(child);
    });
}
static void (*focusAppearOriginal)(UIViewController *,SEL);
static void focusAppear(UIViewController *vc,SEL cmd) {
    focusAppearOriginal(vc,cmd);
    CCPSplitNoteFocus(vc.viewIfLoaded);
    CCVFocusLayout(vc.viewIfLoaded,YES);
    NSDictionary *p=CCActive();
    CCVisit(vc.view,6,^(UIView *v){
        if ([v isKindOfClass:UILabel.class]) focusText((UILabel *)v,p);
    });
}
static void (*moduleMaterialOriginal)(UIView *,SEL);
static void moduleMaterial(UIView *v,SEL cmd) {
    moduleMaterialOriginal(v,cmd);
    if (!CCFlag(CCActive(),@"ccbHideModuleBackground")) return;
    // This class also appears outside the module grid.
    UIView *parent=v.superview;
    if (CCNamed(parent,@"CCUIContentModule") || CCNamed(parent,@"CCUIButtonModuleView"))
        CCPModuleBackground(v,NO);
}
void CCInstallStyling(void) {
    HOOK("CCUIControlCenterMaterialView","layoutSubviews",'v',moduleMaterial);
    HOOK("CCUIContentModuleContainerView","layoutSubviews",'v',container);
    HOOK("CCUIContentModuleContentContainerView","layoutSubviews",'v',content);
    HOOK("CCUIContentModuleBackgroundView","layoutSubviews",'v',backgroundStyle);
    HOOK("CCUIButtonModuleView","layoutSubviews",'v',buttonLayout);
    HOOK("CCUIButtonModuleView","_updateForStateChange",'v',buttonState);
    HOOK("_FCUIAddActivityControl","layoutSubviews",'v',addActivity);
    HOOK("CCUIRoundButton","layoutSubviews",'v',roundLayout);
    HOOK("CCUIRoundButton","_updateForStateChange",'v',roundState);
    HOOK("FCUIActivityControl","layoutSubviews",'v',focusLayout);
    HOOK("FCCCModuleViewController","viewDidLayoutSubviews",'v',focusAppear);
}
