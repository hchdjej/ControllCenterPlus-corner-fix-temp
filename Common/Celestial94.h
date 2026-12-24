#pragma once
// All paths share the album canvas, audio envelope and presentation clock.
// One path per filament; no allocations, file reads or timers on this path.
typedef MBRailPoint MP94;
static inline MP94 polar94(double a,double r){ return (MP94){r*cos(a),r*sin(a)}; }
static inline void segment94(MBPaint p,MP94 a,MP94 b,double w,MBColor c,double alpha){
    MBLine(p,a.x,a.y,b.x,b.y,w,c,alpha);
}
static inline void star94(MBPaint p,MP94 v,double r,MBColor c,double spin){
    p.spark(p.ctx,v.x,v.y,r,c,.96,spin,4);
}
static inline void trace94(MBPaint p,MBRailPaint rail,MP94 *path,double w,MBColor c,double alpha){
    if(rail) rail(p.ctx,path,w,c,alpha);
    else for(unsigned i=1;i<=MBRailSegments;i++)segment94(p,path[i-1],path[i],w,c,alpha);
}
static inline void circle94(MBPaint p,MBRailPaint rail,double r,double w,MBColor co,double alpha){
    MP94 q[MBRailSegments+1];
    for(int i=0;i<=MBRailSegments;i++)q[i]=polar94(MBTau*i/MBRailSegments,r);
    trace94(p,rail,q,w,co,alpha);
}
static inline void halo94(const MBScene *s,MBPaint p,double radius){
    int n=s->light?40:80;
    for(int i=0;i<n;i++){
        double a=i*MBTau/n,v=MBStrength(s,fabs(cos(a)));
        segment94(p,polar94(a,radius),polar94(a,radius+5+v*25),s->light?5:3.3,
                  MBPalette(s->mode,.5+.48*sin(a+.37*s->time)),.8);
    }
}
static inline void moon94(const MBScene *s,MBPaint p,MBRailPaint rail){
    double t=s->time;
    MBColor base=MBHex(0xc8aeff),ice=MBHex(0x85eaff);
    double radii[]={191,207,270,336,351,416,429};
    for(int i=0;i<7;i++)circle94(p,rail,radii[i],i%2?2:3,i%2?ice:base,.76);
    for(int i=0;i<9;i++){
        double a=i*MBTau/9-t*.28;
        MP94 q=polar94(a,336);
        segment94(p,q,polar94(a+MBTau/3,336),2.5,MBPalette(MBMoon,i/9.),.93);
        star94(p,q,15+9*s->bass,ice,a);
        star94(p,polar94(a+MBPi/9,243),10,base,a);
    }
    for(int i=0;i<24;i++){
        double a=i*MBTau/24+t*.272;
        MP94 q=polar94(a,383);
        if(i%3){star94(p,q,10,base,a);continue;}
        MP94 path[MBRailSegments+1];
        for(int j=0;j<=MBRailSegments;j++){
            double b=a+.95+4.38*j/MBRailSegments;
            path[j]=(MP94){q.x+19*cos(b),q.y+19*sin(b)};
        }
        trace94(p,rail,path,8,MBHex(0xe9faff),1);
        star94(p,polar94(a,390),8,ice,a);
    }
    for(int i=0;i<96;i++){
        double a=i*MBTau/96+t*.272;
        segment94(p,polar94(a,439),polar94(a,449+34*MBStrength(s,fabs(cos(i*MBTau/96)))),3,ice,.76);
    }
    for(int i=0;i<4;i++)star94(p,polar94(i*MBPi/2-t*.14,478),23,base,t*.25);
}
static inline void lotus94(const MBScene *s,MBPaint p,MBRailPaint rail){
    double t=s->time;
    // A petal and its inset have identical longitudinal coordinates. Build
    // the Bernstein factors once per drawing pass, with both endpoints.
    struct { double base,radial,u,transverse; } basis[MBRailSegments+1];
    for(int j=0;j<=MBRailSegments;j++){
        double u=1.-fabs(2.*j/MBRailSegments-1.),v=1-u;
        basis[j].base=162*v*v*v+3*v*v*u*182;
        basis[j].radial=3*v*u*u*.59;
        basis[j].u=u;
        basis[j].transverse=(j<MBRailSegments/2?-1:1)*3*u*v*(.35*v+u);
    }
    for(int layer=0;layer<3;layer++){
        int n=layer==2?8:10;
        MBColor col=MBPalette(MBLotus,layer*.5);
        double radius=449-82*layer+25*cos(2.14*t+1.9*layer);
        double width=.39+.06*sin(t*1.5+layer);
        for(int i=0;i<n;i++){
            double a=i*MBTau/n+t*(layer==0?.12:layer==1?-.19:.23)+1.8*layer;
            double r=radius+32*MBStrength(s,(double)i/n);
            double w=(r-112)*width,cs=cos(a),sn=sin(a);
            MP94 path[MBRailSegments+1],inset[MBRailSegments+1];
            for(int j=0;j<=MBRailSegments;j++){
                double u=basis[j].u;
                double x=basis[j].base+basis[j].radial*r+r*u*u*u;
                double y=basis[j].transverse*w;
                path[j]=(MP94){cs*x-sn*y,sn*x+cs*y};
                if(!s->light){
                    y*=.49;
                    inset[j]=(MP94){cs*x-sn*y,sn*x+cs*y};
                }
            }
            if(!s->light)trace94(p,rail,path,14,col,.12);
            trace94(p,rail,path,3,col,.96);
            if(!s->light)trace94(p,rail,inset,1.65,col,.56);
            segment94(p,polar94(a,168),polar94(a,r),2,col,.52);
            star94(p,polar94(a,r),layer?9:15+9*s->energy,col,a);
        }
    }
    halo94(s,p,177);
}
static inline MP94 fish94(double a,double t,double u,double v){
    return polar94(a+1.44*u,2.56*(123+7*sin(t*2.11)+u*18*sin(5*u-5.2*t)+v));
}
static inline void koi94(const MBScene *s,MBPaint p,MBRailPaint rail){
    double t=s->time;
    for(int i=0;i<4;i++){
        double q=fmod(t*.53+i*.25,1.);
        circle94(p,rail,184+310*q,2.3,MBHex(0x81faff),.35*(1-q)*(1-q));
    }
    for(int h=0;h<2;h++){
        double a=-.96*t+h*MBPi+.12*sin(2.21*t);
        MBColor c=MBPalette(MBKoi,h),rim=MBHex(h?0xaf55ff:0x2983ff),white=MBHex(0xffffff);
        int m=s->light?2:4;
        for(int i=-m;i<=m;i++){
            MP94 path[MBRailSegments+1];
            for(int j=0;j<=MBRailSegments;j++){
                double d=(double)j/MBRailSegments,u=.8+d*1.45;
                double r=122+(1-.48*d)*i*5+13*sin(u*5-t*4.3+i*.2)+d*12*sin(i+u*3.5-t*2);
                path[j]=polar94(a+1.44*u,r*2.56);
            }
            trace94(p,rail,path,2.5,c,.27);
        }
        for(int k=-1;k<=1;k+=2)for(int j=0;j<6;j++){
            double u=j/5.;
            segment94(p,fish94(a,t,.71,3*k),fish94(a,t,.94+.23*u,k*(4+32*u+6*sin(u*MBPi))),4,c,.66);
            segment94(p,fish94(a,t,.17,8*k),fish94(a,t,.32+.11*u,k*(23+9*u+5*sin(t*5))),6,c,.63);
        }
        for(int j=36;j>=0;j--){
            double u=j/36.,r=2.56*(4.1+5.5*exp(-10*u)+15.5*pow(fmax(0,sin(MBPi*u)),.57)*pow(1-u,.83));
            MP94 v=fish94(a,t,.77*u,0);
            MBDot(p,v.x,v.y,r,rim,1);
            MBDot(p,v.x,v.y,r*.89,c,1);
            MBDot(p,v.x,v.y,r*.55,MBMix(c,white,.68),1);
        }
        for(int i=0;i<10;i++)for(int k=-1;k<=1;k++){
            MP94 v=fish94(a,t,.23+i*.046+(k?.017:0),k*(6-.39*i));
            MBDot(p,v.x,v.y,3.1,k?white:rim,.88);
        }
        for(int k=-1;k<=1;k+=2){
            MP94 v=fish94(a,t,.07,8*k);
            MBDot(p,v.x,v.y,6.3,MBHex(0x122341),1); MBDot(p,v.x-1,v.y-1,2.5,white,1);
        }
    }
    halo94(s,p,180);
}
static inline void vortex94(const MBScene *s,MBPaint p,MBRailPaint rail){
    double t=s->time;
    double ripple[MBRailSegments+1],radius[MBRailSegments+1];
    for(int k=0;k<=MBRailSegments;k++){
        double u=(double)k/MBRailSegments;
        ripple[k]=.09*sin(6*u-t);
        radius[k]=170+290*u+16*sin(t*2+u*4)+10*s->bass;
    }
    for(int j=0;j<3;j++){
        MBColor c=MBPalette(MBGalaxy,j*.5);
        int m=s->light?2:4;
        for(int i=-m;i<=m;i++){
            MP94 path[MBRailSegments+1];
            for(int k=0;k<=MBRailSegments;k++){
                double u=(double)k/MBRailSegments,a=j*MBTau/3+u*4.9-t*.84+ripple[k];
                path[k]=polar94(a+.032*i+.055*sin(7*u+t*1.62+.55*i),radius[k]);
                path[k].y*=.9;
            }
            trace94(p,rail,path,i?2:6,c,i?.32:.51);
        }
        int count=s->light?48:104;
        for(int i=0;i<count;i++){
            double u=fmod(MBUnit(24*i+j)+t*.052,1.),a=j*MBTau/3+u*4.9-t*.84+.09*sin(6*u-t);
            MP94 v=polar94(a+.54*(MBUnit(i*37+15)-.5),176+295*u+28*(MBUnit(17*i)-.5));
            v.y*=.9;
            if(i%19==0)star94(p,v,9+5*sin(3*t+i),c,a);
            else MBDot(p,v.x,v.y,1.9+2.5*MBUnit(i+72),MBMix(c,MBHex(0xffffff),.56),.65+.31*sin(i+3*t));
        }
    }
    halo94(s,p,179);
}
static inline void aurora94(const MBScene *s,MBPaint p,MBRailPaint rail){
    double t=s->time;
    int n=s->light?8:17;
    // All 18 ribbons read exactly the same 98 angular audio samples.
    struct { double a,strength,cs,sn; } axis[2][MBRailSegments+1];
    for(int half=0;half<2;half++)for(int k=0;k<=MBRailSegments;k++){
        double a=MBPi*(half+(double)k/MBRailSegments);
        axis[half][k].a=a;
        axis[half][k].strength=MBStrength(s,fabs(cos(a*2)));
        axis[half][k].cs=cos(a);
        axis[half][k].sn=sin(a);
    }
    for(int j=0;j<=n;j++){
        double v=(double)j/n;MP94 path[MBRailSegments+1];
        for(int half=0;half<2;half++){
            for(int k=0;k<=MBRailSegments;k++){
                double a=axis[half][k].a;
                double r=99+38*v+sin(3*a+t*1.63+2.7*v)*22+sin(5*a-t*2.05+v*2)*10+
                    axis[half][k].strength*(6+7*v)+6*s->bass;
                path[k]=(MP94){2.47*r*axis[half][k].cs,2.47*r*axis[half][k].sn};
            }
            trace94(p,rail,path,j==0||j==n?4:2,MBPalette(MBAurora,v),j==0||j==n?.98:.36+.18*cos(11*v+t*2));
        }
    }
    halo94(s,p,182);
}
static inline void wings94(const MBScene *s,MBPaint p,MBRailPaint rail){
    double t=s->time,phase=t*1.67,flex=.5+.5*cos(phase-.45*sin(phase)),spread=.84+.16*flex+.025*s->bass;
    // Upper, lower, left and right wings have the same bending wave.
    // Share its samples while retaining the original translucent draw order.
    enum { full=13 };
    int n=s->light?6:full;
    MP94 wave[full+1][MBRailSegments+1];
    double drift[MBRailSegments+1];
    for(int i=0;i<=MBRailSegments;i++){
        double u=(double)i/MBRailSegments,h=sin(u*MBPi);
        drift[i]=6*sin(u*7+t*1.83)*h;
        for(int j=0;j<=n;j++){
            double f=(double)j/n;
            wave[j][i]=(MP94){f+h*sin(f*5+u*7+t*2.25)*.084,7*sin(u*8-t*2+f*4)*h};
        }
    }
    for(int side=-1;side<=1;side+=2)for(int lower=0;lower<=1;lower++){
        double yEnd=lower?(125+20*flex+4*s->bass)*.64:-150-18*flex-6*s->bass;
        for(int j=0;j<=n;j++){
            double f=(double)j/n;
            MP94 path[MBRailSegments+1];
            for(int i=0;i<=MBRailSegments;i++){
                double u=(double)i/MBRailSegments,v=1-u,z=wave[j][i].x;
                double x1=lower?86-18*z:63+142*z,x2=lower?198-86*z:138+41*z;
                double y1=lower?-28+z*yEnd*1.82:-116+116*z,y2=lower?-8+z*yEnd*1.6:yEnd+27-z*(117+yEnd);
                double x=25*v*v*v+3*v*v*u*x1+3*v*u*u*x2+u*u*u*(lower?146:204)+drift[i];
                double y=10*v*v*v+3*v*v*u*y1+3*v*u*u*y2+u*u*u*yEnd+wave[j][i].y;
                path[i]=(MP94){side*x*spread*2.27,y*2.27};
            }
            MBColor ink=MBPalette(MBStarWing,lower?.65+.35*f:.5*f);
            trace94(p,rail,path,j==0||j==n?3.7:1.83,ink,j==0||j==n?.99:.42+.27*sin(j+t*2));
            if(j%3==0)star94(p,path[(int)(fmod(t*.34+j*.09+.6*lower,1.)*MBRailSegments)],10,ink,phase);
            if(j==0)star94(p,path[MBRailSegments],23,ink,.32*sin(t));
        }
        if(lower)for(int j=0;j<3;j++){
            MP94 q[MBRailSegments+1];
            for(int i=0;i<=MBRailSegments;i++){
                double u=(double)i/MBRailSegments;
                q[i]=(MP94){side*2.27*(37+(124-18*j)*u+31*sin(u*5+phase+j*.36)*u),
                         2.27*(30+u*(142-8*j)+8*sin(u*6+phase))};
            }
            trace94(p,rail,q,1.9,MBHex(0xffadff),.64);
        }
    }
    halo94(s,p,181);
}
static inline void MBCelestial(const MBScene *s,MBPaint p,MBRailPaint rail){
    switch(s->mode){
        case MBMoon: moon94(s,p,rail);break;
        case MBLotus: lotus94(s,p,rail);break;
        case MBKoi: koi94(s,p,rail);break;
        case MBGalaxy: vortex94(s,p,rail);break;
        case MBAurora: aurora94(s,p,rail);break;
        case MBStarWing: wings94(s,p,rail);break;
    }
}
