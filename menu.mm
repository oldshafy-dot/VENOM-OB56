#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#include "PanelIdentity.h"
#include "RequireESP/Runtime.h"
#import "menu.h"
#import "icons.h"
#import "fonts.h"
#import <dlfcn.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import "load/load.h"
#import "load/globals.h"
#import "load/imguiload.h"
#import "AppLanguageBridge.h"
#import "Obfuscate.h"
#import "load/StreamerModeProtect.h"
#import <CommonCrypto/CommonCryptor.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

static _m1Bf03WvGkXe *gMenuController = nil;
static int selectedColorIndex = 0;
static int selectedPresetIndex = 2;
static UIColor *strongColor = nil;
static NSArray<UIColor *> *colorValues = nil;
UIColor *panelAccentColor = nil;

static UIImage *iconAimbot = nil;
static UIImage *iconEye = nil;
static UIImage *iconMisc = nil;
static UIImage *iconWeapon = nil;
static UIImage *iconSettings = nil;
static UIImage *iconAccount = nil;
static UIImage *iconVersion = nil;
static UIImage *iconCheck = nil;
static UIImage *iconWarning = nil;
static UIImage *iconSave = nil;
static UIImage *iconRestore = nil;
static UIImage *arrowDown = nil;

static UIFont *fontRegular = nil;
static UIFont *fontSemiBold = nil;

bool StreamerMode = false;
bool norecoil = false;
bool forceHighFPS = false;
bool resetguest = false;
bool swapweapon = false;
bool infiniteAmmo = false;
bool allowShootWhileMoving = false;
bool fastReload = false;

typedef NS_ENUM(NSUInteger, MenuTab) {
    MenuTabAimbot = 0,
    MenuTabVisuals = 1,
    MenuTabUtilities = 2,
    MenuTabAppearance = 3,
    MenuTabAccount = 4
};

#pragma mark - Theme helpers

static UIColor *ACRGB(CGFloat r, CGFloat g, CGFloat b, CGFloat a) {
    return [UIColor colorWithRed:r / 255.0 green:g / 255.0 blue:b / 255.0 alpha:a];
}

static UIColor *ACAccent(void) {
    return panelAccentColor ?: ACRGB(139, 92, 246, 1.0);
}

static UIColor *ACPanelBg(void)     { return ACRGB(8, 9, 18, 0.95); }
static UIColor *ACSidebarBg(void)   { return ACRGB(11, 12, 24, 0.97); }
static UIColor *ACCardBg(void)      { return ACRGB(21, 23, 42, 0.94); }
static UIColor *ACCardBorder(void)  { return ACRGB(255, 255, 255, 0.07); }
static UIColor *ACTextPrimary(void) { return ACRGB(244, 245, 255, 1.0); }
static UIColor *ACTextSecond(void)  { return ACRGB(142, 147, 175, 1.0); }
static UIColor *ACTextMuted(void)   { return ACRGB(100, 105, 134, 1.0); }
static UIColor *ACSurfaceDeep(void) { return ACRGB(27, 30, 54, 0.96); }
static UIColor *ACDanger(void)      { return ACRGB(240, 74, 86, 1.0); }
static UIColor *ACSuccess(void)     { return ACRGB(52, 211, 153, 1.0); }
static UIColor *ACWarning(void)     { return ACRGB(251, 176, 64, 1.0); }

static UIFont *ACFont(CGFloat size, UIFontWeight weight) {
    BOOL semibold = (weight == UIFontWeightSemibold || weight == UIFontWeightBold);
    UIFont *custom = [UIFont fontWithName:(semibold ? @"Inter-SemiBold" : @"Inter-Regular") size:size];
    if (custom) return custom;
    return [UIFont systemFontOfSize:size weight:weight];
}

static void ACStyleCard(UIView *view, CGFloat radius) {
    view.backgroundColor = ACCardBg();
    view.layer.cornerRadius = radius;
    view.layer.cornerCurve = kCACornerCurveContinuous;
    view.layer.borderWidth = 1.0;
    view.layer.borderColor = ACCardBorder().CGColor;
    view.clipsToBounds = YES;
}

static UILabel *ACLabel(NSString *text, UIFont *font, UIColor *color) {
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectZero];
    lbl.text = text ? LocalizedStringObjC(text) : nil;
    lbl.font = font;
    lbl.textColor = color;
    lbl.backgroundColor = UIColor.clearColor;
    return lbl;
}

static UILabel *ACSectionLabel(NSString *text) {
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectZero];
    lbl.attributedText = [[NSAttributedString alloc] initWithString:text attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:9.0 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: ACRGB(118, 124, 155, 1.0),
        NSKernAttributeName: @(1.1)
    }];
    [lbl sizeToFit];
    return lbl;
}

static UIView *ACInfoCard(CGFloat x, CGFloat y, CGFloat width, NSString *heading, NSString *sub, UIColor *dotColor) {
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(x, y, width, 44)];
    ACStyleCard(card, 11);
    UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(12, 19, 6, 6)];
    dot.backgroundColor = dotColor ?: ACTextMuted();
    dot.layer.cornerRadius = 3;
    [card addSubview:dot];
    UILabel *h = ACLabel(heading, ACFont(11.5, UIFontWeightSemibold), ACTextPrimary());
    h.frame = CGRectMake(26, 6, width - 36, 14);
    [card addSubview:h];
    UILabel *s = ACLabel(sub, ACFont(8.5, UIFontWeightRegular), ACTextSecond());
    s.frame = CGRectMake(26, 21, width - 36, 14);
    [card addSubview:s];
    return card;
}

static void ACApplyPreset(int index) {
    if (index == 0) {
        AimbotFOV = 120.0f;
        AimDis = 250.0f;
        AimSpeed = 0.35f;
        AimTarget = 0;
        AimMode = 1;
        AimWhen = 1;
        selectedPresetIndex = 0;
    } else if (index == 1) {
        AimbotFOV = 180.0f;
        AimDis = 400.0f;
        AimSpeed = 0.55f;
        AimTarget = 0;
        AimMode = 0;
        AimWhen = 0;
        selectedPresetIndex = 1;
    } else {
        AimbotFOV = 60.0f;
        AimDis = 150.0f;
        AimSpeed = 0.25f;
        AimTarget = 0;
        AimMode = 1;
        AimWhen = 1;
        selectedPresetIndex = 2;
    }
}

static void ACInitColors(void) {
    if (colorValues) return;
    colorValues = @[
        ACRGB(139, 92, 246, 1.0),   // Purple (AIMCORE default)
        ACRGB(255, 77, 77, 1.0),    // Red
        ACRGB(77, 255, 255, 1.0),   // Cyan
        ACRGB(51, 102, 255, 1.0),   // Dark Blue
        ACRGB(255, 255, 102, 1.0),  // Yellow
        ACRGB(77, 255, 77, 1.0),    // Green
        ACRGB(255, 153, 51, 1.0),   // Orange
        ACRGB(255, 102, 179, 1.0),  // Pink
        ACRGB(51, 204, 204, 1.0),   // Teal
        ACRGB(128, 102, 230, 1.0),  // Indigo
        ACRGB(204, 255, 51, 1.0),   // Lime
        ACRGB(153, 102, 51, 1.0),   // Brown
        ACRGB(135, 207, 250, 1.0),  // Sky Blue
        ACRGB(255, 140, 181, 1.0),  // Rose
        ACRGB(230, 230, 250, 1.0),  // Lavender
        ACRGB(189, 255, 199, 1.0),  // Mint
        ACRGB(255, 128, 79, 1.0),   // Coral
        ACRGB(64, 224, 209, 1.0),   // Turquoise
        ACRGB(255, 214, 0, 1.0),    // Gold
        ACRGB(191, 191, 191, 1.0),  // Silver
        ACRGB(0, 255, 0, 1.0),      // Neon Green
        ACRGB(255, 20, 148, 1.0),   // Neon Pink
        ACRGB(102, 0, 153, 1.0),    // Deep Purple
        ACRGB(219, 20, 61, 1.0),    // Crimson
        ACRGB(0, 102, 255, 1.0),    // Electric Blue
        ACRGB(255, 94, 0, 1.0)      // Sunset Orange
    ];
}

static void ACCloseComboBoxes(UIView *rootView) {
    for (UIView *sub in rootView.subviews) {
        if (sub.tag == 100000) {
            [sub removeFromSuperview];
        }
    }
}

#pragma mark - Passthrough overlay for dropdowns

@interface _a9DkPq7LsTv0 : UIView
@property (nonatomic, strong) NSArray<UIView *> *passthroughExclusions;
@end

@implementation _a9DkPq7LsTv0
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    for (UIView *view in self.passthroughExclusions) {
        if (view && [view window]) {
            CGPoint pointInView = [self convertPoint:point toView:view];
            if ([view pointInside:pointInView withEvent:event]) {
                return NO;
            }
        }
    }
    return [super pointInside:point withEvent:event];
}
@end

#pragma mark - Controller extension

@interface _m1Bf03WvGkXe ()
- (void)buildSidebar;
- (void)updateContentView;
- (int)aimcoreActiveCount;
- (void)aimcoreUpdateActiveCount;
- (UIView *)makeActiveChipWithCount:(int)count;
- (UIScrollView *)makePageScrollIn:(UIView *)parent contentWidth:(CGFloat)contentW;
- (void)addToggleCardTo:(UIView *)parent atX:(CGFloat)x topY:(CGFloat)y width:(CGFloat)cardW heading:(NSString *)heading sub:(NSString *)sub flag:(BOOL *)flag;
- (void)addSliderCardTo:(UIView *)parent atX:(CGFloat)x topY:(CGFloat)y width:(CGFloat)cardW heading:(NSString *)heading valueRef:(float *)valueRef lo:(float)lo hi:(float)hi format:(NSString *(^)(float))format onChange:(void (^)(float))onChange;
- (void)addSegmentCardTo:(UIView *)parent atX:(CGFloat)x topY:(CGFloat)y width:(CGFloat)cardW heading:(NSString *)heading options:(NSArray<NSString *> *)options selected:(int *)selected onChange:(void (^)(int))onChange;
- (void)addActionButtonTo:(UIView *)parent atX:(CGFloat)x topY:(CGFloat)y width:(CGFloat)buttonW heading:(NSString *)heading icon:(UIImage *)icon action:(void (^)(void))action;
- (void)addComboBoxTo:(UIView *)parent topY:(CGFloat)posY heading:(NSString *)heading options:(NSArray<NSString *> *)options selected:(int *)selectedIndex onChange:(void (^)(int))onChange;
- (void)acBuildSidebarItemWithTitle:(NSString *)heading icon:(UIImage *)icon badge:(NSString *)badge index:(NSInteger)index frame:(CGRect)frame compact:(BOOL)compact font:(UIFont *)itemFont;
- (void)buildAimbotPageInto:(UIView *)parent width:(CGFloat)contentW;
- (void)buildVisualsPageInto:(UIView *)parent width:(CGFloat)contentW;
- (void)buildUtilitiesPageInto:(UIView *)parent width:(CGFloat)contentW;
- (void)buildAppearancePageInto:(UIView *)parent width:(CGFloat)contentW;
- (void)buildAccountPageInto:(UIView *)parent width:(CGFloat)contentW;
@end

#pragma mark - Implementation

@implementation _m1Bf03WvGkXe {
    UIView *sidebarView;
    UIView *contentView;
    UIView *pageHost;
    UIView *headerView;
    MenuTab currentTab;
    CGPoint initialTouchPoint;
    float menuAlpha;
    CGFloat sidebarWidth;
    CGFloat menuWidth;
    CGFloat menuHeight;
}

#define LOAD_BOOL(v) { \
    NSString *k = [NSString stringWithUTF8String:ENCRYPT_CSTR(#v)]; \
    if ([defaults objectForKey:k]) v = [defaults boolForKey:k]; \
}

__attribute__((always_inline)) NSString *EncryptedSettingsPath() {
    const char *pathCstr = oxorany("Library/Preferences/.ff5656_ob56preferences");
    return [NSHomeDirectory() stringByAppendingPathComponent:[NSString stringWithUTF8String:pathCstr]];
}

__attribute__((always_inline)) NSData *AESKeyData() {
    const char *keyCstr = oxorany("Xv3Z!q2@7bNh#R94kLmQpT0cYwAzEfGu");
    return [NSData dataWithBytes:keyCstr length:strlen(keyCstr)];
}

__attribute__((always_inline)) NSData *AESIVData() {
    const char *ivCstr = oxorany("v8Tn#m5GzAqX2LpW");
    return [NSData dataWithBytes:ivCstr length:strlen(ivCstr)];
}

NSData *aesEncrypt(NSData *data, NSData *key, NSData *iv) {
    size_t outLength;
    NSMutableData *cipherData = [NSMutableData dataWithLength:data.length + kCCBlockSizeAES128];
    CCCryptorStatus result = CCCrypt(kCCEncrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding,
                                     key.bytes, key.length, iv.bytes,
                                     data.bytes, data.length,
                                     cipherData.mutableBytes, cipherData.length, &outLength);
    if (result == kCCSuccess) {
        cipherData.length = outLength;
        return cipherData;
    }
    return nil;
}

NSData *aesDecrypt(NSData *data, NSData *key, NSData *iv) {
    size_t outLength;
    NSMutableData *decryptedData = [NSMutableData dataWithLength:data.length];
    CCCryptorStatus result = CCCrypt(kCCDecrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding,
                                     key.bytes, key.length, iv.bytes,
                                     data.bytes, data.length,
                                     decryptedData.mutableBytes, decryptedData.length, &outLength);
    if (result == kCCSuccess) {
        decryptedData.length = outLength;
        return decryptedData;
    }
    return nil;
}

- (void)saveSettings {
    NSDictionary<NSString *, id> *dict = @{
        @(oxorany("saved_language")): @(currentLanguage),
        @(oxorany("ESPEnable")): @(ESPEnable),
        @(oxorany("ESPLine")): @(ESPLine),
        @(oxorany("ESPBox")): @(ESPBox),
        @(oxorany("ESP2DBox")): @(ESP2DBox),
        @(oxorany("ESP3DBox")): @(ESP3DBox),
        @(oxorany("ESP3DBox2")): @(ESP3DBox2),
        @(oxorany("ESPCount")): @(ESPCount),
        @(oxorany("ESPArrow")): @(ESPArrow),
        @(oxorany("ESPArrow2")): @(ESPArrow2),
        @(oxorany("ESPHealth")): @(ESPHealth),
        @(oxorany("ESPHealth2")): @(ESPHealth2),
        @(oxorany("ESPName")): @(ESPName),
        @(oxorany("ESPOutline")): @(ESPOutline),
        @(oxorany("ESPDistance")): @(ESPDistance),
        @(oxorany("ESPDistance2")): @(ESPDistance2),
        @(oxorany("RS")): @(RS),
        @(oxorany("ESPSkeleton")): @(ESPSkeleton),
        @(oxorany("StreamerMode")): @(StreamerMode),
        @(oxorany("Aimbot")): @(Aimbot),
        @(oxorany("SilentAim")): @(SilentAim),
        @(oxorany("IgnoreBots")): @(IgnoreBots),
        @(oxorany("IgnoreKnocked")): @(IgnoreKnocked),
        @(oxorany("OnlyVisibleEnemies")): @(OnlyVisibleEnemies),
        @(oxorany("norecoil")): @(norecoil),
        @(oxorany("forceHighFPS")): @(forceHighFPS),
        @(oxorany("resetguest")): @(resetguest),
        @(oxorany("swapweapon")): @(swapweapon),
        @(oxorany("fastReload")): @(fastReload),
        @(oxorany("enableESP")): @(enableESP),
        @(oxorany("sliderDistanceValue")): @(sliderDistanceValue),
        @(oxorany("AimbotFOV")): @(AimbotFOV),
        @(oxorany("Fov")): @(Fov),
        @(oxorany("AimDis")): @(AimDis),
        @(oxorany("AimSpeed")): @(AimSpeed),
        @(oxorany("AimCheck")): @(AimCheck),
        @(oxorany("AimType")): @(AimType),
        @(oxorany("AimWhen")): @(AimWhen),
        @(oxorany("AimMode")): @(AimMode),
        @(oxorany("AimTarget")): @(AimTarget),
        @(oxorany("menuAlpha")): @(menuAlpha),
        @(oxorany("selectedColorIndex")): @(selectedColorIndex),
        @(oxorany("selectedPresetIndex")): @(selectedPresetIndex)
    };

    NSData *plistData = [NSPropertyListSerialization dataWithPropertyList:dict format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
    NSData *encrypted = aesEncrypt(plistData, AESKeyData(), AESIVData());
    if (encrypted) {
        [encrypted writeToFile:EncryptedSettingsPath() atomically:YES];
    }
}

- (void)loadSettings {
    ACInitColors();
    NSData *data = [NSData dataWithContentsOfFile:EncryptedSettingsPath()];
    if (!data) {
        [self resetSettingsToDefaults];
        return;
    }

    NSData *decrypted = aesDecrypt(data, AESKeyData(), AESIVData());
    if (!decrypted) {
        [self resetSettingsToDefaults];
        return;
    }

    NSError *error = nil;
    NSDictionary *dict = [NSPropertyListSerialization propertyListWithData:decrypted
                                                                   options:NSPropertyListImmutable
                                                                    format:nil
                                                                     error:&error];
    if (![dict isKindOfClass:[NSDictionary class]] || error) {
        [self resetSettingsToDefaults];
        return;
    }

    currentLanguage = (AppLanguage)[dict[@(oxorany("saved_language"))] intValue];
    ESPEnable = [dict[@(oxorany("ESPEnable"))] boolValue];
    ESPLine = [dict[@(oxorany("ESPLine"))] boolValue];
    ESPBox = [dict[@(oxorany("ESPBox"))] boolValue];
    ESP2DBox = [dict[@(oxorany("ESP2DBox"))] boolValue];
    ESP3DBox = [dict[@(oxorany("ESP3DBox"))] boolValue];
    ESP3DBox2 = [dict[@(oxorany("ESP3DBox2"))] boolValue];
    ESPCount = [dict[@(oxorany("ESPCount"))] boolValue];
    ESPArrow = [dict[@(oxorany("ESPArrow"))] boolValue];
    ESPArrow2 = [dict[@(oxorany("ESPArrow2"))] boolValue];
    ESPHealth = [dict[@(oxorany("ESPHealth"))] boolValue];
    ESPHealth2 = [dict[@(oxorany("ESPHealth2"))] boolValue];
    ESPName = [dict[@(oxorany("ESPName"))] boolValue];
    ESPOutline = [dict[@(oxorany("ESPOutline"))] boolValue];
    ESPDistance = [dict[@(oxorany("ESPDistance"))] boolValue];
    ESPDistance2 = [dict[@(oxorany("ESPDistance2"))] boolValue];
    RS = [dict[@(oxorany("RS"))] boolValue];
    ESPSkeleton = [dict[@(oxorany("ESPSkeleton"))] boolValue];
    StreamerMode = [dict[@(oxorany("StreamerMode"))] boolValue];
    Aimbot = [dict[@(oxorany("Aimbot"))] boolValue];
    SilentAim = [dict[@(oxorany("SilentAim"))] boolValue];
    IgnoreBots = [dict[@(oxorany("IgnoreBots"))] boolValue];
    IgnoreKnocked = [dict[@(oxorany("IgnoreKnocked"))] boolValue];
    OnlyVisibleEnemies = [dict[@(oxorany("OnlyVisibleEnemies"))] boolValue];
    norecoil = [dict[@(oxorany("norecoil"))] boolValue];
    forceHighFPS = [dict[@(oxorany("forceHighFPS"))] boolValue];
    resetguest = [dict[@(oxorany("resetguest"))] boolValue];
    swapweapon = [dict[@(oxorany("swapweapon"))] boolValue];
    fastReload = [dict[@(oxorany("fastReload"))] boolValue];
    enableESP = [dict[@(oxorany("enableESP"))] boolValue];
    Fov = [dict[@(oxorany("Fov"))] boolValue];

    sliderDistanceValue = [dict[@(oxorany("sliderDistanceValue"))] floatValue];
    AimbotFOV = [dict[@(oxorany("AimbotFOV"))] floatValue];
    AimDis = [dict[@(oxorany("AimDis"))] floatValue];
    AimSpeed = [dict[@(oxorany("AimSpeed"))] floatValue];

    AimCheck = [dict[@(oxorany("AimCheck"))] intValue];
    AimType = [dict[@(oxorany("AimType"))] intValue];
    AimWhen = [dict[@(oxorany("AimWhen"))] intValue];
    AimMode = [dict[@(oxorany("AimMode"))] intValue];
    AimTarget = [dict[@(oxorany("AimTarget"))] intValue];
    selectedPresetIndex = [dict[@(oxorany("selectedPresetIndex"))] intValue];

    menuAlpha = [dict[@(oxorany("menuAlpha"))] floatValue];
    selectedColorIndex = [dict[@(oxorany("selectedColorIndex"))] intValue];

    if (AimbotFOV < 1.0f || AimbotFOV > 360.0f) AimbotFOV = 60.0f;
    if (AimDis < 10.0f || AimDis > 500.0f) AimDis = 150.0f;
    if (AimSpeed < 0.05f || AimSpeed > 1.0f) AimSpeed = 0.25f;
    if (AimTarget < 0 || AimTarget > 2) AimTarget = 0;
    if (AimWhen < 0 || AimWhen > 2) AimWhen = 1;
    if (AimMode < 0 || AimMode > 1) AimMode = 1;
    if (selectedPresetIndex < 0 || selectedPresetIndex > 2) selectedPresetIndex = 2;
    if (menuAlpha < 0.5f || menuAlpha > 1.0f) menuAlpha = 1.0f;

    if (!colorValues || selectedColorIndex < 0 || selectedColorIndex >= (int)colorValues.count) {
        selectedColorIndex = 0;
    }

    self.panelAccentColor = colorValues[selectedColorIndex];
    panelAccentColor = self.panelAccentColor;
    strongColor = self.panelAccentColor;
}

- (void)resetSettingsToDefaults {
    ACInitColors();
    currentLanguage = AppLanguageEnglish;
    menuAlpha = 1.0f;

    ESPEnable = false;
    ESPLine = false;
    ESPBox = false;
    ESP2DBox = false;
    ESP3DBox = false;
    ESP3DBox2 = false;
    ESPCount = false;
    ESPArrow = false;
    ESPArrow2 = false;
    ESPHealth = false;
    ESPHealth2 = false;
    ESPName = false;
    ESPOutline = false;
    ESPDistance = false;
    ESPDistance2 = false;
    RS = false;
    ESPSkeleton = false;
    StreamerMode = false;
    Fov = false;

    Aimbot = false;
    SilentAim = false;
    IgnoreBots = false;
    IgnoreKnocked = false;
    OnlyVisibleEnemies = false;

    norecoil = false;
    forceHighFPS = false;
    resetguest = false;
    swapweapon = false;
    enableESP = false;
    fastReload = false;

    sliderDistanceValue = 300.0f;
    AimbotFOV = 60.0f;
    AimDis = 150.0f;
    AimSpeed = 0.25f;

    AimCheck = 0;
    AimType = 0;
    AimWhen = 1;
    AimMode = 1;
    AimTarget = 0;
    selectedPresetIndex = 2;

    selectedColorIndex = 0;
    strongColor = colorValues[0];
    self.panelAccentColor = strongColor;
    panelAccentColor = self.panelAccentColor;

    const char *encPath = oxorany("Library/Preferences/.ff5656_ob56preferences");
    NSString *filePath = [NSHomeDirectory() stringByAppendingPathComponent:[NSString stringWithUTF8String:encPath]];
    NSFileManager *fm = [NSFileManager defaultManager];
    if ([fm fileExistsAtPath:filePath]) {
        NSError *error = nil;
        [fm removeItemAtPath:filePath error:&error];
    }

    [self saveSettings];
}

- (NSArray<NSString *> *)localizedColorNames {
    return @[
        LocalizedStringObjC(ENCRYPT_NS("Purple")),
        LocalizedStringObjC(ENCRYPT_NS("Red")),
        LocalizedStringObjC(ENCRYPT_NS("Cyan")),
        LocalizedStringObjC(ENCRYPT_NS("Dark Blue")),
        LocalizedStringObjC(ENCRYPT_NS("Yellow")),
        LocalizedStringObjC(ENCRYPT_NS("Green")),
        LocalizedStringObjC(ENCRYPT_NS("Orange")),
        LocalizedStringObjC(ENCRYPT_NS("Pink")),
        LocalizedStringObjC(ENCRYPT_NS("Teal")),
        LocalizedStringObjC(ENCRYPT_NS("Indigo")),
        LocalizedStringObjC(ENCRYPT_NS("Lime")),
        LocalizedStringObjC(ENCRYPT_NS("Brown")),
        LocalizedStringObjC(ENCRYPT_NS("Sky Blue")),
        LocalizedStringObjC(ENCRYPT_NS("Rose")),
        LocalizedStringObjC(ENCRYPT_NS("Lavender")),
        LocalizedStringObjC(ENCRYPT_NS("Mint")),
        LocalizedStringObjC(ENCRYPT_NS("Coral")),
        LocalizedStringObjC(ENCRYPT_NS("Turquoise")),
        LocalizedStringObjC(ENCRYPT_NS("Gold")),
        LocalizedStringObjC(ENCRYPT_NS("Silver")),
        LocalizedStringObjC(ENCRYPT_NS("Neon Green")),
        LocalizedStringObjC(ENCRYPT_NS("Neon Pink")),
        LocalizedStringObjC(ENCRYPT_NS("Deep Purple")),
        LocalizedStringObjC(ENCRYPT_NS("Crimson")),
        LocalizedStringObjC(ENCRYPT_NS("Electric Blue")),
        LocalizedStringObjC(ENCRYPT_NS("Sunset Orange"))
    ];
}

+ (instancetype)sharedInstance {
    static dispatch_once_t onceToken;
    static _m1Bf03WvGkXe *shared = nil;
    dispatch_once(&onceToken, ^{
        shared = [[self alloc] init];
    });
    return shared;
}

#pragma mark - Lifecycle

- (void)viewDidLoad {
    [super viewDidLoad];
    gMenuController = self;
    ACInitColors();
    panelAccentColor = colorValues[0];
    self.panelAccentColor = panelAccentColor;

    @try {
        [self loadSettings];
    } @catch (NSException *exception) {
        [self resetSettingsToDefaults];
    }

    CGSize screenSize = UIScreen.mainScreen.bounds.size;
    menuWidth = fminf(fmaxf(screenSize.width * 0.72f, 560.0f), 820.0f);
    menuHeight = fminf(screenSize.height * 0.91f, 560.0f);
    if (menuWidth > screenSize.width - 8.0f) menuWidth = screenSize.width - 8.0f;
    if (menuHeight > screenSize.height - 8.0f) menuHeight = screenSize.height - 8.0f;
    sidebarWidth = fminf(fmaxf(menuWidth * 0.225f, 126.0f), 176.0f);

    CGRect menuFrame = CGRectMake((screenSize.width - menuWidth) / 2.0f,
                                  (screenSize.height - menuHeight) / 2.0f,
                                  menuWidth,
                                  menuHeight);

    self.menuContainer = [[UIView alloc] initWithFrame:menuFrame];
    self.menuContainer.alpha = menuAlpha;
    self.menuContainer.backgroundColor = ACPanelBg();
    self.menuContainer.layer.cornerRadius = 22.0;
    self.menuContainer.layer.cornerCurve = kCACornerCurveContinuous;
    self.menuContainer.layer.borderWidth = 1.0;
    self.menuContainer.layer.borderColor = [ACRGB(139, 92, 246, 0.38) CGColor];
    self.menuContainer.clipsToBounds = YES;
    [self.view addSubview:self.menuContainer];

    self.sidebarScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, sidebarWidth, menuHeight)];
    self.sidebarScroll.showsVerticalScrollIndicator = NO;
    self.sidebarScroll.backgroundColor = ACSidebarBg();
    self.sidebarScroll.scrollEnabled = NO;
    [self.menuContainer addSubview:self.sidebarScroll];

    sidebarView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, sidebarWidth, menuHeight)];
    sidebarView.backgroundColor = UIColor.clearColor;
    [self.sidebarScroll addSubview:sidebarView];

    contentView = [[UIView alloc] initWithFrame:CGRectMake(sidebarWidth, 0, menuWidth - sidebarWidth, menuHeight)];
    contentView.backgroundColor = ACPanelBg();
    contentView.clipsToBounds = YES;
    [self.menuContainer addSubview:contentView];

    CAGradientLayer *grad = [CAGradientLayer layer];
    grad.frame = contentView.bounds;
    grad.colors = @[
        (__bridge id)ACRGB(19, 21, 41, 0.96).CGColor,
        (__bridge id)ACRGB(8, 9, 18, 0.97).CGColor
    ];
    grad.startPoint = CGPointMake(0.1, 0.0);
    grad.endPoint = CGPointMake(0.9, 1.0);
    [contentView.layer insertSublayer:grad atIndex:0];

    UIView *vDivider = [[UIView alloc] initWithFrame:CGRectMake(sidebarWidth - 1.0, 0, 1.0, menuHeight)];
    vDivider.backgroundColor = ACRGB(255, 255, 255, 0.06);
    [self.menuContainer addSubview:vDivider];

    currentTab = MenuTabAimbot;
    [self buildSidebar];
    [self updateContentView];
}

#pragma mark - Sidebar

- (void)buildSidebar {
    for (UIView *sub in sidebarView.subviews) {
        [sub removeFromSuperview];
    }
    sidebarView.frame = CGRectMake(0, 0, sidebarWidth, menuHeight);
    self.sidebarScroll.contentSize = CGSizeMake(sidebarWidth, menuHeight);

    BOOL compact = (menuHeight < 350.0f);
    CGFloat logoSize = compact ? 28.0f : 36.0f;
    CGFloat logoX = 12.0f;
    CGFloat logoY = compact ? 8.0f : 14.0f;

    UIView *logo = [[UIView alloc] initWithFrame:CGRectMake(logoX, logoY, logoSize, logoSize)];
    logo.layer.cornerRadius = logoSize * 0.28f;
    logo.layer.cornerCurve = kCACornerCurveContinuous;
    logo.clipsToBounds = YES;
    CAGradientLayer *logoGrad = [CAGradientLayer layer];
    logoGrad.frame = logo.bounds;
    logoGrad.colors = @[
        (__bridge id)ACRGB(170, 122, 255, 1.0).CGColor,
        (__bridge id)ACRGB(104, 61, 245, 1.0).CGColor
    ];
    logoGrad.startPoint = CGPointMake(0.0, 0.0);
    logoGrad.endPoint = CGPointMake(1.0, 1.0);
    [logo.layer addSublayer:logoGrad];
    UIImage *logoIcon = [iconAimbot imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    if (logoIcon) {
        UIImageView *iv = [[UIImageView alloc] initWithImage:logoIcon];
        iv.tintColor = UIColor.whiteColor;
        iv.contentMode = UIViewContentModeScaleAspectFit;
        CGFloat isz = logoSize * 0.5f;
        iv.frame = CGRectMake((logoSize - isz) / 2.0f, (logoSize - isz) / 2.0f, isz, isz);
        [logo addSubview:iv];
    }
    [sidebarView addSubview:logo];

    CGFloat titleX = logoX + logoSize + 9.0f;
    CGFloat titleW = sidebarWidth - titleX - 8.0f;
    UILabel *titleLbl = ACLabel([NSString stringWithUTF8String:PanelTitle()], ACFont(compact ? 14.5 : 16.5, UIFontWeightBold), ACTextPrimary());
    titleLbl.frame = CGRectMake(titleX, compact ? 5.0f : 10.0f, titleW, 20.0f);
    titleLbl.adjustsFontSizeToFitWidth = YES;
    titleLbl.minimumScaleFactor = 0.75;
    [sidebarView addSubview:titleLbl];

    UIView *proDot = [[UIView alloc] initWithFrame:CGRectMake(titleX, (compact ? 24.0f : 32.0f), 5.0f, 5.0f)];
    proDot.backgroundColor = ACAccent();
    proDot.layer.cornerRadius = 2.5f;
    [sidebarView addSubview:proDot];
    UILabel *proLbl = ACLabel(@"PRO", [UIFont systemFontOfSize:8.5 weight:UIFontWeightSemibold], ACRGB(142, 148, 184, 1.0));
    proLbl.frame = CGRectMake(CGRectGetMaxX(proDot.frame) + 5.0f, proDot.frame.origin.y - 5.0f, 60.0f, 14.0f);
    [sidebarView addSubview:proLbl];

    NSArray<NSString *> *tabTitles = @[@"Aimbot", @"Visuals", @"Utilities", @"Appearance", @"Account"];
    NSArray<UIImage *> *tabIcons = @[iconAimbot, iconEye, iconWeapon, iconSettings, iconAccount];
    NSArray<NSString *> *badges = @[@"3", @"7", @"3", @"", @""];

    UIFont *itemFont = ACFont(compact ? 11.5f : 12.5f, UIFontWeightSemibold);
    CGFloat sectionY = compact ? 42.0f : 66.0f;
    CGFloat itemH = compact ? 26.0f : 34.0f;
    CGFloat itemGap = compact ? 2.0f : 5.0f;
    CGFloat itemX = 10.0f;
    CGFloat itemW = sidebarWidth - itemX * 2.0f;
    CGFloat footerH = compact ? 32.0f : 40.0f;
    CGFloat footerY = menuHeight - (compact ? 8.0f : 10.0f) - footerH;

    // CORE section
    UIView *coreDot = [[UIView alloc] initWithFrame:CGRectMake(14.0f, sectionY + 5.0f, 4.0f, 4.0f)];
    coreDot.backgroundColor = ACAccent();
    coreDot.layer.cornerRadius = 2.0f;
    [sidebarView addSubview:coreDot];
    UILabel *coreLbl = ACSectionLabel(@"CORE");
    coreLbl.frame = CGRectMake(23.0f, sectionY, 100.0f, 14.0f);
    [sidebarView addSubview:coreLbl];

    CGFloat coreStartY = sectionY + 17.0f;
    for (int i = 0; i < 3; i++) {
        CGFloat itemY = coreStartY + i * (itemH + itemGap);
        [self acBuildSidebarItemWithTitle:tabTitles[i] icon:tabIcons[i] badge:badges[i] index:i frame:CGRectMake(itemX, itemY, itemW, itemH) compact:compact font:itemFont];
    }

    CGFloat sysSectionY = coreStartY + 3 * (itemH + itemGap) + 7.0f;
    UIView *sysDot = [[UIView alloc] initWithFrame:CGRectMake(14.0f, sysSectionY + 5.0f, 4.0f, 4.0f)];
    sysDot.backgroundColor = ACRGB(100, 106, 136, 1.0);
    sysDot.layer.cornerRadius = 2.0f;
    [sidebarView addSubview:sysDot];
    UILabel *sysLbl = ACSectionLabel(@"SYSTEM");
    sysLbl.frame = CGRectMake(23.0f, sysSectionY, 100.0f, 14.0f);
    [sidebarView addSubview:sysLbl];

    CGFloat sysStartY = sysSectionY + 17.0f;
    for (int i = 3; i < 5; i++) {
        CGFloat itemY = sysStartY + (i - 3) * (itemH + itemGap);
        [self acBuildSidebarItemWithTitle:tabTitles[i] icon:tabIcons[i] badge:badges[i] index:i frame:CGRectMake(itemX, itemY, itemW, itemH) compact:compact font:itemFont];
    }

    // Footer status card
    UIView *footer = [[UIView alloc] initWithFrame:CGRectMake(10.0f, footerY, sidebarWidth - 20.0f, footerH)];
    ACStyleCard(footer, 10.0f);
    footer.backgroundColor = ACRGB(19, 21, 40, 0.96);
    [sidebarView addSubview:footer];

    CGFloat avSize = compact ? 20.0f : 24.0f;
    UIView *avatar = [[UIView alloc] initWithFrame:CGRectMake(7.0f, (footerH - avSize) / 2.0f, avSize, avSize)];
    avatar.layer.cornerRadius = avSize / 2.0f;
    avatar.clipsToBounds = YES;
    CAGradientLayer *avGrad = [CAGradientLayer layer];
    avGrad.frame = avatar.bounds;
    avGrad.colors = @[
        (__bridge id)ACRGB(170, 122, 255, 1.0).CGColor,
        (__bridge id)ACRGB(104, 61, 245, 1.0).CGColor
    ];
    avGrad.startPoint = CGPointMake(0.0, 0.0);
    avGrad.endPoint = CGPointMake(1.0, 1.0);
    [avatar.layer addSublayer:avGrad];
    UIImage *accIcon = [iconAccount imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    if (accIcon) {
        UIImageView *av = [[UIImageView alloc] initWithImage:accIcon];
        av.tintColor = UIColor.whiteColor;
        av.contentMode = UIViewContentModeScaleAspectFit;
        CGFloat asz = avSize * 0.55f;
        av.frame = CGRectMake((avSize - asz) / 2.0f, (avSize - asz) / 2.0f, asz, asz);
        [avatar addSubview:av];
    }
    [footer addSubview:avatar];

    CGFloat btnSize = compact ? 20.0f : 22.0f;
    CGFloat btnX = footer.frame.size.width - 7.0f - btnSize;
    CGFloat txtX = 7.0f + avSize + 6.0f;
    CGFloat txtW = btnX - txtX - 4.0f;

    UILabel *modeLbl = ACLabel(@"Local Mode", ACFont(compact ? 9.5f : 10.0f, UIFontWeightSemibold), ACTextPrimary());
    modeLbl.frame = CGRectMake(txtX, compact ? 3.0f : 5.0f, txtW, 13.0f);
    modeLbl.adjustsFontSizeToFitWidth = YES;
    modeLbl.minimumScaleFactor = 0.7;
    [footer addSubview:modeLbl];

    BOOL ready = OB56RuntimeReady();
    UILabel *statusLbl = ACLabel(ready ? @"● OB56 Ready" : @"● Waiting", ACFont(compact ? 7.5f : 8.0f, UIFontWeightMedium), ready ? ACSuccess() : ACWarning());
    statusLbl.frame = CGRectMake(txtX, compact ? 16.0f : 20.0f, txtW, 12.0f);
    statusLbl.adjustsFontSizeToFitWidth = YES;
    statusLbl.minimumScaleFactor = 0.7;
    [footer addSubview:statusLbl];

    UIButton *powerBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    powerBtn.frame = CGRectMake(btnX, (footerH - btnSize) / 2.0f, btnSize, btnSize);
    powerBtn.backgroundColor = [ACDanger() colorWithAlphaComponent:0.16];
    powerBtn.layer.cornerRadius = 6.0f;
    powerBtn.layer.borderWidth = 1.0f;
    powerBtn.layer.borderColor = [ACDanger() colorWithAlphaComponent:0.35].CGColor;
    UIImage *powerImg = [UIImage systemImageNamed:@"power"];
    if (powerImg) {
        [powerBtn setImage:[powerImg imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
        powerBtn.tintColor = ACDanger();
        powerBtn.imageView.contentMode = UIViewContentModeScaleAspectFit;
        powerBtn.imageEdgeInsets = UIEdgeInsetsMake(4, 4, 4, 4);
    }
    [powerBtn addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        __ZZeTgkAiCj();
    }] forControlEvents:UIControlEventTouchUpInside];
    [footer addSubview:powerBtn];
}

- (void)acBuildSidebarItemWithTitle:(NSString *)heading icon:(UIImage *)icon badge:(NSString *)badge index:(NSInteger)index frame:(CGRect)frame compact:(BOOL)compact font:(UIFont *)itemFont {
    BOOL selected = (index == (NSInteger)currentTab);
    UIView *card = [[UIView alloc] initWithFrame:frame];
    card.layer.cornerRadius = 10.0f;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.clipsToBounds = YES;
    card.backgroundColor = UIColor.clearColor;

    if (selected) {
        card.backgroundColor = [ACAccent() colorWithAlphaComponent:0.78];
        CAGradientLayer *selGrad = [CAGradientLayer layer];
        selGrad.frame = card.bounds;
        selGrad.colors = @[
            (__bridge id)[ACAccent() colorWithAlphaComponent:0.92].CGColor,
            (__bridge id)[ACAccent() colorWithAlphaComponent:0.50].CGColor
        ];
        selGrad.startPoint = CGPointMake(0.0, 0.0);
        selGrad.endPoint = CGPointMake(1.0, 1.0);
        [card.layer insertSublayer:selGrad atIndex:0];
        card.layer.borderWidth = 1.0f;
        card.layer.borderColor = [ACRGB(255, 255, 255, 0.22) CGColor];
    }

    CGFloat iconBoxSize = compact ? 18.0f : 22.0f;
    UIView *iconBox = [[UIView alloc] initWithFrame:CGRectMake(8.0f, (frame.size.height - iconBoxSize) / 2.0f, iconBoxSize, iconBoxSize)];
    iconBox.layer.cornerRadius = compact ? 5.0f : 6.0f;
    iconBox.backgroundColor = selected ? [UIColor colorWithWhite:1.0 alpha:0.18] : ACRGB(24, 27, 48, 0.92);
    [card addSubview:iconBox];

    if (icon) {
        UIImageView *iv = [[UIImageView alloc] initWithImage:[icon imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
        iv.tintColor = selected ? UIColor.whiteColor : ACRGB(156, 161, 192, 1.0);
        iv.contentMode = UIViewContentModeScaleAspectFit;
        CGFloat isz = iconBoxSize * 0.62f;
        iv.frame = CGRectMake((iconBoxSize - isz) / 2.0f, (iconBoxSize - isz) / 2.0f, isz, isz);
        [iconBox addSubview:iv];
    }

    CGFloat badgeW = badge.length > 0 ? (compact ? 19.0f : 22.0f) : 0.0f;
    CGFloat labelX = 8.0f + iconBoxSize + 8.0f;
    CGFloat labelW = frame.size.width - labelX - (badgeW > 0 ? badgeW + 10.0f : 8.0f);
    UILabel *lbl = ACLabel(heading, itemFont, selected ? UIColor.whiteColor : ACRGB(166, 171, 202, 1.0));
    lbl.frame = CGRectMake(labelX, 0, labelW, frame.size.height);
    lbl.adjustsFontSizeToFitWidth = YES;
    lbl.minimumScaleFactor = 0.75;
    [card addSubview:lbl];

    if (badgeW > 0) {
        CGFloat badgeH = compact ? 15.0f : 17.0f;
        UILabel *badgeLbl = [[UILabel alloc] initWithFrame:CGRectMake(frame.size.width - 8.0f - badgeW, (frame.size.height - badgeH) / 2.0f, badgeW, badgeH)];
        badgeLbl.text = badge;
        badgeLbl.textAlignment = NSTextAlignmentCenter;
        badgeLbl.font = [UIFont systemFontOfSize:compact ? 8.0f : 9.0f weight:UIFontWeightSemibold];
        badgeLbl.textColor = selected ? UIColor.whiteColor : ACRGB(166, 171, 202, 1.0);
        badgeLbl.backgroundColor = selected ? [UIColor colorWithWhite:1.0 alpha:0.22] : ACRGB(26, 29, 52, 0.95);
        badgeLbl.layer.cornerRadius = badgeH / 2.0f;
        badgeLbl.clipsToBounds = YES;
        [card addSubview:badgeLbl];
    }

    UIButton *tap = [UIButton buttonWithType:UIButtonTypeCustom];
    tap.frame = card.bounds;
    tap.backgroundColor = UIColor.clearColor;
    tap.tag = 5000 + index;
    [tap addTarget:self action:@selector(didTapTab:) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:tap];

    [sidebarView addSubview:card];
}

- (void)didTapTab:(UIButton *)sender {
    NSInteger selectedIndex = sender.tag - 5000;
    if (selectedIndex < 0 || selectedIndex > 4) return;
    if (selectedIndex == (NSInteger)currentTab) return;
    currentTab = (MenuTab)selectedIndex;
    [self buildSidebar];
    [self updateContentView];
}

#pragma mark - Header & page switching

- (int)aimcoreActiveCount {
    int count = 0;
    if (Aimbot) count++;
    if (SilentAim) count++;
    if (Fov) count++;
    if (IgnoreBots) count++;
    if (IgnoreKnocked) count++;
    if (OnlyVisibleEnemies) count++;
    if (enableESP) count++;
    if (ESPBox) count++;
    if (ESPLine) count++;
    if (ESPName) count++;
    if (ESPDistance) count++;
    if (ESPHealth) count++;
    if (ESPSkeleton) count++;
    if (swapweapon) count++;
    if (StreamerMode) count++;
    return count;
}

- (void)aimcoreUpdateActiveCount {
    UILabel *lbl = [contentView viewWithTag:8801];
    if (lbl) {
        lbl.text = [NSString stringWithFormat:@"● %d Active", [self aimcoreActiveCount]];
    }
}

- (UIView *)makeActiveChipWithCount:(int)count {
    UIView *chip = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 86, 22)];
    chip.backgroundColor = [ACSuccess() colorWithAlphaComponent:0.12];
    chip.layer.cornerRadius = 11.0f;
    chip.layer.borderWidth = 1.0f;
    chip.layer.borderColor = [ACSuccess() colorWithAlphaComponent:0.28].CGColor;
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 86, 22)];
    lbl.tag = 8801;
    lbl.text = [NSString stringWithFormat:@"● %d Active", count];
    lbl.textAlignment = NSTextAlignmentCenter;
    lbl.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightSemibold];
    lbl.textColor = ACSuccess();
    [chip addSubview:lbl];
    return chip;
}

- (void)updateContentView {
    if (headerView) {
        [headerView removeFromSuperview];
        headerView = nil;
    }
    if (pageHost) {
        [pageHost removeFromSuperview];
        pageHost = nil;
    }
    ACCloseComboBoxes(self.view);

    CGFloat contentW = contentView.bounds.size.width;
    CGFloat pad = 18.0f;
    CGFloat headerH = 56.0f;

    NSArray<NSString *> *titles = @[@"Aimbot", @"Visuals", @"Utilities", @"Appearance", @"Account"];
    NSArray<NSString *> *subs = @[
        @"Precision tuning and target calibration",
        @"Enemy overlay and visual indicators",
        @"Extra utilities and guest tools",
        @"Interface look, colors and transparency",
        @"Local session and build information"
    ];

    headerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, contentW, headerH)];
    headerView.backgroundColor = UIColor.clearColor;
    headerView.tag = 9999;
    headerView.userInteractionEnabled = YES;
    [contentView addSubview:headerView];

    UILabel *titleLbl = ACLabel(titles[currentTab], ACFont(21.0f, UIFontWeightBold), ACTextPrimary());
    titleLbl.frame = CGRectMake(pad, 9.0f, contentW - pad * 2.0f - 106.0f, 28.0f);
    titleLbl.adjustsFontSizeToFitWidth = YES;
    titleLbl.minimumScaleFactor = 0.8;
    [headerView addSubview:titleLbl];

    UILabel *subLbl = ACLabel(subs[currentTab], ACFont(10.5f, UIFontWeightRegular), ACTextSecond());
    subLbl.frame = CGRectMake(pad, 35.0f, contentW - pad * 2.0f - 106.0f, 16.0f);
    subLbl.adjustsFontSizeToFitWidth = YES;
    subLbl.minimumScaleFactor = 0.8;
    [headerView addSubview:subLbl];

    NSArray<NSString *> *symbols = @[@"moon.fill", @"minus", @"xmark"];
    CGFloat btnSize = 28.0f;
    CGFloat btnGap = 6.0f;
    CGFloat startX = contentW - pad - (btnSize * 3.0f + btnGap * 2.0f);
    for (int i = 0; i < 3; i++) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
        btn.frame = CGRectMake(startX + i * (btnSize + btnGap), (headerH - btnSize) / 2.0f, btnSize, btnSize);
        btn.backgroundColor = ACRGB(23, 26, 48, 0.94);
        btn.layer.cornerRadius = btnSize / 2.0f;
        btn.layer.borderWidth = 1.0f;
        btn.layer.borderColor = ACCardBorder().CGColor;
        btn.tag = 8900 + i;
        UIImage *sym = [UIImage systemImageNamed:symbols[i]];
        UIColor *tint = ACRGB(176, 181, 210, 1.0);
        if (i == 0 && StreamerMode) tint = ACAccent();
        if (i == 2) tint = ACDanger();
        if (sym) {
            [btn setImage:[sym imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
            btn.tintColor = tint;
            btn.imageView.contentMode = UIViewContentModeScaleAspectFit;
            CGFloat inset = (i == 1) ? 7.0f : 6.0f;
            btn.imageEdgeInsets = UIEdgeInsetsMake(inset, inset, inset, inset);
        }
        [headerView addSubview:btn];
    }

    __weak __typeof__(self) weakSelf = self;
    UIButton *moonBtn = (UIButton *)[headerView viewWithTag:8900];
    [moonBtn addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        SetStreamerMode(!StreamerMode);
        __strong __typeof__(weakSelf) strongSelf = weakSelf;
        if (strongSelf) [strongSelf updateContentView];
    }] forControlEvents:UIControlEventTouchUpInside];
    UIButton *minBtn = (UIButton *)[headerView viewWithTag:8901];
    [minBtn addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        __ZZeTgkAiCj();
    }] forControlEvents:UIControlEventTouchUpInside];
    UIButton *closeBtn = (UIButton *)[headerView viewWithTag:8902];
    [closeBtn addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        __ZZeTgkAiCj();
    }] forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    pan.delaysTouchesBegan = NO;
    pan.cancelsTouchesInView = NO;
    [headerView addGestureRecognizer:pan];

    CGFloat pageY = headerH + 2.0f;
    pageHost = [[UIView alloc] initWithFrame:CGRectMake(0, pageY, contentW, menuHeight - pageY)];
    pageHost.backgroundColor = UIColor.clearColor;
    pageHost.tag = 9998;
    pageHost.clipsToBounds = YES;
    [contentView addSubview:pageHost];

    switch (currentTab) {
        case MenuTabAimbot:     [self buildAimbotPageInto:pageHost width:contentW]; break;
        case MenuTabVisuals:    [self buildVisualsPageInto:pageHost width:contentW]; break;
        case MenuTabUtilities:  [self buildUtilitiesPageInto:pageHost width:contentW]; break;
        case MenuTabAppearance: [self buildAppearancePageInto:pageHost width:contentW]; break;
        case MenuTabAccount:    [self buildAccountPageInto:pageHost width:contentW]; break;
    }

    pageHost.alpha = 0.0f;
    [UIView animateWithDuration:0.16 animations:^{
        pageHost.alpha = 1.0f;
    }];
}

- (UIScrollView *)makePageScrollIn:(UIView *)parent contentWidth:(CGFloat)contentW {
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:parent.bounds];
    scroll.backgroundColor = UIColor.clearColor;
    scroll.showsVerticalScrollIndicator = YES;
    scroll.showsHorizontalScrollIndicator = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.delaysContentTouches = NO;
    scroll.directionalLockEnabled = YES;
    scroll.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    [parent addSubview:scroll];
    return scroll;
}

#pragma mark - Controls

- (void)addToggleCardTo:(UIView *)parent atX:(CGFloat)x topY:(CGFloat)y width:(CGFloat)cardW heading:(NSString *)heading sub:(NSString *)sub flag:(BOOL *)flag {
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(x, y, cardW, 44.0f)];
    ACStyleCard(card, 11.0f);

    UILabel *headingLbl = ACLabel(heading, ACFont(11.5f, UIFontWeightSemibold), ACTextPrimary());
    headingLbl.frame = CGRectMake(12.0f, 6.0f, cardW - 54.0f, 14.0f);
    headingLbl.adjustsFontSizeToFitWidth = YES;
    headingLbl.minimumScaleFactor = 0.8;
    [card addSubview:headingLbl];

    UILabel *subLbl = ACLabel(sub, ACFont(8.5f, UIFontWeightRegular), ACTextSecond());
    subLbl.frame = CGRectMake(12.0f, 21.0f, cardW - 54.0f, 14.0f);
    subLbl.adjustsFontSizeToFitWidth = YES;
    subLbl.minimumScaleFactor = 0.75;
    [card addSubview:subLbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectZero];
    sw.onTintColor = ACAccent();
    sw.transform = CGAffineTransformMakeScale(0.66f, 0.66f);
    sw.on = (*flag);
    sw.userInteractionEnabled = NO;
    sw.center = CGPointMake(cardW - 29.0f, 22.0f);
    [card addSubview:sw];

    __weak UIView *weakCard = card;
    __weak UISwitch *weakSw = sw;
    void (^applyState)(void) = ^{
        BOOL on = *flag;
        weakCard.backgroundColor = on ? [ACAccent() colorWithAlphaComponent:0.16] : ACCardBg();
        weakCard.layer.borderColor = on ? [ACAccent() colorWithAlphaComponent:0.55].CGColor : ACCardBorder().CGColor;
        weakSw.on = on;
    };
    applyState();

    __weak __typeof__(self) weakSelf = self;
    UIButton *tap = [UIButton buttonWithType:UIButtonTypeCustom];
    tap.frame = card.bounds;
    tap.backgroundColor = UIColor.clearColor;
    [tap addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        BOOL newValue = !(*flag);
        if (flag == &StreamerMode) {
            SetStreamerMode(newValue);
        } else {
            *flag = newValue;
        }
        UIView *strongCard = weakCard;
        [UIView animateWithDuration:0.16 animations:^{
            strongCard.backgroundColor = (*flag) ? [ACAccent() colorWithAlphaComponent:0.16] : ACCardBg();
            strongCard.layer.borderColor = (*flag) ? [ACAccent() colorWithAlphaComponent:0.55].CGColor : ACCardBorder().CGColor;
            weakSw.on = *flag;
        }];
        __strong __typeof__(weakSelf) strongSelf = weakSelf;
        if (strongSelf) [strongSelf aimcoreUpdateActiveCount];
    }] forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:tap];
    [parent addSubview:card];
}

- (void)addSliderCardTo:(UIView *)parent atX:(CGFloat)x topY:(CGFloat)y width:(CGFloat)cardW heading:(NSString *)heading valueRef:(float *)valueRef lo:(float)lo hi:(float)hi format:(NSString *(^)(float))fmt onChange:(void (^)(float))onChange {
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(x, y, cardW, 52.0f)];
    ACStyleCard(card, 11.0f);

    UILabel *headingLbl = ACLabel(heading, ACFont(11.0f, UIFontWeightSemibold), ACTextPrimary());
    headingLbl.frame = CGRectMake(12.0f, 7.0f, cardW - 76.0f, 16.0f);
    headingLbl.adjustsFontSizeToFitWidth = YES;
    headingLbl.minimumScaleFactor = 0.8;
    [card addSubview:headingLbl];

    UIView *badge = [[UIView alloc] initWithFrame:CGRectMake(cardW - 12.0f - 54.0f, 5.0f, 54.0f, 18.0f)];
    badge.backgroundColor = [ACAccent() colorWithAlphaComponent:0.16];
    badge.layer.cornerRadius = 6.0f;
    badge.layer.borderWidth = 1.0f;
    badge.layer.borderColor = [ACAccent() colorWithAlphaComponent:0.25].CGColor;
    [card addSubview:badge];

    UILabel *valLbl = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 54.0f, 18.0f)];
    valLbl.textAlignment = NSTextAlignmentCenter;
    valLbl.font = ACFont(9.0f, UIFontWeightSemibold);
    valLbl.textColor = ACAccent();
    [badge addSubview:valLbl];

    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(8.0f, 23.0f, cardW - 16.0f, 24.0f)];
    slider.minimumValue = lo;
    slider.maximumValue = hi;
    slider.value = fminf(fmaxf(*valueRef, lo), hi);
    slider.minimumTrackTintColor = ACAccent();
    slider.maximumTrackTintColor = ACRGB(39, 43, 72, 1.0);
    slider.thumbTintColor = UIColor.whiteColor;
    slider.continuous = YES;
    [card addSubview:slider];

    NSString *(^formatter)(float) = fmt ?: ^NSString *(float v) {
        return [NSString stringWithFormat:@"%.0f", v];
    };
    valLbl.text = formatter(slider.value);

    __weak UISlider *weakSlider = slider;
    [slider addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        float nv = weakSlider.value;
        *valueRef = nv;
        valLbl.text = formatter(nv);
        if (onChange) onChange(nv);
    }] forControlEvents:UIControlEventValueChanged];
    [parent addSubview:card];
}

- (void)addSegmentCardTo:(UIView *)parent atX:(CGFloat)x topY:(CGFloat)y width:(CGFloat)cardW heading:(NSString *)heading options:(NSArray<NSString *> *)options selected:(int *)selected onChange:(void (^)(int))onChange {
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(x, y, cardW, 48.0f)];
    ACStyleCard(card, 11.0f);

    UILabel *headingLbl = ACLabel(heading, ACFont(9.5f, UIFontWeightSemibold), ACTextSecond());
    headingLbl.frame = CGRectMake(11.0f, 5.0f, cardW - 22.0f, 12.0f);
    [card addSubview:headingLbl];

    UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:options];
    seg.frame = CGRectMake(7.0f, 20.0f, cardW - 14.0f, 23.0f);
    seg.backgroundColor = ACRGB(27, 30, 54, 0.96);
    seg.selectedSegmentTintColor = ACAccent();
    seg.layer.cornerRadius = 7.0f;
    seg.clipsToBounds = YES;
    [seg setTitleTextAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:9.0 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: ACRGB(160, 165, 196, 1.0)
    } forState:UIControlStateNormal];
    [seg setTitleTextAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:9.0 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: UIColor.whiteColor
    } forState:UIControlStateSelected];
    int safeSel = (*selected >= 0 && *selected < (int)options.count) ? *selected : 0;
    seg.selectedSegmentIndex = safeSel;
    [seg addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        UISegmentedControl *s = (UISegmentedControl *)action.sender;
        *selected = (int)s.selectedSegmentIndex;
        if (onChange) onChange(*selected);
    }] forControlEvents:UIControlEventValueChanged];
    [card addSubview:seg];
    [parent addSubview:card];
}

- (void)addActionButtonTo:(UIView *)parent atX:(CGFloat)x topY:(CGFloat)y width:(CGFloat)buttonW heading:(NSString *)heading icon:(UIImage *)icon action:(void (^)(void))action {
    UIView *button = [[UIView alloc] initWithFrame:CGRectMake(x, y, buttonW, 38.0f)];
    button.backgroundColor = [ACAccent() colorWithAlphaComponent:0.16];
    button.layer.cornerRadius = 10.0f;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    button.layer.borderWidth = 1.0f;
    button.layer.borderColor = [ACAccent() colorWithAlphaComponent:0.42].CGColor;
    button.clipsToBounds = YES;

    CGFloat iconSize = 16.0f;
    CGFloat textX = 12.0f;
    if (icon) {
        UIImageView *iv = [[UIImageView alloc] initWithImage:[icon imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
        iv.tintColor = ACAccent();
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.frame = CGRectMake(12.0f, (38.0f - iconSize) / 2.0f, iconSize, iconSize);
        [button addSubview:iv];
        textX = 12.0f + iconSize + 8.0f;
    }

    UILabel *lbl = ACLabel(heading, ACFont(12.0f, UIFontWeightSemibold), ACTextPrimary());
    lbl.frame = CGRectMake(textX, 0, buttonW - textX - 36.0f, 38.0f);
    [button addSubview:lbl];

    UIButton *tapBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    tapBtn.frame = button.bounds;
    tapBtn.backgroundColor = UIColor.clearColor;
    [tapBtn addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull _) {
        [UIView animateWithDuration:0.12 animations:^{
            button.transform = CGAffineTransformMakeScale(0.97f, 0.97f);
        } completion:^(BOOL finished) {
            [UIView animateWithDuration:0.22 delay:0 usingSpringWithDamping:0.55 initialSpringVelocity:0.6 options:0 animations:^{
                button.transform = CGAffineTransformIdentity;
            } completion:nil];
        }];

        if (action) action();

        CGFloat badgeSize = 20.0f;
        UIView *successBadge = [[UIView alloc] initWithFrame:CGRectMake(buttonW - badgeSize - 10.0f, (38.0f - badgeSize) / 2.0f, badgeSize, badgeSize)];
        successBadge.backgroundColor = [ACSuccess() colorWithAlphaComponent:0.9];
        successBadge.layer.cornerRadius = badgeSize / 2.0f;
        successBadge.clipsToBounds = YES;
        successBadge.alpha = 0.0f;
        successBadge.transform = CGAffineTransformMakeScale(0.6f, 0.6f);
        if (iconCheck) {
            UIImageView *checkIcon = [[UIImageView alloc] initWithImage:[iconCheck imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
            checkIcon.tintColor = UIColor.whiteColor;
            checkIcon.frame = CGRectMake(4.0f, 4.0f, badgeSize - 8.0f, badgeSize - 8.0f);
            checkIcon.contentMode = UIViewContentModeScaleAspectFit;
            [successBadge addSubview:checkIcon];
        }
        [button addSubview:successBadge];
        [UIView animateWithDuration:0.22 delay:0 usingSpringWithDamping:0.55 initialSpringVelocity:0.7 options:0 animations:^{
            successBadge.alpha = 1.0f;
            successBadge.transform = CGAffineTransformIdentity;
        } completion:nil];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [UIView animateWithDuration:0.22 animations:^{
                successBadge.alpha = 0.0f;
                successBadge.transform = CGAffineTransformMakeScale(0.8f, 0.8f);
            } completion:^(BOOL finished) {
                [successBadge removeFromSuperview];
            }];
        });
    }] forControlEvents:UIControlEventTouchUpInside];
    [button addSubview:tapBtn];
    [parent addSubview:button];
}

#pragma mark - ComboBox

- (void)addComboBoxTo:(UIView *)parent topY:(CGFloat)posY heading:(NSString *)heading options:(NSArray<NSString *> *)options selected:(int *)selectedIndex onChange:(void (^)(int))onChange {
    CGFloat pad = 18.0f;
    CGFloat width = parent.bounds.size.width - pad * 2.0f;
    CGFloat rowHeight = 34.0f;

    UILabel *titleLbl = ACLabel(heading, ACFont(9.5f, UIFontWeightSemibold), ACTextSecond());
    titleLbl.frame = CGRectMake(pad, posY, width, 12.0f);
    [parent addSubview:titleLbl];

    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(pad, posY + 16.0f, width, rowHeight)];
    ACStyleCard(container, 9.0f);
    [parent addSubview:container];

    int safeSel = (*selectedIndex >= 0 && *selectedIndex < (int)options.count) ? *selectedIndex : 0;
    UILabel *valueLbl = ACLabel(options[safeSel], ACFont(11.5f, UIFontWeightMedium), ACTextPrimary());
    valueLbl.frame = CGRectMake(12.0f, 0, width - 44.0f, rowHeight);
    [container addSubview:valueLbl];

    UIImage *chev = [UIImage systemImageNamed:@"chevron.down"];
    UIImageView *arrowIcon = [[UIImageView alloc] initWithImage:[chev imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] ?: [arrowDown imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
    arrowIcon.tintColor = ACAccent();
    arrowIcon.contentMode = UIViewContentModeScaleAspectFit;
    arrowIcon.frame = CGRectMake(width - 28.0f, (rowHeight - 16.0f) / 2.0f, 16.0f, 16.0f);
    arrowIcon.userInteractionEnabled = NO;
    [container addSubview:arrowIcon];

    _a9DkPq7LsTv0 *overlay = [[_a9DkPq7LsTv0 alloc] initWithFrame:self.view.bounds];
    overlay.backgroundColor = UIColor.clearColor;
    overlay.userInteractionEnabled = YES;
    overlay.layer.zPosition = 15000;
    overlay.hidden = YES;
    overlay.tag = 100000;
    overlay.passthroughExclusions = @[headerView ?: (UIView *)self.view, container];
    [self.view addSubview:overlay];

    CGFloat rowH = 32.0f;
    CGFloat dropdownHeight = options.count * rowH;
    CGFloat maxVisibleHeight = 4.0f * rowH;

    UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scrollView.backgroundColor = ACRGB(21, 23, 42, 0.98);
    scrollView.scrollEnabled = YES;
    scrollView.alwaysBounceVertical = YES;
    scrollView.showsVerticalScrollIndicator = YES;
    scrollView.contentSize = CGSizeMake(width, dropdownHeight);
    scrollView.clipsToBounds = YES;

    for (int i = 0; i < (int)options.count; i++) {
        UIButton *item = [[UIButton alloc] initWithFrame:CGRectMake(0, i * rowH, width, rowH)];
        [item setTitle:options[i] forState:UIControlStateNormal];
        [item setTitleColor:ACRGB(224, 227, 246, 1.0) forState:UIControlStateNormal];
        item.titleLabel.font = ACFont(11.0f, UIFontWeightMedium);
        item.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        item.titleEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 0);
        item.backgroundColor = UIColor.clearColor;
        [item addTarget:self action:@selector(acComboItemTouchDown:) forControlEvents:UIControlEventTouchDown];
        [item addTarget:self action:@selector(acComboItemTouchUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
        [scrollView addSubview:item];

        if (i < (int)options.count - 1) {
            UIView *divider = [[UIView alloc] initWithFrame:CGRectMake(12.0f, (i + 1) * rowH - 0.5f, width - 24.0f, 0.5f)];
            divider.backgroundColor = ACRGB(255, 255, 255, 0.06);
            [scrollView addSubview:divider];
        }
    }

    UIView *scrollContainer = [[UIView alloc] initWithFrame:CGRectZero];
    scrollContainer.clipsToBounds = YES;
    scrollContainer.backgroundColor = scrollView.backgroundColor;
    scrollContainer.layer.cornerRadius = 9.0f;
    scrollContainer.layer.borderWidth = 1.0f;
    scrollContainer.layer.borderColor = [ACAccent() colorWithAlphaComponent:0.32].CGColor;
    scrollContainer.alpha = 0.0f;
    [scrollContainer addSubview:scrollView];
    [overlay addSubview:scrollContainer];

    __weak UIView *weakScrollContainer = scrollContainer;
    __weak __typeof__(self) weakSelf = self;

    for (int i = 0; i < (int)options.count; i++) {
        UIButton *item = (UIButton *)scrollView.subviews[i == 0 ? 0 : (i * 2)];
        if (![item isKindOfClass:[UIButton class]]) {
            for (UIView *sv in scrollView.subviews) {
                if ([sv isKindOfClass:[UIButton class]] && sv.frame.origin.y == i * rowH) { item = (UIButton *)sv; break; }
            }
        }
        [item addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
            *selectedIndex = i;
            valueLbl.text = options[i];
            if (onChange) onChange(i);
            [UIView animateWithDuration:0.2 animations:^{
                weakScrollContainer.alpha = 0.0f;
                arrowIcon.transform = CGAffineTransformIdentity;
            } completion:^(BOOL finished) {
                overlay.hidden = YES;
            }];
        }] forControlEvents:UIControlEventTouchUpInside];
    }

    UITapGestureRecognizer *closeTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closeOpenComboFromTap:)];
    closeTap.delegate = self;
    [overlay addGestureRecognizer:closeTap];
    overlay.accessibilityElements = @[container, scrollContainer];

    UIButton *tapBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    tapBtn.frame = container.bounds;
    tapBtn.backgroundColor = UIColor.clearColor;
    [tapBtn addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        __strong __typeof__(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        BOOL isOpen = scrollContainer.alpha > 0.1f;
        if (isOpen) {
            [UIView animateWithDuration:0.2 animations:^{
                scrollContainer.alpha = 0.0f;
                arrowIcon.transform = CGAffineTransformIdentity;
            } completion:^(BOOL finished) {
                overlay.hidden = YES;
            }];
            return;
        }

        for (UIView *v in strongSelf.view.subviews) {
            if (v.tag == 100000 && v != overlay) v.hidden = YES;
        }

        CGRect containerInWindow = [container convertRect:container.bounds toView:nil];
        CGFloat screenHeight = UIScreen.mainScreen.bounds.size.height;
        CGFloat visibleHeight = MIN(dropdownHeight, maxVisibleHeight);
        BOOL openUp = CGRectGetMaxY(containerInWindow) + visibleHeight + 4.0f > screenHeight;
        CGFloat dropdownY = openUp
            ? containerInWindow.origin.y - visibleHeight - 4.0f
            : containerInWindow.origin.y + rowHeight + 4.0f;

        scrollContainer.frame = CGRectMake(containerInWindow.origin.x, dropdownY, width, visibleHeight);
        scrollView.frame = CGRectMake(0, 0, width, visibleHeight);
        overlay.hidden = NO;
        overlay.userInteractionEnabled = YES;
        [strongSelf.view bringSubviewToFront:overlay];
        [UIView animateWithDuration:0.2 animations:^{
            scrollContainer.alpha = 1.0f;
            arrowIcon.transform = CGAffineTransformMakeRotation((CGFloat)M_PI);
        } completion:nil];
    }] forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:tapBtn];
}

- (void)acComboItemTouchDown:(UIButton *)btn {
    btn.backgroundColor = [ACAccent() colorWithAlphaComponent:0.22];
}

- (void)acComboItemTouchUp:(UIButton *)btn {
    btn.backgroundColor = UIColor.clearColor;
}

- (void)closeOpenComboFromTap:(UITapGestureRecognizer *)tap {
    UIView *overlay = tap.view;
    NSArray *refs = overlay.accessibilityElements;
    if (refs.count < 2) return;

    UIView *comboContainer = refs[0];
    UIView *scrollContainer = refs[1];
    CGPoint location = [tap locationInView:self.view];

    if (![comboContainer pointInside:[self.view convertPoint:location toView:comboContainer] withEvent:nil] &&
        ![scrollContainer pointInside:[self.view convertPoint:location toView:scrollContainer] withEvent:nil]) {
        [UIView animateWithDuration:0.2 animations:^{
            scrollContainer.alpha = 0.0f;
        } completion:^(BOOL finished) {
            overlay.hidden = YES;
        }];
    }
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    if ([gestureRecognizer.view isKindOfClass:[_a9DkPq7LsTv0 class]]) {
        _a9DkPq7LsTv0 *overlay = (_a9DkPq7LsTv0 *)gestureRecognizer.view;
        CGPoint location = [touch locationInView:overlay];
        for (UIView *view in overlay.passthroughExclusions) {
            if (view && [view window]) {
                CGPoint pointInView = [overlay convertPoint:location toView:view];
                if ([view pointInside:pointInView withEvent:nil]) {
                    return NO;
                }
            }
        }
    }
    return YES;
}

#pragma mark - Pages

- (void)buildAimbotPageInto:(UIView *)parent width:(CGFloat)contentW {
    UIScrollView *scroll = [self makePageScrollIn:parent contentWidth:contentW];
    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, contentW, 1.0f)];
    container.backgroundColor = UIColor.clearColor;
    [scroll addSubview:container];

    CGFloat pad = 18.0f;
    CGFloat gap = 9.0f;
    CGFloat fullW = contentW - pad * 2.0f;
    CGFloat colW = floorf((fullW - gap) / 2.0f);
    CGFloat y = 2.0f;

    // Preset row
    UILabel *presetLbl = ACSectionLabel(@"PRESET");
    presetLbl.frame = CGRectMake(pad, y + 7.0f, 54.0f, 12.0f);
    [container addSubview:presetLbl];

    CGFloat chipW = 86.0f;
    CGFloat chipX = contentW - pad - chipW;
    UIView *chip = [self makeActiveChipWithCount:[self aimcoreActiveCount]];
    chip.frame = CGRectMake(chipX, y + 1.0f, chipW, 22.0f);
    [container addSubview:chip];

    CGFloat segX = pad + 54.0f;
    CGFloat segW = fminf(300.0f, fmaxf(96.0f, chipX - 8.0f - segX));
    UISegmentedControl *preset = [[UISegmentedControl alloc] initWithItems:@[@"Balanced", @"Pro Max", @"Minimal"]];
    preset.frame = CGRectMake(segX, y, segW, 25.0f);
    preset.backgroundColor = ACRGB(21, 23, 42, 0.95);
    preset.selectedSegmentTintColor = ACAccent();
    preset.layer.cornerRadius = 8.0f;
    preset.layer.cornerCurve = kCACornerCurveContinuous;
    preset.layer.borderWidth = 1.0f;
    preset.layer.borderColor = ACCardBorder().CGColor;
    preset.clipsToBounds = YES;
    [preset setTitleTextAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:9.5 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: ACRGB(160, 165, 196, 1.0)
    } forState:UIControlStateNormal];
    [preset setTitleTextAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:9.5 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: UIColor.whiteColor
    } forState:UIControlStateSelected];
    int safePreset = (selectedPresetIndex >= 0 && selectedPresetIndex <= 2) ? selectedPresetIndex : 2;
    preset.selectedSegmentIndex = safePreset;
    [preset addAction:[UIAction actionWithHandler:^(__kindof UIAction * _Nonnull action) {
        UISegmentedControl *s = (UISegmentedControl *)action.sender;
        ACApplyPreset((int)s.selectedSegmentIndex);
        if (gMenuController) [gMenuController updateContentView];
    }] forControlEvents:UIControlEventValueChanged];
    [container addSubview:preset];
    y += 32.0f;

    UILabel *coreLbl = ACSectionLabel(@"CORE MODULES");
    coreLbl.frame = CGRectMake(pad, y, 200.0f, 12.0f);
    [container addSubview:coreLbl];
    y += 17.0f;

    CGFloat rowH = 44.0f, rowGap = 7.0f;
    [self addToggleCardTo:container atX:pad topY:y width:colW heading:@"Aimbot" sub:@"Smooth target lock on fire" flag:&Aimbot];
    [self addToggleCardTo:container atX:pad + colW + gap topY:y width:colW heading:@"Silent" sub:@"Subtle hit redirection" flag:&SilentAim];
    y += rowH + rowGap;
    [self addToggleCardTo:container atX:pad topY:y width:colW heading:@"Show FOV Circle" sub:@"Center aim radius guide" flag:&Fov];
    [self addToggleCardTo:container atX:pad + colW + gap topY:y width:colW heading:@"Only Visible" sub:@"Target visible enemies only" flag:&OnlyVisibleEnemies];
    y += rowH + rowGap;
    [self addToggleCardTo:container atX:pad topY:y width:colW heading:@"Ignore Bots" sub:@"Skip AI-controlled players" flag:&IgnoreBots];
    [self addToggleCardTo:container atX:pad + colW + gap topY:y width:colW heading:@"Ignore Knocked" sub:@"Skip downed enemies" flag:&IgnoreKnocked];
    y += rowH + rowGap + 2.0f;

    UILabel *calLbl = ACSectionLabel(@"CALIBRATION");
    calLbl.frame = CGRectMake(pad, y, 200.0f, 12.0f);
    [container addSubview:calLbl];
    y += 17.0f;

    [self addSliderCardTo:container atX:pad topY:y width:colW heading:@"FOV Size" valueRef:&AimbotFOV lo:1.0f hi:360.0f format:^NSString *(float v) {
        return [NSString stringWithFormat:@"%.0f px", v];
    } onChange:nil];
    [self addSliderCardTo:container atX:pad + colW + gap topY:y width:colW heading:@"Aim Range" valueRef:&AimDis lo:10.0f hi:500.0f format:^NSString *(float v) {
        return [NSString stringWithFormat:@"%.0f m", v];
    } onChange:nil];
    y += 52.0f + 9.0f;
    [self addSliderCardTo:container atX:pad topY:y width:colW heading:@"Aim Speed" valueRef:&AimSpeed lo:0.05f hi:1.0f format:^NSString *(float v) {
        return [NSString stringWithFormat:@"%.2f×", v];
    } onChange:nil];
    y += 52.0f + 9.0f;

    UILabel *targetLbl = ACSectionLabel(@"TARGETING");
    targetLbl.frame = CGRectMake(pad, y, 200.0f, 12.0f);
    [container addSubview:targetLbl];
    y += 17.0f;

    [self addSegmentCardTo:container atX:pad topY:y width:colW heading:@"Target Bone" options:@[@"Head", @"Neck", @"Chest"] selected:&AimTarget onChange:nil];
    [self addSegmentCardTo:container atX:pad + colW + gap topY:y width:colW heading:@"Aim Trigger" options:@[@"Always", @"Shooting", @"Aiming"] selected:&AimWhen onChange:nil];
    y += 48.0f + 9.0f;
    [self addSegmentCardTo:container atX:pad topY:y width:fullW heading:@"Aim Mode" options:@[@"Closest to Player", @"Closest to Crosshair"] selected:&AimMode onChange:nil];
    y += 48.0f + 10.0f;

    container.frame = CGRectMake(0, 0, contentW, y);
    scroll.contentSize = CGSizeMake(contentW, y);
}

- (void)buildVisualsPageInto:(UIView *)parent width:(CGFloat)contentW {
    UIScrollView *scroll = [self makePageScrollIn:parent contentWidth:contentW];
    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, contentW, 1.0f)];
    container.backgroundColor = UIColor.clearColor;
    [scroll addSubview:container];

    CGFloat pad = 18.0f;
    CGFloat gap = 9.0f;
    CGFloat colW = floorf((contentW - pad * 2.0f - gap) / 2.0f);
    CGFloat y = 4.0f;

    UILabel *secLbl = ACSectionLabel(@"OVERLAY MODULES");
    secLbl.frame = CGRectMake(pad, y + 4.0f, 200.0f, 12.0f);
    [container addSubview:secLbl];
    UIView *chip = [self makeActiveChipWithCount:[self aimcoreActiveCount]];
    chip.frame = CGRectMake(contentW - pad - 86.0f, y, 86.0f, 22.0f);
    [container addSubview:chip];
    y += 28.0f;

    CGFloat rowH = 44.0f, rowGap = 7.0f;
    [self addToggleCardTo:container atX:pad topY:y width:colW heading:@"ESP Enable" sub:@"Master overlay switch" flag:&enableESP];
    [self addToggleCardTo:container atX:pad + colW + gap topY:y width:colW heading:@"ESP Boxes" sub:@"2D box around enemies" flag:&ESPBox];
    y += rowH + rowGap;
    [self addToggleCardTo:container atX:pad topY:y width:colW heading:@"ESP Lines" sub:@"Snap lines to enemies" flag:&ESPLine];
    [self addToggleCardTo:container atX:pad + colW + gap topY:y width:colW heading:@"ESP Name" sub:@"Show player names" flag:&ESPName];
    y += rowH + rowGap;
    [self addToggleCardTo:container atX:pad topY:y width:colW heading:@"ESP Distance" sub:@"Distance in meters" flag:&ESPDistance];
    [self addToggleCardTo:container atX:pad + colW + gap topY:y width:colW heading:@"ESP Health" sub:@"Health bar indicator" flag:&ESPHealth];
    y += rowH + rowGap;
    [self addToggleCardTo:container atX:pad topY:y width:colW heading:@"ESP Skeleton" sub:@"Bone skeleton view" flag:&ESPSkeleton];
    y += rowH + rowGap + 8.0f;

    container.frame = CGRectMake(0, 0, contentW, y);
    scroll.contentSize = CGSizeMake(contentW, y);
}

- (void)buildUtilitiesPageInto:(UIView *)parent width:(CGFloat)contentW {
    UIScrollView *scroll = [self makePageScrollIn:parent contentWidth:contentW];
    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, contentW, 1.0f)];
    container.backgroundColor = UIColor.clearColor;
    [scroll addSubview:container];

    CGFloat pad = 18.0f;
    CGFloat fullW = contentW - pad * 2.0f;
    CGFloat y = 4.0f;

    UILabel *toolsLbl = ACSectionLabel(@"TOOLS");
    toolsLbl.frame = CGRectMake(pad, y, 200.0f, 12.0f);
    [container addSubview:toolsLbl];
    y += 17.0f;

    [self addToggleCardTo:container atX:pad topY:y width:fullW heading:@"Fast Weapon Swap" sub:@"Instantly reset weapon swap cooldown" flag:&swapweapon];
    y += 44.0f + 9.0f;

    [self addActionButtonTo:container atX:pad topY:y width:fullW heading:@"Reset Guest" icon:iconRestore action:^{
        if (gMenuController) PanelPresentGuestReset(gMenuController);
    }];
    y += 38.0f + 5.0f;

    UILabel *hintLbl = ACLabel(@"Resets the local guest login. Available on the login screen only.", ACFont(8.5f, UIFontWeightRegular), ACTextMuted());
    hintLbl.frame = CGRectMake(pad, y, fullW, 14.0f);
    hintLbl.adjustsFontSizeToFitWidth = YES;
    hintLbl.minimumScaleFactor = 0.8;
    [container addSubview:hintLbl];
    y += 26.0f;

    UILabel *unLbl = ACSectionLabel(@"UNAVAILABLE IN THIS OB56 BUILD");
    unLbl.frame = CGRectMake(pad, y, 320.0f, 12.0f);
    [container addSubview:unLbl];
    y += 17.0f;

    [container addSubview:ACInfoCard(pad, y, fullW, @"No Recoil", @"Not mapped in this OB56 build", ACWarning())];
    y += 44.0f + 7.0f;
    [container addSubview:ACInfoCard(pad, y, fullW, @"Force 120 FPS", @"Not available in this OB56 build", ACWarning())];
    y += 44.0f + 7.0f;
    [container addSubview:ACInfoCard(pad, y, fullW, @"Local Mode", @"No API, key or activation server required", ACAccent())];
    y += 44.0f + 10.0f;

    container.frame = CGRectMake(0, 0, contentW, y);
    scroll.contentSize = CGSizeMake(contentW, y);
}

- (void)buildAppearancePageInto:(UIView *)parent width:(CGFloat)contentW {
    UIScrollView *scroll = [self makePageScrollIn:parent contentWidth:contentW];
    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, contentW, 1.0f)];
    container.backgroundColor = UIColor.clearColor;
    [scroll addSubview:container];

    CGFloat pad = 18.0f;
    CGFloat fullW = contentW - pad * 2.0f;
    CGFloat y = 4.0f;

    [self addToggleCardTo:container atX:pad topY:y width:fullW heading:@"Streamproof" sub:@"Hide overlay from screen capture" flag:&StreamerMode];
    y += 44.0f + 10.0f;

    UILabel *secLbl = ACSectionLabel(@"INTERFACE");
    secLbl.frame = CGRectMake(pad, y, 200.0f, 12.0f);
    [container addSubview:secLbl];
    y += 17.0f;

    NSArray<NSString *> *langNames = @[
        LocalizedStringObjC(ENCRYPT_NS("English")),
        LocalizedStringObjC(ENCRYPT_NS("Portuguese")),
        LocalizedStringObjC(ENCRYPT_NS("Vietnamese")),
        LocalizedStringObjC(ENCRYPT_NS("Spanish"))
    ];
    int *langRef = (int *)&currentLanguage;
    [self addComboBoxTo:container topY:y heading:@"Language" options:langNames selected:langRef onChange:^(int newIndex) {
        currentLanguage = (AppLanguage)newIndex;
        if (gMenuController) {
            [gMenuController buildSidebar];
            [gMenuController updateContentView];
        }
    }];
    y += 16.0f + 34.0f + 10.0f;

    NSArray<NSString *> *colorNames = [self localizedColorNames];
    [self addComboBoxTo:container topY:y heading:@"THEME COLOR" options:colorNames selected:&selectedColorIndex onChange:^(int newIndex) {
        selectedColorIndex = newIndex;
        ACInitColors();
        if (newIndex >= 0 && newIndex < (int)colorValues.count) {
            gMenuController.panelAccentColor = colorValues[newIndex];
            panelAccentColor = colorValues[newIndex];
            strongColor = colorValues[newIndex];
        }
        if (gMenuController) {
            [gMenuController buildSidebar];
            [gMenuController updateContentView];
        }
    }];
    y += 16.0f + 34.0f + 10.0f;

    [self addSliderCardTo:container atX:pad topY:y width:fullW heading:@"Menu Transparency" valueRef:&menuAlpha lo:0.5f hi:1.0f format:^NSString *(float v) {
        return [NSString stringWithFormat:@"%.0f%%", v * 100.0f];
    } onChange:^(float newAlpha) {
        if (gMenuController) gMenuController.menuContainer.alpha = newAlpha;
    }];
    y += 52.0f + 10.0f;

    UILabel *sessionLbl = ACSectionLabel(@"SESSION");
    sessionLbl.frame = CGRectMake(pad, y, 200.0f, 12.0f);
    [container addSubview:sessionLbl];
    y += 17.0f;

    [self addActionButtonTo:container atX:pad topY:y width:fullW heading:@"Save Changes" icon:iconSave action:^{
        if (gMenuController) [gMenuController saveSettings];
    }];
    y += 38.0f + 8.0f;

    [self addActionButtonTo:container atX:pad topY:y width:fullW heading:@"Restore Defaults" icon:iconRestore action:^{
        if (!gMenuController) return;
        [gMenuController resetSettingsToDefaults];
        [gMenuController buildSidebar];
        [gMenuController updateContentView];
    }];
    y += 38.0f + 8.0f;

    container.frame = CGRectMake(0, 0, contentW, y);
    scroll.contentSize = CGSizeMake(contentW, y);
}

- (void)buildAccountPageInto:(UIView *)parent width:(CGFloat)contentW {
    UIScrollView *scroll = [self makePageScrollIn:parent contentWidth:contentW];
    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, contentW, 1.0f)];
    container.backgroundColor = UIColor.clearColor;
    [scroll addSubview:container];

    CGFloat pad = 18.0f;
    CGFloat fullW = contentW - pad * 2.0f;
    CGFloat y = 4.0f;
    BOOL ready = OB56RuntimeReady();

    // Profile card
    UIView *profile = [[UIView alloc] initWithFrame:CGRectMake(pad, y, fullW, 66.0f)];
    ACStyleCard(profile, 12.0f);
    UIView *avatar = [[UIView alloc] initWithFrame:CGRectMake(12.0f, 13.0f, 40.0f, 40.0f)];
    avatar.layer.cornerRadius = 12.0f;
    avatar.clipsToBounds = YES;
    CAGradientLayer *avGrad = [CAGradientLayer layer];
    avGrad.frame = avatar.bounds;
    avGrad.colors = @[
        (__bridge id)ACRGB(170, 122, 255, 1.0).CGColor,
        (__bridge id)ACRGB(104, 61, 245, 1.0).CGColor
    ];
    avGrad.startPoint = CGPointMake(0.0, 0.0);
    avGrad.endPoint = CGPointMake(1.0, 1.0);
    [avatar.layer addSublayer:avGrad];
    UILabel *avLetter = ACLabel([[NSString stringWithUTF8String:PanelTitle()] substringToIndex:1], ACFont(17.0f, UIFontWeightBold), UIColor.whiteColor);
    avLetter.frame = CGRectMake(0, 0, 40.0f, 40.0f);
    avLetter.textAlignment = NSTextAlignmentCenter;
    [avatar addSubview:avLetter];
    [profile addSubview:avatar];

    UILabel *nameLbl = ACLabel(@"Local Session", ACFont(14.0f, UIFontWeightSemibold), ACTextPrimary());
    nameLbl.frame = CGRectMake(62.0f, 13.0f, fullW - 62.0f - 96.0f, 20.0f);
    [profile addSubview:nameLbl];
    UILabel *modeLbl = ACLabel(@"OB56 · NO API · OFFLINE", ACFont(9.0f, UIFontWeightMedium), ACTextSecond());
    modeLbl.frame = CGRectMake(62.0f, 34.0f, fullW - 62.0f - 96.0f, 14.0f);
    [profile addSubview:modeLbl];

    UIView *statusChip = [[UIView alloc] initWithFrame:CGRectMake(fullW - 84.0f, 22.0f, 72.0f, 22.0f)];
    statusChip.backgroundColor = [(ready ? ACSuccess() : ACWarning()) colorWithAlphaComponent:0.13];
    statusChip.layer.cornerRadius = 11.0f;
    statusChip.layer.borderWidth = 1.0f;
    statusChip.layer.borderColor = [(ready ? ACSuccess() : ACWarning()) colorWithAlphaComponent:0.28].CGColor;
    UILabel *chipLbl = ACLabel(ready ? @"● READY" : @"● WAITING", [UIFont systemFontOfSize:8.5 weight:UIFontWeightSemibold], ready ? ACSuccess() : ACWarning());
    chipLbl.frame = CGRectMake(0, 0, 72.0f, 22.0f);
    chipLbl.textAlignment = NSTextAlignmentCenter;
    [statusChip addSubview:chipLbl];
    [profile addSubview:statusChip];
    [container addSubview:profile];
    y += 66.0f + 12.0f;

    UILabel *detailsLbl = ACSectionLabel(@"SESSION DETAILS");
    detailsLbl.frame = CGRectMake(pad, y, 200.0f, 12.0f);
    [container addSubview:detailsLbl];
    y += 17.0f;

    UIView *details = [[UIView alloc] initWithFrame:CGRectMake(pad, y, fullW, 92.0f)];
    ACStyleCard(details, 12.0f);
    [container addSubview:details];

    NSString *versionStr = (g_savedVersionName.size() > 0) ? [NSString stringWithUTF8String:g_savedVersionName.c_str()] : @"OB56 LOCAL";
    NSArray<NSString *> *keys = @[@"Build", @"Mode", @"Game Target", @"UnityFramework UUID"];
    NSArray<NSString *> *vals = @[versionStr, @"Local / No API", @"OB56", @"58BED749-D178-303A-A66E-5B9B513B92BC"];
    for (int i = 0; i < 4; i++) {
        CGFloat rowY = 7.0f + i * 20.0f;
        UILabel *kLbl = ACLabel(keys[i], ACFont(i == 3 ? 8.0f : 9.5f, UIFontWeightMedium), ACTextSecond());
        kLbl.frame = CGRectMake(12.0f, rowY, 106.0f, 16.0f);
        [details addSubview:kLbl];
        UILabel *vLbl = ACLabel(vals[i], ACFont(i == 3 ? 7.2f : 9.0f, UIFontWeightSemibold), i == 3 ? ACTextSecond() : ACAccent());
        vLbl.frame = CGRectMake(120.0f, rowY, fullW - 132.0f, 16.0f);
        vLbl.textAlignment = NSTextAlignmentRight;
        vLbl.adjustsFontSizeToFitWidth = YES;
        vLbl.minimumScaleFactor = 0.6;
        [details addSubview:vLbl];
        if (i < 3) {
            UIView *div = [[UIView alloc] initWithFrame:CGRectMake(12.0f, 26.0f + i * 20.0f, fullW - 24.0f, 0.5f)];
            div.backgroundColor = ACRGB(255, 255, 255, 0.05);
            [details addSubview:div];
        }
    }
    y += 92.0f + 10.0f;

    UIView *statusCard = ACInfoCard(pad, y, fullW, ready ? @"Matching game binary loaded" : @"Waiting for matching OB56 binary", ready ? @"All mapped features are available for this session." : @"Features stay inactive until the matching OB56 binary is loaded.", ready ? ACSuccess() : ACWarning());
    [container addSubview:statusCard];
    y += 44.0f + 10.0f;

    [self addActionButtonTo:container atX:pad topY:y width:fullW heading:@"Telegram Channel" icon:iconAccount action:^{
        PanelOpenChannel();
    }];
    y += 38.0f + 8.0f;

    UILabel *noteLbl = ACLabel(@"AIMCORE is built from the Monite OB56 source. Use responsibly.", ACFont(8.5f, UIFontWeightRegular), ACTextMuted());
    noteLbl.frame = CGRectMake(pad, y, fullW, 14.0f);
    noteLbl.adjustsFontSizeToFitWidth = YES;
    noteLbl.minimumScaleFactor = 0.8;
    [container addSubview:noteLbl];
    y += 24.0f;

    container.frame = CGRectMake(0, 0, contentW, y);
    scroll.contentSize = CGSizeMake(contentW, y);
}

#pragma mark - Pan / close

- (void)handlePan:(UIPanGestureRecognizer *)gesture {
    UIView *target = gesture.view;
    CGPoint touchPoint = [gesture locationInView:target];
    UIView *touchedView = [target hitTest:touchPoint withEvent:nil];
    UIView *probe = touchedView;
    while (probe && probe != target) {
        if ([probe isKindOfClass:[UIButton class]] || [probe isKindOfClass:[UISlider class]] || [probe isKindOfClass:[UISegmentedControl class]] || [probe isKindOfClass:[UISwitch class]]) {
            return;
        }
        probe = probe.superview;
    }

    CGPoint globalTouch = [gesture locationInView:self.view];
    if (gesture.state == UIGestureRecognizerStateBegan) {
        initialTouchPoint = globalTouch;
    } else if (gesture.state == UIGestureRecognizerStateChanged) {
        CGFloat dx = globalTouch.x - initialTouchPoint.x;
        CGFloat dy = globalTouch.y - initialTouchPoint.y;
        CGPoint newCenter = CGPointMake(self.menuContainer.center.x + dx, self.menuContainer.center.y + dy);
        CGFloat screenW = self.view.bounds.size.width;
        CGFloat screenH = self.view.bounds.size.height;
        CGFloat halfW = menuWidth * 0.35f;
        CGFloat halfH = menuHeight * 0.35f;
        newCenter.x = fmaxf(halfW, fminf(screenW - halfW, newCenter.x));
        newCenter.y = fmaxf(halfH, fminf(screenH - halfH, newCenter.y));
        self.menuContainer.center = newCenter;
        initialTouchPoint = globalTouch;

        for (UIView *overlay in self.view.subviews) {
            if (overlay.tag == 100000 && !overlay.hidden) {
                NSArray *refs = overlay.accessibilityElements;
                if (refs.count >= 2) {
                    UIView *comboContainer = refs[0];
                    UIView *dropdown = refs[1];
                    CGRect containerInWindow = [comboContainer convertRect:comboContainer.bounds toView:self.view];
                    dropdown.frame = CGRectMake(containerInWindow.origin.x,
                                                containerInWindow.origin.y + comboContainer.frame.size.height + 4.0f,
                                                dropdown.frame.size.width,
                                                dropdown.frame.size.height);
                }
            }
        }
    }
}

#pragma mark - Assets

- (void)preloadIconsAndFonts {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        iconEye     = [self imageFromBase64:ICON_EYE_BASE64];
        iconAimbot  = [self imageFromBase64:ICON_CROSSHAIR_BASE64];
        iconMisc    = [self imageFromBase64:ICON_MISC_BASE64];
        iconWeapon  = [self imageFromBase64:ICON_WEAPON_BASE64];
        iconSettings= [self imageFromBase64:ICON_SETTINGS_BASE64];
        iconAccount = [self imageFromBase64:ICON_ACCOUNT_BASE64];
        iconVersion = [self imageFromBase64:ICON_VERSION_BASE64];
        iconCheck   = [self imageFromBase64:ICON_CHECK_BASE64];
        iconWarning = [self imageFromBase64:ICON_WARNING_BASE64];
        iconSave    = [self imageFromBase64:ICON_SAVE_BASE64];
        iconRestore = [self imageFromBase64:ICON_RESTORE_BASE64];
        arrowDown   = [self imageFromBase64:ICON_ARROWDOWN_BASE64];

        fontRegular  = [self registerFontFromBase64:InterRegular_base64 name:@"Inter-Regular" size:14];
        fontSemiBold = [self registerFontFromBase64:InterSemiBold_base64 name:@"Inter-SemiBold" size:14];
    });
}

- (UIImage *)imageFromBase64:(const char *)base64 {
    NSString *base64Str = [NSString stringWithUTF8String:base64];
    NSData *data = [[NSData alloc] initWithBase64EncodedString:base64Str options:0];
    return [UIImage imageWithData:data];
}

- (UIFont *)registerFontFromBase64:(const char *)base64 name:(NSString *)fontName size:(CGFloat)size {
    NSString *base64Str = [NSString stringWithUTF8String:base64];
    NSData *fontData = [[NSData alloc] initWithBase64EncodedString:base64Str options:0];
    if (!fontData) return [UIFont systemFontOfSize:size];

    CGDataProviderRef provider = CGDataProviderCreateWithCFData((__bridge CFDataRef)fontData);
    CGFontRef font = CGFontCreateWithDataProvider(provider);
    if (font) {
        CTFontManagerRegisterGraphicsFont(font, NULL);
        UIFont *customFont = [UIFont fontWithName:fontName size:size];
        CGFontRelease(font);
        CGDataProviderRelease(provider);
        return customFont ?: [UIFont systemFontOfSize:size];
    }

    CGDataProviderRelease(provider);
    return [UIFont systemFontOfSize:size];
}

@end

__attribute__((constructor))
static void __loadAssetsOnce(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        __strong id obj = [[_m1Bf03WvGkXe alloc] init];
        [obj preloadIconsAndFonts];
    });
}
