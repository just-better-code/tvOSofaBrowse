#import "BrowserPreferencesStore.h"
#import "BrowserLiveDiagnostics.h"
#import <math.h>

static NSString * const kUserAgentDefaultsKey = @"UserAgent";
static NSString * const kMobileModeDefaultsKey = @"MobileMode";
static NSString * const kUserAgentBySiteDefaultsKey = @"UserAgentBySite";
static NSString * const kWebsiteLanguageDefaultsKey = @"WebsiteLanguage";
static NSString * const kStrictWebsiteLanguageDefaultsKey = @"StrictWebsiteLanguage";

@interface BrowserSiteDomain : NSObject
+ (NSString *)registrableDomainForHost:(NSString *)host;
@end
static NSString * const kTextFontSizeDefaultsKey = @"TextFontSize";
static NSString * const kPageZoomByHostDefaultsKey = @"PageZoomByHost";
static NSString * const kAdBlockEnabledDefaultsKey = @"AdBlockEnabled";
static NSString * const kCursorMagnifierEnabledDefaultsKey = @"CursorMagnifierEnabled";
static NSString * const kAutomaticWebVLCDefaultsKey = @"BrowserAutomaticWebVLC";
static NSString * const kNightModeDefaultsKey = @"BrowserVLCNightMode";
static NSString * const kDontShowHintsOnLaunchDefaultsKey = @"DontShowHintsOnLaunch";
static NSString * const kDebugEnabledDefaultsKey = @"BrowserDebugEnabled";
static NSString * const kExitIframeFullscreenByHostDefaultsKey = @"AutomaticallyExitIframeFullscreenByHost";
static NSString * const kWebQualityByHostDefaultsKey = @"WebQualityByHost";
static NSString * const kHomepageDefaultsKey = @"homepage";

static NSUInteger const kDefaultTextFontSize = 100;
static NSUInteger const kMinimumTextFontSize = 50;
static NSUInteger const kMaximumTextFontSize = 200;

NSNotificationName const BrowserDebugEnabledDidChangeNotification = @"BrowserDebugEnabledDidChangeNotification";

@implementation BrowserPreferencesStore

+ (NSString *)desktopUserAgent {
    return @"Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15";
}

+ (NSString *)firefoxUserAgent {
    return @"Mozilla/5.0 (Macintosh; Intel Mac OS X 10.15; rv:146.0) Gecko/20100101 Firefox/146.0";
}

+ (NSString *)chromeUserAgent {
    return @"Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36";
}

+ (NSString *)mobileUserAgent {
    return @"Mozilla/5.0 (iPad; CPU OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1";
}

+ (BOOL)automaticWebVLCEnabled {
    NSNumber *value = [NSUserDefaults.standardUserDefaults objectForKey:kAutomaticWebVLCDefaultsKey];
    return value == nil ? YES : value.boolValue;
}

+ (void)setAutomaticWebVLCEnabled:(BOOL)enabled {
    [NSUserDefaults.standardUserDefaults setBool:enabled forKey:kAutomaticWebVLCDefaultsKey];
}

+ (BOOL)nightModeEnabled {
    return [NSUserDefaults.standardUserDefaults boolForKey:kNightModeDefaultsKey];
}

+ (void)setNightModeEnabled:(BOOL)enabled {
    [NSUserDefaults.standardUserDefaults setBool:enabled forKey:kNightModeDefaultsKey];
}

+ (BOOL)debugEnabled {
    NSNumber *value = [NSUserDefaults.standardUserDefaults objectForKey:kDebugEnabledDefaultsKey];
    return value == nil ? YES : value.boolValue;
}

- (BOOL)debugEnabled { return BrowserPreferencesStore.debugEnabled; }

- (void)setDebugEnabled:(BOOL)enabled {
    [[self defaults] setBool:enabled forKey:kDebugEnabledDefaultsKey];
    [BrowserLiveDiagnostics settingsChanged];
    [[self defaults] synchronize];
    [NSNotificationCenter.defaultCenter postNotificationName:BrowserDebugEnabledDidChangeNotification object:self];
}

- (NSUserDefaults *)defaults {
    return [NSUserDefaults standardUserDefaults];
}

- (NSString *)userAgentSiteForURL:(NSURL *)URL {
    NSString *host = [self pageZoomHostForURL:URL];
    return host ? [BrowserSiteDomain registrableDomainForHost:host] : nil;
}

- (NSString *)userAgentForURL:(NSURL *)URL {
    NSString *site = [self userAgentSiteForURL:URL];
    NSString *profile = site ? [[self defaults] dictionaryForKey:kUserAgentBySiteDefaultsKey][site] : nil;
    if ([profile isEqual:@"ipad"]) return BrowserPreferencesStore.mobileUserAgent;
    if ([profile isEqual:@"firefox"]) return BrowserPreferencesStore.firefoxUserAgent;
    if ([profile isEqual:@"chrome"]) return BrowserPreferencesStore.chromeUserAgent;
    return BrowserPreferencesStore.desktopUserAgent;
}

- (void)setUserAgent:(NSString *)userAgent forURL:(NSURL *)URL {
    NSString *site = [self userAgentSiteForURL:URL];
    if (!site) return;
    NSMutableDictionary *values = [[[self defaults] dictionaryForKey:kUserAgentBySiteDefaultsKey] mutableCopy]
        ?: [NSMutableDictionary dictionary];
    if ([userAgent isEqualToString:BrowserPreferencesStore.mobileUserAgent]) values[site] = @"ipad";
    else if ([userAgent isEqualToString:BrowserPreferencesStore.firefoxUserAgent]) values[site] = @"firefox";
    else if ([userAgent isEqualToString:BrowserPreferencesStore.chromeUserAgent]) values[site] = @"chrome";
    else [values removeObjectForKey:site];
    [[self defaults] setObject:values forKey:kUserAgentBySiteDefaultsKey];
    [[self defaults] synchronize];
}

- (void)migrateLegacyUserAgentForURL:(NSURL *)URL {
    NSString *legacy = [[self defaults] stringForKey:kUserAgentDefaultsKey];
    BOOL mobile = [[self defaults] boolForKey:kMobileModeDefaultsKey];
    if ((legacy.length || mobile) && [self userAgentSiteForURL:URL]) {
        [self setUserAgent:mobile ? BrowserPreferencesStore.mobileUserAgent : legacy forURL:URL];
    }
    [[self defaults] removeObjectForKey:kUserAgentDefaultsKey];
    [[self defaults] removeObjectForKey:kMobileModeDefaultsKey];
}

+ (NSString *)normalizedWebsiteLanguage:(NSString *)language {
    NSString *tag = [[language stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]
        stringByReplacingOccurrencesOfString:@"_" withString:@"-"];
    if (!tag.length) return @"";
    if (tag.length > 35 || [tag rangeOfString:@"^[A-Za-z]{2,3}(-[A-Za-z0-9]{2,8})*$" options:NSRegularExpressionSearch].location == NSNotFound) return nil;
    NSString *canonical = [[NSLocale canonicalLanguageIdentifierFromString:tag] stringByReplacingOccurrencesOfString:@"_" withString:@"-"];
    NSString *primary = [canonical componentsSeparatedByString:@"-"].firstObject.lowercaseString;
    if ([@[@"ru", @"rus"] containsObject:primary]) return nil;
    return canonical;
}

- (NSString *)websiteLanguage {
    NSString *stored = [[self defaults] stringForKey:kWebsiteLanguageDefaultsKey] ?: @"";
    return [BrowserPreferencesStore normalizedWebsiteLanguage:stored] ?: @"";
}

- (void)setWebsiteLanguage:(NSString *)language {
    NSString *tag = [BrowserPreferencesStore normalizedWebsiteLanguage:language];
    if (!tag) return;
    [[self defaults] setObject:tag forKey:kWebsiteLanguageDefaultsKey];
    [[self defaults] synchronize];
}

- (NSString *)effectiveWebsiteLanguage {
    if (self.websiteLanguage.length) return self.websiteLanguage;
    for (NSString *preferred in NSLocale.preferredLanguages) {
        NSString *language = [BrowserPreferencesStore normalizedWebsiteLanguage:preferred];
        if (language.length) return language;
    }
    return @"en";
}

- (BOOL)strictWebsiteLanguageEnabled {
    NSNumber *value = [[self defaults] objectForKey:kStrictWebsiteLanguageDefaultsKey];
    return value == nil ? YES : value.boolValue;
}

- (void)setStrictWebsiteLanguageEnabled:(BOOL)enabled {
    [[self defaults] setBool:enabled forKey:kStrictWebsiteLanguageDefaultsKey];
    [[self defaults] synchronize];
}

- (NSUInteger)textFontSize {
    NSNumber *textFontSizeValue = [[self defaults] objectForKey:kTextFontSizeDefaultsKey];
    if (textFontSizeValue == nil) {
        return kDefaultTextFontSize;
    }
    NSUInteger textFontSize = textFontSizeValue.unsignedIntegerValue;
    return MIN(kMaximumTextFontSize, MAX(kMinimumTextFontSize, textFontSize));
}

- (void)setTextFontSize:(NSUInteger)textFontSize {
    textFontSize = MIN(kMaximumTextFontSize, MAX(kMinimumTextFontSize, textFontSize));
    [[self defaults] setObject:@(textFontSize) forKey:kTextFontSizeDefaultsKey];
    [[self defaults] synchronize];
}

- (NSString *)pageZoomHostForURL:(NSURL *)URL {
    NSString *scheme = URL.scheme.lowercaseString;
    if (![scheme isEqualToString:@"http"] && ![scheme isEqualToString:@"https"]) return nil;
    NSString *host = URL.host.lowercaseString;
    // A trailing DNS dot refers to the same host. Keep distinct subdomains separate.
    while ([host hasSuffix:@"."]) host = [host substringToIndex:host.length - 1];
    return host.length > 0 ? host : nil;
}

- (NSUInteger)pageZoomPercentForURL:(NSURL *)URL {
    NSString *host = [self pageZoomHostForURL:URL];
    if (host == nil) return 100;
    NSDictionary *values = [[self defaults] dictionaryForKey:kPageZoomByHostDefaultsKey];
    id storedValue = values[host];
    NSUInteger value = [storedValue isKindOfClass:NSNumber.class] ? [storedValue unsignedIntegerValue] : 100;
    return MIN((NSUInteger)200, MAX((NSUInteger)50, value));
}

- (void)setPageZoomPercent:(NSUInteger)percent forURL:(NSURL *)URL {
    NSString *host = [self pageZoomHostForURL:URL];
    if (host == nil) return;
    NSMutableDictionary *values = [[[self defaults] dictionaryForKey:kPageZoomByHostDefaultsKey] mutableCopy]
        ?: [NSMutableDictionary dictionary];
    NSUInteger value = MIN((NSUInteger)200, MAX((NSUInteger)50, percent));
    if (value == 100) [values removeObjectForKey:host];
    else values[host] = @(value);
    [[self defaults] setObject:values forKey:kPageZoomByHostDefaultsKey];
    [[self defaults] synchronize];
}

- (NSNumber *)playerVolumeForURL:(NSURL *)URL {
    NSString *host = [self pageZoomHostForURL:URL];
    id value = host ? [[self defaults] dictionaryForKey:@"PlayerVolumeByHost"][host] : nil;
    return [value isKindOfClass:NSNumber.class] && isfinite([value doubleValue])
        ? @(MIN(1, MAX(0, [value doubleValue]))) : nil;
}

- (void)setPlayerVolume:(double)volume forURL:(NSURL *)URL {
    NSString *host = [self pageZoomHostForURL:URL];
    if (!host || !isfinite(volume)) return;
    NSNumber *value = @(MIN(1, MAX(0, volume)));
    if ([[self playerVolumeForURL:URL] isEqual:value]) return;
    NSMutableDictionary *values = [[[self defaults] dictionaryForKey:@"PlayerVolumeByHost"] mutableCopy]
        ?: [NSMutableDictionary dictionary];
    values[host] = value;
    [[self defaults] setObject:values forKey:@"PlayerVolumeByHost"];
}

- (BrowserWebQuality)webQualityForURL:(NSURL *)URL {
    NSString *host = [self pageZoomHostForURL:URL];
    id value = host ? [[self defaults] dictionaryForKey:kWebQualityByHostDefaultsKey][host] : nil;
    if ([value isEqual:@"best"]) return BrowserWebQualityBest;
    if ([value isEqual:@"data-saver"]) return BrowserWebQualityDataSaver;
    return BrowserWebQualityAuto;
}

- (void)setWebQuality:(BrowserWebQuality)quality forURL:(NSURL *)URL {
    NSString *host = [self pageZoomHostForURL:URL];
    if (!host) return;
    NSMutableDictionary *values = [[[self defaults] dictionaryForKey:kWebQualityByHostDefaultsKey] mutableCopy]
        ?: [NSMutableDictionary dictionary];
    switch (quality) {
        case BrowserWebQualityAuto: [values removeObjectForKey:host]; break;
        case BrowserWebQualityDataSaver: values[host] = @"data-saver"; break;
        case BrowserWebQualityBest: values[host] = @"best"; break;
    }
    [[self defaults] setObject:values forKey:kWebQualityByHostDefaultsKey];
}

- (BOOL)automaticallyExitIframeFullscreenForURL:(NSURL *)URL {
    NSString *host = [self pageZoomHostForURL:URL];
    id value = host ? [[self defaults] dictionaryForKey:kExitIframeFullscreenByHostDefaultsKey][host] : nil;
    return ![value isKindOfClass:NSNumber.class] || [value boolValue];
}

- (void)setAutomaticallyExitIframeFullscreen:(BOOL)enabled forURL:(NSURL *)URL {
    NSString *host = [self pageZoomHostForURL:URL];
    if (!host) return;
    NSMutableDictionary *values = [[[self defaults] dictionaryForKey:kExitIframeFullscreenByHostDefaultsKey] mutableCopy]
        ?: [NSMutableDictionary dictionary];
    if (enabled) [values removeObjectForKey:host];
    else values[host] = @NO;
    [[self defaults] setObject:values forKey:kExitIframeFullscreenByHostDefaultsKey];
}

- (void)clearSitePreferencesForURL:(NSURL *)URL {
    NSString *host = URL ? [self pageZoomHostForURL:URL] : nil;
    if (URL && !host) return;
    if (!URL) [[self defaults] removeObjectForKey:kUserAgentBySiteDefaultsKey];
    else [self setUserAgent:BrowserPreferencesStore.desktopUserAgent forURL:URL];
    for (NSString *key in @[kPageZoomByHostDefaultsKey, @"PlayerVolumeByHost", kExitIframeFullscreenByHostDefaultsKey,
                             kWebQualityByHostDefaultsKey]) {
        if (!URL) { [[self defaults] removeObjectForKey:key]; continue; }
        NSMutableDictionary *values = [[[self defaults] dictionaryForKey:key] mutableCopy];
        for (NSString *savedHost in values.allKeys) {
            if ([savedHost isEqualToString:host] || [savedHost hasSuffix:[@"." stringByAppendingString:host]]) {
                [values removeObjectForKey:savedHost];
            }
        }
        if (values) [[self defaults] setObject:values forKey:key];
    }
}

- (BOOL)adBlockEnabled {
    return [[self defaults] boolForKey:kAdBlockEnabledDefaultsKey];
}

- (void)setAdBlockEnabled:(BOOL)adBlockEnabled {
    [[self defaults] setBool:adBlockEnabled forKey:kAdBlockEnabledDefaultsKey];
    [[self defaults] synchronize];
}

- (BOOL)cursorMagnifierEnabled {
    return [[self defaults] boolForKey:kCursorMagnifierEnabledDefaultsKey];
}

- (void)setCursorMagnifierEnabled:(BOOL)cursorMagnifierEnabled {
    [[self defaults] setBool:cursorMagnifierEnabled forKey:kCursorMagnifierEnabledDefaultsKey];
}

- (BOOL)dontShowHintsOnLaunch {
    return [[self defaults] boolForKey:kDontShowHintsOnLaunchDefaultsKey];
}

- (void)setDontShowHintsOnLaunch:(BOOL)dontShowHintsOnLaunch {
    [[self defaults] setBool:dontShowHintsOnLaunch forKey:kDontShowHintsOnLaunchDefaultsKey];
    [[self defaults] synchronize];
}

- (NSString *)homePageURLString {
    NSString *value = [[self defaults] stringForKey:kHomepageDefaultsKey];
    return value ?: @"";
}

- (void)setHomePageURLString:(NSString *)homePageURLString {
    [[self defaults] setObject:homePageURLString ?: @"" forKey:kHomepageDefaultsKey];
    [[self defaults] synchronize];
}

@end

void BrowserDebugLog(NSString *format, ...) {
    if (!BrowserPreferencesStore.debugEnabled || !BrowserLiveDiagnostics.enabled) return;
    va_list arguments;
    va_start(arguments, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:arguments];
    va_end(arguments);
    [BrowserLiveDiagnostics record:message];
}
