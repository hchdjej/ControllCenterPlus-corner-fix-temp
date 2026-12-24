// Used by one56.py with the same stand-ins as GlowHosts45.m.
CLASS(CCUIContinuousSliderView,UIControl)
CLASS(MRUContinuousSliderView,UIControl)
CLASS(MediaControlsVolumeSliderView,UIControl)
@interface Scaled56:CALayer {
@public double factor,dx,dy;
}
@end
@implementation Scaled56
- (CGRect)convertRect:(CGRect)r toLayer:(CALayer *)l {
    if(l==self || !factor)return r;
    double w=r.size.width,h=r.size.height;
    return CGRectMake(r.x+w*(1-factor)*.5+dx,r.y+h*(1-factor)*.5+dy,w*factor,h*factor);
}
@end
// EVENT STREAMS
#if CURRENT
#define CHECK_FACE(v,h,f) findFace(v,h,5,f,nil)
#else
#define CHECK_FACE(v,h,f) findFace(v,h,5,f)
#endif
static int tally[32],bad[32],failure;
static const char *names[32];
static void expect(int k,const char* tag,BOOL ok) {
    tally[k]++;names[k]=tag;
    if(!ok){bad[k]++;failure++;}
}
static void layout56(void) {CCPGlowLayout();CCPGlowLayout();flush();}
static double brightness56(void) {
    assert(mounted.count<=1);
    UIView *current=[mounted allObjects].lastObject;
    double value=current?seenAlpha:0;
    for(UIView *v=current;v;v=v.superview)
        value*=v.hidden?0:v.alpha;
    return value;
}
int main(void){
    UIViewController *owner=[UIViewController new];
    grid=[UIView new];grid.window=owner;[owner add:grid];
    UIView *tile=make(CCUIContentModuleContainerView.class,grid,1,1);
    UIView *shell=make(CCUIContentModuleContentContainerView.class,tile,1,1);
    Class candidates[]={CCUIButtonModuleView.class,CCUIContinuousSliderView.class,
                        MRUContinuousSliderView.class,MediaControlsVolumeSliderView.class};
    master=on=YES;
    for(int k=0;k<4;k++){
        UIView *leaf=make(candidates[k],shell,1,1);
        Scaled56 *surface=(Scaled56 *)[Scaled56 layer];leaf.layer=surface;surface.superlayer=shell.layer;
        for(int side=56;side<=104;side+=12)for(int s=0;s<7;s++)for(int level=1;level<=5;level++){
            metrics=(CGSize){side,side};
            leaf.layer.bounds=tile.layer.bounds=shell.layer.bounds=CGRectMake(0,0,side,side);
            leaf.layer.cornerRadius=side*.45;
            style=s;width=level;surface->factor=1;leaf.alpha=1;leaf.hidden=NO;
            CCPGlowOpening(owner,YES,0);flush();CCPGlowProgress(owner,1);
            expect(0,"entry 0 then lone 1 stays dark until confirmation",brightness56()==0);
            CCPGlowPresent(owner);flush();
            expect(1+k,"full size active control owns its rim",leaf.selected && !shell.selected && count==1);
            int made=creations;
            leaf.alpha=.15;layout56();
            expect(5,"fading native control caps rim",brightness56()<=.15);
            leaf.alpha=0;layout56();
            expect(6,"zero alpha control has no visible rim",brightness56()==0);
            leaf.hidden=YES;layout56();
            expect(7,"hidden control cannot promote rim to opaque parent",brightness56()==0);
            expect(19,"hidden native roundness retained",lastRadius==side*.45);
            leaf.hidden=NO;leaf.alpha=1;layout56();
            expect(8,"unhide restores one rim",count==1 && brightness56()==1);
            for(int n=0;n<13;n++){
                surface->factor=1.-.018*(6-abs(6-n));
                layout56();
                expect(9,"centered touch scale retains leaf",count==1 && leaf.selected);
                expect(20,"press changes only transform, not local shape",
                       lastRadius==side*.45 && fabs(lastBox.size.width-side)<1e-8 && fabs(lastBox.size.height-side)<1e-8);
            }
            expect(10,"stable identity through hide and press",creations==made);
            CCPGlowProgress(owner,.33);CCPGlowEdge(owner,.2,NO);
            CCPGlowEdge(owner,1,NO);CCPGlowEdge(owner,1,YES);
            expect(11,"return finger then cancel restores full light",brightness56()==1);
            CCPGlowPresent(owner);flush();
            CCPGlowEdge(owner,0,NO);CCPGlowProgress(owner,0);
#if CURRENT
            CCPGlowRecoverEdge(owner);
#else
            CCPGlowEdge(owner,1,YES);
#endif
            expect(12,"late recovery respects native zero",brightness56()==0);
            CCPGlowProgress(owner,1);
            expect(21,"recovery then a stray endpoint remains dark",brightness56()==0);
            CCPGlowProgress(owner,.57);
            expect(22,"a real reversal is accepted after recovery",fabs(brightness56()-CCGVisibility(.57))<1e-8);
            CCPGlowPresent(owner);flush();
            CCPGlowEdge(owner,0,NO);CCPGlowProgress(owner,.47);
#if CURRENT
            CCPGlowRecoverEdge(owner);
#else
            CCPGlowEdge(owner,1,YES);
#endif
            expect(23,"recovery preserves a partial native fade",fabs(brightness56()-CCGVisibility(.47))<1e-8);
            // Move an idle endpoint to either side of the one-shot expiry.
            for (int late=0;late<2;late++) {
                CCPGlowPresent(owner);flush();
                CCPGlowEdge(owner,0,NO);CCPGlowProgress(owner,0);
                if (!late) CCPGlowProgress(owner,1);
#if CURRENT
                CCPGlowRecoverEdge(owner);
#else
                CCPGlowEdge(owner,1,YES);
#endif
                if (late) {CCPGlowProgress(owner,0);CCPGlowProgress(owner,1);}
                expect(28+late,late?"zero repeated after expiry cannot enable a stale endpoint":"stray endpoint before expiry does not override zero",brightness56()==0);
                CCPGlowGridVisibility(owner,.64);
                expect(30,"measured grid fade still accepted after late endpoint",fabs(brightness56()-CCGVisibility(.64))<1e-8);
                CCPGlowEdge(owner,1,YES);
                expect(31,"confirmed cancellation always wins",brightness56()==1);
            }
            CCPGlowPresent(owner);flush();
            CCPGlowZoom(shell,YES);
            CCPGlowSheet([UIViewController new],NO);
            expect(13,"unrelated sheet close cannot reveal a zooming host",brightness56()==0);
            CCPGlowZoom(shell,NO);flush();
            expect(14,"host-only zoom returns",brightness56()==1 && count==1);
            CCPGlowZoom(shell,YES);CCPGlowSheet(owner,NO);flush();
            expect(24,"matching collection close completes a host-only opening",brightness56()==1 && count==1);
            CCPGlowZoom(shell,NO);flush();
            CCPGlowClosing(owner);CCPGlowProgress(owner,.92);
            expect(15,"close cannot relight",brightness56()==0);
            CCPGlowDismiss();flush();assert(!job && !count && !transactionDepth);
        }
        [shell.subviews removeLastObject];leaf.superview=nil;
    }
    metrics=(CGSize){80,80};shell.layer.bounds=tile.layer.bounds=CGRectMake(0,0,80,80);
    UIView *small=make(CCUIButtonModuleView.class,shell,1,1);
    small.layer.bounds=CGRectMake(0,0,34,34);
    CCPGlowPresent(owner);flush();
    expect(16,"reject inset icon",!small.selected && shell.selected);
    [shell.subviews removeLastObject];
    // A material which is a sibling of the animation host has its own frame.
    UIView *mat=make(CCUIContentModuleBackgroundView.class,tile,1,1);
    mat.layer.cornerRadius=38;mat.layer.bounds=CGRectMake(1,1,78,78);
    shell.layer.cornerRadius=19;
    CCGFace face={shell.bounds,19,YES,0};
    CHECK_FACE(tile,shell,&face);
    expect(17,"respect inset material in sibling coordinates",face.box.x==1 && face.box.size.width==78);
    mat.layer.bounds=CGRectMake(4,0,80,80);face=(CCGFace){shell.bounds,19,YES,0};
    CHECK_FACE(tile,shell,&face);
    expect(18,"off-center material cannot supply radius",face.radius==19);
    CCPGlowDismiss();flush();
    mat.hidden=YES;
    UIView *first=make(CCUIButtonModuleView.class,shell,1,1);
    UIView *second=make(CCUIButtonModuleView.class,shell,1,1);
    first.hidden=YES;
    CCPGlowPresent(owner);flush();
    expect(25,"visible leaf preferred over hidden alternative",second.selected && count==1);
    second.hidden=YES;first.hidden=NO;layout56();
    expect(26,"live leaf replaces a hidden sibling",first.selected && !second.selected && count==1);
    second.hidden=NO;layout56();
    expect(27,"no duplicate attachments when both are visible",count==1 && first.selected);
    CCPGlowDismiss();flush();
    int total=0;
    for(int i=0;i<32;i++) if(tally[i]){
        printf("%02d %5d/%-5d %s\n",i,tally[i]-bad[i],tally[i],names[i]);total+=tally[i];
    }
    printf("%d checks, %d discrepancies\n",total,failure);
    return CURRENT && failure!=0;
}
