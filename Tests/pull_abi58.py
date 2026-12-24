"""Compile the actual CCHook checks against compatible and incompatible
selectors. Optionally cross-check Apple target encodings using SDKROOT.
No SpringBoard, target binary execution or on-device patching."""
import os, subprocess as sp, tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
entry=(root/'Runtime/Entry.m').read_text()
hook=entry[entry.index('static BOOL hasArgument('):entry.index('void CCVisit(')]
driver=(root/'Runtime/GlowOverlay.m').read_text()
cc=os.getenv('CC_OBJC','clang')
host=r'''
#import "src/Tests/Tint35/mocks.h"
#define CCIsGridEncoding(x) NO
#define CCPGridRectEncoding(x) NO
typedef struct CGPoint {double x,y;} CGPoint;
static NSUInteger installedHooks;
static void MSHookMessageEx(Class c,SEL s,IMP fn,IMP *old){
    *old=method_getImplementation(class_getInstanceMethod(c,s));
}
static void stub(id obj,SEL cmd,CGPoint a,CGPoint b,CGPoint c){}
'''
methods=''
checks=''
for stem in ['begin','update','cancel']:
    name=stem+'PresentationWithLocation:translation:velocity:'
    assert name in entry and name in driver
    methods+=f'- (void){stem}PresentationWithLocation:(CGPoint)a translation:(CGPoint)b velocity:(CGPoint)c {{}}\n'
    checks+=f'    testSelector("{name}");\n'
cases={'Valid':methods, 'Bad1':methods.replace('(CGPoint)a','(id)a'),
       'Bad2':methods.replace('(CGPoint)b','(double)b'),
       'Bad3':methods.replace('(CGPoint)c','(CGRect)c'),
       'BadResult':methods.replace('(void)','(id)').replace('{}','{return nil;}')}
objc=''.join(f'@interface {k}:NSObject @end\n@implementation {k}\n{v}@end\n' for k,v in cases.items())
main=r'''
static void testSelector(const char *s) {
    IMP accepted=NULL;
    const char *bad[]={"Absent","Bad1","Bad2","Bad3","BadResult"};
    for(int i=0;i<5;i++) {
        assert(!CCHook(bad[i],NO,s,'v',(IMP)stub,&accepted));
        assert(!accepted);
    }
    assert(CCHook("Valid",NO,s,'v',(IMP)stub,&accepted) && accepted);
    assert(CCHook("Valid",NO,s,'v',(IMP)stub,&accepted));
}
int main(void){
''' + checks + '''
    assert(installedHooks==3);
    assert(exactArgumentType("{CGPoint=dd}",@encode(CGPoint)));
    assert(exactArgumentType("{CGPoint=dd}32",@encode(CGPoint)));
    assert(!exactArgumentType("{CGPoint=dd}32a",@encode(CGPoint)));
    assert(!exactArgumentType("{CGPoint=ff}32",@encode(CGPoint)));
    assert(!exactArgumentType("{CGPoint=ddd}",@encode(CGPoint)));
    assert(!exactArgumentType("{CGPoint=dd}@",@encode(CGPoint)));
    assert(exactArgumentType("@?24","@?") && exactArgumentType("@?","@?"));
    assert(!exactArgumentType("@?24@","@?") && !exactArgumentType("@?","@"));
    printf("PASS 3 compatible selectors, 15 incompatible or absent selectors rejected, 3 duplicate attempts ignored.\\n");
    return 0;
}
'''
with tempfile.TemporaryDirectory() as t:
    folder=Path(t);(folder/'src').symlink_to(root)
    lib=Path(os.getenv('OBJC_LIB') or sp.check_output(['gcc','-print-file-name=libobjc.so'],text=True).strip())
    inc=os.getenv('OBJC_INCLUDE') or sp.check_output(['gcc','-print-file-name=include'],text=True).strip()
    (folder/'host.m').write_text(host+hook+objc+main)
    sp.run([cc,'--ld-path=/usr/bin/ld','-I.','-Werror','-fblocks','-fobjc-runtime=gcc','-fconstant-string-class=NSString','-idirafter',inc,'host.m',str(lib),'-L'+str(lib.parent),'-lBlocksRuntime','-Wl,-rpath,'+str(lib.parent),'-lm','-o','host'],cwd=t,check=True)
    sp.run(['./host'],cwd=t,check=True)
    if os.getenv('SDKROOT'):
        (folder/'ios.m').write_text('#import <UIKit/UIKit.h>\n@interface TestPull:NSObject @end\n@implementation TestPull\n'+methods+'@end\nconst char *point=@encode(CGPoint);\n')
        for arch in ('arm64','arm64e'):
            ir=sp.check_output([cc,'-target',arch+'-apple-ios15.0','-isysroot',os.environ['SDKROOT'],'-S','-emit-llvm','ios.m','-o','-'],cwd=t,text=True)
            assert all(k+'PresentationWithLocation:translation:velocity:' in ir for k in ['begin','update','cancel'])
            assert 'v64@0:8{CGPoint=dd}16{CGPoint=dd}32{CGPoint=dd}48' in ir and 'c"{CGPoint=dd}' in ir
            print('PASS',arch,'three-point signature and SDK CGPoint encoding')
