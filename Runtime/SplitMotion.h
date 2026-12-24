#pragma once
#import "Split.h"
#import "ConnectionMotion.h"

typedef struct {
    CCRect tile[CCPCount],icon[CCPCount];
    CGSize windowSize;
    CGFloat radius,press;
    CGAffineTransform lift;
    int kind;
} CCPFlightOrigin;

// A passive observer, never a second recognizer for long presses.
@interface CCPPressTracker : UIGestureRecognizer <UIGestureRecognizerDelegate>
@property(nonatomic) CCPFlightOrigin origin;
@property(nonatomic) BOOL observingCompact;
@property(nonatomic,readonly) CFTimeInterval pressedAt,endedAt;
- (CCPFlightOrigin)consumeOrigin;
- (void)cancelObservation;
@end

// Detached copies only. Real buttons remain in the system hierarchy.
@interface CCPExpandedFace : NSObject
@property(nonatomic,strong) UIView *disc;
@property(nonatomic,strong) UIView *caption;
@property(nonatomic) BOOL aligned;
- (void)alignCaptionWithWrapper:(UIView *)wrapper slot:(CCRect)slot;
- (void)configureKind:(int)kind active:(BOOL)active title:(NSString *)title
                      detail:(NSString *)detail glyph:(UIView *)glyph;
@end

void CCPExpandedTouch(UIView *root);
void CCPPressFeedback(CCPConnectionTile *tile,BOOL pressed);
@interface CCPSplitMotion : NSObject
@property(nonatomic,readonly) CCPFlightOrigin origin;
@property(nonatomic,readonly) BOOL running;
@property(nonatomic,readonly) BOOL returning;
@property(nonatomic,strong) NSPointerArray *references;
- (instancetype)initWithOrigin:(CCPFlightOrigin)origin window:(UIWindow *)window;
- (void)begin:(BOOL)opening host:(UIView *)host surface:(UIView *)surface
       tiles:(NSArray<CCPConnectionTile *> *)tiles icons:(NSDictionary<NSNumber *, UIView *> *)icons
       faces:(NSArray<CCPExpandedFace *> *)faces;
- (void)commitMotion;
@property(nonatomic,readonly) BOOL acceptsMeasurement;
- (BOOL)takeLayoutCheck;
- (void)measureExpandedLayout:(CCPExpandedLayout)layout controllers:(NSArray *)controllers;
- (void)freezeExpandedLayout;
@property(nonatomic,copy) void (^didLand)(void);
- (void)stop;
@end

static inline CCRect CCPWindowRect(CGRect frame) {
    return (CCRect){frame.origin.x,frame.origin.y,frame.size.width,frame.size.height};
}
