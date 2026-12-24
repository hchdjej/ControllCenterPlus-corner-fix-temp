#include <objc/runtime.h>
#include <stdio.h>
#include <assert.h>
typedef unsigned long NSUInteger;
typedef struct { unsigned long state; id *itemsPtr; unsigned long *mutationsPtr; unsigned long extra[5]; } State;
static unsigned writes,transactions,commits;
#define FMNoActions() ++transactions
#define CGRectIsEmpty(x) (!(x))
__attribute__((objc_root_class))
@interface CALayer { Class isa; @public CALayer *parent,*mask,*rootLayer; BOOL hidden,path; double opacity; }
+(id)new;
+(void)commit;
-(BOOL)hidden;
-(void)setHidden:(BOOL)v;
-(id)window;
-(CALayer *)layer;
-(CALayer *)mask;
-(void)setMask:(CALayer *)m;
-(CALayer *)superlayer;
-(BOOL)path;
-(double)opacity;
-(void)addSublayer:(CALayer *)c;
-(void)insertSublayer:(CALayer *)c atIndex:(unsigned)n;
-(id)animationForKey:(id)key;
-(void)setNeedsLayout;
@end
typedef CALayer CATransaction;
@implementation CALayer
+(id)new{return class_createInstance(self,0);}
+(void)commit{commits++;}
-(BOOL)hidden{return hidden;}
-(void)setHidden:(BOOL)v{hidden=v;}
-(id)window{return self;}
-(CALayer *)layer{return rootLayer;}
-(CALayer *)mask{return mask;}
-(void)setMask:(CALayer *)m{mask=m;writes++;}
-(CALayer *)superlayer{return parent;}
-(BOOL)path{return path;}
-(double)opacity{return opacity;}
-(void)addSublayer:(CALayer *)c{assert(c);c->parent=self;writes++;}
-(void)insertSublayer:(CALayer *)c atIndex:(unsigned)n{assert(n==0);[self addSublayer:c];}
-(id)animationForKey:(id)key{return self;}
-(void)setNeedsLayout{}
@end
@interface NSArray:CALayer { @public id items[50];unsigned n; }
+(id)arrayWithObjects:(const id *)list count:(NSUInteger)count;
-(NSUInteger)countByEnumeratingWithState:(State *)s objects:(id *)objects count:(NSUInteger)c;
@end
static NSArray *fixed;
@implementation NSArray
+(id)arrayWithObjects:(const id *)list count:(NSUInteger)count{
 assert(count==4);fixed->n=count;
 for(unsigned i=0;i<count;i++)fixed->items[i]=list[i];
 return fixed;
}
-(NSUInteger)countByEnumeratingWithState:(State *)s objects:(id *)objects count:(NSUInteger)c{
 static unsigned long m;
 s->mutationsPtr=&m;s->itemsPtr=objects;
 unsigned i=0;while(i<c && s->state<n)objects[i++]=items[s->state++];
 return i;
}
@end
@interface Surface:CALayer {
@public
 BOOL _ringFlow,_paused,_showRing,_showParticles,_artworkFrame,_ringPathDirty;
 CALayer *_album,*_coreLayer,*_outerGlowLayer,*_softGlowLayer,*_ringFlowGradient,*_ringFlowMask;
 NSArray *_particleLayers;
 BOOL _present,_playing,_motion,_spectrumEnabled,_drawBars,_dirtyPath,_barFlow,_progressFlow;
 CALayer *_spectrum,*_bars,*_barGradient,*_barMask,*_progressGradient;
}
@end
@implementation Surface
-(void)layoutEffects{_album->hidden=NO;}
-(void)syncEffects{_drawBars=YES;_spectrum->opacity=1;}
#include "album.inc"
#include "track.inc"
@end
int main(void){
 fixed=[NSArray new];Surface *v=[Surface new];
 v->rootLayer=[CALayer new];v->_showRing=v->_showParticles=v->_artworkFrame=YES;
 v->_present=v->_playing=v->_motion=v->_spectrumEnabled=YES;
 CALayer *a=v->_album=[CALayer new],*g=v->_ringFlowGradient=[CALayer new];
 v->_coreLayer=[CALayer new];v->_softGlowLayer=[CALayer new];v->_outerGlowLayer=[CALayer new];
 v->_ringFlowMask=[CALayer new];v->_particleLayers=[NSArray new];v->_particleLayers->n=50;
 for(unsigned i=0;i<50;i++)v->_particleLayers->items[i]=[CALayer new];
 CALayer *sp=v->_spectrum=[CALayer new],*b=v->_barGradient=[CALayer new];
 v->_barMask=[CALayer new];v->_bars=[CALayer new];
 for(unsigned i=0;i<10000;i++){
   CALayer *p=v->_particleLayers->items[i%50];
   v->_ringFlow=v->_barFlow=(i%2);
   g->mask=b->mask=nil;g->hidden=b->hidden=i%2;a->hidden=sp->hidden=YES;
   a->parent=g->parent=sp->parent=p->parent=b->parent=v->_bars->parent=nil;
   v->_dirtyPath=v->_ringPathDirty=v->_playing=NO;v->_paused=YES;
   unsigned old=writes;[v checkActiveLayers];[v checkVisibleFlows];assert(writes==old);
   v->_playing=YES;v->_paused=NO;
   [v checkActiveLayers];[v checkVisibleFlows];
   assert(!a->hidden && !sp->hidden && g->mask==v->_ringFlowMask && b->mask==v->_barMask);
   assert(a->parent==v->rootLayer && sp->parent==v->rootLayer && p->parent==a && g->parent==a);
   assert(b->parent==sp && v->_bars->parent==sp && v->_dirtyPath && v->_ringPathDirty);
   assert(commits==transactions && v->_drawBars);
   v->_coreLayer->path=v->_ringFlowMask->path=v->_bars->path=v->_barMask->path=YES;
   v->_softGlowLayer->path=v->_outerGlowLayer->path=YES;
   old=writes;unsigned n=transactions;
   [v checkActiveLayers];[v checkVisibleFlows];assert(old==writes && n==transactions);
   // Intact hierarchy with only its inner layers hidden after presentation.
   p->hidden=g->hidden=b->hidden=v->_coreLayer->hidden=v->_bars->hidden=YES;
   v->_ringFlowMask->hidden=v->_barMask->hidden=YES;
   [v checkActiveLayers];[v checkVisibleFlows];
   assert(!p->hidden && !v->_ringFlowMask->hidden && !v->_barMask->hidden);
   assert(g->hidden!=v->_ringFlow && b->hidden!=v->_barFlow);
   assert(v->_coreLayer->hidden==v->_ringFlow && v->_bars->hidden==v->_barFlow);
   assert(writes==old && transactions==n+2 && transactions==commits);
 }
 puts("PASS actual repair methods, 10000 detached and 10000 hidden layer/mask cycles, 50 particles, both ink modes, zero transactions for intact or paused layers.");
}
