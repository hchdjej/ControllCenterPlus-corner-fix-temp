static UIView *child87(UIView *host,Class type,CGRect r){
 UIView *v=[type new];v.layer.delegate=v;v.layer.frame=r;
 v.layer.bounds=CGRectMake(0,0,r.size.width,r.size.height);
 [host add:v];return v;
}
static void testLeft87(void){
    UIView *tile=makeHost();tile.layer.bounds=CGRectMake(0,0,168,76);
    UIView *video=child87(tile,CCPVideoPlate.class,tile.bounds);
    UIView *material=child87(tile,BackgroundView.class,tile.bounds);
    UIView *glow=child87(tile,GlowView.class,tile.bounds);
    UIView *caption=child87(tile,UILabel.class,CGRectMake(72,15,90,22));
    UIView *small=child87(tile,UIImageView.class,CGRectMake(111,44,13,13));
    UIView *art=child87(tile,CCUICAPackageView.class,CGRectMake(68,22,32,32));
    art.layer.opacity=.72;
    NSArray *originals=[NSArray array],*chosen=[NSArray array];
    [originals addObject:art.layer];[originals addObject:small.layer];
    CGRect a;
    mockTheme=NO;
    assert(!CCPLeftGlyphs(tile,tile,originals,chosen,&a));
    // Nominal 32-point view with separate drawings reaching out of it.
    CALayer *lateral=[CALayer layer],*right=[CALayer layer];
    lateral.bounds=CGRectMake(0,0,24,28);lateral.frame=CGRectMake(-34,2,24,28);
    right.bounds=CGRectMake(0,0,55,25);right.frame=CGRectMake(17,2,55,25);
    [art.layer addSublayer:lateral];[art.layer addSublayer:right];
    art.layer.children87=[NSArray array];[art.layer.children87 addObject:lateral];
    assert(!CCPLeftGlyphs(tile,tile,originals,chosen,&a));
    [art.layer.children87 addObject:right];
    assert(CCPLeftGlyphs(tile,tile,originals,chosen,&a) && chosen.count==1);
    [chosen removeAllObjects];art.layer.children87=nil;
    [lateral removeFromSuperlayer];[right removeFromSuperlayer];
    [originals removeAllObjects];[originals addObject:small.layer];
    assert(!CCPLeftGlyphs(tile,tile,originals,chosen,&a) && CGRectIsEmpty(a));
    [originals addObject:art.layer];
    // Flat package artwork with no independent children.
    art.layer.contents=art;
    mockTheme=YES;
    assert(CCPLeftGlyphs(tile,tile,originals,chosen,&a));
    assert(chosen.count==1 && chosen.firstObject==art.layer);
    assert(fabs(CGRectGetMidX(a)-47.04)<.01);
    int slots[]={10,13,16,15};
    for(int k=0;k<4;k++){
        int slot=slots[k];
        mount(tile,slot,a,chosen,GIFLeft,NO);
        CCPGIFBinding *b=tile.owner;
        CCPLeftCutout *cut=(CCPLeftCutout*)art.layer.mask;
        assert(cut && cut.fillRule==kCAFillRuleEvenOdd && cut.path->count==2 && cut.contentsScale==3);
        assert(CGRectEqualToRect(cut.path->r[1],cut.cut));
        assert(fabs(cut.frame.x+cut.cut.x+68-168*.16)<.01);
        assert(cut.frame.x+cut.cut.x+cut.cut.size.width+68<=168*.40+.001);
        assert(fabs(art.layer.opacity-.72)<.0001 && b && b.image.frame.x<40);
        int before=transactions,created=paths;
        for(int i=0;i<10000;i++) mount(tile,slot,a,chosen,GIFLeft,NO);
        assert(transactions==before && paths==created && art.layer.mask==cut);
        for(int i=0;i<250;i++){
            frames[slot]=[Asset new];scales[slot]=i%2?400:50;offsetX[slot]=i%2?64:-64;
            mount(tile,slot,a,chosen,GIFLeft,NO);
            assert(art.layer.mask==cut && b.image.frame.x+b.image.frame.size.width<=.4*168+.00001);
            assert(!small.layer.mask && !glow.layer.mask && !video.layer.mask && !caption.layer.mask && !material.layer.mask);
            assert(small.layer.opacity==1 && video.layer.opacity==1 && caption.layer.opacity==1);
        }
        scales[slot]=100;offsetX[slot]=0;
        CCPGIFClear(tile);
        assert(!art.layer.mask && !tile.owner && !hosts);
    }
    mockTheme=NO;
    UIView *icon=child87(tile,UIImageView.class,CGRectMake(23,24,28,28));
    [chosen removeAllObjects];[originals removeAllObjects];[originals addObject:small.layer];
    assert(CCPLeftGlyphs(tile,tile,originals,chosen,&a));
    assert(chosen.count==1 && chosen.firstObject==icon.layer && CGRectGetMidX(a)==37);
    mount(tile,13,a,chosen,GIFLeft,NO);assert(icon.layer.mask && !small.layer.mask);
    CALayer *foreign=[CALayer layer];icon.layer.mask=foreign;
    mount(tile,13,a,chosen,GIFLeft,NO);
    assert(!tile.owner && icon.layer.mask==foreign);
    icon.layer.mask=nil;
    mount(tile,13,a,chosen,GIFExplicit,NO);assert(icon.layer.opacity==0);
    mount(tile,13,a,chosen,GIFLeft,NO);assert(icon.layer.opacity==1 && icon.layer.mask);
    mount(tile,13,a,chosen,GIFExplicit,NO);assert(!icon.layer.mask && icon.layer.opacity==0);
    CCPGIFClear(tile);assert(icon.layer.opacity==1);
    UIView *png=child87(tile,UIImageView.class,CGRectMake(0,0,168,76));
    [chosen removeAllObjects];[originals removeAllObjects];[originals addObject:png.layer];
    mockTheme=YES;
    assert(CCPLeftGlyphs(tile,tile,originals,chosen,&a));assert([chosen containsObject:png.layer]);
    mount(tile,16,a,chosen,GIFLeft,NO);
    assert(png.layer.mask && !small.layer.mask && !tile.layer.mask && png.layer.opacity==1);
    [chosen removeAllObjects];[chosen addObject:art.layer];
    mount(tile,16,a,chosen,GIFLeft,NO);
    assert(!png.layer.mask && !icon.layer.mask && art.layer.mask);
    CGRect prior=((CCPLeftCutout*)art.layer.mask).frame;
    art.layer.frame=CGRectMake(65,24,32,32);
    mount(tile,16,a,chosen,GIFLeft,NO);
    assert(fabs(art.layer.mask.frame.x-prior.x-3)<.001);
    assert(fabs(art.layer.mask.frame.y-prior.y+2)<.001);
    [art.layer removeFromSuperlayer];
    tile.window=nil;mount(tile,16,a,chosen,GIFLeft,NO);
    assert(!art.layer.mask && !tile.owner && !hosts && !depth);
    puts("PASS mixed artwork, shifted CA package, PNG, separate icon, protected decorations, 1000 swaps, 40000 stable layouts and mask ownership.");
}
