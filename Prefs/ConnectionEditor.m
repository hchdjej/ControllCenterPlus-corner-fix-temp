#import "Language84.h"
#import "ConnectionEditor.h"
#import "CCPIcons.h"
#import <QuartzCore/QuartzCore.h>

static UIViewAnimationOptions const animationOptions=UIViewAnimationOptionAllowUserInteraction|
    UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionCurveEaseInOut;
static NSTimeInterval duration(void){return UIAccessibilityIsReduceMotionEnabled()?0:.26;}
static CGPoint centerOf(CGRect f){return CGPointMake(CGRectGetMidX(f),CGRectGetMidY(f));}
static CGFloat clamp(CGFloat n,CGFloat lo,CGFloat hi){return MAX(lo,MIN(hi,n));}

@interface CCPGridCanvas : UIView <UIGestureRecognizerDelegate>
@property(nonatomic,copy) void (^saveOrder)(NSString *);
@property(nonatomic,copy) void (^showAll114)(void);
- (void)configure:(NSDictionary *)p;
@end
@implementation CCPGridCanvas {
    NSDictionary *_options;
    NSString *_order,*_proposed;
    NSArray<CCPConnectionTile *> *_tiles;
    UIButton *_restore114;
    CAGradientLayer *_panel;
    CAShapeLayer *_empty;
    CAShapeLayer *_target;
    UILongPressGestureRecognizer *_drag;
    UISelectionFeedbackGenerator *_feedback;
    CCPConnectionTile *_moving;
    CGPoint _offset;
    int _over;
    CGSize _lastSize;
    NSLayoutConstraint *_height;
    int _rows;
    CCPGrid _restingGrid,_dragGrid;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        _panel=[CAGradientLayer layer];
        _panel.colors=@[(id)[UIColor colorWithWhite:.24 alpha:1].CGColor,
            (id)CCColor(@"4C535B",nil).CGColor,(id)CCColor(@"33343B",nil).CGColor];
        _panel.locations=@[@0,@.47,@1];
        _panel.startPoint=CGPointMake(.15,0);_panel.endPoint=CGPointMake(.96,1);
        _panel.cornerCurve=kCACornerCurveContinuous;_panel.cornerRadius=16;
        [self.layer addSublayer:_panel];
        _empty=[CAShapeLayer layer];_target=[CAShapeLayer layer];
        for(CAShapeLayer *l in @[_empty,_target]){
            l.fillColor=UIColor.clearColor.CGColor;
            l.lineDashPattern=@[@4,@4]; l.lineWidth=1;
            l.strokeColor=[UIColor colorWithWhite:1 alpha:.31].CGColor;
            [self.layer addSublayer:l];
        }
        _target.strokeColor=CCColor(@"55DECC",nil).CGColor;_target.lineWidth=1.5;
        _target.fillColor=CCColor(@"55DECC/18",nil).CGColor;
        NSMutableArray *list=[NSMutableArray new];
        __weak typeof(self) weakSelf=self;
        for(int i=0;i<CCPCount;i++){
            CCPConnectionTile *v=[[CCPConnectionTile alloc] initWithKind:i];
            v.userInteractionEnabled=NO;
            v.accessibilityHint=CCText84(@"Dùng tác vụ Đưa lên trước hoặc Đưa ra sau để đổi vị trí.");
            NSMutableArray *actions=[NSMutableArray new];
            for(int step=-1;step<=1;step+=2){
                NSString *title=step<0?CCText84(@"Đưa lên trước"):CCText84(@"Đưa ra sau");
                [actions addObject:[[UIAccessibilityCustomAction alloc] initWithName:title
                    actionHandler:^BOOL(UIAccessibilityCustomAction *sender){
                        return [weakSelf move:i by:step];
                    }]];
            }
            v.accessibilityCustomActions=actions;
            [list addObject:v]; [self addSubview:v];
        }
        _tiles=[list copy];_over=-1;
        _restore114=[UIButton buttonWithType:UIButtonTypeSystem];
        [_restore114 setTitle:CCText84(@"Cả 6 nút đang ẩn · Hiện lại 1×1") forState:UIControlStateNormal];
        _restore114.tintColor=UIColor.whiteColor;
        _restore114.titleLabel.numberOfLines=2;
        _restore114.titleLabel.textAlignment=NSTextAlignmentCenter;
        _restore114.hidden=YES;
        [_restore114 addAction:[UIAction actionWithHandler:^(UIAction *action){
            void (^show)(void)=weakSelf.showAll114;
            if (show) show();
        }] forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_restore114];
        _drag=[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)];
        _drag.minimumPressDuration=.23;_drag.allowableMovement=11;_drag.delegate=self;
        [self addGestureRecognizer:_drag];
    }
    return self;
}
- (BOOL)move:(int)k by:(int)step {
    if (!_saveOrder || _moving) return NO;
    const char *s=_order.UTF8String,*keys=CCP_DEFAULT_ORDER;
    if (!s || !CCPOrderOK(s)) return NO;
    int target=(int)(strchr(s,keys[k])-s)+step;
    if (!_restingGrid.cell[k].w) return NO;
    while (target>=0 && target<CCPCount && !_restingGrid.cell[strchr(keys,s[target])-keys].w)
        target+=step;
    if (target<0 || target>=CCPCount) return NO;
    int other=(int)(strchr(keys,s[target])-keys);
    _saveOrder(CCPExchange(_options,k,other));
    return YES;
}
- (void)configure:(NSDictionary *)p {
    NSString *next=CCPOrder(p);
    if (_moving) [self finish:NO];
    _options=[p copy]; _order=next; _proposed=nil;
    CCPGrid grid=CCPGridForOptions(p);
    _restingGrid=grid;
    _restore114.hidden=!CCPGridEmpty114(grid);
    _empty.hidden=!_restore114.hidden;
    if (_rows!=grid.rows || !_height) {
        _rows=grid.rows;
        CGFloat f=CCPPreviewHeight(1,_rows);
        _height.active=NO;
        _height=[self.heightAnchor constraintEqualToAnchor:self.widthAnchor multiplier:f constant:20*(1-f)];
        _height.priority=999;_height.active=YES;
    }
    // Preview samples never query radios or show an invented network name.
    for (CCPConnectionTile *tile in _tiles) {
        int k=tile.kind;
        tile.hidden=!grid.cell[k].w;
        if (tile.hidden) continue;
        BOOL on=k!=CCPPlane && k!=CCPHotspot;
        [tile applyOptions:p wide:grid.cell[k].w==2 active:on detail:(k==CCPDrop?CCText84(@"Danh bạ"):nil)
               nativeIcon:NO radius:CCPRadius(p,19)];
        tile.accessibilityTraits=UIAccessibilityTraitButton;
    }
    [self setNeedsLayout];
}
- (CCPGrid)currentGrid { return _proposed?_dragGrid:_restingGrid; }
- (CGRect)box:(int)k layout:(CCPGrid)grid {
    CGSize size=CGRectInset(self.bounds,10,10).size;
    return CGRectOffset(CCPFrame(grid,k,size,YES),10,10);
}
- (void)layoutSubviews {
    [super layoutSubviews];
    if (!_options || self.bounds.size.width<=20 || self.bounds.size.height<=20) return;
    if (_moving && !CGSizeEqualToSize(_lastSize,self.bounds.size)) [self finish:NO];
    _lastSize=self.bounds.size;
    if (!_restore114.hidden) _restore114.frame=CGRectInset(self.bounds,10,4);
    CCPGrid grid=[self currentGrid];
    unsigned busy=0;
    for (int k=0;k<CCPCount;k++){
        CCPConnectionTile *v=_tiles[k];
        if (!grid.cell[k].w) continue;
        CGRect f=[self box:k layout:grid];
        busy|=((1U<<grid.cell[k].w)-1)<<(grid.cell[k].y*4+grid.cell[k].x);
        if (v!=_moving && !CGRectEqualToRect(v.frame,f)) v.frame=f;
    }
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    _panel.frame=self.bounds;_empty.frame=self.bounds;_target.frame=self.bounds;
    CGFloat radius=CCPRadius(_options,19);
    UIBezierPath *holes=[UIBezierPath bezierPath];
    for(int n=0;n<grid.rows*4;n++)if(!(busy&(1u<<n))){
        CCPGrid sample=grid;sample.cell[0]=(CCPCell){n%4,n/4,1};
        [holes appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectInset([self box:0 layout:sample],1,1)
                                             cornerRadius:radius]];
    }
    _empty.path=holes.CGPath;
    _target.path=_moving?[UIBezierPath bezierPathWithRoundedRect:[self box:_moving.kind layout:grid] cornerRadius:radius].CGPath:NULL;
    [CATransaction commit];
}
- (int)indexAt:(CGPoint)pt {
    CCPGrid grid=_restingGrid;
    for(int k=0;k<CCPCount;k++){
        if (grid.cell[k].w && CGRectContainsPoint(CGRectInset([self box:k layout:grid],-3,-3),pt)) return k;
    }
    return -1;
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
    return _options && !_moving && [self indexAt:[g locationInView:self]]>=0;
}
- (void)arrange {
    [self setNeedsLayout];
    [UIView animateWithDuration:duration() delay:0 options:animationOptions
        animations:^{[self layoutIfNeeded];} completion:nil];
}
- (void)drag:(UILongPressGestureRecognizer *)g {
    CGPoint p=[g locationInView:self];
    if (g.state==UIGestureRecognizerStateBegan){
        int i=[self indexAt:p];
        if(i<0) return;
        _moving=_tiles[i];_over=i;_proposed=_order;_dragGrid=_restingGrid;
        _offset=CGPointMake(_moving.center.x-p.x,_moving.center.y-p.y);
        [self bringSubviewToFront:_moving];
        _feedback=[UISelectionFeedbackGenerator new];[_feedback prepare];
        _moving.layer.borderColor=CCColor(@"55DECC",nil).CGColor;_moving.layer.borderWidth=1.65;
        _moving.clipsToBounds=NO;
        _moving.layer.shadowOpacity=.44;_moving.layer.shadowRadius=8;
        _moving.layer.shadowOffset=CGSizeMake(0,5);
        [UIView animateWithDuration:duration()*.6 animations:^{
            if (!UIAccessibilityIsReduceMotionEnabled()) self->_moving.transform=CGAffineTransformMakeScale(1.045,1.045);
        }];
        [self setNeedsLayout];
    } else if (g.state==UIGestureRecognizerStateChanged && _moving) {
        CGFloat rx=_moving.bounds.size.width/2,ry=_moving.bounds.size.height/2;
        _moving.center=CGPointMake(clamp(p.x+_offset.x,rx,self.bounds.size.width-rx),
                                   clamp(p.y+_offset.y,ry,self.bounds.size.height-ry));
        int target=[self indexAt:p];
        if (target>=0 && target!=_over){
            _over=target;
            _proposed=CCPExchange(_options,_moving.kind,target);
            NSMutableDictionary *proposed=[_options mutableCopy];
            proposed[CCPSplitOrder]=_proposed;
            _dragGrid=CCPGridForOptions(proposed);
            [_feedback selectionChanged];[_feedback prepare];
            [self arrange];
        }
    } else if (_moving) {
        [self finish:g.state==UIGestureRecognizerStateEnded && CGRectContainsPoint(self.bounds,p)];
    }
}
- (void)finish:(BOOL)commit {
    CCPConnectionTile *tile=_moving;
    if (!tile) return;
    NSString *value=_proposed;
    BOOL write=commit && value && ![_order isEqual:value] && _saveOrder;
    CGRect dest=[self box:tile.kind layout:(write?[self currentGrid]:_restingGrid)];
    _moving=nil;_proposed=nil;_over=-1;_feedback=nil;
    tile.layer.borderWidth=0;tile.layer.shadowOpacity=0;tile.clipsToBounds=YES;
    [UIView animateWithDuration:duration() delay:0 options:animationOptions animations:^{
        tile.transform=CGAffineTransformIdentity;
        tile.center=centerOf(dest);
    } completion:nil];
    if (write) _saveOrder(value);
    [self arrange];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window && _moving) [self finish:NO];
}
@end

@implementation CCPConnectionEditor {
    CCPGridCanvas *_grid;
}
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier {
    if ((self=[super initWithStyle:style reuseIdentifier:identifier])) {
        self.selectionStyle=UITableViewCellSelectionStyleNone;
        self.backgroundConfiguration=UIBackgroundConfiguration.clearConfiguration;

        UILabel *name=ControllCenterPlusLabel(16.5,UIFontWeightSemibold,UIColor.labelColor);
        name.text=CCText84(@"Vị trí mô-đun");
        UIButton *reset=[UIButton buttonWithType:UIButtonTypeSystem];
        [reset setTitle:CCText84(@" Đặt lại") forState:UIControlStateNormal];
        [reset setImage:[UIImage systemImageNamed:@"arrow.counterclockwise"] forState:UIControlStateNormal];
        reset.titleLabel.font=[UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
        [reset addTarget:self action:@selector(resetPressed) forControlEvents:UIControlEventTouchUpInside];
        [reset setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [reset setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        _grid=[CCPGridCanvas new];
        __weak typeof(self) weakSelf=self;
        _grid.showAll114=^{
            void (^show)(void)=weakSelf.showAll114;
            if (show) show();
        };
        _grid.saveOrder=^(NSString *s){
            void (^save)(NSString *)=weakSelf.saveOrder;
            if (save) save(s);
        };
        for (UIView *v in @[name,reset,_grid]){
            v.translatesAutoresizingMaskIntoConstraints=NO;
            [self.contentView addSubview:v];
        }
        UIView *c=self.contentView;
        [NSLayoutConstraint activateConstraints:@[
            [name.leadingAnchor constraintEqualToAnchor:c.leadingAnchor constant:15],
            [name.trailingAnchor constraintLessThanOrEqualToAnchor:reset.leadingAnchor constant:-6],
            [name.topAnchor constraintEqualToAnchor:c.topAnchor constant:3],
            [name.heightAnchor constraintGreaterThanOrEqualToConstant:36],
            [reset.centerYAnchor constraintEqualToAnchor:name.centerYAnchor],
            [reset.trailingAnchor constraintEqualToAnchor:c.trailingAnchor constant:-15],
            [reset.heightAnchor constraintGreaterThanOrEqualToConstant:40],
            [_grid.leadingAnchor constraintEqualToAnchor:c.leadingAnchor],
            [_grid.trailingAnchor constraintEqualToAnchor:c.trailingAnchor],
            [_grid.topAnchor constraintEqualToAnchor:name.bottomAnchor constant:3],
            [_grid.bottomAnchor constraintEqualToAnchor:c.bottomAnchor]
        ]];
    }
    return self;
}
- (void)configure:(NSDictionary *)settings { [_grid configure:settings]; }
- (void)resetPressed { if (_resetLayout) _resetLayout(); }
@end

UITableViewCell *CCPSizeCell(int k,NSInteger mode,void (^change)(NSInteger)) {
    UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.selectionStyle=UITableViewCellSelectionStyleNone;
    cell.separatorInset=UIEdgeInsetsMake(0,45,0,0);
    UIImage *icon=CCPIconNamed(CCPIconNameForRow(@{@"title":CCPFullName(k)}));
    UIImageView *glyph=[[UIImageView alloc] initWithImage:icon ?: CCPConnectionGlyph(k)];
    glyph.contentMode=UIViewContentModeScaleAspectFit;
    if (!icon) glyph.tintColor=UIColor.labelColor;
    [glyph.widthAnchor constraintEqualToConstant:28].active=YES;
    [glyph.heightAnchor constraintEqualToConstant:28].active=YES;
    UILabel *name=ControllCenterPlusLabel(15,UIFontWeightMedium,UIColor.labelColor);
    name.text=CCPFullName(k);
    name.numberOfLines=0;
    name.lineBreakMode=NSLineBreakByWordWrapping;
    [name setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UISegmentedControl *picker=[[UISegmentedControl alloc] initWithItems:@[CCText84(@"Tắt"),@"1 × 1",@"2 × 1"]];
    // Preserve 0 and 1 from existing installs. Hidden is -1 on disk.
    picker.selectedSegmentIndex=mode+1;
    picker.accessibilityLabel=name.text;
    [picker.widthAnchor constraintEqualToConstant:148].active=YES;
    [picker addAction:[UIAction actionWithHandler:^(UIAction *a){
        change([(UISegmentedControl *)a.sender selectedSegmentIndex]-1);
    }] forControlEvents:UIControlEventValueChanged];
    UIStackView *line=[[UIStackView alloc] initWithArrangedSubviews:@[glyph,name,picker]];
    line.spacing=7; line.alignment=UIStackViewAlignmentCenter;
    line.translatesAutoresizingMaskIntoConstraints=NO;
    UIView *c=cell.contentView;[c addSubview:line];
    NSLayoutConstraint *end=[line.bottomAnchor constraintEqualToAnchor:c.bottomAnchor constant:-7];
    end.priority=999;
    [NSLayoutConstraint activateConstraints:@[
        [line.topAnchor constraintEqualToAnchor:c.topAnchor constant:7],end,
        [line.leadingAnchor constraintEqualToAnchor:c.leadingAnchor constant:13],
        [line.trailingAnchor constraintEqualToAnchor:c.trailingAnchor constant:-13],
        [line.heightAnchor constraintGreaterThanOrEqualToConstant:32]
    ]];
    return cell;
}

