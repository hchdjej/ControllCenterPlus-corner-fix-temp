#import "Language84.h"
#import "AlbumMaskPicker.h"
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <ImageIO/ImageIO.h>
#import <objc/runtime.h>

// Use the alpha plane if present. Opaque B/W pictures act as luminance masks.
static NSData *stencil(NSURL *url) {
    if (!url) return nil;
    CGImageSourceRef src=CGImageSourceCreateWithURL((__bridge CFURLRef)url,NULL);
    if (!src) return nil;
    NSDictionary *opts=@{(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
      (__bridge NSString *)kCGImageSourceCreateThumbnailWithTransform:@YES,
      (__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@512};
    CGImageRef thumb=CGImageSourceCreateThumbnailAtIndex(src,0,(__bridge CFDictionaryRef)opts);
    CFRelease(src);
    if (!thumb) return nil;
    size_t w=CGImageGetWidth(thumb),h=CGImageGetHeight(thumb);
    CGColorSpaceRef rgb=CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx=CGBitmapContextCreate(NULL,w,h,8,w*4,rgb,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(rgb);
    if (!ctx) { CGImageRelease(thumb); return nil; }
    CGContextDrawImage(ctx,CGRectMake(0,0,w,h),thumb);
    CGImageRelease(thumb);
    uint8_t *px=CGBitmapContextGetData(ctx);
    BOOL alpha=NO,visible=NO,cut=NO;
    for (size_t i=0;i<w*h;i++) if (px[4*i+3]<250) {alpha=YES;break;}
    for (size_t i=0;i<w*h;i++) {
        uint8_t *p=px+4*i;
        unsigned a=alpha?p[3]:(54*p[0]+183*p[1]+19*p[2]+128)/256;
        visible|=a>5;cut|=a<250;
        p[0]=p[1]=p[2]=0; p[3]=a;
    }
    CGImageRef out=visible && cut ? CGBitmapContextCreateImage(ctx):NULL;
    CGContextRelease(ctx);
    if (!out) return nil;
    NSData *data=UIImagePNGRepresentation([UIImage imageWithCGImage:out]);
    CGImageRelease(out);
    return data;
}
@interface CCPMMaskPicker : NSObject <PHPickerViewControllerDelegate>
@property(nonatomic,weak) UIViewController *owner;
@property(nonatomic,copy) NSString *oldToken;
@property(nonatomic,copy) BOOL (^commit)(NSString *);
@end
@implementation CCPMMaskPicker
- (void)open {
    PHPickerConfiguration *cfg=[PHPickerConfiguration new];
    cfg.filter=PHPickerFilter.imagesFilter;
    cfg.selectionLimit=1;
    cfg.preferredAssetRepresentationMode=PHPickerConfigurationAssetRepresentationModeCurrent;
    PHPickerViewController *vc=[[PHPickerViewController alloc] initWithConfiguration:cfg];
    vc.delegate=self;
    objc_setAssociatedObject(vc,@selector(open),self,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self.owner presentViewController:vc animated:YES completion:nil];
}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    NSItemProvider *provider=results.firstObject.itemProvider;
    [picker dismissViewControllerAnimated:YES completion:^{
        if (!provider) return;
        [provider loadFileRepresentationForTypeIdentifier:UTTypeImage.identifier completionHandler:^(NSURL *url,NSError *error){
            NSData *data=stencil(url);
            NSString *token=NSUUID.UUID.UUIDString;
            NSURL *dest=CCPMMaskURL(token);
            BOOL ok=data && [NSFileManager.defaultManager createDirectoryAtURL:dest.URLByDeletingLastPathComponent
                withIntermediateDirectories:YES attributes:nil error:NULL] &&
                [data writeToURL:dest options:NSDataWritingAtomic error:NULL];
            dispatch_async(dispatch_get_main_queue(),^{
                if (ok) {
                    NSString *actual=CCPMArtToken(CCRead()[@"ccbMusicArtworkMaskMaterial"]);
                    if ((actual==self.oldToken || [actual isEqual:self.oldToken]) && self.commit(token)) {
                        if (self.oldToken) [NSFileManager.defaultManager removeItemAtURL:CCPMMaskURL(self.oldToken) error:NULL];
                    } else [NSFileManager.defaultManager removeItemAtURL:dest error:NULL];
                } else {
                    UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Không thể nhập mặt nạ")
                        message:CCText84(@"Kiểm tra quyền ghi và chọn ảnh có vùng trong suốt hoặc vùng sáng tối khác nhau.") preferredStyle:UIAlertControllerStyleAlert];
                    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Đóng") style:UIAlertActionStyleCancel handler:nil]];
                    [self.owner presentViewController:a animated:YES completion:nil];
                }
            });
        }];
    }];
}
@end
void CCPMPickMask(UIViewController *parent,NSString *current,BOOL (^commit)(NSString *)) {
    CCPMMaskPicker *task=[CCPMMaskPicker new];
    task.owner=parent;task.oldToken=current;task.commit=commit;
    if (!current) { [task open]; return; }
    UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Mặt Nạ Bìa") message:nil preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Đổi ảnh") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ [task open]; }]];
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Xoá và dùng mẫu có sẵn") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action){
        if (![CCPMArtToken(CCRead()[@"ccbMusicArtworkMaskMaterial"]) isEqual:current]) return;
        if (commit(nil)) [NSFileManager.defaultManager removeItemAtURL:CCPMMaskURL(current) error:NULL];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Huỷ") style:UIAlertActionStyleCancel handler:nil]];
    [parent presentViewController:a animated:YES completion:nil];
}
