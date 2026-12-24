static CALayer *addArt91(CALayer *parent,Class type,CGRect r) {
    CALayer *l=[type layer];
    l.frame=r;l.bounds=CGRectMake(0,0,r.size.width,r.size.height);
    if (!parent.children87) parent.children87=[NSArray array];
    [parent.children87 addObject:l];[parent addSublayer:l];
    return l;
}
static void testPackage91(void) {
    // Geometry from the 514x206 clip. The wide tile measures 348x158.
    // A 32pt package can be much narrower than its drawing.
    mockTheme=YES;
    UIView *tile=makeHost();tile.layer.bounds=CGRectMake(0,0,168,76);
    UIView *package=child87(tile,CCUICAPackageView.class,CGRectMake(68,22,32,32));
    CALayer *root=addArt91(package.layer,CALayer.class,CGRectMake(-68,-22,168,76));
    CALayer *group=addArt91(root,CALayer.class,root.bounds);
    CALayer *left=addArt91(group,CALayer.class,CGRectMake(29,21,31,34));
    CALayer *alt=addArt91(group,CALayer.class,CGRectMake(32,22,33,31));
    CALayer *tiny=addArt91(group,CALayer.class,CGRectMake(114,43,17,17));
    CALayer *dot=addArt91(group,CALayer.class,CGRectMake(106,48,4,4));
    CAShapeLayer *piece=(CAShapeLayer *)addArt91(group,CAShapeLayer.class,root.bounds);
    MockPath shape={1,{{42,32,{3,4}}}};piece.path=&shape;
    CALayer *glow=addArt91(group,CALayer.class,left.frame);glow.name=@"glow";
    CALayer *back=addArt91(group,CALayer.class,root.bounds);back.name=@"background";back.contents=back;
    CALayer *title=addArt91(group,CATextLayer.class,CGRectMake(70,19,68,15));
    CALayer *status=addArt91(group,CATextLayer.class,CGRectMake(75,44,27,13));
    CALayer *statusImage=addArt91(group,CALayer.class,root.bounds);
    statusImage.contents=statusImage;statusImage.name=@"caption";
    CALayer *foreign=[CALayer layer];title.mask=foreign;
    alt.opacity=0;
    NSArray *known=[NSArray array],*big=[NSArray array],*small=[NSArray array];
    [known addObject:package.layer];
    CGRect a;CCGIFBox mark;
    int slot=10;CCGIFMask bit=CCGIFBit(slot);
    badgeLayout[slot]=(CCPBadgeLayout){100,0,0};
    int checks=0;
    for(int j=0;j<500;j++) {
        // Status passes across both areas. No mask may be installed on
        // the status itself or on any ancestor, regardless of scale.
        double f=.02+(j%50)*.11;
        status.frame=CGRectMake(88-13*f,50-6*f,26*f,12*f);
        status.bounds=CGRectMake(0,0,26*f,12*f);
        [big removeAllObjects];[small removeAllObjects];
        assert(CCPWideGlyphs(tile,tile,known,big,&a,small,&mark,YES));
        assert(big.count==3 && [big containsObject:piece] && [big containsObject:left] && [big containsObject:alt]);
        assert(small.count==2 && [small containsObject:dot] && [small containsObject:tiny]);
        for (int mode=1;mode<4;mode++) {
            BOOL primary=mode&1,secondary=!!(mode&2);
            ready=primary?bit:0;badgeReady=secondary?bit:0;
            frames[slot]=[Asset new];badgeFrames[slot]=[Asset new];
            mountImages(tile,slot,a,primary?big:nil,GIFLeft,NO,secondary?small:nil,mark);
            CCPGIFBinding *b=tile.owner;
            assert(b && !root.mask && !group.mask && !package.layer.mask && !tile.layer.mask);
            assert(!status.mask && !statusImage.mask && title.mask==foreign && !glow.mask && !back.mask);
            assert(!!left.mask==primary && !!alt.mask==primary && !!tiny.mask==secondary && !!dot.mask==secondary);
            assert(left.opacity==1 && alt.opacity==0 && tiny.opacity==1);
            assert(!!piece.mask==primary);
            assert(!primary || (left.mask.opacity==0 && alt.mask.opacity==0 && piece.mask.opacity==0 &&
                !((CCPLeftCutout*)left.mask).path->count));
            assert(!secondary || (tiny.mask.opacity==0 && dot.mask.opacity==0));
            assert(b.image.contents==(primary?frames[slot]:nil));
            assert(b.badge.contents==(secondary?badgeFrames[slot]:nil));
            int t=transactions,made=paths;
            mountImages(tile,slot,a,primary?big:nil,GIFLeft,NO,secondary?small:nil,mark);
            assert(t==transactions && made==paths);
            checks++;
        }
    }
    // Package receives a fresh set of layers. Restore obsolete glyphs.
    [group.children87 removeObject:tiny];[tiny removeFromSuperlayer];
    CALayer *newTiny=addArt91(group,CALayer.class,CGRectMake(115,41,16,17));
    [big removeAllObjects];[small removeAllObjects];
    CCPWideGlyphs(tile,tile,known,big,&a,small,&mark,YES);
    mountImages(tile,slot,a,big,GIFLeft,NO,small,mark);
    assert(!tiny.mask && newTiny.mask && !status.mask);
    newTiny.mask=foreign;
    mountImages(tile,slot,a,big,GIFLeft,NO,small,mark);
    assert(newTiny.mask==foreign && !dot.mask && left.mask);
    CCPGIFClear(tile);
    assert(!tile.owner && !left.mask && !alt.mask && !root.mask && !package.layer.mask && !group.mask);
    assert(title.mask==foreign && newTiny.mask==foreign && !depth && !hosts);
    // An empty package that has not attached its art yet cannot get
    // a shared mask that would later clip the first frame.
    package.layer.children87=nil;
    [big removeAllObjects];[small removeAllObjects];
    CCPWideGlyphs(tile,tile,known,big,&a,small,&mark,YES);
    assert(!big.count && !small.count && !package.layer.mask);
    printf("PASS %d nested package transitions with independent GIF sides, unmasked captions, replacement, foreign masks and cleanup.\n",checks);
}
