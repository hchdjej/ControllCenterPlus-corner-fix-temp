#pragma once
#include <stdbool.h>
#include <string.h>
#include <math.h>
#include "Geometry.h"

// Known names provide Vietnamese labels, legacy aliases and an offline
// fallback. New selections can also use any exact Apple module identifier.
// The first three entries define the initial order on a new install.
typedef struct {
    const char *bundle;
    const char *title;
} CCPStackItem;
static const CCPStackItem CCPStackItems[] = {
    {"LowPowerModule", "Nguồn điện thấp"},
    {"OrientationLockModule", "Khóa xoay"},
    {"AppearanceModule", "Chế độ tối"},
    {"ShazamModule", "Nhận dạng nhạc"},
    {"FlashlightModule", "Đèn pin"},
    {"SpokenNotificationsModule", "Đọc thông báo"},
    {"MuteModule", "Chế độ im lặng"},
    {"NightShiftModule", "Night Shift"},
    {"CalculatorModule", "Máy tính"},
    {"CameraModule", "Camera"},
    {"AlarmModule", "Báo thức"},
    {"TimerModule", "Hẹn giờ"},
    {"StopwatchModule", "Bấm giờ"},
    {"MagnifierModule", "Kính lúp"},
    {"VoiceMemosModule", "Ghi âm"},
    {"NotesModule", "Ghi chú"},
    {"ReplayKitModule", "Ghi màn hình"},
    {"airplaymirroring", "Phản chiếu màn hình"},
    {"WalletModule", "Ví"},
    {"HomeModule", "Nhà"},
    {"AccessibilityShorcutsModule", "Phím tắt trợ năng"},
    {"TextSizeModule", "Cỡ chữ"},
    {"GuidedAccessModule", "Truy cập được hướng dẫn (cũ)"},
    {"TVRemoteModule", "Điều khiển Apple TV"},
    {"HearingAidsModule", "Thính giác"},
    {"AccessibilityGuidedAccessControlCenterModule", "Truy cập được hướng dẫn"},
    {"TranslateModule", "Dịch thuật"},
    {"SafariModule", "Safari"}
};
enum { CCPStackRows=3, CCPStackCount=sizeof(CCPStackItems)/sizeof(CCPStackItems[0]) };
typedef struct { int item[CCPStackRows]; } CCPStackOrder;
static inline int CCPStackIndex(const char *bundle) {
    if (bundle) for (int i=0;i<CCPStackCount;i++)
        if (!strcmp(bundle,CCPStackItems[i].bundle)) return i;
    return -1;
}
static inline int CCPStackPosition(CCPStackOrder order,int item) {
    for (int row=0;row<CCPStackRows;row++) if (order.item[row]==item) return row;
    return -1;
}
static inline CCPStackOrder CCPStackNormalize(CCPStackOrder order) {
    bool seen[CCPStackCount]={false};
    for (int row=0;row<CCPStackRows;row++) {
        int item=order.item[row];
        if (item<0 || item>=CCPStackCount || seen[item]) order.item[row]=-1;
        else seen[item]=true;
    }
    for (int row=0;row<CCPStackRows;row++) {
        if (order.item[row]>=0) continue;
        int item=seen[row]?0:row;
        while (seen[item]) item++;
        order.item[row]=item;
        seen[item]=true;
    }
    return order;
}
static inline CCPStackOrder CCPStackChoose(CCPStackOrder order,int row,int item) {
    order=CCPStackNormalize(order);
    if (row<0 || row>=CCPStackRows || item<0 || item>=CCPStackCount) return order;
    int other=CCPStackPosition(order,item);
    if (other>=0) order.item[other]=order.item[row];
    order.item[row]=item;
    return order;
}
static inline CCRect CCPStackFrame(double width,double height,int row,double scale) {
    if (row<0 || row>=CCPStackRows || !isfinite(width) || !isfinite(height) ||
        width<=0 || height<=0 || !isfinite(scale) || scale<=0) return (CCRect){0};
    double y=row?round(height*row*scale/CCPStackRows)/scale:0;
    double end=row==CCPStackRows-1?height:round(height*(row+1)*scale/CCPStackRows)/scale;
    return (CCRect){0,y,width,end-y};
}
static inline bool CCPStackEnabled(bool master,bool enabled) { return master && enabled; }
