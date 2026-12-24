#pragma once
// Included by MusicBars.h. Use measured input before the normal attack/release
// filter. The excess above the trailing energy floor catches soft attacks;
// positive spectral flux also finds percussion above a sustained bass note.
static inline void MBMysticListen101(MBMysticState101 *m,const MBInput *input,double dt,double level) {
    double bass=0,all=0,flux=0,top=0;
    for(int i=0;i<MBBands;i++) {
        double x=MBClamp(input->v[i]),rise=fmax(0,x-m->recent[i]);
        all+=x;
        if(i<7) bass+=x;
        else top+=rise;
        flux+=rise*(i<7?2.2:1.);
        m->recent[i]=(float)x;
    }
    double low=bass/7,avg=all/MBBands;
    double raw=.45*low+.35*avg+.20*(input->rms>=0?MBClamp(input->rms*3.75):avg);
    // A ring frame can arrive first while the source negotiates a spectrum.
    if(raw<=0 && level>0) raw=.12*MBClamp(level);
    double delta=fmax(0.,raw-m->bed)/(.055+m->bed);
    double edge=flux/(MBBands*(.038+avg));
    // Strongly compressed tracks have an elevated spectral floor. Subtract
    // its normal shimmer so sustained chords leave room for the next beat.
    double impulse=MBClamp(.91*delta+.84*edge-.16*MBClamp(m->bed*9.));
    double steps=dt*60.;
    m->bed=MBAttack(m->bed,raw,.083,.043,steps);
    m->transient=fmax(impulse,m->transient*exp(-dt/.081));
    m->shimmer=fmax(MBClamp(top/(41*(.05+avg))*1.5),m->shimmer*exp(-dt/.068));
    double gain=m->gain>0?fmin(2.,fmax(.5,m->gain)):1.25;
    // Soft limit, with some headroom for the next accent at high gain.
    double drive=gain*(1.07*m->transient+.08*raw+.082*m->shimmer);
    double target=MBClamp(1.-exp(-drive*1.45));
    m->drive=MBAttack(m->drive,target,.78,.34,steps);
}

// The common axis completes one turn in the user-selected period. The
// opening/closing gesture and its two satellites follow that axis, on their
// own shorter cycle. A tempo change never repositions an existing orbit.
static inline void MBMysticMove101(MBScene *s,double rate,double dt,bool reduced) {
    s->mystic.still=reduced;
    s->reverse100=rate<0;
    if (reduced || !rate) return;
    s->phase=MBOrbitAdvance94(s->phase,rate,dt);
    double omega=fmin(MBTau/4.5,fmax(MBTau/8.,5*fabs(rate)));
    s->mystic.cycle=MBOrbitAdvance94(s->mystic.cycle,copysign(omega,rate),dt);
}
