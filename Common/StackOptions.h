#pragma once
#import "CCPrefs.h"
#import "StackIdentity.h"
#define CCPStackIdentifier @"com.saoqiang.controllcenter.stack"
#define CCPStackToggle @"ccbStackEnabled"
static inline NSString *CCPStackKey(int row) {
    return @[@"ccbStackRow1",@"ccbStackRow2",@"ccbStackRow3"][row];
}
static inline BOOL CCPValidSystemID(id value) {
    if (![value isKindOfClass:NSString.class] || [value length]>255) return NO;
    const char *s=[value UTF8String];
    return CCPAppleID(s) && strlen(s)==[value length];
}
static inline NSString *CCPStackFallback(int item) {
    return @(CCPStackItems[item].bundle);
}
static inline NSArray<NSString *> *CCPStackRead(NSDictionary *options) {
    NSMutableArray *rows=[@[@"",@"",@""] mutableCopy];
    for (int row=0;row<3;row++) {
        NSString *v=options[CCPStackKey(row)];
        if (![v isKindOfClass:NSString.class] || [rows containsObject:v]) continue;
        int index=CCPStackIndex(v.UTF8String);
        if (CCPValidSystemID(v) || (index>=0 && [v isEqual:CCPStackFallback(index)])) rows[row]=v;
    }
    for (int row=0;row<3;row++) {
        if ([rows[row] length]) continue;
        int item=row;
        if ([rows containsObject:CCPStackFallback(item)]) {
            item=0;
            while ([rows containsObject:CCPStackFallback(item)]) item++;
        }
        rows[row]=CCPStackFallback(item);
    }
    return [rows copy];
}
static inline BOOL CCPStackIsOn(NSDictionary *options) {
    return CCPStackEnabled([options[CCMaster] boolValue],[options[CCPStackToggle] boolValue]);
}

static inline BOOL CCPStackSelectionChanged(NSDictionary *before, NSDictionary *after) {
    BOOL on=CCPStackIsOn(after);
    if (CCPStackIsOn(before)!=on) return YES;
    if (!on) return NO;
    for (int row=0;row<CCPStackRows;row++) {
        NSString *key=CCPStackKey(row);
        if (before[key]!=after[key] && ![before[key] isEqual:after[key]]) return YES;
    }
    return NO;
}
