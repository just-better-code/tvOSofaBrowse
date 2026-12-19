#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, BrowserWebQuality) {
    BrowserWebQualityBest,
    BrowserWebQualityAuto,
    BrowserWebQualityDataSaver,
};

@interface BrowserPreferencesStore : NSObject

+ (NSString *)desktopUserAgent;
+ (NSString *)firefoxUserAgent;
+ (NSString *)chromeUserAgent;
+ (NSString *)mobileUserAgent;
+ (BOOL)debugEnabled;
+ (BOOL)automaticWebVLCEnabled;
+ (void)setAutomaticWebVLCEnabled:(BOOL)enabled;
+ (BOOL)nightModeEnabled;
+ (void)setNightModeEnabled:(BOOL)enabled;

- (NSString *)userAgentForURL:(nullable NSURL *)URL;
- (void)setUserAgent:(NSString *)userAgent forURL:(NSURL *)URL;
- (nullable NSString *)userAgentSiteForURL:(nullable NSURL *)URL;
- (void)migrateLegacyUserAgentForURL:(nullable NSURL *)URL;
// Empty means follow the system language. Otherwise use a single BCP 47 tag.
@property (nonatomic, copy) NSString *websiteLanguage;
@property (nonatomic, readonly) NSString *effectiveWebsiteLanguage;
@property (nonatomic) BOOL strictWebsiteLanguageEnabled;
+ (nullable NSString *)normalizedWebsiteLanguage:(NSString *)language;
@property (nonatomic) NSUInteger textFontSize;
// Page zoom belongs to the top-level HTTP(S) host, shared across its tabs.
- (NSUInteger)pageZoomPercentForURL:(nullable NSURL *)URL;
- (void)setPageZoomPercent:(NSUInteger)percent forURL:(nullable NSURL *)URL;
// Player volume belongs to the page host, including its embedded players.
- (nullable NSNumber *)playerVolumeForURL:(nullable NSURL *)URL;
- (void)setPlayerVolume:(double)volume forURL:(nullable NSURL *)URL;
- (BrowserWebQuality)webQualityForURL:(nullable NSURL *)URL;
- (void)setWebQuality:(BrowserWebQuality)quality forURL:(nullable NSURL *)URL;
// nil clears the per-site preferences for every host.
- (void)clearSitePreferencesForURL:(nullable NSURL *)URL;
// Automatic web VLC completion exits website fullscreen by default, per page host.
- (BOOL)automaticallyExitIframeFullscreenForURL:(nullable NSURL *)URL;
- (void)setAutomaticallyExitIframeFullscreen:(BOOL)enabled forURL:(nullable NSURL *)URL;
@property (nonatomic) BOOL adBlockEnabled;
@property (nonatomic) BOOL cursorMagnifierEnabled;
@property (nonatomic) BOOL dontShowHintsOnLaunch;
@property (nonatomic) BOOL debugEnabled;
@property (nonatomic, copy) NSString *homePageURLString;


@end

FOUNDATION_EXPORT NSNotificationName const BrowserDebugEnabledDidChangeNotification;

/// Temporary, sanitized events for the opt-in paired LAN receiver. No disk log.
/// See docs/agent/LIVE_DIAGNOSTICS.md before adding a producer.
FOUNDATION_EXPORT void BrowserDebugLog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);

NS_ASSUME_NONNULL_END
