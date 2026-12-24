"""Replay OneCell56 with ModuleGlow.m calling the actual Glow.m attachment,
opacity, capture-update and removal code together. The final painter, clock,
transactions, OS objects and associated-object storage remain substitutes."""
def linked(root,stage,helper,main):
    source=(root/'Runtime/Glow.m').read_text()
    clip=source[source.index('void CCGSetPresentation('):]
    start=clip.index('    if (style!=CCGWhite)')
    end=clip.index('    objc_setAssociatedObject(view,&glowKey,item,',start)
    clip=clip[:start]+'    mockPaint(surface,path,style,scale,start,key);\n'+clip[end:]
    clip=clip.replace('    mockPaint(surface,path,style,scale,start,key);','''
    mockPaint(surface,path,style,scale,start,key);
    if (style==CCGAudi || style==CCGAurora) {
        item.wheel=[FakeLayer new];
        item.wheel.bounds=CGRectMake(0,0,full.width*1.44,full.height*1.44);
        item.wheel.rasterizationScale=1.5;
    }
''')
    (stage/'clip.inc').write_text(clip.replace('b.origin.','b.').replace('previous.origin.','previous.'))
    mocks=(root/'Tests/clip50.sh').read_text().split("<<'OBJC'\n",1)[1].split('static void apply(')[0]
    mocks=mocks[mocks.index('typedef double CFTimeInterval;'):]
    mocks=mocks[:mocks.index('@interface NSThread')]+mocks[mocks.index('@interface CATransaction'):]
    mocks=mocks[:mocks.index('static CCPInnerGlow *installed;')]+'''
static FakeLayer *painted;
static id objc_getAssociatedObject(UIView *v,void *k){
    assert(k==&glowKey);return v.owner;
}
static void objc_setAssociatedObject(UIView *v,void *k,id o,int flags){
    assert(k==&glowKey);
    if(o){assert(!v.owner);count++;creations++;}
    else{assert(v.owner);count--;}
    v.selected=o!=nil;v.owner=o;
}
'''+mocks[mocks.index('static void CCGResolveContour'):]
    mocks+='\n#undef CALayer\n'
    helper=helper[:helper.index('static CGFloat lastRadius;')]+helper[helper.index('#undef kCACornerCurveContinuous'):]
    helper=helper[:helper.index('#define CACurrentMediaTime()')]+mocks+helper[helper.index('static BOOL isBackgrounded;'):]
    main=main.replace('    double value=current?seenAlpha:0;', '''    CCPInnerGlow *item=current.owner;
    assert(depth==0);
    if (current) {
        assert(item && item.crop.superlayer==current.layer && current.layer->children==1);
        assert(item.crop.masksToBounds);
    }
    double value=current && !item.crop.hidden ? item.crop.opacity : 0;''')
    main=main.replace('lastRadius','((CCPInnerGlow *)((UIView *)[mounted allObjects].lastObject).owner).crop.cornerRadius')
    main=main.replace('lastBox','((CCPInnerGlow *)((UIView *)[mounted allObjects].lastObject).owner).crop.frame')
    main=main.replace("transactionDepth","depth")
    main=main.replace('<1e-8','<1.20e-7') # CALayer.opacity is a float
    main=main.replace('    int total=0;', '''    assert(!count && !depth && builds==creations);
    printf("PASS %d linked clip builds and removals, balanced transactions.\\n",builds);
    int total=0;''')
    main=main.replace('int main(void){','int main(void){ int wheelCases=0,plainCases=0;')
    insert=(root/'Tests/Capture56.inc').read_text()
    main=main.replace('            int made=creations;',insert+'\n            int made=creations;')
    main=main.replace('    int total=0;', '''    assert(wheelCases==4800 && plainCases==12000);
    printf("PASS %d capture signals on wheel clips, %d on other styles. No reattachment.\\n",wheelCases,plainCases);
    int total=0;''')
    return helper,main
