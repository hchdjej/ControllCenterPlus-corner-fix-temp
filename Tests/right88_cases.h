static void testRight88(void){
    UIView *tile=makeHost();tile.layer.bounds=CGRectMake(0,0,168,76);
    UIView *material=child87(tile,BackgroundView.class,tile.bounds);
    UIView *video=child87(tile,CCPVideoPlate.class,tile.bounds);
    UIView *glow=child87(tile,GlowView.class,tile.bounds);
    UIView *title=child87(tile,UILabel.class,CGRectMake(68,17,90,18));
    UIView *status=child87(tile,UILabel.class,CGRectMake(73,42,31,16));
    UIView *art=child87(tile,CCUICAPackageView.class,CGRectMake(68,22,32,32));
    NSArray *known=[NSArray array],*big=[NSArray array],*tiny=[NSArray array];
    [known addObject:art.layer];
    CGRect a;CCGIFBox badge;
    // A stock CA icon in a wide button is distinct from a CA package
    // shared by the title and both symbols.
    mockTheme=NO;
    assert(CCPWideGlyphs(tile,tile,known,big,&a,tiny,&badge,YES));
    assert(big.count==1 && !tiny.count && CGRectGetMidX(a)<168*.4);
    ready=CCGIFBit(13);badgeReady=CCGIFBit(13);
    badgeLayout[13]=(CCPBadgeLayout){100,0,0};
    badgeFrames[13]=[Asset new];
    mountImages(tile,13,a,big,GIFLeft,NO,tiny,badge);
    assert(art.layer.mask && ((CCPLeftCutout*)art.layer.mask).cut.size.width==34);
    assert(((CCPGIFBinding*)tile.owner).badge && ((CCPGIFBinding*)tile.owner).image.contents);
    mountImages(tile,13,a,nil,GIFLeft,NO,tiny,badge);
    assert(!art.layer.mask && ((CCPGIFBinding*)tile.owner).badge && !((CCPGIFBinding*)tile.owner).image.contents);
    CCPGIFClear(tile);[big removeAllObjects];[tiny removeAllObjects];
    // Flat package artwork with no independent children.
    art.layer.contents=art;
    mockTheme=YES;
    assert(CCPWideGlyphs(tile,tile,known,big,&a,tiny,&badge,YES));
    assert(big.count==1 && tiny.count==1 && tiny.firstObject==big.firstObject);
    int devices=0,changes=0;
    for (int i=8;i<51;i++) if (CCGIFHasRight(i)){
        devices++;
        CCGIFMask bit=CCGIFBit(i);
        badgeLayout[i]=(CCPBadgeLayout){100,0,0};
        badgeFrames[i]=[Asset new];
        for (int step=0;step<100;step++) {
            int state=(int[]){1,3,2,3,1,2,0}[step%7];
            BOOL left=(state&1)!=0,right=(state&2)!=0;
            ready=left?bit:0;badgeReady=right?bit:0;
            if (step%3==0) frames[i]=[Asset new];
            if (step%5==0) badgeFrames[i]=[Asset new];
            badgeLayout[i].x=step%3?-64:64;
            badgeLayout[i].scale=step%3?25:400;
            mountImages(tile,i,a,left?big:nil,GIFLeft,NO,right?tiny:nil,badge);
            CCPGIFBinding *b=tile.owner;
            assert(!material.layer.mask && !video.layer.mask && !glow.layer.mask && !tile.layer.mask);
            assert(!title.layer.mask && !status.layer.mask && title.layer.opacity==1 && status.layer.opacity==1);
            CCPLeftCutout *mask=(CCPLeftCutout*)art.layer.mask;
            if (state) {
                assert(mask && mask.path->count==1+left+right);
                assert(!!b.badge==right && !!b.image.contents==left);
                assert(CGRectIsEmpty(mask.secondCut)==!right && CGRectIsEmpty(mask.cut)==!left);
                if(left)assert(b.image.contents==frames[i] && b.image.frame.x+b.image.frame.size.width<=168*.401);
                if(right) {
                    assert(b.badge.contents==badgeFrames[i]);
                    assert(b.badge.frame.x>=168*.630 && b.badge.frame.y>=76*.512);
                    assert(mask.secondCut.x+mask.frame.x+68>=168*.625-.01);
                }
                int before=transactions,images=installs,made=paths;
                for (int repeat=0;repeat<30;repeat++)
                    mountImages(tile,i,a,left?big:nil,GIFLeft,NO,right?tiny:nil,badge);
                assert(before==transactions && installs==images && made==paths);
            } else assert(!mask && !b);
            changes++;
        }
        CCPGIFClear(tile);
        assert(!tile.owner && !art.layer.mask && !hosts && !depth);
    }
    assert(devices==28);
    [known removeAllObjects];[big removeAllObjects];[tiny removeAllObjects];
    UIView *primary=child87(tile,UIImageView.class,CGRectMake(34,24,27,27));
    UIView *dot=child87(tile,UIImageView.class,CGRectMake(106,48,4,4));
    UIView *car=child87(tile,UIImageView.class,CGRectMake(115,42,16,15));
    [known addObject:primary.layer];[known addObject:car.layer];
    assert(CCPWideGlyphs(tile,tile,known,big,&a,tiny,&badge,YES));
    assert(tiny.count==2 && [tiny containsObject:car.layer] && [tiny containsObject:dot.layer]);
    assert(big.count==1 && big.firstObject==primary.layer);
    ready=badgeReady=CCGIFBit(10);
    mountImages(tile,10,a,big,GIFLeft,NO,tiny,badge);
    assert(primary.layer.mask && car.layer.mask && dot.layer.mask && !art.layer.mask);
    CALayer *foreign=[CALayer layer];car.layer.mask=foreign;
    mountImages(tile,10,a,big,GIFLeft,NO,tiny,badge);
    assert(primary.layer.mask && car.layer.mask==foreign && !dot.layer.mask);
    assert(((CCPGIFBinding*)tile.owner).image.contents && !((CCPGIFBinding*)tile.owner).badge);
    car.layer.mask=nil;
    mountImages(tile,10,a,nil,GIFLeft,NO,tiny,badge);
    assert(!primary.layer.mask && car.layer.mask && dot.layer.mask);
    mount(tile,10,a,big,GIFLeft,NO);assert(!car.layer.mask && !dot.layer.mask && primary.layer.mask);
    assert(!((CCPGIFBinding*)tile.owner).badge);
    CCPGIFClear(tile);assert(!primary.layer.mask && !tile.owner && !depth && !hosts);
    printf("PASS %d slots, %d left/right combinations and swaps, dual cutouts, label, dot, badge, foreign mask and full cleanup.\n",devices,changes);
}
