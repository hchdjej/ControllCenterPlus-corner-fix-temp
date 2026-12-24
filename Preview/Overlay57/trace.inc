// The button contents are simulated independently of their opaque hosts.
// Return the target layer opacity, not a real screen capture or a GPU frame.
static int makeTrace(const char *path) {
    FILE *out=fopen(path,"w");assert(out);
    style=0;width=3;alive=YES;
    for(int test=0;test<3;test++){
        if(test!=1){begin57(YES,NO);will57();did57(NO);finish57();}
        for(int frame=0;frame<240;frame++){
            double p=1;
            if(test==0) {
                if (frame==42)begin57(NO,YES);
                if (frame>=42 && frame<120) {
                    p=1.-(frame-42)/78.;readState(p,YES);
                }
                if(frame>=120)p=0;
                if(frame==120)readState(0,NO);
                if(frame==222)CCPGlowClosing(o);
            }else if(test==1) {
                if(frame==0){begin57(YES,YES);will57();did57(NO);}
                p=fmin(1.,fmax(0.,(frame-42.)/146.));
                if(frame<188)readState(p,YES);
                if(frame==188){readState(1,NO);finish57();}
            }else {
                if(frame==30)begin57(NO,YES);
                if(frame>=30 && frame<210){
                    p=.59+.41*cos((frame-30)*2.*3.141592653589793/180.);
                    readState(p,YES);
                    if(frame==90)CCPGlowCapture(YES);
                }
                if(frame==210){readState(1,NO);finish57();}
            }
            double a=fmin(1.,fmax(0.,(p-.34)/.57));
            a=a*a*(3.-2.*a);
            CCPInnerGlow *x=leaves[0].owner;
            assert(x && !depth);
            double opacity=x.crop.hidden?0:x.crop.opacity;
            for(int j=1;j<7;j++) {
                CCPInnerGlow *y=leaves[j].owner;
                assert(y && opacity==(y.crop.hidden?0:y.crop.opacity));
            }
            fprintf(out,"%d,%d,%.6f,%.6f,%.6f\n",test,frame,p,a,opacity);
        }
        hide57();alive=YES;
    }
    assert(fclose(out)==0);return 0;
}
