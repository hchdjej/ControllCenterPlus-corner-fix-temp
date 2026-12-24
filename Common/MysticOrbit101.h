#pragma once
// One parametrisation for both sides of the artwork. Signed arc angles give
// an exact shared silhouette at the two depth crossings.
typedef struct {
    double rx,ry,cs,sn,hand,open,flow,beat,travel;
    MBColor deep,bright;
} MBMysticPath101;
static inline MBMysticPath101 MBMysticPathFor101(const MBScene *s,int k) {
    double c=s->mystic.cycle;
    double open=MBEase((.35-cos(c))/1.13);
    double beat=s->mystic.drive*(s->mystic.still?.50:1.);
    double hand=k?-1.:1.;
    double tilt=.60+.22*sin(2*c)+.10*(1.-open)*beat;
    double roll=s->phase+.19*sin(c)-hand*tilt;
    // The crossed ellipses open face-on and separate into concentric rings.
    // Speed up the brighter tips as the two rings become circular.
    double flow=2*c-.78*sin(c);
    double rx=324+beat*52+open*(k?-48:12);
    double ry=145+beat*61+21*sin(2*c);
    ry+=open*(rx-ry);
    return (MBMysticPath101){rx,ry,cos(roll),sin(roll),hand,open,flow,beat,c,
        MBHex(k?0xa013e6:0x4540fc),MBHex(k?0xff9ccb:0x54ffed)};
}
typedef struct { double petal,cs,sn; } MBMysticAxis119;
static inline MBMysticAxis119 MBMysticAxisFor119(MBMysticPath101 b,double a) {
    double v=a-b.flow;
    double petal=(8.+10.*b.beat)*sin(3.*v+.4)+6.*sin(6.*v-b.travel);
    petal+=b.open*(6.+5.*b.beat)*cos(8.*v);
    return (MBMysticAxis119){petal,cos(a),sin(a)};
}
static inline MBRailPoint MBMysticOffset119(MBMysticPath101 b,MBMysticAxis119 axis,double offset) {
    double x=b.hand*(b.rx+axis.petal+offset)*axis.cs,y=(b.ry+axis.petal+offset)*axis.sn;
    return (MBRailPoint){b.cs*x-b.sn*y,b.sn*x+b.cs*y};
}
static inline MBRailPoint MBMysticPoint101(MBMysticPath101 b,double a,double offset) {
    return MBMysticOffset119(b,MBMysticAxisFor119(b,a),offset);
}
static inline void MBMysticRail101(MBPaint p,MBRailPaint rail,const MBRailPoint *path,
                                    double w,MBColor color,double opacity) {
    if(rail) {rail(p.ctx,path,w,color,opacity);return;}
    for(int i=1;i<=MBRailSegments;i++)
        MBLine(p,path[i-1].x,path[i-1].y,path[i].x,path[i].y,w,color,opacity);
}
// A pair of scalloped filaments unfurls between the disc and the orbits.
// Draw behind the album so the cover always masks the centre of this rosette.
static inline void MBMysticBloom101(const MBScene *s,MBPaint p,MBRailPaint rail) {
    MBMysticPath101 b=MBMysticPathFor101(s,0);
    const MBColor gold=MBHex(0xffdb96),ice=MBHex(0xcad9ff);
    double show=MBEase((b.open-.13)/.80);
    if(show<=.002)return;
    double beat=b.beat,t=s->phase+.39*sin(b.travel)+b.travel;
    double radius=206.+32.*beat+12.*show;
    double span=show*(19.+15.*beat);
    MBRailPoint one[MBRailSegments+1],two[MBRailSegments+1];
    for(int k=0;k<2;k++){
        for(int i=0;i<=MBRailSegments;i++){
            double a=(k+i/(double)MBRailSegments)*MBPi;
            double cs=cos(a+t),sn=sin(a+t);
            double r=radius+span*cos(8*a);
            double v=radius+span*cos(8*a+2.18+.46*sin(2*b.travel));
            one[i]=(MBRailPoint){cs*r,sn*r};
            two[i]=(MBRailPoint){cs*v,sn*v};
        }
        MBMysticRail101(p,rail,one,9.,MBHex(0xff709e),.23*show);
        MBMysticRail101(p,rail,one,s->light?3.2:2.1,gold,.87*show);
        MBMysticRail101(p,rail,two,s->light?2.9:1.7,ice,.71*show);
    }
    for(int k=0;k<8;k++){
        double a=t+MBTau*k/8.-.138;
        double cs=cos(a),sn=sin(a),x=cs*(radius+span*.55),y=sn*(radius+span*.55);
        double h=7.+beat*6.;
        MBDot(p,x,y,h,gold,.24*show);
        MBLine(p,x-cs*h,y-sn*h,x+cs*h,y+sn*h,s->light?4.:3.,gold,show);
        MBLine(p,x+sn*h*.6,y-cs*h*.6,x-sn*h*.6,y+cs*h*.6,2.8,ice,show);
        MBDot(p,x,y,3.6,MBHex(0xfffcef),show);
    }
}
static inline void MBMysticDraw101(const MBScene *s,MBPaint p,bool rear,MBRailPaint rail) {
    const double side=rear?-1.:1.,direction=s->reverse100?-1.:1.;
    const MBColor ivory=MBHex(0xfff9e8),gold=MBHex(0xffd899);
    const bool small=s->light;
    if(rear) MBMysticBloom101(s,p,rail);
    for(int k=0;k<2;k++){
        MBMysticPath101 b=MBMysticPathFor101(s,k);
        double beat=b.beat,depth=rear?.63+.27*b.open:1.;
        double power=(.76+.24*beat)*depth;
        MBColor tint=MBMix(b.deep,b.bright,.62+.30*beat);
        MBRailPoint path[MBRailSegments+1],veil[MBRailSegments+1],thread[MBRailSegments+1];
        MBRailPoint rays[MBRailSegments+1],lace[MBRailSegments+1];
        for(int i=0;i<=MBRailSegments;i++) {
            double a=side*MBPi*i/MBRailSegments,w=a-b.flow;
            double twist=sin(2.*a-3.*b.travel+.65),curl=sin(5.*a-b.flow*2.);
            MBMysticAxis119 axis=MBMysticAxisFor119(b,a);
            path[i]=MBMysticOffset119(b,axis,0.);
            veil[i]=MBMysticOffset119(b,axis,(25+19*beat)*twist+11*curl);
            thread[i]=MBMysticOffset119(b,axis,-(19+11*beat)*twist+11*curl);
            if(!small){
                double bloom=(13.+beat*28.)*(.5+.5*cos(4*w));
                lace[i]=MBMysticOffset119(b,axis,-bloom-17.-9.*sin(8*w));
                rays[i]=MBMysticOffset119(b,axis,bloom+12.*sin(7*w));
            }
        }
        // Connected strokes form the transparent aurora. Nothing is blurred
        // or allocated per-frame. Drop the finest filigree for small canvases.
        MBMysticRail101(p,rail,path,55+26*beat,b.deep,.17*power);
        MBMysticRail101(p,rail,path,32+9*beat,b.deep,.28*power);
        MBMysticRail101(p,rail,path,15+8*beat,b.deep,.40*power);
        MBMysticRail101(p,rail,veil,10+3*beat,tint,.21*power);
        MBMysticRail101(p,rail,veil,small?3.1:2.3,b.bright,.83*power);
        MBMysticRail101(p,rail,thread,small?3.5:2.,MBMix(ivory,tint,.53),.62*power);
        if(!small) {
            MBMysticRail101(p,rail,lace,6.,b.deep,.44*power);
            MBMysticRail101(p,rail,lace,1.6,gold,.65*power);
            MBMysticRail101(p,rail,rays,1.7,b.bright,.78*power);
        }
        MBMysticRail101(p,rail,path,7.3,tint,.92*power);
        MBMysticRail101(p,rail,path,small?3.8:2.5,ivory,.97*power);
        // Use actual band heights and a moving ripple for the curved crest.
        // Keep a luminous root, ending in a tapered brush of spectral rays.
        int count=small?24:41;
        for(int j=0;j<count;j++){
            double seed=MBUnit(37*j+81),dust=MBUnit(101*j+98);
            double a=side*MBPi*(j+.28+.44*seed)/count;
            double f=.5-.5*cos(2*a),v=MBStrength(s,f);
            double w=a-b.flow;
            double ridge=.5+.5*cos(5*w+.65*sin(2*w));
            double sheen=.5+.5*cos(w*2-1.2);
            double grain=.23+.77*seed;
            double h=(4.+(34.*v+76.*beat)*(.23+.77*ridge)*grain);
            double bend=direction*h*.0017;
            MBRailPoint base=MBMysticPoint101(b,a,-h*.24);
            MBRailPoint tip=MBMysticPoint101(b,a+bend,h);
            double d=hypot(tip.x,tip.y);
            if(d>448.) { tip.x*=448./d;tip.y*=448./d; }
            MBColor tone=MBMix(b.deep,b.bright,.18+.82*sheen);
            tone=MBMix(tone,k?gold:MBHex(0x9effff),.54*ridge*ridge);
            MBColor core=MBMix(tone,ivory,.13+.34*ridge+.19*beat);
            double a1=(.63+.37*ridge)*power;
            double u=base.x+.57*(tip.x-base.x),v1=base.y+.57*(tip.y-base.y);
            MBLine(p,base.x,base.y,u,v1,small?15:12,tone,.54*a1);
            MBLine(p,base.x,base.y,tip.x,tip.y,small?6.3:3.5,core,a1);
            if(!small || j%2==0){
                MBRailPoint dot=MBMysticPoint101(b,a+.02,11.+beat*18.+dust*26.);
                MBDot(p,dot.x,dot.y,1.5+2.6*grain,MBMix(core,gold,dust*dust),power*(.39+.61*ridge));
                if(!small){
                    dot=MBMysticPoint101(b,a-.06,-12.-grain*(26+beat*47.));
                    MBDot(p,dot.x,dot.y,1.5+1.7*dust,core,power*(.35+.49*sheen));
                }
            }
        }
        // Two star heads per orbit. Each sample is assigned to just one face
        // so a trail disappears naturally as it passes behind the cover.
        for(int j=0;j<2;j++){
            double lead=b.flow+.38+MBPi*j;
            int n=small?8:17;
            for(int i=n;i>=0;i--){
                double f=(double)i/n,a=lead-.88*f*direction;
                if((sin(a)<0)!=rear)continue;
                MBRailPoint t=MBMysticPoint101(b,a,0.);
                double fade=(1.-.96*f);
                double r=(j?13.:19.)+beat*8.+5*s->mystic.shimmer;
                MBColor head=j?tint:gold;
                if(i){
                    MBRailPoint next=MBMysticPoint101(b,a+.88*direction/n,0.);
                    MBLine(p,t.x,t.y,next.x,next.y,1+11*fade,MBMix(tint,ivory,fade*fade),.84*depth*fade);
                }else{
                    MBDot(p,t.x,t.y,1.50*r,b.bright,.10*power);
                    MBDot(p,t.x,t.y,1.18*r,head,.19*power);
                    // Four elongated golden points around the travelling centre.
                    for(int u=0;u<2;u++) {
                        double angle=b.hand*(b.flow*.5+MBPi*.25+u*MBPi*.5);
                        double x=r*1.26*cos(angle),y=r*1.26*sin(angle);
                        MBLine(p,t.x-x,t.y-y,t.x+x,t.y+y,small?4.7:2.6,ivory,.87*depth);
                    }
                    MBDot(p,t.x,t.y,.72*r,head,.46*depth);
                    p.spark(p.ctx,t.x,t.y,r,head,depth,b.hand*b.flow*.5,4);
                    MBDot(p,t.x,t.y,.27*r,ivory,depth);
                }
            }
        }
    }
}
