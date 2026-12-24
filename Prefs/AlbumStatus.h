#import "Language84.h"
#import "../Common/CCPMVisualHealth77.h"
#import "../Common/CCPMHealth78.h"
#pragma once
#import "../Audio/FMSignalReport.h"

// Settings reads only the last status code. No PCM, title, app or file.
static inline NSString *CCPMReadStatus(const char *key) {
    if (UIAccessibilityIsReduceMotionEnabled())
        return CCText84(@"Giảm chuyển động đang bật. iOS sẽ giữ vòng tĩnh và ẩn hạt.");
    int token=-1;
    uint64_t word=0;
    if (!FMEnsureStatus(&token,key)) return CCText84(@"Chưa mở được kênh kiểm tra tín hiệu.");
    int error=notify_get_state(token,&word);
    notify_cancel(token);
    if (error!=NOTIFY_STATUS_OK) return CCText84(@"Chưa đọc được kết quả kiểm tra tín hiệu.");
    uint64_t now=(clock_gettime_nsec_np(CLOCK_UPTIME_RAW)+500000)/1000000;
    enum FMSignalState state=FMDecodeReport(now,word);
    if (state==FMNoTest && !strcmp(key,FMCaptureReportName)) return nil;
    switch (state) {
        case FMLocalWaveLive: return CCText84(@"Đã nhận dạng sóng trực tiếp trong Music Plus.");
        case FMLocalPending: return CCText84(@"Nguồn chính chưa gửi phổ. Đã mở nguồn trực tiếp, đang chờ mẫu âm mới.");
        case FMUnavailable: return CCText84(@"Chưa nhận được phổ từ iOS. Music Plus tự kiểm tra lại khi ô nhạc đang mở.");
        case FMHealthy: return CCText84(@"Đã nhận phổ âm thanh từ bộ trộn.");
        case FMRingOnly: return CCText84(@"Đang lấy cột phổ từ 72 dải âm của vòng bìa.");
        case FMRecovered: return CCText84(@"Đã nhận lại phổ âm thanh sau khi ngắt.");
        case FMWaveformStatic: return CCText84(@"Các dải âm chưa thay đổi. Music Plus đang kiểm tra nguồn khác.");
        case FMWaveformLive: return CCText84(@"Đã nhận phổ âm thanh từ MediaRemoteUI.");
        case FMTaggedTempo: return CCText84(@"Kết quả từ phiên bản cũ. Hãy mở lại Music Plus để kiểm tra phổ âm trực tiếp.");
        case FMNoReply: return CCText84(@"Tiến trình âm thanh chưa phản hồi. Music Plus tự kiểm tra nguồn thay thế khi đang phát.");
        case FMReading: return CCText84(@"Phiên vừa rồi quá ngắn. Mở MusicPlus trong lúc phát nhạc ít nhất 5 giây.");
        case FMSilent: return CCText84(@"Có dữ liệu nhưng mức âm đang bằng 0. Hãy thử đoạn có tiếng.");
        case FMDropped: return CCText84(@"Tín hiệu đã ngắt. Thử phát lại qua loa của iPhone.");
        case FMMixerWaiting: case FMMixerNoHandler: return CCText84(@"Bộ trộn chưa gửi âm thanh sau khi mở MusicPlus.");
        case FMMixerCallback: return CCText84(@"Chưa có âm thanh ở đầu ra của bộ trộn.");
        case FMMixerOutput: return CCText84(@"Chưa gặp bộ trộn phù hợp. Thử đổi từ Bluetooth sang loa iPhone.");
        case FMMixerMatched: return CCText84(@"Bộ trộn dùng định dạng âm thanh chưa hỗ trợ.");
        case FMMixerFormat: return CCText84(@"Đã đọc định dạng nhưng chưa có khung âm thanh hợp lệ.");
        case FMMixerLevel: return CCText84(@"Đã phân tích âm thanh nhưng chưa gửi được kết quả.");
        case FMMixerWriteError: case FMChannelError: return CCText84(@"Không truyền được mức âm qua kênh thông báo.");
        case FMMixerWritten: return CCText84(@"Bộ trộn đã gửi phổ nhưng MusicPlus chưa đọc được.");
        case FMMixerMissing: case FMNoFrames: return CCText84(@"Tiến trình đã trả lời nhưng chưa có phổ âm thanh.");
        default: return CCText84(@"Chưa có kết quả trong 5 phút qua. Bật phổ âm, phát nhạc và mở ô MusicPlus trong 5 giây.");
    }
}
static inline NSString *CCPMDrawingText(unsigned mode) {
    int token=-1;uint64_t word=0;
    if (!FMEnsureStatus(&token,CCPMDrawName(mode)))return nil;
    int error=notify_get_state(token,&word);notify_cancel(token);
    uint64_t now=(clock_gettime_nsec_np(CLOCK_UPTIME_RAW)+500000)/1000000;
    unsigned enabled=(word>>3)&7,drawn=word&7;
    if (error!=NOTIFY_STATUS_OK || !enabled || !FMWithin(now,word>>8,300000)) return nil;
    NSMutableArray *parts=[NSMutableArray array];
    for (unsigned j=0;j<3;j++) if (enabled&(1u<<j)) {
        NSString *item=(@[CCText84(@"Vòng"),CCText84(@"Hạt"),CCText84(@"Phổ")])[j];
        [parts addObject:[NSString stringWithFormat:@"%@ %@",item,drawn&(1u<<j)?@"✓":@"–"]];
    }
    NSString *title=(@[CCText84(@"Thu gọn"),CCText84(@"Mở rộng"),CCText84(@"Quay · Thu gọn"),CCText84(@"Quay · Mở rộng")])[mode];
    NSString *line=[NSString stringWithFormat:@"%@ · %@",title,[parts componentsJoinedByString:@"  "]];
    int detail=-1;
    if (mode<2 || !FMEnsureStatus(&detail,CCPMHealthName78(mode)))return line;
    uint64_t h=0;
    int rc=notify_get_state(detail,&h);notify_cancel(detail);
    if (rc!=NOTIFY_STATUS_OK || !h || (h>>24)!=(word>>8)) return line;
    unsigned last=h&7,hz=(h>>3)&127,gap=(h>>10)&16383;
    if (last>4) return line;
    NSString *source=(@[CCText84(@"Chưa có phổ"),CCText84(@"Bộ trộn"),@"MediaRemoteUI",CCText84(@"Dạng sóng trực tiếp"),CCText84(@"FFT trực tiếp")])[last];
    NSString *rate=hz?[NSString stringWithFormat:CCText84(@" · %u mẫu âm thanh mới/giây"),hz]:@"";
    NSString *missing=gap?[NSString stringWithFormat:CCText84(@" · %.1f giây không có phổ khác 0"),gap*.1]:@"";
    return [line stringByAppendingFormat:@"\n%@%@%@%@",last?CCText84(@"Nguồn gần nhất · "):@"",source,rate,missing];
}
static inline NSString *CCPMStatusText(void) {
    NSString *normal=CCPMReadStatus(FMReportName);
    if (UIAccessibilityIsReduceMotionEnabled())return normal;
    NSString *capture=CCPMReadStatus(FMCaptureReportName);
    NSMutableArray *lines=[NSMutableArray arrayWithObject:normal];
    if (capture.length) [lines addObject:[CCText84(@"Khi quay màn hình · ") stringByAppendingString:capture]];
    NSUInteger before=lines.count;
    for (unsigned i=0;i<4;i++) {
        NSString *line=CCPMDrawingText(i);
        if (line.length) [lines addObject:line];
    }
    if (lines.count>before) [lines addObject:CCText84(@"✓ Đã cập nhật lớp vẽ trong 0,6 giây cuối. Dấu – là chưa ghi nhận cập nhật.")];
    return [lines componentsJoinedByString:@"\n"];
}
static inline NSString *CCPMAlbumFooter(NSDictionary *p) {
    if (![p[CCMaster] boolValue]) return nil;
    BOOL particles=[p[@"ccbMusicRhythmParticlesEnabled"] boolValue];
    BOOL empty=particles && p[@"ccbMusicRhythmParticleCount"] && ![p[@"ccbMusicRhythmParticleCount"] integerValue];
    if (!particles && ![p[@"ccbMusicRhythmRingEnabled"] boolValue] && ![p[@"ccbMusicAlbumBeatScaleEnabled"] boolValue]) return nil;
    return [NSString stringWithFormat:CCText84(@"%@Tín hiệu gần nhất · %@"),empty?CCText84(@"Số hạt đang là 0. Chọn từ 1 đến 50 để thấy hạt.\n"):@"",CCPMStatusText()];
}
