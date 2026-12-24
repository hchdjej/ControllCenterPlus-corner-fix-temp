#pragma once
// Included by MusicBars.h. Reflect a single waveform across the vertical
// centreline so both ellipses stay in phase even on a dropped frame.
typedef struct {
    double cs,sn,split,ry;
} MBTwinAxes100;

static inline MBTwinAxes100 MBTwinAxesFor100(const MBScene *s) {
    double turn=s->phase-MBPi*.2;
    double cs=cos(turn),sn=sin(turn);
    // At horizontal and vertical crossings two centred ellipses would
    // coincide. Separate them slightly and smoothly only near those angles.
    double align=cs*cs-sn*sn;
    double split=22.*align*align*align*align;
    return (MBTwinAxes100){cs,sn,split,132+12*s->bass};
}
static inline MBRailPoint MBTwinPoint100(MBTwinAxes100 a,double x,double y) {
    return (MBRailPoint){a.cs*x-a.sn*y-a.split,a.sn*x+a.cs*y};
}
static inline void MBTwinOrbitDraw100(const MBScene *s,MBPaint p,int side,MBRailPaint rail) {
    const MBTwinAxes100 axes=MBTwinAxesFor100(s);
    const double rx=389,depth=side<0?.76:1.;
    const MBColor ice=MBPalette(MBTwinOrbit,0),rose=MBPalette(MBTwinOrbit,1);
    const MBColor white=MBHex(0xfffaff),shadow=MBHex(0x25113e);
    MBRailPoint path[MBRailSegments+1];
    for(int i=0;i<=MBRailSegments;i++) {
        double q=i*MBPi/MBRailSegments;
        path[i]=MBTwinPoint100(axes,rx*cos(q),side*axes.ry*sin(q));
    }
    for(int k=0;k<2;k++) {
        MBColor tint=k?rose:ice;
        if(k) for(int i=0;i<=MBRailSegments;i++) path[i].x=-path[i].x;
        if(rail) rail(p.ctx,path,3.4,tint,.87*depth);
        else for(int i=1;i<=MBRailSegments;i++)
            MBLine(p,path[i-1].x,path[i-1].y,path[i].x,path[i].y,3.4,tint,.87*depth);
    }
    // Fewer bars in tight or paced layouts. Each pair shares a single
    // spectral sample and the same attack and release envelope.
    int n=s->light?10:15;
    for(int i=-n;i<=n;i++) {
        double q=i/(n+.5),u=fabs(q),v=MBStrength(s,u);
        double y=side*axes.ry*sqrt(1.-q*q);
        double h=(8.+(1.-.70*q*q)*47.*v)*(.90+.10*cos(i*.72-s->time*2.));
        MBRailPoint mid=MBTwinPoint100(axes,rx*q,y);
        double dx=axes.sn*h,dy=axes.cs*h;
        double shade=.08+.25*(.5+.5*sin(2.7*q+s->time*.83))+.13*v;
        for(int k=0;k<2;k++) {
            double sign=k?-1.:1.;
            double x1=sign*(mid.x+dx),x2=sign*(mid.x-dx);
            MBColor ink=MBMix(k?rose:ice,white,shade);
            MBLine(p,x1,mid.y-dy,x2,mid.y+dy,s->light?18:15,shadow,.54*depth);
            MBLine(p,x1,mid.y-dy,x2,mid.y+dy,s->light?11:9,ink,.98*depth);
            if(!s->light) MBDot(p,sign*mid.x,mid.y,2.7,white,.84*depth);
        }
    }
    // A pair of travelling glints per orbit. Split the trails by depth so
    // highlights pass behind the existing artwork without an extra mask.
    int length=s->light?5:10;
    for(int j=0;j<2;j++) {
        double angle=4*s->phase+.45+j*MBPi;
        for(int i=length;i>=0;i--) {
            double q=angle+(s->reverse100?.025:-.025)*i,sy=sin(q);
            if ((sy<0?-1:1)!=side) continue;
            MBRailPoint a=MBTwinPoint100(axes,rx*cos(q),axes.ry*sy);
            double fade=1.-i/(length+1.);
            for(int k=0;k<2;k++) {
                double x=k?-a.x:a.x;
                MBColor ink=k?rose:ice;
                if (i) MBDot(p,x,a.y,5.2*fade,ink,.86*fade*depth);
                else p.spark(p.ctx,x,a.y,14+4*s->bass,ink,.99*depth,(k?-1.:1.)*s->phase,4);
            }
        }
    }
}
