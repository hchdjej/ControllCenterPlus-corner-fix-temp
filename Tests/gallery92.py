"""Compile v92's gallery guards and cost accounting with C doubles for
Foundation scalar types. Validate a real PNG. UIKit callbacks remain simulated.
Run from source with python3 -B Tests/gallery92.py.
"""
from io import BytesIO
from pathlib import Path
import os
import random
import subprocess
from tempfile import TemporaryDirectory
from PIL import Image

g = Path('Prefs/ModuleGallery.m').read_text()
settings = Path('Prefs/Settings.m').read_text()
theme = Path('Runtime/Themes.m').read_text()


def between(text, first, last):
    start = text.index(first)
    return text[start:text.index(last, start)]


# Incompressible RGBA data exercises the previous 256 KiB ceiling.
buf = BytesIO()
Image.frombytes('RGBA', (384, 384), random.Random(92).randbytes(384*384*4)).save(buf, 'PNG')
size = len(buf.getvalue())
assert 262144 < size < 1048576
buf.seek(0)
with Image.open(buf) as im:
    assert im.size == (384, 384)
    im.verify()

code = r'''
#include "ModuleGIFStorage.h"
#include <assert.h>
#include <stdio.h>
typedef size_t NSUInteger;
typedef bool BOOL;
typedef unsigned NSOperation;
'''
code += between(g, 'static BOOL validGIFThumbnailLength(', 'static UIImage *galleryThumbnail(')
code += between(g, 'static BOOL currentGalleryRead(', '@interface CCPModuleEditor :')
code += between(theme, 'enum { CCPThemeImageBudget=', 'static void rememberThemeImage(')
code += r'''
int main(void) {
    assert(validGIFThumbnailLength(POSTER_SIZE));
    assert(!validGIFThumbnailLength(0) && !validGIFThumbnailLength(UINT64_MAX));
    assert(!validGIFThumbnailLength(1048577));
    assert(validGIFThumbnailSize(384,384) && validGIFThumbnailSize(120,120));
    assert(!validGIFThumbnailSize(385,1) && !validGIFThumbnailSize(1,385));
    assert(!validGIFThumbnailSize(0,1) && !validGIFThumbnailSize(1,0));
    for (unsigned i=2; i<=CCPMArtSourceLimit; i++) {
        for(int large=0;large<=1;large++) {
            CCPMArtHeader art=CCGIFSharpInput(i,1024,large);
            assert(validGIFThumbnailSize(art.side,art.side));
        }
    }
    assert(themeImageCost(0,17)==0 && themeImageCost(3,0)==0);
    assert(themeImageCost(SIZE_MAX,SIZE_MAX)==0 && themeImageCost(SIZE_MAX,2)==0);
    assert(themeImageCost(1536,384)==1536*384);
    assert(themeImageCost(4096,3072)==CCPThemeImageBudget);
    assert(themeImageCost(4096,3073)==0);
    // Main queue delivery after reuse, deletion, disjoint scans and cancellation.
    NSOperation request[2]={0,1};
    unsigned accepted=0;
    for (unsigned k=0; k<100000; k++) {
        unsigned revision=k/91;
        unsigned count=1+(k%250);
        unsigned row=k%count;
        NSOperation *job=&request[k&1], *other=&request[1-(k&1)];
        assert(currentGalleryRead(revision,revision,row,count,job,job));
        assert(!currentGalleryRead(revision,revision,row,count,job,other));
        assert(!currentGalleryRead(revision,revision+1,row,count,job,job));
        assert(!currentGalleryRead(revision,revision,row,row,job,job));
        assert(!currentGalleryRead(revision,revision,row,count,NULL,NULL));
        assert(!currentGalleryRead(revision,revision,row,count,job,NULL));
        accepted++;
    }
    printf("PASS %u current and %u stale gallery completions, %d-byte PNG, theme cost bounds.\n",
            accepted,5*accepted,POSTER_SIZE);
    return 0;
}
'''
with TemporaryDirectory() as directory:
    exe = Path(directory)/'gallery'
    subprocess.run(['cc', '-std=c11', '-ICommon', '-O2', '-Wall', '-Wextra', '-Werror',
                    '-fsanitize=address,undefined', '-fno-sanitize-recover=all', '-no-pie',
                    f'-DPOSTER_SIZE={size}', '-x', 'c', '-', '-lm', '-o', exe],
                   input=code, text=True, check=True,
                   env={**os.environ, 'PATH':os.defpath+':'+os.environ['PATH']})
    subprocess.run([exe], check=True)

# Verify the tested guards are also wired into both asynchronous publication paths.
scan = between(g,'- (void)loadList {','- (void)showCurrent {')
assert scan.index('addExecutionBlock:') < scan.index('contentsOfDirectoryAtURL:') < scan.index('dispatch_get_main_queue()') < scan.index('scan!=editor->_listRevision') < scan.index('editor->_tokens=tokens')
row = between(g,'- (UITableViewCell *)tableView:', '- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:')
assert row.index('dequeueReusableCellWithIdentifier:') < row.index('addExecutionBlock:') < row.index('CCGIFName(token)') < row.index('galleryThumbnail(token)') < row.index('dispatch_get_main_queue()') < row.index('!currentGalleryRead(') < row.index('![editor->_tokens[path.row] isEqual:token]') < row.index('visible.contentConfiguration=updated')
assert '[_thumbnailRead cancel];_thumbnailRead=nil' in g
assert 'self->_names[key]=name' in g and 'if (!editor->_names[token])' in row
assert 'removeObjectForKey:key' in g and '[remaining removeObject:key]' in g
assert 'if (!poster) return nil;' in g
assert g.count('validGIFThumbnailSize(')==2 and g.count('validGIFThumbnailLength(')==2
assert 'CCGIFName(' not in between(settings,'- (UITableViewCell *)tableView:', '// One picker')
assert 'page.gifNameRevision!=revision' in settings
assert '_gifBatchDepth++' in settings and 'self.gifBatchDepth--' in settings
assert theme.count('rememberThemeImage(cacheKey,image)')==2
assert theme.count('[themeImages removeAllObjects]')>=2
assert 'themeImages.totalCostLimit=CCPThemeImageBudget;' in theme
assert '[themeImages setObject:image forKey:key cost:cost]' in theme
print('PASS asynchronous directory and title reads, reusable cells, rename/delete guards and cache wiring.')
