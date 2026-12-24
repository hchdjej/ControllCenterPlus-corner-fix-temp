#import "SliderTheme.h"

// The original CCUICAPackageView must stay in its system mask. If the
// foreground has to cover that mask, use a second view with the same
// description and drive it from the real package state, not guessed names.
static NSHashTable<CCPLevelArtwork *> *mirrors;

static id property(id target,NSString *key) {
    if (!target || (![target respondsToSelector:NSSelectorFromString(key)] &&
        !class_getInstanceVariable([target class],[@"_" stringByAppendingString:key].UTF8String))) return nil;
    return CCField(target,key);
}
static UIView *nativePackage(UIView *v,int depth) {
    if (!v || depth<0 || [v isKindOfClass:CCPLevelArtwork.class]) return nil;
    if ([v isKindOfClass:objc_lookUpClass("CCUICAPackageView")]) return v;
    if (depth) for (UIView *child in v.subviews) {
        UIView *package=nativePackage(child,depth-1);
        if (package) return package;
    }
    return nil;
}
static UIView *packageFor(UIView *track) {
    if (!track) return nil;
    for (NSString *key in @[@"activeGlyphView",@"glyphContainerView",@"glyphView",@"inactiveGlyphView"]) {
        UIView *glyph=property(track,key);
        if (![glyph isKindOfClass:UIView.class] || glyph==track || ![glyph isDescendantOfView:track]) continue;
        UIView *v=nativePackage(glyph,4);
        if (v) return v;
    }
    return nil;
}
static id descriptionFor(UIView *track,UIView *source) {
    id parent=property(track,@"glyphPackageDescription");
    id child=property(source,@"packageDescription");
    if (!parent || (child && parent!=child && CCLevelThemePackage(child))) return child;
    return parent;
}
static NSString *activeState(UIView *track,UIView *source) {
    NSString *state=CCLevelPackageState(source);
    if (!state.length) state=property(track,@"glyphState");
    return [state isKindOfClass:NSString.class] && state.length?state:nil;
}
static BOOL sameState(NSString *a,NSString *b) {return a==b || [a isEqual:b];}
@interface CCPLevelArtwork ()
- (void)sourceChanged:(UIView *)source;
@end
void CCLevelThemeStateChanged(UIView *view) {
    if (!NSThread.isMainThread || !mirrors.count || [view.superview isKindOfClass:CCPLevelArtwork.class]) return;
    for (CCPLevelArtwork *art in mirrors.allObjects) [art sourceChanged:view];
}

@implementation CCPLevelArtwork {
    __weak UIView *_track,*_source;
    __weak id _descriptionSource;
    UIView *_mirror;
    UIImageView *_picture;
    UIImage *_image;
    NSString *_previous,*_observed;
    NSUInteger _revision;
    CCPLevelIcon _state;
    BOOL _testedImage,_themed,_initial,_watching,_hadSource,_hadDescription,_dirty;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.userInteractionEnabled=NO;
        self.accessibilityElementsHidden=YES;
        self.opaque=NO;
        self.clipsToBounds=YES;
        _initial=YES;
    }
    return self;
}
// Keep watching while a covered track temporarily falls back to PNG or
// the system symbol. A real package may arrive after the first layout.
- (void)watch:(BOOL)needed {
    if (_watching==needed) return;
    _watching=needed;
    if (needed) {
        if (!mirrors) mirrors=[NSHashTable weakObjectsHashTable];
        [mirrors addObject:self];
    } else [mirrors removeObject:self];
}
- (void)removeMirror {
    if (_mirror) {
        [_mirror removeFromSuperview];_mirror=nil;
    }
    _previous=nil;
}
- (void)clearArtwork {
    [self watch:NO];
    _observed=nil;_dirty=NO;_hadSource=NO;_hadDescription=NO;
    [self removeMirror];
    [_picture removeFromSuperview];_picture=nil;
    _track=nil;_source=nil;_descriptionSource=nil;
    _image=nil;_testedImage=NO;_themed=NO;_initial=YES;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    if (_mirror && !CGRectEqualToRect(_mirror.frame,self.bounds)) _mirror.frame=self.bounds;
    if (_picture && !CGRectEqualToRect(_picture.frame,self.bounds)) _picture.frame=self.bounds;
}
- (void)applyState:(id)state {
    if (![state isKindOfClass:NSString.class] || ![state length] || [_previous isEqual:state]) return;
    if ([_mirror respondsToSelector:sel_registerName("setStateName:")]) {
        [_mirror setValue:state forKey:@"stateName"];
        _previous=[state copy];
    }
}
- (BOOL)matchesArtworkForTrack:(UIView *)track {
    if (_initial || _dirty || track!=_track || _revision!=CCLevelThemeGeneration()) return NO;
    if (!_watching) return YES;
    UIView *source=packageFor(track);
    // The old weak reference may already be nil after a route change.
    if (_hadSource!=(source!=nil) || _source!=source) return NO;
    id desc=descriptionFor(track,source);
    if (_hadDescription!=(desc!=nil) || desc!=_descriptionSource) return NO;
    return sameState(activeState(track,source),_observed);
}
- (void)sourceChanged:(UIView *)source {
    UIView *track=_track;
    if (!track || !_watching || _dirty || source==_mirror || CCVHoldVolumeArtwork(track)) return;
    if (source!=_source && ![source isDescendantOfView:track]) return;
    // Ignore delayed events from an obsolete or inactive package.
    UIView *current=packageFor(track);
    if (current!=source && current==_source && _hadSource==(current!=nil)) return;
    if (current==source && source==_source && _revision==CCLevelThemeGeneration() &&
        descriptionFor(track,source)==_descriptionSource) {
        NSString *next=activeState(track,source);
        if (sameState(next,_observed)) return;
        if (next && _mirror) {
            @try {
                [self applyState:next];
                _observed=[next copy];
                return;
            } @catch (NSException *exception) { [self removeMirror]; }
        }
    }
    _dirty=YES;
    CCLevelQueueArtworkUpdate(track);
}
- (BOOL)mirrorDescription:(id)desc {
    // Never retain a previous animation frame when iOS loses its state.
    if (!_observed.length) { [self removeMirror];return NO; }
    @try {
        if (!_mirror) {
            Class cls=objc_lookUpClass("CCUICAPackageView");
            if (![cls isSubclassOfClass:UIView.class] ||
                ![cls instancesRespondToSelector:sel_registerName("setPackageDescription:")] ||
                ![cls instancesRespondToSelector:sel_registerName("setStateName:")]) return NO;
            UIView *v=[[cls alloc] initWithFrame:self.bounds];
            if (!v) return NO;
            v.userInteractionEnabled=NO;v.accessibilityElementsHidden=YES;
            v.contentMode=UIViewContentModeScaleAspectFit;
            [v setValue:desc forKey:@"packageDescription"];
            if ([v respondsToSelector:sel_registerName("packageDescription")] &&
                !CCField(v,@"packageDescription")) return NO;
            // The PNG may still be covering this slot while a package loads.
            // Remove it before attaching the replacement, in the same transaction.
            [_picture removeFromSuperview];_picture=nil;
            _mirror=v;
            [self addSubview:v];
        }
        [self applyState:_observed];
        return YES;
    } @catch (NSException *exception) {
        [self removeMirror];
        return NO;
    }
}
- (BOOL)displayTrack:(UIView *)track state:(CCPLevelIcon)state covered:(BOOL)covered {
    NSDictionary *p=CCActive();
    NSUInteger revision=CCLevelThemeGeneration();
    BOOL packages=CCFlag(p,@"ccbMountlessEnabled");
    BOOL images=CCFlag(p,@"ccbDIYIconEnabled");
    if ((!packages && !images) || !CCSafeName(p[CCTheme])) { [self clearArtwork];return NO; }
    BOOL reset=_initial || track!=_track || revision!=_revision;
    if (reset) {
        [self clearArtwork];_initial=NO;
        _track=track;_revision=revision;
    }
    if (packages && reset) CCRefreshThemeView(track);
    UIView *source=packages?packageFor(track):nil;
    if (packages && (reset || source!=_source)) CCRefreshThemeView(source);
    id desc=packages?descriptionFor(track,source):nil;
    [self watch:packages && track && covered];
    _dirty=NO;
    if (reset || _source!=source || _descriptionSource!=desc ||
        _hadSource!=(source!=nil) || _hadDescription!=(desc!=nil)) {
        [self removeMirror];
        _source=source;_descriptionSource=desc;
        _hadSource=source!=nil;_hadDescription=desc!=nil;
        _themed=CCLevelThemePackage(desc);
    }
    _observed=_watching?[activeState(track,source) copy]:nil;
    BOOL themed=desc && _themed;
    if (CCPChooseLevel(YES,covered,themed,NO)==CCPMirrorCA) {
        if ([self mirrorDescription:desc]) return YES;
        themed=NO;
    } else [self removeMirror];
    if (!themed && images && (!_testedImage || state!=_state)) {
        _image=CCLevelThemeImage(state);_state=state;_testedImage=YES;
    }
    if (CCPChooseLevel(YES,covered,themed,images && _image)!=CCPShowPNG) {
        [_picture removeFromSuperview];_picture=nil;return NO;
    }
    if (!_picture) {
        _picture=[[UIImageView alloc] initWithFrame:self.bounds];
        _picture.contentMode=UIViewContentModeScaleAspectFit;
        [self addSubview:_picture];
    }
    if (_picture.image!=_image) _picture.image=_image;
    return YES;
}
@end
