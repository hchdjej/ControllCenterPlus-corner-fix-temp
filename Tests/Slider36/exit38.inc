// Force the fallback reading reported on dismissal in the seven recorded
// transitions. Simulate gesture reversal and asset changes while held.
static void exit38(void) {
  int samples=0;
  for(int wide=0;wide<2;wide++) for(int mode=0;mode<5;mode++) for(int i=0;i<7;i++){
    theme=[NSObject new];rev++;
    hasCA=mode==0 || mode==1 || mode==4;
    hasDIY=mode==1 || mode==2 || mode==4;
    images[CCPMedium]=mode==4?nil:[UIImage new];
    Track *t=[Track new];CCUICAPackageView *glyph=[CCUICAPackageView new];
    glyph.packageDescription=mode==4?[NSObject new]:theme;
    glyph.stateName=@"speaker51";[t add:glyph];t.activeGlyphView=glyph;
    CCPVolumeFace *f=[[CCPVolumeFace alloc] initWithFrame:wide?CGRectMake(0,0,154,70):CGRectMake(0,0,70,154)];
    [[UIView new] add:f];f->_track=t;f->_amount=[CALayer new];f->simulatedLevel=.51;
    [f updateLevel];
    CGRect before=f->_amount.frame;
    UIView *art=f->_artwork.subviews.lastObject;
    BOOL stock=f->_readout->stock;
    assert(stock==(mode==3||mode==4));
    assert(f->_artwork.subviews.count+stock==1);
    if(mode==0||mode==1)assert([current(f).stateName isEqual:@"speaker51"]);
    if(mode==2)assert([(UIImageView*)art image]==images[CCPMedium]);
    CCVVolumeDismiss exit={0};
    assert(CCVHoldVolume(&exit,CCVPresented,YES,NO,YES,CCVRemoteMovie));
    heldTrack=t;f->_holdPresentation=exit.held;
    f->simulatedLevel=.45;glyph.stateName=@"wrong";
    CCLevelThemeStateChanged(glyph);
    if(i%2){theme=[NSObject new];rev++;glyph.packageDescription=theme;images[CCPMedium]=[UIImage new];}
    for(int step=0;step<20;step++){
       if(step==4)[f refreshArtwork];else [f updateLevel];
       assert(f->_lastLevel==.51 && CGRectEqualToRect(before,f->_amount.frame));
       assert(f->_readout->stock==stock && art==f->_artwork.subviews.lastObject);
       assert(f->_artwork.subviews.count+stock==1);
       if(mode==0||mode==1)assert([current(f).stateName isEqual:@"speaker51"]);
       samples++;
    }
    f->simulatedLevel=i%2?.65:.51;glyph.stateName=@"resumed";
    assert(CCVReleaseVolume(&exit,YES)==CCVRemoteMovie);
    f->_holdPresentation=exit.held;heldTrack=nil;[f refreshArtwork];
    assert(f->_lastLevel==f->simulatedLevel && f->_artwork.subviews.count+f->_readout->stock==1);
    if(mode==0||mode==1)assert([current(f).stateName isEqual:@"resumed"]);
    [f->_artwork clearArtwork];assert(!mirrors.count);
  }
  printf("PASS %d held samples, 7 simulated 51-to-45 transitions x 5 theme modes x 2 directions, one glyph, stable fill and readout, reversal rebind\n",samples);
}
