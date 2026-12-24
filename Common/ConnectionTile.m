#import "CCPrefs.h"
#import "ConnectionTile.h"
#import <QuartzCore/QuartzCore.h>

static NSString *const sizeKeys[CCPCount]={
    @"ccbConnectivitySizeAirplane",@"ccbConnectivitySizeCellular",@"ccbConnectivitySizeBluetooth",
    @"ccbConnectivitySizeWiFi",@"ccbConnectivitySizeAirDrop",@"ccbConnectivitySizeHotspot"
};
static NSString *const fullNames[CCPCount]={
    @"Chế độ máy bay",@"Dữ liệu di động",@"Bluetooth",@"Wi-Fi",@"AirDrop",@"Điểm truy cập cá nhân"
};
static NSString *const names[CCPCount]={@"Máy bay",@"Di động",@"Bluetooth",@"Wi-Fi",@"AirDrop",@"Điểm phát"};
static NSString *const colors[CCPCount]={@"#FF9500",@"#34C759",@"#007AFF",@"#007AFF",@"#007AFF",@"#34C759"};
static NSString *const colorKeys[CCPCount]={
    @"ccbConnColorAirplaneHex",@"ccbConnColorCellularHex",@"ccbConnColorBluetoothHex",
    @"ccbConnColorWiFiHex",@"ccbConnColorAirDropHex",@"ccbConnColorHotspotHex"
};
NSString *CCPSizeKey(int k) { return k>=0 && k<CCPCount?sizeKeys[k]:nil; }
static NSString *const zhFull[CCPCount]={@"飞行模式",@"蜂窝数据",@"蓝牙",@"无线局域网",@"隔空投送",@"个人热点"};
static NSString *const zhShort[CCPCount]={@"飞行模式",@"蜂窝数据",@"蓝牙",@"无线局域网",@"隔空投送",@"热点"};
NSString *CCPFullName(int k) { return k>=0 && k<CCPCount?(CCChinese84()?zhFull[k]:fullNames[k]):nil; }
NSString *CCPOrder(NSDictionary *p) {
    NSString *s=p[CCPSplitOrder];
    return [s isKindOfClass:NSString.class] && s.length==CCPCount && CCPOrderOK(s.UTF8String)?s:@CCP_DEFAULT_ORDER;
}
static unsigned sizes(NSDictionary *p) {
    unsigned bits=0;
    for(int k=0;k<CCPCount;k++)
        bits|=CCPSizeBits(k,(int)lround(CCNumber(p[sizeKeys[k]],1,-1,1)));
    return bits;
}
NSString *CCPExchange(NSDictionary *p,int from,int to) {
    char result[CCPCount+1];
    CCPDropOrder(CCPOrder(p).UTF8String,sizes(p),from,to,result);
    return @(result);
}
CCPGrid CCPGridForOptions(NSDictionary *p) {
    return CCPArrange(CCPOrder(p).UTF8String,sizes(p));
}
CGRect CCPFrame(CCPGrid grid,int k,CGSize size,BOOL preview) {
    CCRect b=CCPAlignedBox(grid,k,size.width,size.height,preview?CCPPreviewGap(size.width):0,
                          UIScreen.mainScreen.scale);
    b=CCPPreviewBFrame(grid,k,b);
    return CGRectMake(b.x,b.y,b.width,b.height);
}
CGFloat CCPRadius(NSDictionary *p,CGFloat system) {
    return [p[@"ccbRadiusEnabled"] boolValue]?CCNumber(p[@"ccbRadiusValue"],19,0,38):system;
}

// The editor and the compact views draw from the same monochrome source.
// Cached templates also work in a light Settings appearance.
static void segment(CGContextRef c,CGFloat x,CGFloat y,CGFloat u,CGFloat v) {
    CGContextMoveToPoint(c,x,y); CGContextAddLineToPoint(c,u,v); CGContextStrokePath(c);
}
static void arc(CGContextRef c,CGFloat x,CGFloat y,CGFloat r,CGFloat a,CGFloat b) {
    CGContextAddArc(c,x,y,r,a*M_PI/180,b*M_PI/180,0); CGContextStrokePath(c);
}
static void drawGlyph(CGContextRef c,int k) {
    // Bounds of the stroked paths in the original 24-unit drawing space.
    // Align the ink, not the canvas. Leave one unit at each end for the
    // rounded caps and antialiasing, including the outer Wi-Fi arc.
    static const struct { CGFloat x,y,extent; } ink[CCPCount]={
        [CCPPlane]={1.412,1.305,20.482}, [CCPData]={0,-.02,22.12},
        [CCPBluetooth]={-.9,0,22.92}, [CCPWifi]={0,-.0375,23.684},
        [CCPDrop]={0,-.425,23.09}, [CCPHotspot]={0,0,19.84}
    };
    CGFloat fit=1.5*22/ink[k].extent;
    CGContextTranslateCTM(c,18,18); CGContextScaleCTM(c,fit,fit);
    CGContextTranslateCTM(c,-ink[k].x,-ink[k].y);
    CGContextSetLineJoin(c,kCGLineJoinRound); CGContextSetLineCap(c,kCGLineCapRound);
    CGContextSetLineWidth(c,1.92); CGContextSetGrayStrokeColor(c,1,1); CGContextSetGrayFillColor(c,1,1);
    switch (k) {
        case CCPPlane: {
            CGContextRotateCTM(c,-.23*M_PI);CGContextSetLineWidth(c,1.82);
            CGPoint pts[]={{0,-10.7},{-1.75,-9.1},{-2.1,-3.7},{-10.1,1.6},{-10.1,3.9},
              {-2.1,1.6},{-1.6,6.8},{-4.4,9.1},{-4.4,10.3},{0,9.3},{4.4,10.3},{4.4,9.1},
              {1.6,6.8},{2.1,1.6},{10.1,3.9},{10.1,1.6},{2.1,-3.7},{1.75,-9.1}};
            CGContextAddLines(c,pts,sizeof(pts)/sizeof(*pts));CGContextClosePath(c);CGContextStrokePath(c);break;
        }
        case CCPData:
            CGContextFillEllipseInRect(c,CGRectMake(-2.1,-4.3,4.2,4.2));
            segment(c,0,-2,0,9.3);
            for(int i=0;i<2;i++) {CGFloat r=i?10.1:5.7;arc(c,0,-2.2,r,-45,45);arc(c,0,-2.2,r,135,225);}
            break;
        case CCPBluetooth: {
            CGPoint pts[]={{-7.2,-6.2},{5.4,5.3},{-1.1,10.5},{-1.1,-10.5},{5.4,-5.3},{-7.2,6.2}};
            CGContextAddLines(c,pts,6);CGContextStrokePath(c);break;
        }
        case CCPWifi:
            CGContextSetLineWidth(c,2.15);
            for(int i=0;i<3;i++)arc(c,0,7.65,6.5+i*4.5,226,314);
            CGContextFillEllipseInRect(c,CGRectMake(-1.8,5.25,3.6,3.6));break;
        case CCPDrop:
            CGContextSetLineWidth(c,1.64);
            for(int i=0;i<3;i++)arc(c,0,-.8,3.85+i*3.25,125,415);
            CGContextMoveToPoint(c,0,4.2);CGContextAddLineToPoint(c,4.8,10.3);
            CGContextAddLineToPoint(c,-4.8,10.3);CGContextClosePath(c);CGContextStrokePath(c);break;
        case CCPHotspot:
            CGContextRotateCTM(c,-M_PI_4);
            for(int i=0;i<2;i++){
                CGContextMoveToPoint(c,-2,-5);CGContextAddLineToPoint(c,-5.6,-5);
                CGContextAddArc(c,-5.6,0,5,-M_PI_2,-3*M_PI_2,1);
                CGContextAddLineToPoint(c,-2,5);CGContextAddArc(c,-2,0,5,M_PI_2,0,1);
                CGContextStrokePath(c);CGContextRotateCTM(c,M_PI);
            }
            break;
    }
}
UIImage *CCPConnectionGlyph(int k) {
    if (k<0 || k>=CCPCount) return nil;
    static UIImage *images[CCPCount];
    if (!images[k]) {
        UIGraphicsImageRenderer *r=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(36,36)];
        UIImage *image=[r imageWithActions:^(UIGraphicsImageRendererContext *context){ drawGlyph(context.CGContext,k); }];
        images[k]=[image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }
    return images[k];
}
static UILabel *label(CGFloat size,UIFontWeight weight) {
    UILabel *v=[UILabel new];
    v.font=[UIFont systemFontOfSize:size weight:weight];
    v.textColor=UIColor.whiteColor;
    v.minimumScaleFactor=.78;
    v.adjustsFontSizeToFitWidth=YES;
    v.lineBreakMode=NSLineBreakByTruncatingTail;
    return v;
}
@implementation CCPConnectionTile {
    UIView *_disc,*_dot;
    UIImageView *_symbol;
    UILabel *_name,*_status;
    BOOL _wide,_active,_native,_configured;
    CGFloat _radius;
}
static inline CGRect uiRect(CCRect r) {
    return CGRectMake(r.x,r.y,r.width,r.height);
}
- (instancetype)initWithKind:(int)index {
    if (index<0 || index>=CCPCount) return nil;
    if ((self=[super initWithFrame:CGRectZero])) {
        _kind=index;
        self.isAccessibilityElement=YES;
        self.clipsToBounds=YES;
        self.accessibilityLabel=CCPFullName(index);
        self.layer.cornerCurve=kCACornerCurveContinuous;
        self.backgroundColor=[UIColor colorWithWhite:.032 alpha:.78];
        _disc=[UIView new];
        _symbol=[[UIImageView alloc] initWithImage:CCPConnectionGlyph(index)];
        _symbol.tintColor=UIColor.whiteColor; _symbol.contentMode=UIViewContentModeScaleAspectFit;
        _name=label(14.32,UIFontWeightSemibold); _name.text=CCChinese84()?zhShort[index]:names[index];
        _status=label(11.63,UIFontWeightRegular); _status.textColor=[UIColor colorWithWhite:.8 alpha:1];
        _dot=[UIView new];
        for (UIView *v in @[_disc,_symbol,_name,_status,_dot]) {
            v.userInteractionEnabled=NO; [self addSubview:v];
        }
    }
    return self;
}
- (UIView *)compactSymbol { return _symbol; }
- (CGRect)iconFrame {
    CGFloat scale=self.window.screen.scale ?: UIScreen.mainScreen.scale;
    return uiRect(CCPIconBox(self.bounds.size.width,self.bounds.size.height,_wide,scale));
}
- (void)applyOptions:(NSDictionary *)p wide:(BOOL)wide active:(BOOL)active
             detail:(NSString *)detail nativeIcon:(BOOL)native radius:(CGFloat)radius {
    BOOL animate=_configured && _active!=active && self.window && !UIAccessibilityIsReduceMotionEnabled();
    _configured=YES;
    BOOL changed=_wide!=wide || _active!=active || _radius!=radius || _native!=native;
    _active=active; _wide=wide; _radius=radius; _native=native;
    BOOL hide=[p[@"ccbConnectivityHideMaskEnabled"] boolValue] &&
        !(active && [p[@"ccbConnectivityHideMaskMode"] boolValue]);
    BOOL custom=[p[@"ccbConnColorEnabled"] boolValue] && active;
    UIColor *on=CCColor(custom?CCStoredColor(p,colorKeys[_kind],colors[_kind]):colors[_kind],nil);
    _disc.hidden=native || hide; _symbol.hidden=native;
    // Match the contrast of the neutral disc on the stock 2x1 material.
    _disc.backgroundColor=custom?on:[UIColor colorWithWhite:1 alpha:(wide?.13:.14)];
    _dot.backgroundColor=on; _dot.hidden=!active || (native && !wide);
    _status.hidden=_name.hidden=!wide;
    NSString *name=CCChinese84()?zhShort[_kind]:names[_kind];
    if (_name.text!=name) {
        _name.text=name;self.accessibilityLabel=CCPFullName(_kind);
    }
    NSString *text=detail.length?detail:(active?(CCChinese84()?@"已开启":@"Đã bật"):(CCChinese84()?@"已关闭":@"Đã tắt"));
    if (![_status.text isEqual:text]) { _status.text=text; self.accessibilityValue=text; }
    self.accessibilityTraits=UIAccessibilityTraitButton|(active?UIAccessibilityTraitSelected:0);
    if (changed) [self setNeedsLayout];
    // Use short, keyed animations only on actual radio transitions. A change
    // to text, a layout pass or a refreshed theme must not replay the pulse.
    if (animate && !native) {
        CAKeyframeAnimation *pulse=[CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
        pulse.values=@[@1,@.92,@1.075,@1];
        pulse.keyTimes=@[@0,@.25,@.59,@1];
        pulse.duration=.29;
        [_symbol.layer addAnimation:pulse forKey:@"CCPConnectionPulse"];
    }
}
- (UIView *)takeTransitionIcon {
    CGRect icon=self.iconFrame;
    UIView *group=[[UIView alloc] initWithFrame:icon];
    for (UIView *part in @[_disc,_symbol,_dot]) {
        if (part==_dot && _wide) continue;
        part.frame=CGRectOffset(part.frame,-icon.origin.x,-icon.origin.y);
        [group addSubview:part];
    }
    _disc=nil; _symbol=nil;
    if (!_wide) _dot=nil;
    return group;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w=self.bounds.size.width,h=self.bounds.size.height;
    if (w<=0 || h<=0) return;
    self.layer.cornerRadius=MIN(_radius,MIN(w,h)/2);
    CGFloat scale=self.window.screen.scale ?: UIScreen.mainScreen.scale;
    CCRect box=CCPIconBox(w,h,_wide,scale);
    CGRect disc=uiRect(box);
    CGFloat d=disc.size.width,cx=CGRectGetMidX(disc),cy=h/2;
    _disc.frame=disc;_disc.layer.cornerRadius=d/2;
    CGFloat s=round(d*.465*scale)/scale;
    _symbol.frame=CGRectMake(round((cx-s/2)*scale)/scale,
                             round((CGRectGetMidY(disc)-s/2)*scale)/scale,s,s);
    _dot.layer.borderWidth=_wide?0:1.1;
    _dot.layer.borderColor=[UIColor colorWithWhite:.1 alpha:1].CGColor;
    if (_wide){
        CCPTextLayout text=CCPWideText(w,h,box,_radius,_active,scale);
        _name.frame=uiRect(text.name);
        _status.frame=uiRect(text.status);
        _dot.frame=uiRect(text.dot);
        _dot.layer.cornerRadius=text.dot.width/2;
    } else {
        CGFloat r=3.85;
        _dot.layer.cornerRadius=r;
        _dot.frame=CGRectMake(cx+d*.35-r,cy+d*.35-r,2*r,2*r);
    }
}
- (void)setHighlighted:(BOOL)value {
    [super setHighlighted:value];
    if (!self.userInteractionEnabled) return;
    [UIView animateWithDuration:UIAccessibilityIsReduceMotionEnabled()?0:(value?.08:.17)
        delay:0 options:UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionAllowUserInteraction
        animations:^{self.alpha=value?.72:1;} completion:nil];
}
@end

