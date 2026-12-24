// Illustrative pulls, real target opacities. The host animation envelope
// is applied exactly once, independently of the version under test.
static int traceEntry58(const char *path) {
    FILE *out=fopen(path,"w");assert(out);
    style=0;width=3;
    for(int scene=0;scene<3;scene++){
        if(scene==2){open58(NO);did57(NO);finish57();CCPGlowCapture(YES);}
        for(int j=0;j<240;j++) {
            double p=0;
            if(scene==0) {
                if(j==18){open58(NO);touch58(o,0,0);}
                if(j>=18) {
                    p=fmin(1.,(j-18.)/36.);
                    if(j<=54){readState(p,YES);touch58(o,1,p*162);}
                    if(j==122){readState(1,NO);did57(NO);finish57();}
                }
            } else if(scene==1) {
                if(j==15 || j==147) {open58(YES);touch58(o,0,0);}
                if(j>=15 && j<124) {
                    p=fmin(.63,fmin((j-15.)*.018,(124.-j)*.021));
                    readState(p,YES);touch58(o,1,p*162);
                }
                if(j==124){touch58(o,2,0);readState(0,NO);CCPGlowClosing(o);hide57();}
                if(j>=147) {
                    p=fmin(1.,(j-147.)/37.);
                    if(j<=184){readState(p,YES);touch58(o,1,p*162);}
                    if(j==210){readState(1,NO);did57(NO);finish57();}
                }
            } else {
                p=1;
                if(j==40)begin57(NO,YES);
                if(j>=40 && j<110) {p=1.-.19*sin((j-40.)/70.*3.14159265358979);readState(p,YES);}
                if(j==110) {readState(1,NO);finish57();did57(YES);}
                if(j==134)begin57(NO,YES);
                if(j>=134){
                    p=fmax(0.,1.-(j-134.)/49.);
                    if(j<=183)readState(p,YES);
                    if(j==183)readState(0,NO);
                    if(j==187)CCPGlowProgress(o,1);
                    if(j==190)CCPGlowCapture(NO);
                    if(j==195)CCPGlowGridVisibility(o,1);
                    if(j==214)CCPGlowClosing(o);
                }
            }
            double content=fmin(1.,fmax(0.,p/.86));content=content*content*(3.-2.*content);
            double a=count?alpha58():0;
            fprintf(out,"%d,%d,%.6f,%.6f,%.6f\n",scene,j,p,content,a);
        }
        hide57();
    }
    assert(fclose(out)==0);
    return 0;
}
