#import "CCPIcons.h"

@interface CCPIconsBundleAnchor : NSObject
@end
@implementation CCPIconsBundleAnchor
@end

static NSBundle *CCPIconsBundle(void) {
    return [NSBundle bundleForClass:CCPIconsBundleAnchor.class];
}

UIImage *CCPIconNamed(NSString *name) {
    if (!name.length) return nil;
    UIImage *img=[UIImage imageNamed:[@"ccpico_" stringByAppendingString:name]
                            inBundle:CCPIconsBundle() compatibleWithTraitCollection:nil];
    return [img imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

// 右下角圆润角标：让同一模块的「右侧」「视频素材」等变体也各不相同
static UIImage *CCPIconBadged(NSString *name, NSInteger variant) {
    UIImage *base=CCPIconNamed(name);
    if (!base) return nil;
    if (variant==0) return base;
    CGSize sz=CGSizeMake(90,90);
    UIGraphicsImageRenderer *r=[[UIGraphicsImageRenderer alloc] initWithSize:sz];
    return [r imageWithActions:^(UIGraphicsImageRendererContext *ctx){
        CGContextRef c=ctx.CGContext;
        [base drawInRect:CGRectMake(0,0,82,82)];
        UIColor *ink=[UIColor colorWithRed:0x1C/255.0 green:0x1C/255.0 blue:0x1E/255.0 alpha:1];
        CGRect ring=CGRectMake(58,58,30,30);
        CGContextSetFillColorWithColor(c,UIColor.whiteColor.CGColor);
        CGContextFillEllipseInRect(c,ring);
        CGContextSetFillColorWithColor(c,ink.CGColor);
        CGContextFillEllipseInRect(c,CGRectInset(ring,3,3));
        CGContextSetFillColorWithColor(c,UIColor.whiteColor.CGColor);
        if (variant==1) {           // 右侧：右向小三角
            CGContextBeginPath(c);
            CGContextMoveToPoint(c,67,65);
            CGContextAddLineToPoint(c,79,73);
            CGContextAddLineToPoint(c,67,81);
            CGContextClosePath(c);
            CGContextFillPath(c);
        } else if (variant==2) {    // 视频素材：小圆点
            CGContextFillEllipseInRect(c,CGRectMake(68,68,10,10));
        } else {                    // 附加：小方块
            CGContextFillRect(c,CGRectMake(68,68,10,10));
        }
    }];
}

static NSDictionary *CCPSlotIcons(void) {
    static NSDictionary *slots;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        slots=@{
            @"00":@"video", @"01":@"connect", @"02":@"brightness", @"03":@"volume",
            @"04":@"focus", @"05":@"rotation", @"06":@"dark", @"07":@"mute",
            @"08":@"lowpower", @"09":@"record", @"10":@"shazam", @"11":@"flashlight",
            @"12":@"qr", @"13":@"timer", @"14":@"mirror", @"15":@"playing",
            @"16":@"music", @"17":@"feedback", @"18":@"alarm", @"19":@"stopwatch",
            @"20":@"calculator", @"21":@"camera", @"22":@"voicememos", @"23":@"notes",
            @"24":@"quicknote", @"25":@"wallet", @"26":@"home", @"27":@"tvremote",
            @"28":@"speech", @"29":@"textsize", @"30":@"accessibility", @"31":@"hearing",
            @"32":@"magnifier", @"33":@"guided", @"34":@"soundrecognition",
            @"35":@"backgroundsounds", @"36":@"voicecontrol", @"37":@"nfc",
            @"38":@"nightshift", @"39":@"driving", @"40":@"keyboard", @"41":@"stage",
            @"42":@"mic", @"43":@"videofx", @"44":@"watch", @"45":@"captions",
            @"46":@"translate", @"47":@"safari", @"48":@"vpn", @"49":@"performance",
            @"50":@"homecompact",
        };
    });
    return slots;
}

static NSDictionary *CCPModuleIcons(void) {
    static NSDictionary *mods;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        mods=@{
            @"OrientationLock":@"rotation", @"Orientation":@"rotation", @"Rotation":@"rotation",
            @"SpokenNotifications":@"speech", @"Announce":@"speech", @"Mute":@"mute",
            @"airplaymirroring":@"airplay", @"Mirror":@"mirror", @"LowPower":@"lowpower",
            @"ReplayKit":@"record", @"Record":@"record", @"Shazam":@"shazam",
            @"Flashlight":@"flashlight", @"Camera":@"camera", @"Timer":@"timer",
            @"Alarm":@"alarm", @"Stopwatch":@"stopwatch", @"Calculator":@"calculator",
            @"Notes":@"notes", @"VoiceMemos":@"voicememos", @"Wallet":@"wallet",
            @"Home":@"home", @"Magnifier":@"magnifier", @"AccessibilityShorcuts":@"accessibility",
            @"Accessibility":@"accessibility", @"TextSize":@"textsize",
            @"GuidedAccess":@"guided", @"AccessibilityGuidedAccessControlCenterModule":@"lock",
            @"TVRemote":@"tvremote", @"Remote":@"tvremote", @"NightShift":@"nightshift",
            @"Appearance":@"dark", @"Dark":@"dark", @"Audio":@"hearing", @"Hearing":@"hearing",
            @"Translate":@"translate", @"Safari":@"safari", @"Airplane":@"airplane",
            @"Cellular":@"cellular", @"Bluetooth":@"bluetooth", @"WiFi":@"wifi",
            @"AirDrop":@"airdrop", @"Hotspot":@"hotspot", @"Volume":@"volume",
            @"Brightness":@"brightness", @"QR":@"qr", @"Focus":@"focus",
            @"NowPlaying":@"playing", @"MusicPlus":@"music", @"FeedbackAssistant":@"feedback",
            @"QuickNote":@"quicknote", @"SoundRecognition":@"soundrecognition",
            @"BackgroundSounds":@"backgroundsounds", @"VoiceControl":@"voicecontrol",
            @"NFC":@"nfc", @"Driving":@"driving", @"Keyboard":@"keyboard",
            @"StageManager":@"stage", @"MicMode":@"mic", @"VideoEffects":@"videofx",
            @"Watch":@"watch", @"LiveCaptions":@"captions", @"CCVPN":@"vpn",
            @"Performance":@"performance",
        };
    });
    return mods;
}

static NSString *CCPModuleIcon(NSString *token) {
    NSDictionary *mods=CCPModuleIcons();
    if (mods[token]) return mods[token];
    NSArray *keys=[mods.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a,NSString *b){
        return [@(b.length) compare:@(a.length)];
    }];
    for (NSString *k in keys) {
        if ([token containsString:k] || [k containsString:token]) return mods[k];
    }
    return nil;
}

NSString *CCPIconNameForRow(NSDictionary *row) {
    NSString *key=row[@"key"] ?: @"";
    NSString *kind=row[@"kind"] ?: @"";
    NSString *title=row[@"title"] ?: @"";
    NSString *hay=[NSString stringWithFormat:@"%@ %@",key,title];

    // 主页面入口：逐个专属，不复用
    if ([kind isEqual:@"page"]) {
        static NSDictionary *pages;
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            pages=@{
                @"MusicPlus":@"music", @"Layout":@"layout21", @"Stack":@"layout23",
                @"Video":@"video", @"Connectivity":@"connect", @"Slider":@"slider",
                @"Theme":@"theme", @"Glow":@"glow", @"ModuleGIF":@"gif",
                @"Focus":@"focus", @"Radius":@"radius", @"GlowStyles":@"spark",
                @"MusicLayout":@"grid", @"MusicAlbum":@"album", @"MusicSpectrum":@"spectrum",
                @"MusicInfo":@"lyrics", @"MusicBackground":@"musicbg",
                @"MusicCoverSize":@"size", @"MusicPositions":@"offset", @"MusicMisc":@"choice",
            };
        });
        if (pages[key]) return pages[key];
    }

    // Video 页：00-50 每个模块专属图标
    if ([key hasPrefix:@"ccbVideo"] && key.length>=11) {
        NSString *two=[key substringWithRange:NSMakeRange(8,2)];
        if (CCPSlotIcons()[two]) return CCPSlotIcons()[two];
    }

    // ModuleGIF 页：先按右侧数字编号，再按模块名
    if ([key hasPrefix:@"ccbModuleGIF"]) {
        NSString *tail=[key substringFromIndex:12];
        if ([tail hasSuffix:@"RightEnabled"] && tail.length>12) {
            NSString *num=[tail substringWithRange:NSMakeRange(0,tail.length-12)];
            NSString *slot=CCPSlotIcons()[num];
            if (slot) return slot;
        }
        if ([tail hasSuffix:@"Enabled"]) {
            NSString *token=[tail substringToIndex:tail.length-7];
            NSString *icon=CCPModuleIcon(token);
            if (icon) return icon;
        }
    }

    // Layout 页模块开关
    if ([key hasPrefix:@"ccb2x1_"]) {
        NSString *token=[key substringFromIndex:7];
        if ([token hasSuffix:@"Module"]) token=[token substringToIndex:token.length-6];
        NSString *icon=CCPModuleIcon(token);
        if (icon) return icon;
    }

    // 连接模块尺寸
    if ([key hasPrefix:@"ccbConnectivitySize"]) {
        NSString *icon=CCPModuleIcon([key substringFromIndex:18]);
        if (icon) return icon;
    }

    static NSDictionary *exact;
    static dispatch_once_t onceExact;
    dispatch_once(&onceExact, ^{
        exact=@{
            @"ccbMasterEnabled":@"master", @"ccbVideoMasterEnabled":@"master",
            @"ccbConnectivitySplitEnabled":@"connect", @"ccbConnectivityLayoutEnabled":@"layout21",
            @"ccbConnectivityHideMaskEnabled":@"focus", @"ccbConnColorEnabled":@"color",
            @"ccbVideoSplitEnabled":@"video", @"ccbVideo00Asset":@"video",
            // Focus
            @"ccbFocusTitleEnabled":@"text", @"ccbHideFocusMaskEnabled":@"focus",
            // Slider
            @"ccbSliderLandscapeEnabled":@"slider", @"ccbSliderSquareEnabled":@"layout21",
            @"ccbSliderLandscapeMode":@"rotation", @"ccbSliderPercentEnabled":@"textsize",
            @"ccbSliderCustomIDEnabled":@"text", @"ccbSliderTextScaleEnabled":@"size",
            @"ccbSliderTextColorEnabled":@"color", @"ccbHideModuleBackground":@"toggle",
            // Glow
            @"ccbGlowEnabled":@"glow", @"ccbGlowThickness":@"slider", @"GlowStyles":@"spark",
            // MusicLayout / MusicMisc / MusicBackground
            @"ccbMusicLayoutEnabled":@"layout23", @"ccbMusicCornerGIFEnabled":@"gif",
            @"ccbMusicCornerGIFManual98":@"size", @"ccbMusicIdleName":@"text",
            @"ccbMusicHideIdle":@"toggle", @"ccbMusicCustomButtons":@"playing",
            @"ccbMusicCustomBackgroundEnabled":@"musicbg",
            @"ccbMusicCustomBackgroundHideWhenPlaying":@"playing",
            // MusicPositions
            @"ccbMusicArtworkScale":@"size", @"ccbMusicArtworkOffsetX":@"offset",
            @"ccbMusicArtworkOffsetY":@"layout21", @"ccbMusicSongInfoOffsetX":@"text",
            @"ccbMusicSongInfoOffsetY":@"lyrics", @"ccbMusicSongInfoFontSize":@"textsize",
            @"ccbMusicProgressOffsetX":@"progress", @"ccbMusicTimeOffsetY":@"timer",
            @"ccbMusicProgressTrackLength":@"slider", @"ccbMusicControlsOffsetY":@"layout23",
            @"ccbMusicControlsSpacing":@"choice",
            // MusicAlbum
            @"ccbMusicArtworkProgressRingEnabled":@"progress",
            @"ccbMusicArtworkRingColor":@"color", @"ccbMusicArtworkRingWidth":@"radius",
            @"ccbMusicRhythmRingEnabled":@"spectrum", @"ccbMusicRhythmRingMode":@"choice",
            @"ccbMusicRhythmRingGradientStartColor":@"gradient",
            @"ccbMusicRhythmRingGradientEndColor":@"glow",
            @"ccbMusicRhythmRingStrength":@"slider", @"ccbMusicRhythmRingFollowAlpha":@"spark",
            @"ccbMusicAlbumBeatScaleEnabled":@"videofx", @"ccbMusicAlbumBeatScaleStrength":@"size",
            @"ccbMusicRhythmParticlesEnabled":@"brightness", @"ccbMusicRhythmBarStyle":@"cellular",
            @"ccbMusicMysticGain101":@"volume", @"ccbMusicOrbitSeconds":@"timer",
            @"ccbMusicOrbitReverse":@"rotation", @"ccbMusicRhythmParticleMode":@"layout23",
            @"ccbMusicRhythmParticleGradientStartColor":@"backgroundsounds",
            @"ccbMusicRhythmParticleGradientEndColor":@"nightshift",
            @"ccbMusicRhythmParticleCount":@"grid", @"ccbMusicRhythmParticleAlpha":@"musicbg",
            @"ccbMusicArtworkMaskEnabled":@"shield", @"ccbMusicArtworkMaskMode":@"focus",
            @"ccbMusicCover94":@"album", @"ccbMusicArtworkMaskMaterial":@"mirror",
            @"ccbMusicRotateArtwork":@"shazam", @"ccbMusicRotationSpeed":@"stopwatch",
            @"ccbMusicArtworkCornerEnabled":@"qr", @"ccbMusicArtworkCornerRadius":@"offset",
            // MusicSpectrum
            @"ccbMusicSpectrumEnabled":@"spectrum", @"ccbMusicSpectrumEffect":@"videofx",
            @"ccbMusicSpectrumPreset":@"reset", @"ccbMusicSpectrumMode":@"choice",
            @"ccbMusicSpectrumColor":@"color", @"ccbMusicSpectrumGradientStartColor":@"gradient",
            @"ccbMusicSpectrumGradientEndColor":@"glow", @"ccbMusicSpectrumAlpha":@"spark",
            @"ccbMusicProgressColorEnabled":@"progress", @"ccbMusicProgressColorMode":@"layout21",
            @"ccbMusicProgressGradientStartColor":@"brightness",
            @"ccbMusicProgressGradientEndColor":@"nightshift",
            @"ccbMusicProgressThumbEnabled":@"toggle", @"ccbMusicProgressThumbMode":@"grid",
            @"ccbMusicProgressThumbColor":@"musicbg", @"ccbMusicProgressThumbSize":@"size",
            @"ccbMusicProgressThumbParticlesEnabled":@"backgroundsounds",
            @"ccbMusicProgressThumbParticleMode":@"layout23",
            @"ccbMusicProgressThumbParticleGradientStartColor":@"radius",
            @"ccbMusicProgressThumbParticleGradientEndColor":@"shield",
            @"ccbMusicProgressThumbParticleColor":@"album",
            // MusicInfo
            @"ccbMusicShowLyrics":@"lyrics", @"ccbMusicSongInfoMarqueeEnabled":@"offset",
            @"ccbMusicSongLyricsSwapEnabled":@"rotation", @"ccbMusicLyricsTextColorEnabled":@"color",
            @"ccbMusicLyricsTextColorMode":@"text", @"ccbMusicLyricsGradientStartColor":@"gradient",
            @"ccbMusicLyricsGradientEndColor":@"glow",
        };
    });
    if (exact[key]) return exact[key];

    // 细分颜色 / 位移 / 渐变 / 素材等常见设置类型
    static NSArray *rules;
    static dispatch_once_t onceRules;
    dispatch_once(&onceRules, ^{
        rules=@[
            @[@"gradient", @[@"GradientStart",@"GradientEnd",@"Gradient"]],
            @[@"offset",   @[@"OffsetX",@"OffsetY",@"Dịch ngang",@"Dịch dọc"]],
            @[@"spark",    @[@"Particle",@"Hạt",@"Glow",@"发光",@"粒子"]],
            @[@"reset",    @[@"reset",@"Reset",@"重置",@"清除",@"恢复默认"]],
            @[@"shield",   @[@"ccbMountlessEnabled",@"免挂载"]],
            @[@"folder",   @[@"folder",@"文件夹",@"主题目录"]],
            @[@"radius",   @[@"Radius",@"圆角",@"Bo góc"]],
            @[@"rotation", @[@"Rotate",@"Rotation",@"Xoay",@"旋转"]],
            @[@"spectrum", @[@"Spectrum",@"频谱",@"律动",@"Rhythm",@"Nhịp"]],
            @[@"lyrics",   @[@"Lyrics",@"歌词"]],
            @[@"progress", @[@"Progress",@"进度",@"Thanh tua"]],
            @[@"album",    @[@"Album",@"Artwork",@"Cover",@"封面",@"专辑",@"Bìa"]],
            @[@"slider",   @[@"Slider",@"滑块"]],
            @[@"color",    @[@"Color",@"Màu",@"颜色"]],
            @[@"text",     @[@"Text",@"文字",@"名称",@"Tên"]],
            @[@"size",     @[@"Size",@"Scale",@"Width",@"Strength",@"Alpha",@"Font",
                             @"Spacing",@"Length",@"Thickness",@"Count",@"Speed",
                             @"尺寸",@"大小",@"缩放",@"偏移",@"粗细",@"宽度"]],
            @[@"choice",   @[@"Choice",@"Mode",@"Kiểu",@"样式",@"模式"]],
        ];
    });
    for (NSArray *rule in rules) {
        for (NSString *needle in rule[1]) {
            if ([hay containsString:needle]) return rule[0];
        }
    }
    static NSDictionary *kinds;
    static dispatch_once_t onceKinds;
    dispatch_once(&onceKinds, ^{
        kinds=@{
            @"color":@"color", @"number":@"size", @"musicRange":@"size",
            @"stepper":@"size", @"size":@"size", @"choice":@"choice",
            @"glowChoices":@"spark", @"action":@"reset", @"text":@"text",
            @"video":@"video", @"musicBackground":@"musicbg", @"moduleGIF":@"gif",
            @"theme":@"theme", @"cover94":@"album", @"albumMask":@"album",
            @"musicBarStyle":@"spectrum", @"stackSlot":@"layout23", @"grid":@"grid",
            @"toggle":@"toggle", @"page":@"grid",
        };
    });
    return kinds[kind] ?: @"toggle";
}

static NSInteger CCPIconVariant(NSDictionary *row) {
    NSString *key=row[@"key"] ?: @"";
    if ([key hasPrefix:@"ccbVideo"] && [key hasSuffix:@"Asset"]) return 2;
    if ([key hasPrefix:@"ccbModuleGIF"] && [key hasSuffix:@"RightEnabled"]) return 1;
    return 0;
}

UIImage *CCPIconForRow(NSDictionary *row) {
    return CCPIconBadged(CCPIconNameForRow(row), CCPIconVariant(row));
}
