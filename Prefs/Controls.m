#import "Language84.h"
#import "Controls.h"
#import "CCPIcons.h"
#import <QuartzCore/QuartzCore.h>

static UIImageView *CCPIconView(NSDictionary *row) {
    UIImage *icon=CCPIconForRow(row);
    if (!icon) return nil;
    UIImageView *v=[[UIImageView alloc] initWithImage:icon];
    v.contentMode=UIViewContentModeScaleAspectFit;
    [v.widthAnchor constraintEqualToConstant:30].active=YES;
    [v.heightAnchor constraintEqualToConstant:30].active=YES;
    return v;
}

UILabel *ControllCenterPlusLabel(CGFloat size,UIFontWeight weight,UIColor *color) {
    UILabel *l=[UILabel new];
    UIFontMetrics *m=[UIFontMetrics metricsForTextStyle:size<=13?UIFontTextStyleFootnote:UIFontTextStyleBody];
    l.font=[m scaledFontForFont:[UIFont systemFontOfSize:size weight:weight]];
    l.adjustsFontForContentSizeCategory=YES;
    l.numberOfLines=0;
    l.textColor=color;
    return l;
}
UISwitch *ControllCenterPlusSwitch(NSString *title,BOOL on,void (^change)(BOOL)) {
    UISwitch *toggle=[UISwitch new];
    [toggle setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [toggle setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    toggle.accessibilityLabel=title;
    toggle.on=on;
    [toggle addAction:[UIAction actionWithHandler:^(UIAction *action) {
        change([(UISwitch *)action.sender isOn]);
    }] forControlEvents:UIControlEventValueChanged];
    return toggle;
}
static UIStackView *stack(NSArray *views,BOOL vertical,CGFloat spacing) {
    UIStackView *v=[[UIStackView alloc] initWithArrangedSubviews:views];
    v.axis=vertical?UILayoutConstraintAxisVertical:UILayoutConstraintAxisHorizontal;
    if (!vertical) v.alignment=UIStackViewAlignmentCenter;
    v.spacing=spacing;
    return v;
}
static void pin(UIView *v,UIView *parent,CGFloat left,CGFloat top,CGFloat right,CGFloat bottom) {
    v.translatesAutoresizingMaskIntoConstraints=NO;
    [parent addSubview:v];
    NSLayoutConstraint *end=[v.bottomAnchor constraintEqualToAnchor:parent.bottomAnchor constant:-bottom];
    end.priority=999;
    [NSLayoutConstraint activateConstraints:@[
        [v.leadingAnchor constraintEqualToAnchor:parent.leadingAnchor constant:left],
        [v.trailingAnchor constraintEqualToAnchor:parent.trailingAnchor constant:-right],
        [v.topAnchor constraintEqualToAnchor:parent.topAnchor constant:top],end]];
}
@interface CCPIconCell : UITableViewCell
@end
@implementation CCPIconCell
- (void)layoutSubviews {
    [super layoutSubviews];
    self.imageView.image=nil;
    self.imageView.hidden=YES;
}
@end
static UITableViewCell *cell(void) {
    CCPIconCell *c=[[CCPIconCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    c.selectionStyle=UITableViewCellSelectionStyleNone;
    c.separatorInset=UIEdgeInsetsMake(0,16,0,0);
    c.imageView.image=nil;
    c.imageView.hidden=YES;
    return c;
}
UITableViewCell *ControllCenterPlusRow(NSDictionary *row,UIView *accessory) {
    UITableViewCell *c=cell();
    BOOL isSwitch=[accessory isKindOfClass:UISwitch.class];
    BOOL reset=[row[@"key"] isEqual:@"resetFX110"] || [row[@"key"] isEqual:@"reset"] || [row[@"key"] isEqual:@"resetCoverSizes"];
    c.accessoryView=accessory;
    if (!isSwitch) c.selectionStyle=UITableViewCellSelectionStyleDefault;
    if (!accessory && !reset && ![row[@"kind"] isEqual:@"theme"])
        c.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
    UILabel *name=ControllCenterPlusLabel(16.5,UIFontWeightRegular,reset?UIColor.systemRedColor:UIColor.labelColor);
    name.text=row[@"title"];
    UIStackView *text=stack(@[name],YES,2);
    if ([row[@"note"] length]) {
        UILabel *note=ControllCenterPlusLabel(13,UIFontWeightRegular,UIColor.secondaryLabelColor);
        note.text=row[@"note"];
        [text addArrangedSubview:note];
    }
    UIStackView *content=stack(@[],NO,12);
    UIImageView *icon=CCPIconView(row);
    if (icon) [content addArrangedSubview:icon];
    [content addArrangedSubview:text];
    [content.heightAnchor constraintGreaterThanOrEqualToConstant:34].active=YES;
    pin(content,c.contentView,16,10,accessory?6:10,10);
    if (!isSwitch) {
        c.isAccessibilityElement=YES;
        c.accessibilityLabel=name.text;
        c.accessibilityValue=row[@"note"];
        c.accessibilityTraits=UIAccessibilityTraitButton;
    }
    return c;
}
UITableViewCell *ControllCenterPlusChoice(NSDictionary *row,NSInteger index,void (^change)(NSInteger)) {
    UITableViewCell *c=cell();
    UILabel *name=ControllCenterPlusLabel(14,UIFontWeightMedium,UIColor.labelColor); name.text=row[@"title"];
    if ([row[@"key"] isEqual:@"ccbMusicSpectrumEffect"]) {
        UIButton *button=[UIButton buttonWithType:UIButtonTypeSystem];
        NSMutableArray *items=[NSMutableArray array];
        NSInteger i=0;
        for (NSString *title in row[@"values"]) {
            NSInteger choice=i++;
            UIAction *action=[UIAction actionWithTitle:title image:nil identifier:nil
                handler:^(UIAction *sender){ change(choice); }];
            action.state=choice==index?UIMenuElementStateOn:UIMenuElementStateOff;
            [items addObject:action];
        }
        button.menu=[UIMenu menuWithTitle:@"" children:items];
        button.showsMenuAsPrimaryAction=YES;
        button.changesSelectionAsPrimaryAction=YES;
        [button setTitle:row[@"values"][index] forState:UIControlStateNormal];
        UIView *heading=name;
        UIImageView *icon=CCPIconView(row);
        if (icon) heading=stack(@[icon,name],NO,10);
        pin(stack(@[heading,button],YES,4),c.contentView,16,10,16,10);
        return c;
    }
    UISegmentedControl *s=[[UISegmentedControl alloc] initWithItems:row[@"values"]];
    s.accessibilityLabel=name.text;
    s.selectedSegmentIndex=index;
    [s addAction:[UIAction actionWithHandler:^(UIAction *a){
        change([(UISegmentedControl *)a.sender selectedSegmentIndex]);
    }] forControlEvents:UIControlEventValueChanged];
    UIView *heading=name;
    UIImageView *icon=CCPIconView(row);
    if (icon) heading=stack(@[icon,name],NO,10);
    pin(stack(@[heading,s],YES,9),c.contentView,16,12,16,12);
    return c;
}
static NSString *points(double value) { return [NSString stringWithFormat:@"%g pt",value]; }
UITableViewCell *ControllCenterPlusRange(NSDictionary *row,double value,void (^change)(double,BOOL),void (^edit)(void)) {
    UITableViewCell *c=cell();
    UILabel *name=ControllCenterPlusLabel(14,UIFontWeightMedium,UIColor.labelColor); name.text=row[@"title"];
    UIButton *amount=[UIButton buttonWithType:UIButtonTypeSystem];
    [amount setTitle:points(value) forState:UIControlStateNormal];
    amount.titleLabel.font=[UIFont monospacedDigitSystemFontOfSize:15 weight:UIFontWeightSemibold];
    amount.accessibilityHint=CCText84(@"Chạm để nhập giá trị chính xác");
    [amount setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [amount.widthAnchor constraintGreaterThanOrEqualToConstant:54].active=YES;
    [amount addAction:[UIAction actionWithHandler:^(UIAction *a){ edit(); }] forControlEvents:UIControlEventTouchUpInside];
    UISlider *slider=[UISlider new];
    slider.accessibilityLabel=name.text;
    slider.minimumValue=[row[@"min"] floatValue]; slider.maximumValue=[row[@"max"] floatValue];
    slider.value=value;
    [slider addAction:[UIAction actionWithHandler:^(UIAction *a){
        UISlider *sender=a.sender;
        double n=round(sender.value);
        [amount setTitle:points(n) forState:UIControlStateNormal];
        change(n,!sender.isTracking);
    }] forControlEvents:UIControlEventValueChanged];
    [slider addAction:[UIAction actionWithHandler:^(UIAction *a){
        UISlider *sender=a.sender;
        sender.value=roundf(sender.value);
        [amount setTitle:points(sender.value) forState:UIControlStateNormal];
        change(sender.value,YES);
    }] forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside|UIControlEventTouchCancel];
    NSMutableArray *headingItems=[NSMutableArray array];
    UIImageView *icon=CCPIconView(row);
    if (icon) [headingItems addObject:icon];
    [headingItems addObjectsFromArray:@[name,amount]];
    pin(stack(@[stack(headingItems,NO,12),slider],YES,2),c.contentView,16,6,16,10);
    return c;
}
