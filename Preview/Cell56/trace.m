// Replays three deliberately slow sequences with the same inputs in both revisions.
// Report attachment / visibility, not Core Animation presentation timestamps.
static double ramp56(int i,int start,int end) {
    double x=fmin(1,fmax(0,(i-start)/(double)(end-start)));
    return (3.-2.*x)*x*x;
}
int main(void) {
    UIViewController *owner=[UIViewController new];
    grid=[UIView new];grid.window=owner;[owner add:grid];
    UIView *tile=make(CCUIContentModuleContainerView.class,grid,1,1);
    UIView *shell=make(CCUIContentModuleContentContainerView.class,tile,1,1);
    master=on=YES;
    for(int test=0;test<3;test++){
        UIView *leaf=make(test?CCUIContinuousSliderView.class:CCUIButtonModuleView.class,shell,1,1);
        Scaled56 *surface=(Scaled56 *)[Scaled56 layer];leaf.layer=surface;surface.superlayer=shell.layer;
        metrics=(CGSize){88,88};
        leaf.layer.bounds=tile.layer.bounds=shell.layer.bounds=CGRectMake(0,0,88,88);
        leaf.layer.cornerRadius=shell.layer.cornerRadius=24;
        style=test==1?2:1;width=4;surface->factor=1;leaf.alpha=1;leaf.hidden=NO;
        CCPGlowOpening(owner,YES,0);flush();CCPGlowPresent(owner);flush();
        for(int i=0;i<300;i++) {
            if(test==0){
                int j=i%150;
                surface->factor=1-.108*(ramp56(j,18,57)-ramp56(j,94,133));
            }else if(test==1) {
                leaf.alpha=1.-ramp56(i,36,104)+ramp56(i,192,260);
                leaf.hidden=leaf.alpha<=0;
            }else{
                double value=1.-ramp56(i,45,100);
                if(i<101){CCPGlowEdge(owner,value,NO);CCPGlowProgress(owner,value);}
                if(i==127){
#if CURRENT
                    CCPGlowRecoverEdge(owner);
#else
                    CCPGlowEdge(owner,1,YES);
#endif
                }
                if(i==152)CCPGlowProgress(owner,1);
                if(i==256)CCPGlowClosing(owner);
                leaf.alpha=value;
            }
            layout56();
            printf("%d,%d,%.8f,%.8f,%.8f,%.8f\n",test,i,surface->factor,leaf.alpha,
                    leaf.selected?surface->factor:1.,brightness56());
        }
        CCPGlowDismiss();flush();[shell.subviews removeLastObject];
    }
    return 0;
}
