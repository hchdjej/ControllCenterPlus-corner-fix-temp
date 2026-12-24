#import "Language84.h"
#import "Controls.h"
#import "SpectrumPalette.h"

// The 5 x 10 demo palette. The colour chip opens the full iOS picker,
// including opacity and precise colours outside the presets.
@interface CCPMSpectrumPalette : UIViewController <UIColorPickerViewControllerDelegate>
@property(nonatomic,copy) NSString *selected;
@property(nonatomic,copy) void (^save)(NSString *);
@end
@implementation CCPMSpectrumPalette {
    UIView *_grid,*_focus;
    UILabel *_heading;
    UIButton *_chip,*_hex,*_done;
    NSArray<NSString *> *_presets;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor=UIColor.secondarySystemGroupedBackgroundColor;
    _heading=ControllCenterPlusLabel(16,UIFontWeightSemibold,UIColor.labelColor);
    _heading.text=self.title; _heading.textAlignment=NSTextAlignmentCenter;
    _heading.numberOfLines=1; _heading.adjustsFontSizeToFitWidth=YES;
    [self.view addSubview:_heading];
    _grid=[UIView new]; _grid.layer.cornerRadius=10; _grid.clipsToBounds=YES;
    [self.view addSubview:_grid];
    _presets=@[
        @"#FFFFFF",@"#DEDEE6",@"#BEBFCC",@"#A3A2B5",@"#818199",@"#616579",@"#4A4B5A",@"#38394B",@"#232432",@"#10101A",
        @"#FFBFC6",@"#FFDDCE",@"#FFF3A7",@"#DCFFA9",@"#A9FFD3",@"#9CFCFF",@"#A9DDFF",@"#BEC5FF",@"#DDBBFF",@"#FFB8FE",
        @"#FF6174",@"#FF9053",@"#FFDA56",@"#A0F55B",@"#3CFF99",@"#33F4E2",@"#41BEFF",@"#807CFF",@"#BB76FF",@"#FF68C5",
        @"#FF304D",@"#FF6C26",@"#FFB719",@"#74CF26",@"#16CD73",@"#09C2BD",@"#2793FF",@"#5B4FEA",@"#A04BEC",@"#ED2D98",
        @"#B31649",@"#BB4B12",@"#CB8300",@"#368D26",@"#048C4C",@"#008080",@"#1461CA",@"#3530B0",@"#7023B0",@"#B71580"
    ];
    for (NSInteger i=0;i<50;++i) {
        UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom]; b.tag=i+1;
        b.backgroundColor=CCColor(_presets[i],nil); b.accessibilityLabel=_presets[i];
        [b addTarget:self action:@selector(choose:) forControlEvents:UIControlEventTouchUpInside];
        [_grid addSubview:b];
    }
    _focus=[UIView new]; _focus.userInteractionEnabled=NO;
    _focus.layer.borderWidth=2.2; _focus.layer.borderColor=UIColor.whiteColor.CGColor;
    _focus.layer.cornerRadius=6; _focus.layer.shadowOpacity=.85; _focus.layer.shadowRadius=1;
    _focus.layer.shadowOffset=CGSizeZero;
    [_grid addSubview:_focus];
    _chip=[UIButton buttonWithType:UIButtonTypeCustom];
    _chip.layer.borderWidth=.9; _chip.layer.borderColor=UIColor.separatorColor.CGColor;
    _chip.layer.cornerRadius=15; _chip.accessibilityLabel=CCText84(@"Tuỳ chỉnh màu và độ đục");
    _hex=[UIButton buttonWithType:UIButtonTypeSystem]; _hex.titleLabel.font=[UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightSemibold];
    [_hex setTitleColor:UIColor.labelColor forState:UIControlStateNormal];
    _hex.contentHorizontalAlignment=UIControlContentHorizontalAlignmentLeft;
    [_hex setImage:[UIImage systemImageNamed:@"eyedropper"] forState:UIControlStateNormal];
    for (UIButton *button in @[_chip,_hex]) {
        [button addTarget:self action:@selector(advanced) forControlEvents:UIControlEventTouchUpInside];
        [self.view addSubview:button];
    }
    _done=[UIButton buttonWithType:UIButtonTypeSystem];
    [_done setTitle:CCText84(@"Xong") forState:UIControlStateNormal]; _done.titleLabel.font=[UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [_done addTarget:self action:@selector(finish) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_done]; [self updateSelection];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect b=self.view.safeAreaLayoutGuide.layoutFrame;
    CGFloat w=fmin(390,fmax(1,b.size.width-40));
    CGFloat h=fmax(1,fmin(w*.5,b.size.height-110));
    CGFloat x=CGRectGetMidX(b)-w*.5, y=CGRectGetMidY(b)-h*.5-2;
    _heading.frame=CGRectMake(x,y-46,w,36);
    _grid.frame=CGRectMake(x,y,w,h);
    for (NSInteger i=0;i<50;i++) {
        CGRect cell=CGRectMake(i%10*w/10,i/10*h/5,w/10,h/5);
        [_grid viewWithTag:i+1].frame=CGRectIntegral(cell);
    }
    _chip.frame=CGRectMake(x,y+h+14,30,30);
    _hex.frame=CGRectMake(x+39,y+h+7,w-104,44);
    _done.frame=CGRectMake(x+w-56,y+h+7,56,44);
    [self updateSelection];
}
- (void)updateSelection {
    _chip.backgroundColor=CCColor(_selected,nil);
    NSArray *parts=[_selected componentsSeparatedByString:@"/"];
    NSString *title=parts.firstObject;
    if (parts.count>1 && [parts[1] integerValue]!=100)
        title=[title stringByAppendingFormat:@"  %@%%",parts[1]];
    [_hex setTitle:[@"  " stringByAppendingString:title] forState:UIControlStateNormal];
    _focus.hidden=YES;
    for (NSInteger i=0;i<50;++i) {
        UIButton *b=(UIButton *)[_grid viewWithTag:i+1];
        b.selected=[parts.firstObject isEqual:_presets[i]];
        if (b.selected) { _focus.hidden=NO; _focus.frame=CGRectInset(b.frame,2.6,2.6); }
    }
}
- (void)choose:(UIButton *)button {
    _selected=_presets[button.tag-1]; [self updateSelection];
}
- (void)advanced {
    UIColorPickerViewController *c=[UIColorPickerViewController new];
    c.selectedColor=CCColor(_selected,nil); c.supportsAlpha=YES; c.delegate=self;
    [self presentViewController:c animated:YES completion:nil];
}
- (void)colorPickerViewController:(UIColorPickerViewController *)picker didSelectColor:(UIColor *)color continuously:(BOOL)continuous {
    _selected=CCColorString(color); [self updateSelection];
}
- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)picker {
    _selected=CCColorString(picker.selectedColor); [self updateSelection];
}
- (void)finish {
    [self dismissViewControllerAnimated:YES completion:^{ self.save(self.selected); }];
}
@end
UIViewController *CCPMSwatchSheet(NSString *name,NSString *selected,void (^save)(NSString *)) {
    CCPMSpectrumPalette *page=[CCPMSpectrumPalette new];
    page.title=name; page.selected=selected; page.save=save;
    page.modalPresentationStyle=UIModalPresentationPageSheet;
    UISheetPresentationController *sheet=page.sheetPresentationController;
    sheet.detents=@[UISheetPresentationControllerDetent.mediumDetent,UISheetPresentationControllerDetent.largeDetent];
    sheet.prefersGrabberVisible=YES;
    return page;
}
