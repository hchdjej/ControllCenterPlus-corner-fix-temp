#import "Language84.h"
#import "MusicRange.h"
#import "MusicGesture.h"
#import "CCPIcons.h"
#import <QuartzCore/QuartzCore.h>

@interface CCPMusicRange : UITableViewCell
- (instancetype)initWithRow:(NSDictionary *)row value:(double)value save:(void (^)(double))commit;
@end
@implementation CCPMusicRange {
    NSDictionary *_row;
    UISlider *_bar;
    UILabel *_caption,*_number;
    UIButton *_minus,*_plus;
    UISelectionFeedbackGenerator *_haptic;
    CCPMSettingGesture _gesture;
    void (^_save)(double);
}
- (instancetype)initWithRow:(NSDictionary *)row value:(double)value save:(void (^)(double))commit {
    if (!(self=[super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil])) return nil;
    _row=row; _save=[commit copy]; self.selectionStyle=UITableViewCellSelectionStyleNone;
    _caption=[UILabel new]; _number=[UILabel new];
    _caption.text=row[@"title"]; _caption.font=[UIFont systemFontOfSize:15];
    _caption.adjustsFontSizeToFitWidth=YES; _caption.minimumScaleFactor=.7;
    _number.textColor=UIColor.secondaryLabelColor;
    _number.font=[UIFont monospacedDigitSystemFontOfSize:13 weight:UIFontWeightRegular];
    [_number setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    _bar=[UISlider new]; _bar.accessibilityLabel=row[@"title"];
    _bar.maximumValue=[row[@"max"] floatValue]; _bar.minimumValue=[row[@"min"] floatValue];
    [_bar addTarget:self action:@selector(change:) forControlEvents:UIControlEventValueChanged];
    [_bar addTarget:self action:@selector(commit) forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside|UIControlEventTouchCancel];
    _plus=[UIButton buttonWithType:UIButtonTypeSystem];
    _minus=[UIButton buttonWithType:UIButtonTypeSystem];
    for (UIButton *button in @[_minus,_plus]) {
        button.tintColor=UIColor.secondaryLabelColor;
        [button setImage:[UIImage systemImageNamed:button==_plus?@"plus":@"minus"] forState:UIControlStateNormal];
        button.accessibilityLabel=[NSString stringWithFormat:@"%@ %@",button==_plus?CCText84(@"Tăng"):CCText84(@"Giảm"),_caption.text];
        [button addTarget:self action:@selector(step:) forControlEvents:UIControlEventTouchUpInside];
        [button.widthAnchor constraintEqualToConstant:40].active=YES;
        [button.heightAnchor constraintEqualToConstant:40].active=YES;
    }
    if ([row[@"key"] hasPrefix:@"ccbMusicCornerGIFPosition"] || [row[@"axis110"] boolValue]) {
        BOOL horizontal=[row[@"key"] hasSuffix:@"X"];
        NSArray *names=horizontal?@[CCText84(@"Trái"),CCText84(@"Phải")]:@[CCText84(@"Lên"),CCText84(@"Xuống")];
        for (UIButton *button in @[_minus,_plus]) {
            NSString *name=names[button==_plus];
            [button setImage:nil forState:UIControlStateNormal];
            [button setTitle:name forState:UIControlStateNormal];
            button.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
            button.titleLabel.adjustsFontSizeToFitWidth=YES;
            button.titleLabel.minimumScaleFactor=.75;
            button.accessibilityLabel=name;
        }
    }
    UIStackView *labels=[[UIStackView alloc] initWithArrangedSubviews:@[_caption,_number]];
    labels.spacing=8;
    UIStackView *line=[[UIStackView alloc] initWithArrangedSubviews:@[_minus,_bar,_plus]];
    line.alignment=UIStackViewAlignmentCenter;
    UIView *v=self.contentView;
    UIImage *icon=CCPIconForRow(row);
    CGFloat textLeading=icon?56:16;
    self.imageView.image=nil;
    self.imageView.hidden=YES;
    if (icon) {
        UIImageView *iv=[[UIImageView alloc] initWithImage:icon];
        iv.contentMode=UIViewContentModeScaleAspectFit;
        iv.translatesAutoresizingMaskIntoConstraints=NO;
        [v addSubview:iv];
        [NSLayoutConstraint activateConstraints:@[
            [iv.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:16],
            [iv.topAnchor constraintEqualToAnchor:v.topAnchor constant:9],
            [iv.widthAnchor constraintEqualToConstant:30],
            [iv.heightAnchor constraintEqualToConstant:30]]];
    }
    labels.translatesAutoresizingMaskIntoConstraints=line.translatesAutoresizingMaskIntoConstraints=NO;
    [v addSubview:labels]; [v addSubview:line];
    NSLayoutConstraint *bottom=[line.bottomAnchor constraintEqualToAnchor:v.bottomAnchor constant:-3];bottom.priority=999;
    [NSLayoutConstraint activateConstraints:@[
        [labels.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:textLeading],
        [labels.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-16],
        [labels.topAnchor constraintEqualToAnchor:v.topAnchor constant:9],
        [line.topAnchor constraintEqualToAnchor:labels.bottomAnchor],
        [line.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:4],
        [line.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-4],bottom]];
    [self apply:value tracking:NO];return self;
}
- (void)apply:(double)value tracking:(BOOL)tracking {
    double low=[_row[@"min"] doubleValue], high=[_row[@"max"] doubleValue], step=[_row[@"step"] doubleValue];
    if (!isfinite(value)) value=[_row[@"default"] doubleValue];
    double snapped=fmax(low,fmin(high,low+round((value-low)/step)*step));
    snapped=round(snapped*1000)/1000.;
    CCPMSettingChange c=CCPMSettingUpdate(&_gesture,snapped,tracking,CACurrentMediaTime());
    _bar.value=snapped;
    if (c.redraw) {
        NSString *s=[_row[@"percentOfDefault"] boolValue] ?
            [NSString stringWithFormat:@"%.0f%%",100*snapped/[_row[@"default"] doubleValue]] :
            [NSString stringWithFormat:@"%.*f%@",[_row[@"decimals"] intValue],snapped,_row[@"unit"]];
        _number.text=[s stringByReplacingOccurrencesOfString:@"." withString:@","];
        _bar.accessibilityValue=_number.text;
        _minus.enabled=snapped>low; _plus.enabled=snapped<high;
    }
    if (c.pulse) {
        if (!_haptic) _haptic=[UISelectionFeedbackGenerator new];
        [_haptic selectionChanged];
    }
    if (c.persist) _save(snapped);
}
- (BOOL)tracking110 { return _bar.isTracking; }
- (void)commit { if (_gesture.initialized) [self apply:_gesture.displayed tracking:NO]; }
- (void)change:(UISlider *)bar { [self apply:bar.value tracking:bar.isTracking]; }
- (void)step:(UIButton *)b { [self apply:_gesture.displayed+(b==_plus?1:-1)*[_row[@"step"] doubleValue] tracking:NO]; }
- (void)layoutSubviews { [super layoutSubviews]; self.imageView.image=nil; self.imageView.hidden=YES; }
- (void)didMoveToWindow { [super didMoveToWindow]; if (!self.window) [self commit]; }
@end
UITableViewCell *CCPMusicRangeCell(NSDictionary *row,double selected,void (^save)(double)) {
    return [[CCPMusicRange alloc] initWithRow:row value:selected save:save];
}
BOOL CCPMusicRangeTracking110(UITableView *table) {
    for (UITableViewCell *cell in table.visibleCells)
        if ([cell isKindOfClass:CCPMusicRange.class] && [(CCPMusicRange *)cell tracking110]) return YES;
    return NO;
}
