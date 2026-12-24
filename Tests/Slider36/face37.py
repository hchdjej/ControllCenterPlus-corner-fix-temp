"""Regression of the compact fallback face at a fixed reading.
Compile updateLevel and the production theme view together. GNU UIKit
doubles supply the source, scale, current level and notification queue.
"""
from pathlib import Path
s=Path("src/Tests/Slider36/tests.m").read_text().split("int main(void)")[0]
v=Path("src/Runtime/VolumeFace.m").read_text()
ivars=v.split("@implementation CCPVolumeFace {")[1].split("}")[0].replace("__weak ","").replace("AVAudioSession","NSObject")
main=v[v.index('- (void)refreshArtwork'):].replace('prefs[CCTheme]', 'prefs').replace('self.window.screen.scale','3.0')
s+='''
#include "src/Common/ModuleGIFPolicy.h"
static BOOL gifEnabled,gifMounted;
static int lastSlot;
static BOOL CCPGIFReady(int slot){return gifEnabled;}
static void CCPGIFSlider(UIView *host,int slot,CGRect box,BOOL show,BOOL fallback){
    assert(!fallback);gifMounted=show;lastSlot=slot;
    if(show)assert(box.size.width>0 && box.size.height>0);
}
static void CCPGIFClear(UIView *host){gifMounted=NO;}
#include "src/Common/VolumeVisual.h"
#include "src/Common/SquareSlider.h"
static BOOL squareOn=NO;
static BOOL CCPSquareOnHost(UIView *host,id track,BOOL expanded){
    CGSize size=host.bounds.size;
    return CCPSquareVisible(squareOn,expanded,false,false,size.width,size.height);
}
static CCSliderLayout CCPSquareForSize(CGSize size,id prefs){return CCPSquareContents(size.width,size.height,1,0,0,0);}
@interface CATransaction:NSObject
+(void)begin;+(void)commit;+(void)setDisableActions:(BOOL)val;
@end
@implementation CATransaction
+(void)begin{} +(void)commit{} +(void)setDisableActions:(BOOL)val{}
@end
static BOOL CCWideFillView(id track){return NO;}
static BOOL CCVolumeTrackDragging(id track){return NO;}
static CGRect CCSliderRect(CCRect r){return CGRectMake(r.x,r.y,r.width,r.height);}
@interface ControllCenterPlusSliderReadout:UIView {BOOL fg,sq;@public BOOL stock;}
@property BOOL videoForeground,square;
@end
@implementation ControllCenterPlusSliderReadout
@synthesize videoForeground=fg,square=sq;
-(void)render:(id)p brightness:(BOOL)b level:(double)v horizontal:(BOOL)wide dragging:(BOOL)d symbol:(BOOL)use scale:(double)scale fill:(CGRect)fill{stock=use;}
@end
@interface CCPVolumeFace:UIView { @public BOOL _brightness,_holdPresentation;double simulatedLevel;
'''+ivars+'''
}
@end
@implementation CCPVolumeFace
-(double)level{return simulatedLevel;}
'''+main
s+='''
static CCUICAPackageView *current(CCPVolumeFace *f){return f->_artwork.subviews.lastObject;}
int main(){
  theme=[NSObject new];
  for(int bright=0;bright<2;bright++){
    for(int horizontal=0;horizontal<2;horizontal++){
      Track *track=[Track new];
      CCUICAPackageView *source=[CCUICAPackageView new];
      source.packageDescription=theme;source.stateName=@"stateA";[track add:source];track.activeGlyphView=source;
      CCPVolumeFace *f=[[CCPVolumeFace alloc] initWithFrame:horizontal?CGRectMake(0,0,154,70):CGRectMake(0,0,70,154)];
      [[UIView new] add:f];f->_amount=[CALayer new];f->_brightness=bright;f->_track=track;f->simulatedLevel=.5;
      [f updateLevel];
      assert([current(f).stateName isEqual:@"stateA"] && !f->_readout->stock);
      assert(fabs(f->_amount.opacity-.34)<1e-6);
      gifEnabled=YES;[f updateLevel];
      assert(gifMounted && lastSlot==(bright?CCGIFBrightness:CCGIFVolume) && !f->_readout->stock);
      gifEnabled=NO;[f updateLevel];assert(!gifMounted && [current(f).stateName isEqual:@"stateA"]);
      source.stateName=@"stateB";CCLevelThemeStateChanged(source);
      assert([current(f).stateName isEqual:@"stateB"]);
      CCUICAPackageView *second=[CCUICAPackageView new];
      second.packageDescription=theme;second.stateName=@"stateC";
      [source removeFromSuperview];[track add:second];track.activeGlyphView=second;
      int pending=queued;
      CCLevelThemeStateChanged(second);
      CCLevelThemeStateChanged(second);
      assert(queued==pending+1);
      [f updateLevel];
      assert([current(f).stateName isEqual:@"stateC"] && f->_lastLevel==.5);
      printf("PASS %s %s fixed 50%%: replacement stateC", bright?"brightness":"volume",horizontal?"wide":"vertical");
      // Late callback from the detached view must not overwrite the current state.
      source.stateName=@"expired";CCLevelThemeStateChanged(source);
      assert([current(f).stateName isEqual:@"stateC"] && queued==pending+1);
      // Replacement without a state event still has to invalidate the cache.
      [second removeFromSuperview];track.activeGlyphView=source;
      source.stateName=@"silent";[track add:source];
      [f updateLevel];assert([current(f).stateName isEqual:@"silent"]);
      source.stateName=@"silent2";[f updateLevel];
      assert([current(f).stateName isEqual:@"silent2"]);
      [source removeFromSuperview];[track add:second];track.activeGlyphView=second;
      [f updateLevel];assert([current(f).stateName isEqual:@"stateC"]);
      id stable=current(f);
      for(int i=0;i<100;i++) {CCLevelThemeStateChanged(second);[f updateLevel];}
      assert(current(f)==stable && queued==pending+1);
      int index=CCPLevelState(bright,50);
      images[index]=[UIImage new];
      second.stateName=nil;track.glyphState=@"trackState";
      [f updateLevel];assert([current(f).stateName isEqual:@"trackState"]);
      track.glyphState=nil;
      CCLevelThemeStateChanged(second);[f updateLevel];
      assert([(UIImageView*)f->_artwork.subviews.lastObject image]==images[index] && !f->_readout->stock);
      assert(f->_artwork.subviews.count==1 && mirrors.count==1);
      second.stateName=@"restored";CCLevelThemeStateChanged(second);[f updateLevel];
      assert([current(f).stateName isEqual:@"restored"]);
      for(int i=0;i<100;i++){
        [second removeFromSuperview];track.activeGlyphView=nil;
        [f updateLevel];
        assert([(UIImageView*)f->_artwork.subviews.lastObject image]==images[index]);
        CCUICAPackageView *newView=[CCUICAPackageView new];
        newView.stateName=i%2?@"odd":@"even";newView.packageDescription=theme;
        [track add:newView];track.activeGlyphView=newView;
        if(i%2) CCLevelThemeStateChanged(newView);
        [f updateLevel];
        assert([current(f).stateName isEqual:newView.stateName]);
        assert(f->_artwork.subviews.count==1 && !f->_readout->stock && mirrors.count==1);
        assert(f->_lastLevel==.5 && fabs(f->_amount.opacity-.34)<1e-6);
        second=newView;
      }
      images[index]=nil;rev++;second.stateName=@"";
      [f updateLevel];assert(!f->_artwork.subviews.count && f->_readout->stock);
      second.stateName=@"back";CCLevelThemeStateChanged(second);[f updateLevel];
      assert([current(f).stateName isEqual:@"back"] && !f->_readout->stock);
      printf(", 100 detach/return cycles, nil/empty and stale callbacks, ");
      theme=[NSObject new];rev++;
      second.packageDescription=theme;second.stateName=@"NewTheme";
      [f updateLevel];
      assert([current(f).stateName isEqual:@"NewTheme"] && current(f).packageDescription==theme);
      printf("new theme OK; ");
      for(int state=0;state<6;state++) images[state]=[UIImage new];
      hasCA=0;rev++;
      for(int percent=0;percent<=100;percent++){
        f->simulatedLevel=percent/100.;[f updateLevel];
        UIImageView *image=f->_artwork.subviews.lastObject;
        assert([image isKindOfClass:UIImageView.class] && image.image==images[CCPLevelState(bright,percent)]);
        assert(f->_artwork.subviews.count==1 && !f->_readout->stock);
      }
      int idx=bright?5:3;
      images[idx]=[UIImage new];rev++;
      [f updateLevel];
      assert([(UIImageView*)f->_artwork.subviews.lastObject image]==images[idx]);
      images[idx]=nil;rev++;[f updateLevel];
      assert(!f->_artwork.subviews.count && f->_readout->stock);
      hasCA=1;rev++;[f updateLevel];
      assert([current(f).stateName isEqual:@"NewTheme"]);
      if(!bright){
        f->_track=nil;rev++;[f updateLevel];
        assert(!f->_artwork.subviews.count && f->_readout->stock);
        images[3]=[UIImage new];rev++;[f updateLevel];
        assert([(UIImageView*)f->_artwork.subviews.lastObject image]==images[3]);
        f->_track=track;[f refreshArtwork];
      }
      printf("DIY 0-100, asset refresh and fallback OK\\n");
      f->_expanded=YES;f->_valid=NO;[f updateLevel];
      assert(!f->_artwork && !f->_readout && fabs(f->_amount.opacity-.22)<1e-6);
      f->_expanded=NO;f->_valid=NO;[f updateLevel];
      assert(f->_artwork && f->_readout);
      f.frame=CGRectMake(0,0,84,84);
      f.superview.frame=f.frame;
      squareOn=YES;
      for(int cycle=0;cycle<60;cycle++){
        f->simulatedLevel=(cycle%11)/10.;[f updateLevel];
        assert(f->_readout.square && fabs(f->_amount.opacity-.34)<1e-6 && f->_artwork && !f->_readout->stock);
        CCVolumeMeter want=CCVVolumeMeter(84,84,3,f->simulatedLevel,false,false);
        assert(CGRectEqualToRect(f->_amount.frame,CCSliderRect(want.fill)));
        assert(!f->_wide && [current(f).stateName isEqual:@"NewTheme"]);
        squareOn=NO;[f updateLevel];assert(!f->_readout.square && fabs(f->_amount.opacity-.34)<1e-6);
        squareOn=YES;[f updateLevel];assert(f->_readout.square && fabs(f->_amount.opacity-.34)<1e-6);
        f->_expanded=YES;f->_valid=NO;[f updateLevel];
        assert(!f->_readout && !f->_artwork && fabs(f->_amount.opacity-.22)<1e-6);
        f->_expanded=NO;f->_valid=NO;[f updateLevel];
      }
      squareOn=NO;
      [f->_artwork clearArtwork];assert(!mirrors.count);
    }
  }
  puts("PASS 240 square vertical video fill, theme, disable, re-enable and expansion cycles");
  puts("PASS direct state forwarding, level change, expand/collapse and opacity on simulated front face");
}
'''
s=s.replace("int main(){", '#include "src/Common/VolumeDismiss.h"\n#include "src/Tests/Slider36/exit38.inc"\nint main(){')
s=s.replace('  puts("PASS direct', '  exit38();\n  puts("PASS direct')
backdrop=Path("src/Runtime/VideoBackdrop.m").read_text()
start=backdrop.index("static void beginVolumeExit(void) {")
end=backdrop.index("static void trimActivities",start)
part=backdrop[start:end]
remote=backdrop.split("static void remoteRefresh(void) {",1)[1].split("    BOOL resume=volumeExit.held",1)[0]
held=backdrop.split("BOOL CCVHoldVolumeArtwork(UIView *track) {",1)[1].split("}",1)[0]
Path("bridgeProduction.inc").write_text(part+'\nstatic void processPark(void){'+remote+'}\nstatic BOOL heldForTest(UIView *track){'+held+'}\n')
s=s.replace('\n@end\n@implementation CCPVolumeFace\n','\n@property BOOL holdPresentation;\n@end\n@implementation CCPVolumeFace\n@synthesize holdPresentation=_holdPresentation;\n')
s=s.replace('int main(){','#include "src/Tests/Slider36/bridge38.inc"\nint main(){')
s=s.replace('  exit38();','  exit38();bridge38();')
Path('audit.m').write_text(s)
