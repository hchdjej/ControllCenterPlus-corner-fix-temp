// Inserted after the first layout in each 1x1 case. The wheel object is a
// stand-in for the painted gradient. No mask, owner or clip may be rebuilt.
{
    CCPInnerGlow *original=leaf.owner;
    FakeLayer *clip=original.crop;
    int before=builds;
    assert(clip && clip.opacity==1 && !clip.hidden && !depth);
    BOOL needsWheel=style==CCGAudi || style==CCGAurora;
    assert((original.wheel!=nil)==needsWheel);
    for(int repeat=0;repeat<24;repeat++) {
        BOOL recording=repeat%4<2;  // transition followed by duplicate
        CCPGlowCapture(recording);
        assert(leaf.owner==original && clip==original.crop && clip.superlayer==leaf.layer);
        assert(!clip.hidden && clip.opacity==1 && !depth && before==builds);
        if(needsWheel) {
            assert(original.wheel.rasterizationScale==(recording?1.25:1.5));
            wheelCases++;
        } else {
            assert(!original.wheel);
            plainCases++;
        }
    }
}
