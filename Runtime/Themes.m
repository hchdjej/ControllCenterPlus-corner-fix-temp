#import "MusicTheme.h"
#import "ModuleGIFRuntime.h"
#import "SliderTheme.h"
#import "Runtime.h"
#import "VideoBackdrop.h"
#import "IconMap.h"
#import "ThemeReload.h"
#import "Artwork.h"
#import <stdatomic.h>
static atomic_bool tripleDisplay=true;

static NSCache *files,*themeImages;
// Cache decoded image cost separately from cheap path and package lookups.
// Oversized images remain available to the caller at their original scale.
enum { CCPThemeImageBudget=12*1024*1024 };
static NSUInteger themeImageCost(size_t row,size_t height) {
    if (!height || row>CCPThemeImageBudget/height) return 0;
    return row*height;
}
static void rememberThemeImage(NSString *key,UIImage *image) {
    CGImageRef pixels=image.CGImage;
    if (!pixels) return;
    NSUInteger cost=themeImageCost(CGImageGetBytesPerRow(pixels),CGImageGetHeight(pixels));
    if (cost) [themeImages setObject:image forKey:key cost:cost];
}
static NSDictionary *iconNames;
static __thread BOOL searching;
static __thread unsigned requestDepth;
static NSUInteger refreshFiles;
static char lastImageKey,customKey,imagePassKey;
static NSUInteger imagePass;
static char themeRootKey;
BOOL CCPIsThemeRoot(CALayer *layer) {
    return objc_getAssociatedObject(layer,&themeRootKey)!=nil;
}
BOOL CCPIsThemePNG(UIImageView *view) {
    return objc_getAssociatedObject(view.image,&customKey)!=nil;
}
void CCThemeBeginPresentation(void) {
    if (NSThread.isMainThread) atomic_store(&tripleDisplay,UIScreen.mainScreen.scale>=3);
    // Re-ask the image provider on the next CC presentation for mapped
    // images not supplied by our theme. Other tweaks may have changed.
    if (CCFlag(CCActive(),@"ccbDIYIconEnabled")) imagePass++;
}
static BOOL moduleBundle(NSString *path) {
    if (![path isKindOfClass:NSString.class]) return NO;
    return [path containsString:@"/ControlCenter/Bundles/"] ||
        [path.lastPathComponent hasPrefix:@"ControlCenter"] ||
        [path.lastPathComponent hasPrefix:@"CCUI"];
}
void CCInvalidateThemeFiles(void);
static char sourceKey,packageKey,stateKey,updatedKey;
static NSUInteger generation;
static BOOL usePackages,useImages;
static void notifyMusicTheme(void) {
    if (!objc_lookUpClass("CCPMusicPanel")) return;
    dispatch_async(dispatch_get_main_queue(),^{
        [NSNotificationCenter.defaultCenter postNotificationName:CCPMThemeNotice object:nil];
    });
}

// Save the request rather than an old path inside the previously chosen theme.
static id (*describeOriginal)(id,SEL,NSString *,NSBundle *);
static id describe(id cls,SEL sel,NSString *name,NSBundle *bundle) {
    id desc=nil;
    requestDepth++;
    @try {desc=describeOriginal(cls,sel,name,bundle);}
    @finally {requestDepth--;}
    if (desc && [name isKindOfClass:NSString.class] && [bundle isKindOfClass:NSBundle.class])
        objc_setAssociatedObject(desc,&packageKey,@[[name copy],bundle],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return desc;
}
static void (*packageStateOriginal)(UIView *,SEL,NSString *);
static void packageState(UIView *v,SEL sel,NSString *name) {
    if (!name || [name isKindOfClass:NSString.class])
        objc_setAssociatedObject(v,&stateKey,name,OBJC_ASSOCIATION_COPY_NONATOMIC);
    packageStateOriginal(v,sel,name);
    // A theme can exchange its inner glyph layers without laying out the
    // package again. Rebind them before this state change is committed.
    CCPGIFPackageChanged(v);
    CCVArtworkState(v);
    CCLevelThemeStateChanged(v);
}

void CCInvalidateThemeFiles(void) {
    [files removeAllObjects];[themeImages removeAllObjects];CCResetArtwork();
    usePackages|=CCFlag(CCActive(),@"ccbMountlessEnabled");
    useImages|=CCFlag(CCActive(),@"ccbDIYIconEnabled");
    refreshFiles=++generation;
    notifyMusicTheme();
}
void CCReloadThemes(NSDictionary *previous,NSDictionary *next) {
    BOOL different=![(previous[CCTheme] ?: @"") isEqual:(next[CCTheme] ?: @"")];
    BOOL packages=CCFlag(next,@"ccbMountlessEnabled"),images=CCFlag(next,@"ccbDIYIconEnabled");
    BOOL changeCA=packages!=CCFlag(previous,@"ccbMountlessEnabled") || (different && packages);
    BOOL changePNG=images!=CCFlag(previous,@"ccbDIYIconEnabled") || (different && images);
    if (!changeCA && !changePNG) return;
    [files removeAllObjects];[themeImages removeAllObjects];
    CCResetArtwork();
    // A suspended module can skip several changes. Refresh it when seen again.
    usePackages|=changeCA;
    useImages|=changePNG;
    generation++;
    notifyMusicTheme();
    CCCheckTheme();
}

static NSString *themeDirectory(NSDictionary *p,uint64_t revision) {
    NSString *name=CCSafeName(p[CCTheme]);
    if (!name) return nil;
    NSString *key=[NSString stringWithFormat:@"directory:%llu:%@",(unsigned long long)revision,name];
    NSString *folder=[files objectForKey:key];
    if (!folder) {
        folder=CCThemeFolder(name);
        if (folder) [files setObject:folder forKey:key];
    }
    return folder;
}
static BOOL insideThemeRoot(NSString *path) {
    for (NSString *root in CCThemeRoots()) {
        if ([path hasPrefix:[root stringByAppendingString:@"/"]]) return YES;
    }
    return NO;
}
// Only resolve a directory when there is a readable CAML document. Negative results
// are cached until preferences change. No system resource is overwritten.
static NSString *resolvePackage(NSBundle *bundle,NSString *origin,NSString *request,NSString *ext) {
    if (searching || ![request isKindOfClass:NSString.class] || !request.length) return nil;
    uint64_t revision=CCArtworkRevision119();
    NSDictionary *p=CCActive();
    if (!CCFlag(p,@"ccbMountlessEnabled")) return nil;
    if (!requestDepth && !moduleBundle(bundle.bundlePath) && !moduleBundle(origin)) return nil;
    if (ext && ![ext isKindOfClass:NSString.class]) return nil;
    NSString *name=request.lastPathComponent;
    if ([name.pathExtension.lowercaseString isEqual:@"ca"]) name=name.stringByDeletingPathExtension;
    else if (![ext.lowercaseString isEqual:@"ca"]) return nil;
    if (!CCSafeName(name)) return nil;
    searching=YES;
    @try {
        NSString *root=themeDirectory(p,revision);
        if (!root) return nil;
        NSString *source=CCSafeName(origin ?: bundle.bundlePath.lastPathComponent) ?: @"";
        NSString *cacheKey=[NSString stringWithFormat:@"%llu|%@|%@|%@",(unsigned long long)revision,root,source,name];
        id prior=[files objectForKey:cacheKey];
        if (prior && ![prior isKindOfClass:NSString.class]) return nil;
        if (prior && [NSFileManager.defaultManager isReadableFileAtPath:[prior stringByAppendingPathComponent:@"main.caml"]]) return prior;
        NSMutableArray *bases=[NSMutableArray arrayWithObject:name];
        NSRange suffix=[name rangeOfString:@"-D" options:NSBackwardsSearch];
        NSString *stem=name;
        if (suffix.location!=NSNotFound && suffix.location>0) {
            stem=[name substringToIndex:suffix.location];
            [bases addObject:stem];
        }
        // Two included theme packages ship exclusively with the -D73 suffix.
        NSString *fallback=[stem stringByAppendingString:@"-D73"];
        if (![fallback isEqual:name]) [bases addObject:fallback];
        NSDictionary *archive=nil;
        for (NSString *b in bases) {
            NSString *ca=[b stringByAppendingPathExtension:@"ca"];
            NSArray *choices=source.length?@[[source stringByAppendingPathComponent:ca],
                [NSString stringWithFormat:@"%@-%@",source,ca],ca]:@[ca];
            // Preserve old root layouts and the module-specific directory
            // before trying a generic package shared between two controls.
            for (NSString *choice in choices) {
                for (NSString *relative in @[choice,[@"Bundle" stringByAppendingPathComponent:choice]]) {
                    NSString *path=[root stringByAppendingPathComponent:relative];
                    if (![NSFileManager.defaultManager isReadableFileAtPath:[path stringByAppendingPathComponent:@"main.caml"]]) {
                        if (!archive) archive=CCArtworkContents119(root,revision);
                        path=CCPackedPackage(archive,relative);
                    }
                    if (path) { [files setObject:path forKey:cacheKey]; return path; }
                }
            }
        }
        [files setObject:NSNull.null forKey:cacheKey]; return nil;
    } @finally { searching=NO; }
}
static NSString *package(NSBundle *b,NSString *name,NSString *ext) {
    return resolvePackage(b,nil,name,ext);
}
static NSString *(*path2Original)(NSBundle *,SEL,NSString *,NSString *);
static NSString *path2(NSBundle *b,SEL s,NSString *n,NSString *e) {
    return package(b,n,e) ?: path2Original(b,s,n,e);
}
static NSString *(*path3Original)(NSBundle *,SEL,NSString *,NSString *,NSString *);
static NSString *path3(NSBundle *b,SEL s,NSString *n,NSString *e,NSString *dir) {
    return package(b,n,e) ?: path3Original(b,s,n,e,dir);
}
static NSURL *urlFor(NSBundle *b,NSString *n,NSString *e) {
    NSString *path=package(b,n,e);
    return path?[NSURL fileURLWithPath:path isDirectory:YES]:nil;
}
static NSURL *(*url2Original)(NSBundle *,SEL,NSString *,NSString *);
static NSURL *url2(NSBundle *b,SEL s,NSString *n,NSString *e) {
    return urlFor(b,n,e) ?: url2Original(b,s,n,e);
}
static NSURL *(*url3Original)(NSBundle *,SEL,NSString *,NSString *,NSString *);
static NSURL *url3(NSBundle *b,SEL s,NSString *n,NSString *e,NSString *dir) {
    return urlFor(b,n,e) ?: url3Original(b,s,n,e,dir);
}
static NSURL *(*url4Original)(NSBundle *,SEL,NSString *,NSString *,NSString *,NSString *);
static NSURL *url4(NSBundle *b,SEL s,NSString *n,NSString *e,NSString *dir,NSString *loc) {
    return urlFor(b,n,e) ?: url4Original(b,s,n,e,dir,loc);
}
static id (*loadCAOriginal)(id,SEL,NSURL *,NSString *,NSDictionary *,NSError **);
static id loadCA(id obj,SEL s,NSURL *url,NSString *type,NSDictionary *opts,NSError **err) {
    if (url.isFileURL && (requestDepth || moduleBundle(url.path)) && CCFlag(CCActive(),@"ccbMountlessEnabled") && !insideThemeRoot(url.path) && !CCIsArtworkCache(url.path)) {
        NSURL *folder=[url.lastPathComponent isEqual:@"main.caml"]?url.URLByDeletingLastPathComponent:url;
        NSString *source=nil;
        for (NSString *part in folder.path.pathComponents.reverseObjectEnumerator) {
            if ([part hasSuffix:@".bundle"] || [part hasSuffix:@".framework"]) { source=part; break; }
        }
        NSString *path=[folder.pathExtension.lowercaseString isEqual:@"ca"]?
            resolvePackage(nil,source,folder.lastPathComponent,@"ca"):nil;
        if (path) {
            NSURL *alt=[NSURL fileURLWithPath:path isDirectory:YES];
            @try {
                id result=loadCAOriginal(obj,s,alt,@"com.apple.coreanimation-bundle",opts,NULL);
                if (result) {
                    // In this path the description may still have the system
                    // URL. Mark only the root of the redirected package.
                    id root=CCField(result,@"rootLayer");
                    if ([root isKindOfClass:CALayer.class])
                        objc_setAssociatedObject(root,&themeRootKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                    return result;
                }
            } @catch (NSException *ex) { /* Let the caller use its original resource. */ }
        }
    }
    return loadCAOriginal(obj,s,url,type,opts,err);
}
static id (*mediaPackageOriginal)(id,SEL,NSString *);
static id mediaPackage(id obj,SEL s,NSString *n) {
    if (!CCFlag(CCActive(),@"ccbMountlessEnabled")) return mediaPackageOriginal(obj,s,n);
    NSURL *url=nil;
    requestDepth++;
    @try {url=urlFor([NSBundle bundleForClass:[obj class]],n,@"ca");}
    @finally {requestDepth--;}
    if (url && loadCAOriginal) {
        @try {
            id result=loadCAOriginal(NSClassFromString(@"CAPackage"),sel_registerName("packageWithContentsOfURL:type:options:error:"),
                url,@"com.apple.coreanimation-bundle",nil,NULL);
            if (result) return result;
        } @catch (NSException *ex) { /* Invalid media theme, keep system controls. */ }
    }
    return mediaPackageOriginal(obj,s,n);
}
// Explicit scale avoids UIKit filename variants and implicit screen lookup.
static UIImage *themePNG(NSString *path,CGFloat scale) {
    // Take a private copy so an in-place edit cannot invalidate a mapped
    // backing store while UIKit is lazily decoding the previous image.
    NSData *bytes=[NSData dataWithContentsOfFile:path options:0 error:nil];
    return bytes.length?[UIImage imageWithData:bytes scale:scale]:nil;
}
static UIImage *lookupImage(NSString *name,NSBundle *b,BOOL level) {
    if (searching || ![name isKindOfClass:NSString.class] || !name.length) return nil;
    uint64_t revision=CCArtworkRevision119();
    NSDictionary *p=CCActive();
    if (!CCFlag(p,@"ccbDIYIconEnabled")) return nil;
    // An unscoped systemImageNamed: request must retain its system image.
    // Apply generic symbols later, to actual CC views only.
    if (!level && !requestDepth && !moduleBundle(b.bundlePath)) return nil;
    NSString *key=level?name:iconNames[name];
    if (!key && b) {
        NSString *source=b.bundlePath.lastPathComponent;
        if (source.length) key=iconNames[source];
    }
    if (!key) return nil;
    searching=YES;
    @try {
        NSString *root=themeDirectory(p,revision);
        if (!root) return nil;
        NSString *path=[[root stringByAppendingPathComponent:@"diy"] stringByAppendingPathComponent:key];
        // A worker request on a 3x screen must not populate a 2x icon.
        BOOL triple=NSThread.isMainThread ? UIScreen.mainScreen.scale>=3 : atomic_load(&tripleDisplay);
        NSString *cacheKey=[NSString stringWithFormat:@"%llu|%@|%@|%@|%d",(unsigned long long)revision,path,name,b.bundleIdentifier,triple];
        id cached=[themeImages objectForKey:cacheKey];
        if (cached) return [cached isKindOfClass:UIImage.class]?cached:nil;
        NSArray *variants=triple?@[@"@3x",@"@2x",@""]:@[@"@2x",@"@3x",@""];
        NSDictionary *archive=nil;
        for (NSString *suffix in variants) {
            NSString *f=[path stringByAppendingFormat:@"%@.png",suffix];
            CGFloat scale=[suffix isEqual:@"@3x"]?3:([suffix isEqual:@"@2x"]?2:1);
            UIImage *image=themePNG(f,scale);
            if (!image) {
                if (!archive) archive=CCArtworkContents119(root,revision);
                image=CCPackedImage(archive,f.lastPathComponent,scale);
            }
            if (!image) continue;
            image=[image imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
            objc_setAssociatedObject(image,&customKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            rememberThemeImage(cacheKey,image); return image;
        }
        // Also support a theme's existing AppIcon, Assets and Symbols
        // directories. Only recognized requests qualify, with DIY first.
        NSMutableArray *bases=[NSMutableArray new];
        // Existing translated names keep priority. Also accept the original
        // system symbol and the short module name directly in diy.
        NSString *shortBundle=CCSafeName(b.bundlePath.lastPathComponent);
        if (CCSafeName(name) && ![name isEqual:key])
            [bases addObject:[@"diy" stringByAppendingPathComponent:name]];
        if (shortBundle && iconNames[shortBundle])
            [bases addObject:[@"diy" stringByAppendingPathComponent:shortBundle.stringByDeletingPathExtension]];
        NSString *identifier=CCSafeName(b.bundleIdentifier);
        if (identifier && [identifier hasPrefix:@"com.apple."] &&
            iconNames[b.bundlePath.lastPathComponent ?: @""])
            [bases addObject:[@"AppIcon" stringByAppendingPathComponent:identifier]];
        if (CCSafeName(name)) {
            [bases addObject:[@"Assets" stringByAppendingPathComponent:name]];
            [bases addObject:[@"Symbols" stringByAppendingPathComponent:name]];
        }
        for (NSString *base in bases) for (NSString *suffix in variants) {
            NSString *candidate=[root stringByAppendingPathComponent:[base stringByAppendingFormat:@"%@.png",suffix]];
            UIImage *image=themePNG(candidate,[suffix isEqual:@"@3x"]?3:([suffix isEqual:@"@2x"]?2:1));
            if (!image) continue;
            image=[image imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
            objc_setAssociatedObject(image,&customKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            rememberThemeImage(cacheKey,image);
            return image;
        }
        [themeImages setObject:NSNull.null forKey:cacheKey];
        return nil;
    } @finally { searching=NO; }
}
static UIImage *customImage(NSString *name,NSBundle *b) {
    return lookupImage(name,b,NO);
}
// Do not register the six generic symbols in the global UIImage hook.
// Read only from a recognized slider, preserving original PNG colours.
UIImage *CCLevelThemeImage(CCPLevelIcon state) {
    if (!CCFlag(CCActive(),@"ccbDIYIconEnabled")) return nil;
    BOOL bright=state==CCPDim || state==CCPBright;
    return lookupImage(CCPLevelName(state),nil,YES)
        ?: lookupImage(bright?@"Brightness":@"Volume",nil,YES)
        ?: lookupImage(bright?@"亮度":@"音量",nil,YES);
}
NSUInteger CCLevelThemeGeneration(void) {return generation;}
NSString *CCLevelPackageState(UIView *source) {
    // A route/layout change can change the backing state without running
    // setStateName:. Read the live value, including an explicit empty state.
    // Only use the remembered setter argument on write-only implementations.
    id value=[source respondsToSelector:sel_registerName("stateName")]?
        CCField(source,@"stateName"):objc_getAssociatedObject(source,&stateKey);
    return [value isKindOfClass:NSString.class]?value:nil;
}
BOOL CCLevelThemePackage(id desc) {
    if (!desc || !CCFlag(CCActive(),@"ccbMountlessEnabled")) return NO;
    NSURL *url=CCField(desc,@"packageURL");
    if (![url isKindOfClass:NSURL.class] || !url.isFileURL) return NO;
    NSString *path=url.path;
    if (CCIsArtworkCache(path)) return YES;
    NSString *root=themeDirectory(CCActive(),CCArtworkRevision119());
    return root.length && [path hasPrefix:[root stringByAppendingString:@"/"]];
}
// Only associate origins with images that have a mapping in this tweak.
// A stock request is retained as a recipe, never as another image in a cycle.
static UIImage *record(UIImage *image,SEL sel,NSString *name,NSBundle *bundle,id config) {
    if (!image || searching || ![name isKindOfClass:NSString.class] ||
        (!iconNames[name] && !(bundle && iconNames[bundle.bundlePath.lastPathComponent ?: @""]))) return image;
    NSArray *recipe=@[NSStringFromSelector(sel),[name copy],bundle ?: NSNull.null,config ?: NSNull.null];
    objc_setAssociatedObject(image,&sourceKey,recipe,OBJC_ASSOCIATION_RETAIN);
    return image;
}
static UIImage *reloadImage(UIImage *image) {
    NSArray *source=objc_getAssociatedObject(image,&sourceKey);
    if (source.count!=4) return nil;
    SEL sel=NSSelectorFromString(source[0]);
    Class cls=UIImage.class;
    NSMethodSignature *sig=[cls methodSignatureForSelector:sel];
    if (!sig || sig.methodReturnType[0]!='@') return nil;
    id b=source[2]==NSNull.null?nil:source[2],cfg=source[3]==NSNull.null?nil:source[3];
    switch (sig.numberOfArguments) {
        case 3: return ((id(*)(id,SEL,id))objc_msgSend)(cls,sel,source[1]);
        case 4: return ((id(*)(id,SEL,id,id))objc_msgSend)(cls,sel,source[1],cfg);
        case 5: return ((id(*)(id,SEL,id,id,id))objc_msgSend)(cls,sel,source[1],b,cfg);
        default:return nil;
    }
}
static id freshDescription(id desc) {
    if (!desc || !describeOriginal) return nil;
    NSArray *pair=objc_getAssociatedObject(desc,&packageKey);
    if (pair.count!=2) {
        NSURL *url=CCField(desc,@"packageURL");
        if (![url isKindOfClass:NSURL.class] || !url.isFileURL || ![url.pathExtension isEqual:@"ca"]) return nil;
        NSString *path=url.path.stringByDeletingLastPathComponent;
        if (![path hasPrefix:@"/System/Library/"]) return nil;
        NSBundle *bundle=[NSBundle bundleWithPath:path];
        if (!bundle) return nil;
        pair=@[url.lastPathComponent.stringByDeletingPathExtension,bundle];
    }
    id result=describe([desc class],sel_registerName("descriptionForPackageNamed:inBundle:"),pair[0],pair[1]);
    if (!result || !CCField(result,@"packageURL")) return nil;
    for (NSString *key in @[@"flipsForRightToLeftLayoutDirection",@"honorsUIViewAnimationState",@"stateUpdateHandlers"]) {
        if (![desc respondsToSelector:NSSelectorFromString(key)]) continue;
        id value=CCField(desc,key);
        if (value && [result respondsToSelector:NSSelectorFromString(key)]) [result setValue:value forKey:key];
    }
    return result;
}
BOOL CCThemeMayRefresh119(void) { return generation!=0; }
void CCRefreshThemeView(UIView *view) {
    if (!view || !generation) return;
    BOOL upToDate=[objc_getAssociatedObject(view,&updatedKey) unsignedIntegerValue]==generation;
    BOOL image=useImages && [view isKindOfClass:UIImageView.class];
    if (upToDate && !image) return;
    BOOL slider=usePackages && ([view isKindOfClass:objc_lookUpClass("CCUIBaseSliderView")] ||
        [view isKindOfClass:objc_lookUpClass("MRUContinuousSliderView")] ||
        [view isKindOfClass:objc_lookUpClass("MediaControlsVolumeSliderView")]);
    BOOL package=usePackages && [view isKindOfClass:objc_lookUpClass("CCUICAPackageView")];
    if ((!slider && !package && !image) || CCVHoldVolumeArtwork(view)) return;
    if (package && [view.superview isKindOfClass:CCPLevelArtwork.class]) return;
    // MusicPlus updates both image and CA state in a single pass of its own.
    if ((package || image) && [view.superview isKindOfClass:objc_lookUpClass("CCPMTransport")]) return;
    @try {
        if (image) {
            UIImageView *iv=(UIImageView *)view;
            UIImage *old=iv.image;
            NSArray *recipe=objc_getAssociatedObject(old,&sourceKey);
            if (!recipe) {
                if (objc_getAssociatedObject(iv,&lastImageKey))
                    objc_setAssociatedObject(iv,&lastImageKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                return;
            }
            BOOL different=!upToDate || objc_getAssociatedObject(iv,&lastImageKey)!=old;
            BOOL newPass=[objc_getAssociatedObject(iv,&imagePassKey) unsignedIntegerValue]!=imagePass;
            if (!CCDIYReloadImage(CCFlag(CCActive(),@"ccbDIYIconEnabled"),recipe.count==4,
                    different,newPass,!objc_getAssociatedObject(old,&customKey))) return;
            UIImage *fresh=nil;
            requestDepth++;
            @try {
                // UIImage's named-image cache can keep the previous DIY PNG
                // alive even after the selected theme and our own caches have
                // changed. Resolve the current theme directly first; use the
                // original request only when the new theme has no replacement.
                if (CCFlag(CCActive(),@"ccbDIYIconEnabled")) {
                    id bundle=recipe[2]==NSNull.null?nil:recipe[2];
                    fresh=customImage(recipe[1],bundle);
                }
                if (!fresh) fresh=reloadImage(old);
            }
            @finally {requestDepth--;}
            if (fresh && fresh!=old && iv.image==old) {
                if (!objc_getAssociatedObject(fresh,&sourceKey))
                    objc_setAssociatedObject(fresh,&sourceKey,recipe,OBJC_ASSOCIATION_RETAIN);
                iv.image=fresh;
                CCPGIFButtonLayout(iv);
            }
            objc_setAssociatedObject(iv,&lastImageKey,iv.image,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(iv,&imagePassKey,@(imagePass),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(view,&updatedKey,@(generation),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            return;
        }
        NSString *key=slider?@"glyphPackageDescription":@"packageDescription";
        SEL setter=sel_registerName(slider?"setGlyphPackageDescription:":"setPackageDescription:");
        if (![view respondsToSelector:setter]) return;
        id desc=CCField(view,key);
        if (!desc) return;
        objc_setAssociatedObject(view,&updatedKey,@(generation),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        id fresh=freshDescription(desc);
        if (!fresh || fresh==desc) return;
        if (generation!=refreshFiles && [CCField(fresh,@"packageURL") isEqual:CCField(desc,@"packageURL")]) return;
        NSString *state=slider?CCField(view,@"glyphState"):CCLevelPackageState(view);
        [UIView performWithoutAnimation:^{
            [view setValue:fresh forKey:key];
            if (state && [view respondsToSelector:sel_registerName(slider?"setGlyphState:":"setStateName:")])
                [view setValue:state forKey:slider?@"glyphState":@"stateName"];
        }];
    } @catch (NSException *exception) { /* A private view may have different properties on this release. */ }
}
#define IMAGE1(fn) \
static UIImage *(*fn##Original)(id,SEL,NSString *); \
static UIImage *fn(id o,SEL s,NSString *n) { return record(customImage(n,nil) ?: fn##Original(o,s,n),s,n,nil,nil); }
#define IMAGE2(fn) \
static UIImage *(*fn##Original)(id,SEL,NSString *,id); \
static UIImage *fn(id o,SEL s,NSString *n,id cfg) { return record(customImage(n,nil) ?: fn##Original(o,s,n,cfg),s,n,nil,cfg); }
#define IMAGE3(fn) \
static UIImage *(*fn##Original)(id,SEL,NSString *,NSBundle *,id); \
static UIImage *fn(id o,SEL s,NSString *n,NSBundle *b,id cfg) { return record(customImage(n,b) ?: fn##Original(o,s,n,b,cfg),s,n,b,cfg); }
IMAGE1(named)
IMAGE1(kitNamed)
IMAGE1(systemNamed)
IMAGE1(privateNamed)
IMAGE2(systemConfig)
IMAGE2(systemTraits)
IMAGE2(privateConfig)
IMAGE3(bundleTraits)
IMAGE3(bundleConfig)

// Reconcile on the next main-queue turn, outside UIKit's package/layout
// callback. A new glyph can arrive without a UIControlValueChanged event.
static char levelPendingKey;
void CCLevelQueueArtworkUpdate(UIView *track) {
    if (!track || objc_getAssociatedObject(track,&levelPendingKey)) return;
    objc_setAssociatedObject(track,&levelPendingKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakTrack=track;
    dispatch_async(dispatch_get_main_queue(),^{
        UIView *slider=weakTrack;
        if (!slider) return;
        objc_setAssociatedObject(slider,&levelPendingKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!slider.window || !CCActive()) return;
        [slider setNeedsLayout];
        CCVVolumeValueChanged(slider);
    });
}
static void (*packageLayoutOriginal)(UIView *,SEL);
static void packageLayout(UIView *v,SEL cmd) {
    packageLayoutOriginal(v,cmd);
    CCVArtworkLayout(v);
    CCLevelThemeStateChanged(v);
    CCPGIFButtonLayout(v);
}
void CCInstallThemes(void) {
    if (!files) {
        files=[NSCache new]; files.countLimit=384;
        themeImages=[NSCache new];themeImages.countLimit=384;
        themeImages.totalCostLimit=CCPThemeImageBudget;
        iconNames=CCIconNames();
        NSDictionary *p=CCActive();
        useImages=CCFlag(p,@"ccbDIYIconEnabled");
        usePackages=CCFlag(p,@"ccbMountlessEnabled");
        if (useImages || usePackages) generation=1;
        CCCheckTheme();
    }
    CLASS_HOOK("CCUICAPackageDescription","descriptionForPackageNamed:inBundle:",'@',describe);
    HOOK("CCUICAPackageView","layoutSubviews",'v',packageLayout);
    HOOK("CCUICAPackageView","setStateName:",'v',packageState);
    HOOK("NSBundle","pathForResource:ofType:",'@',path2);
    HOOK("NSBundle","pathForResource:ofType:inDirectory:",'@',path3);
    HOOK("NSBundle","URLForResource:withExtension:",'@',url2);
    HOOK("NSBundle","URLForResource:withExtension:subdirectory:",'@',url3);
    HOOK("NSBundle","URLForResource:withExtension:subdirectory:localization:",'@',url4);
    CLASS_HOOK("CAPackage","packageWithContentsOfURL:type:options:error:",'@',loadCA);
    CLASS_HOOK("MRUAssetsProvider","packageWithName:",'@',mediaPackage);
    CLASS_HOOK("UIImage","imageNamed:",'@',named);
    CLASS_HOOK("UIImage","kitImageNamed:",'@',kitNamed);
    CLASS_HOOK("UIImage","systemImageNamed:",'@',systemNamed);
    CLASS_HOOK("UIImage","_systemImageNamed:",'@',privateNamed);
    CLASS_HOOK("UIImage","systemImageNamed:withConfiguration:",'@',systemConfig);
    CLASS_HOOK("UIImage","systemImageNamed:compatibleWithTraitCollection:",'@',systemTraits);
    CLASS_HOOK("UIImage","_systemImageNamed:withConfiguration:",'@',privateConfig);
    CLASS_HOOK("UIImage","imageNamed:inBundle:compatibleWithTraitCollection:",'@',bundleTraits);
    CLASS_HOOK("UIImage","imageNamed:inBundle:withConfiguration:",'@',bundleConfig);
}

// Scoped access to the same cache, aliases and packed .ca loader. In
// particular do not map play.fill globally in other SpringBoard views.
@interface CCPMusicThemeProvider : NSObject <CCPMThemeProvider>
@end
@implementation CCPMusicThemeProvider
+ (NSUInteger)musicGeneration { return generation; }
+ (UIImage *)musicImage:(NSString *)symbol {
    if (!CCFlag(CCActive(),@"ccbDIYIconEnabled")) return nil;
    static NSDictionary *names;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        names=@{@"backward.fill":@[@"MusicPlus.previous",@"上一曲",@"backward.fill",@"Previous",@"previous"],
            @"forward.fill":@[@"MusicPlus.next",@"下一曲",@"forward.fill",@"Next",@"next"],
            @"play.fill":@[@"MusicPlus.play",@"播放",@"play.fill",@"Play",@"play"],
            @"pause.fill":@[@"MusicPlus.pause",@"暂停",@"pause.fill",@"Pause",@"pause"]};
    });
    for (NSString *name in names[symbol]) {
        UIImage *image=lookupImage(name,nil,YES);
        if (image && image.size.width>0 && image.size.height>0) return image;
    }
    return nil;
}
+ (id)musicPackage:(NSString *)name {
    if (!describeOriginal || !CCFlag(CCActive(),@"ccbMountlessEnabled") ||
        (![name isEqual:@"PlayPauseStop"] && ![name isEqual:@"ForwardBackward"])) return nil;
    Class cls=NSClassFromString(@"CCUICAPackageDescription");
    SEL sel=sel_registerName("descriptionForPackageNamed:inBundle:");
    NSMethodSignature *sig=[cls methodSignatureForSelector:sel];
    if (!cls || sig.numberOfArguments!=4 || sig.methodReturnType[0]!='@' ||
        [sig getArgumentTypeAtIndex:2][0]!='@' || [sig getArgumentTypeAtIndex:3][0]!='@') return nil;
    NSBundle *own=[NSBundle bundleWithIdentifier:@"com.saoqiang.controllcenter.musicplus"];
    NSBundle *media=[NSBundle bundleWithPath:@"/System/Library/PrivateFrameworks/MediaControls.framework"];
    for (id b in @[own ?: NSNull.null,media ?: NSNull.null]) {
        if (b==NSNull.null) continue;
        @try {
            // Do not ask the system for a private package unless the theme
            // actually contains it, especially on PNG-only themes.
            NSURL *url=nil;
            requestDepth++;
            @try { url=urlFor(b,name,@"ca"); }
            @finally { requestDepth--; }
            if (!url) continue;
            id result=describe(cls,sel,name,b);
            if (CCLevelThemePackage(result)) return result;
        } @catch (__unused NSException *e) { }
    }
    return nil;
}
@end
