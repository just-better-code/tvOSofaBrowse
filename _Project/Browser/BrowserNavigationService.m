#import "BrowserNavigationService.h"

#import "BrowserPreferencesStore.h"
#import "BrowserWebsiteLanguage.h"
#import "BrowserTabViewModel.h"
#import "BrowserHistoryStore.h"


@interface BrowserNavigationService ()

@property (nonatomic) BrowserPreferencesStore *preferencesStore;

@end

@implementation BrowserNavigationService

- (instancetype)init {
    return [self initWithPreferencesStore:[BrowserPreferencesStore new]];
}

- (instancetype)initWithPreferencesStore:(BrowserPreferencesStore *)preferencesStore {
    self = [super init];
    if (self) {
        _preferencesStore = preferencesStore ?: [BrowserPreferencesStore new];
    }
    return self;
}

- (NSURLRequest *)homePageRequest {
    NSString *homePageURLString = self.preferencesStore.homePageURLString;
    if (homePageURLString.length == 0) {
        homePageURLString = @"http://www.google.com";
    }
    return [self requestForURLString:homePageURLString];
}

- (NSURLRequest *)requestForAddressOrSearchString:(NSString *)input {
    NSString *text = [self trimmedString:input];
    if (!text.length) return nil;
    NSString *lowercase = text.lowercaseString;
    BOOL explicitWebURL = [lowercase hasPrefix:@"http://"] || [lowercase hasPrefix:@"https://"];
    if (explicitWebURL || [text rangeOfCharacterFromSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].location == NSNotFound) {
        NSURLComponents *components = [NSURLComponents componentsWithString:explicitWebURL ? text : [@"http://" stringByAppendingString:text]];
        NSString *host = components.host;
        BOOL hasAddressHost = host.length && (explicitWebURL || [host containsString:@"."] ||
            [host containsString:@":"] || [host.lowercaseString isEqualToString:@"localhost"] || components.port != nil);
        if (hasAddressHost && components.URL) return [self requestForURLString:components.URL.absoluteString];
    }
    return [self googleSearchRequestForQuery:text];
}

- (NSURLRequest *)googleSearchRequestForQuery:(NSString *)query {
    NSString *text = [self trimmedString:query];
    if (text.length == 0) return nil;
    NSURLComponents *components = [NSURLComponents componentsWithString:@"https://www.google.com/search"];
    NSString *language = BrowserGoogleLanguage(self.preferencesStore.effectiveWebsiteLanguage);
    NSMutableArray *items = [NSMutableArray arrayWithObject:[NSURLQueryItem queryItemWithName:@"q" value:text]];
    if (language.length) [items addObject:[NSURLQueryItem queryItemWithName:@"hl" value:language]];
    // Google can restrict ordinary search results to the two preferred languages.
    // Use known result-filter tags; unknown custom codes still get hl and HTTP preferences.
    NSString *filter = BrowserGoogleLanguageFilter(language);
    if (self.preferencesStore.strictWebsiteLanguageEnabled && filter.length)
        [items addObject:[NSURLQueryItem queryItemWithName:@"lr" value:filter]];
    components.queryItems = items;
    components.percentEncodedQuery = [components.percentEncodedQuery stringByReplacingOccurrencesOfString:@"+" withString:@"%2B"];
    return [self requestForURLString:components.URL.absoluteString];
}

- (NSURLRequest *)googleSearchRequestForFailedRequestURLString:(NSString *)requestURLString {
    NSString *searchQuery = [self trimmedString:requestURLString];
    if (searchQuery.length == 0) {
        return nil;
    }
    
    if ([searchQuery hasSuffix:@"/"]) {
        searchQuery = [searchQuery substringToIndex:searchQuery.length - 1];
    }
    searchQuery = [searchQuery stringByReplacingOccurrencesOfString:@"http://" withString:@""];
    searchQuery = [searchQuery stringByReplacingOccurrencesOfString:@"https://" withString:@""];
    searchQuery = [searchQuery stringByReplacingOccurrencesOfString:@"www." withString:@""];
    
    return [self googleSearchRequestForQuery:searchQuery];
}

- (void)updateTab:(BrowserTabViewModel *)tab
    withPageTitle:(NSString *)pageTitle
  currentURLString:(NSString *)currentURLString {
    if (tab == nil) {
        return;
    }
    
    NSString *safeTitle = pageTitle ?: @"";
    NSString *safeURLString = currentURLString ?: @"";
    tab.title = safeTitle.length > 0 ? safeTitle : @"New Tab";
    tab.URLString = safeURLString;
    
    [self persistHistoryItemWithURLString:safeURLString title:safeTitle];
}

- (BOOL)shouldIgnoreLoadError:(NSError *)error {
    NSInteger errorCode = error.code;
    return errorCode == NSURLErrorCancelled || errorCode == 204;
}

- (NSURLRequest *)requestForURLString:(NSString *)URLString {
    NSURL *URL = [NSURL URLWithString:URLString];
    if (URL == nil) {
        return nil;
    }

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:URL];
    NSString *userAgent = [self.preferencesStore userAgentForURL:URL];
    if (userAgent.length > 0) {
        [request setValue:userAgent forHTTPHeaderField:@"User-Agent"];
    }
    NSString *language = self.preferencesStore.effectiveWebsiteLanguage;
    [request setValue:BrowserWebsiteAcceptLanguage(language) forHTTPHeaderField:@"Accept-Language"];
    return request;
}

- (NSString *)trimmedString:(NSString *)string {
    if (string == nil) {
        return @"";
    }
    return [string stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (void)persistHistoryItemWithURLString:(NSString *)URLString title:(NSString *)title {
    [[BrowserHistoryStore sharedStore] recordURLString:URLString title:title];
}

@end
