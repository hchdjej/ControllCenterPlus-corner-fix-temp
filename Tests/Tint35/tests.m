#include "mocks.h"
static BOOL CCPPowerDisplayOn(void) { return mockSaving; }
#include "subject.inc"
#include "slider.inc"
static void check(CALayer *layer,float v) {
 float op=layer->leaf.opacity;
 if (fabs(op-v)>.0001){printf("FAIL expect %.2f observed %.2f\n",v,op);abort();}
 assert(layer->children<=1);
}
#define APPLY(E) [obj applyTo:container video:base slot:slot expanded:(E)]
#define SETUP int slot; CCVTileTint *obj=[CCVTileTint new]; UIView *container=[UIView new]; CALayer *base=[CALayer layer];base.superlayer=container.layer;
int main(){
 setbuf(stdout,NULL);
 {
   SETUP slot=8;
   UIControl *v=[CCUIButtonModuleView new];[container add:v];
   UIView *plate=[UIView new];[v add:plate];v.highlightedBackgroundView=plate;
   int prior=events;
   for(int i=0;i<1200;i++) {
      mockSaving=(i%2)==0;v.selected=!mockSaving;
      v.accessibilityTraits=mockSaving?0:UIAccessibilityTraitSelected;
      APPLY(NO);check(base,mockSaving?.34:0);APPLY(YES);check(base,mockSaving?.22:0);
      [v fire];assert(events==prior && !v->listener);
      assert(v.selected!=mockSaving && base->children==1);
   }
   [obj clear];assert(!plate.layer.mask && !base->children);
   puts("PASS 1200 Low Power changes with stale selection + accessibility, compact & expanded, no added control action");
 }
 for(int i=4;i<=14;i++){
   SETUP slot=i;
   UIView *v=(i==4)?(UIView*)[FCUIActivityControl new]:[CCUIButtonModuleView new];
   [container add:v];UIView *fill=[UIView new];[v add:fill];v.highlightedBackgroundView=fill;
   for(int k=0;k<8;k++){
     mockSaving=NO;v.selected=NO;APPLY(NO);check(base,0);
     mockSaving=YES;v.selected=YES;APPLY(NO);check(base,.34);assert(fill.layer.mask);
     for(int j=0;j<4;j++) {APPLY(NO);check(base,.34);}
     if (slot!=4){APPLY(YES);check(base,.22);}
     mockSaving=NO;v.selected=NO;APPLY(NO);check(base,0);
     [obj clear];assert(!fill.layer.mask && !base->children);
   }
   printf("PASS slot %d, repeated state changes, native plate suppressed, cleanup\n",i);
 }
 {
   SETUP slot=4;container=[FCUIActivityControl new];container.selected=YES;APPLY(YES);check(base,.22);
   container=[FCUIActivityControl new];container.selected=NO;APPLY(YES);check(base,0);
   [obj clear];assert(base->children==0);puts("PASS expanded Focus row replacement");
 }
 for(int split=0;split<=1;split++){
   SETUP slot=1; UIView *b[6];
   for(int i=0;i<6;i++){b[i]=split?(UIView*)[CCPConnectionTile new]:[CCUIRoundButton new];[container add:b[i]];}
   for(int mask=0;mask<64;mask++){
      for(int i=0;i<6;i++){b[i].selected=(mask>>i)&1;b[i].accessibilityTraits=b[i].selected?4:0;}
      for(int expanded=0;expanded<2;expanded++){
         APPLY(expanded);
         assert(!base->children);
         for(int i=0;i<6;i++) {
            assert(!b[i].layer->children && !b[i].layer.mask && b[i].layer.opacity==1);
            assert(b[i].selected==((mask>>i)&1) && !((UIControl*)b[i])->listener);
         }
      }
   }
   [obj clear]; for(int i=0;i<6;i++)assert(!b[i].layer->children);
   printf("PASS Connectivity split=%d all 64 subsets\n",split);
 }
 {
    SETUP slot=5;UIView *v=[CCUIButtonModuleView new];v.selected=YES;[container add:v];
    UIView *fill=[UIView new];[v add:fill];v.highlightedBackgroundView=fill;
    CALayer *external=[CALayer layer];fill.layer.mask=external;APPLY(NO);
    printf("Existing theme mask: preserved %d, custom white opacity %.2f\n",fill.layer.mask==external,base->leaf.opacity);
    check(base,.34);assert([fill.layer animationForKey:plateKey]);
    APPLY(YES);check(base,.22);
    v.selected=NO;APPLY(NO);check(base,0);
    [obj clear];assert(fill.layer.mask==external && ![fill.layer animationForKey:plateKey]);
 }
 {
    SETUP slot=11;UIView *first=[UIView new];[container add:first];
    UIView *v=[CCUIButtonModuleView new];v.selected=YES;[first add:v];APPLY(NO);check(base,.34);
    first.hidden=YES;UIView *other=[CCUIButtonModuleView new];other.selected=NO;[container add:other];
    APPLY(NO);check(base,0);printf("Hidden ancestor, alternate button OFF: observed %.2f, expected 0\n",base->leaf.opacity);
 }
 {
    SETUP slot=13;UIControl *v=[UIControl new];[container add:v];v.selected=YES;APPLY(NO);
    check(base,.34);int old=events;[v fire];assert(events==old+1);
    printf("Generic control selected, unrecognized class: %.2f\n",base->leaf.opacity);
 }
 {
    SETUP slot=12;UIView *v=[CCUIButtonModuleView new];[container add:v];APPLY(NO);check(base,0);
    puts("PASS QR action button with no persistent selected state stays clear");
 }
 {
    SETUP slot=1;UIView *r=[CCUIRoundButton new];[container add:r];r.selected=YES;
    UIView *s=[CCPConnectionTile new];s.accessibilityTraits=4;[container add:s];
    APPLY(NO);check(s.layer,0);check(r.layer,0);
    APPLY(YES);check(s.layer,0);check(r.layer,0);
    APPLY(NO);check(s.layer,0);check(r.layer,0);[obj clear];puts("PASS split to native expanded and back");
 }

 {
   int signals[]={1,9,10,11,13,14};
   for(int i=0;i<6;i++){
     SETUP slot=signals[i];ModuleSignals *states=[ModuleSignals new];
     UIView *v=slot==1?(UIView*)[CCUIRoundButton new]:[CCUIButtonModuleView new];
     [container add:v];v.owner=states;
     for(int state=0;state<=14;state++){
       states->state=state;APPLY(NO);check(slot==1?v.layer:base,slot!=1 && state==slot?.34:0);
     }
     [obj clear];printf("PASS slot %d controller states 0..14\n",slot);
   }
 }
 {
   Slider *s=[Slider new];s->_amount=[CALayer layer];s->_backdrop=[CALayer layer];
   for(int j=0;j<2;j++){
      [s tintMovie:YES expanded:j];
      printf("wide expanded=%d effective alpha %.4f\n",j,s->_amount.opacity*.82);
      assert(fabs(s->_amount.opacity*.82-(j?.22:.34))<.0001);
   }
   s->_backdrop=nil;[s tintMovie:NO expanded:NO];assert(s->_amount.opacity==1);
   UIView *fill=[UIView new];
   double inputs[]={1.,.28,.15,0.};
   for(int j=0;j<4;j++){
     fill.alpha=inputs[j];printf("legacy dim helper, no movie overlay, initial %.2f",fill.alpha);
     for(int k=0;k<3;k++){
        [s dim:fill to:CCVTintOpacity(k%2)];
        printf(" / %.2f",fill.alpha);
        assert(fabs(fill.alpha-fmin(inputs[j],k%2?.22:.34))<.00001);
     }
     [s dim:nil to:1];assert(fill.alpha==inputs[j]);printf(" restored %.2f\n",fill.alpha);
   }
   [s dim:fill to:.34];fill.alpha=.53;[s dim:nil to:1];assert(fill.alpha==.53);
   puts("PASS external alpha change preserved on detach");
 }

 {
   for (int mode=0;mode<3;mode++) for(int i=4;i<=14;i++) {
     SETUP slot=i;
     UIView *branch=[UIView new];[container add:branch];
     UIControl *old=[CCUIButtonModuleView new];[branch add:old];old.selected=YES;
     UIView *plate=[UIView new];[old add:plate];old.highlightedBackgroundView=plate;
     mockSaving=YES;APPLY(NO);check(base,.34);assert(plate.layer.mask);
     if (mode==0) branch.hidden=YES;
     else if (mode==1) branch.alpha=0;
     else branch.window=nil;
     UIControl *replacement=[UIControl new];[container add:replacement];
     mockSaving=NO;APPLY(NO);check(base,0);assert(!old->listener && !plate.layer.mask);
     mockSaving=YES;replacement.selected=YES;[replacement fire];APPLY(NO);check(base,.34);
     [obj clear];assert(!replacement->listener && !base->children);
   }
   puts("PASS 33 hidden, transparent and disconnected ancestor replacements, old target removal");
 }
 {
    SETUP slot=11;
    UIControl *small=[UIControl new];small.layer.bounds=CGRectMake(0,0,24,24);small.selected=YES;
    [container add:small];APPLY(NO);check(base,0);
    UISlider *slider=[UISlider new];slider.selected=YES;[container add:slider];APPLY(NO);check(base,0);
    UIControl *unknown=[UIControl new];unknown.selected=YES;[container add:unknown];
    APPLY(YES);check(base,0);APPLY(NO);check(base,.34);
    [obj clear];assert(!unknown->listener);
    puts("PASS unrelated widgets excluded, no guessed ON for a generic sheet control");
 }
 {
   unsigned steps=0;
   for(int orig=0;orig<=100;orig++) for(int scale=1;scale<=3;scale++){
     Slider *s=[Slider new];UIView *plate=[UIView new];plate.alpha=orig*.01;
     s->_base=[CALayer layer];s->_base.bounds=CGRectMake(0,0,82,183);s->_meterFill=plate;
     for(int x=0;x<=400;x++){
        double value=(x<=200?x:400-x)/200.;
        s->_meterExpanded=x>=100 && x<300;
        [s updateMeter:value scale:scale];
        assert(s->_base->children==1 && plate.alpha==0);
        assert(fabs(s->_meter.opacity-(s->_meterExpanded?.22:.34))<.0001);
        CGRect r=s->_meter.frame;
        assert(fabs(r.size.height-value*183)<.501/scale && fabs(r.y+r.size.height-183)<.00001);
        steps++;
     }
     [s updateMeter:NAN scale:scale];assert(s->_base->children==0 && plate.alpha==orig*.01);
     [s updateMeter:.4 scale:scale];assert(s->_base->children==1);
     [s clearMeter];assert(plate.alpha==orig*.01 && !s->_base->children);
   }
   printf("PASS %u independent native video levels, 101 initial alphas, 1x/2x/3x, compact/expanded and restoration\n",steps);
 }
}
