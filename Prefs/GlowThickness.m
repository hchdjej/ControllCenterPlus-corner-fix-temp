#import "GlowThickness.h"
#import "Controls.h"

UITableViewCell *CCGThicknessRow(NSDictionary *row,int level,void (^save)(int)) {
    UILabel *number=[UILabel new];
    number.font=[UIFont monospacedDigitSystemFontOfSize:16 weight:UIFontWeightRegular];
    number.textColor=UIColor.secondaryLabelColor;number.textAlignment=NSTextAlignmentCenter;
    number.text=[NSString stringWithFormat:@"%d",level];
    UIStepper *stepper=[UIStepper new];
    stepper.minimumValue=CCGMin;stepper.maximumValue=CCGMax;stepper.stepValue=1;
    stepper.value=level;stepper.wraps=NO;
    stepper.accessibilityLabel=row[@"title"];
    stepper.accessibilityValue=number.text;
    [stepper addAction:[UIAction actionWithHandler:^(UIAction *action){
        UIStepper *s=action.sender;
        int n=CCGLevel(s.value);
        number.text=[NSString stringWithFormat:@"%d",n];
        s.accessibilityValue=number.text;
        save(n);
    }] forControlEvents:UIControlEventValueChanged];
    [number.widthAnchor constraintEqualToConstant:24].active=YES;
    UIStackView *stack=[[UIStackView alloc] initWithArrangedSubviews:@[number,stepper]];
    stack.spacing=10;stack.alignment=UIStackViewAlignmentCenter;
    stack.frame=(CGRect){CGPointZero,[stack systemLayoutSizeFittingSize:UILayoutFittingCompressedSize]};
    UITableViewCell *cell=ControllCenterPlusRow(row,stack);
    cell.selectionStyle=UITableViewCellSelectionStyleNone;
    cell.isAccessibilityElement=NO;number.isAccessibilityElement=NO;
    return cell;
}
