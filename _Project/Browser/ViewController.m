//
//  ViewController.m
//  Browser
//
//  Created by Steven Troughton-Smith on 20/09/2015.
//  Improved by Jip van Akker on 14/10/2015 through 10/01/2019
//

#import "BrowserMenuCoordinator.h"
#import "BrowserFullscreenMediaControlsController.h"
#import "BrowserDOMInteractionService.h"
#import "BrowserHistoryStore.h"
#import "BrowserNavigationService.h"
#import "BrowserNativeStartPageView.h"
#import "BrowserAddressSearchViewController.h"
#import "BrowserWebsiteLanguage.h"
#import "BrowserPageActionCoordinator.h"
#import "BrowserPreferencesStore.h"
#import "BrowserRemoteInputController.h"
#import "BrowserSessionStore.h"
#import "BrowserTabViewModel.h"
#import "BrowserTabCoordinator.h"
#import "BrowserTabOverviewController.h"
#import "BrowserTorrentLibraryViewController.h"
#import "BrowserVLCPlayerViewController.h"
#import "BrowserTorrentManager.h"
#import "BrowserUsageGuideViewController.h"
#import "BrowserViewModel.h"
#import "ViewController.h"

static BOOL BrowserMediaSameOrigin(NSURL *a, NSURL *b) {
    NSInteger aPort = a.port ? a.port.integerValue : ([a.scheme.lowercaseString isEqualToString:@"https"] ? 443 : 80);
    NSInteger bPort = b.port ? b.port.integerValue : ([b.scheme.lowercaseString isEqualToString:@"https"] ? 443 : 80);
    return [a.scheme.lowercaseString isEqualToString:b.scheme.lowercaseString] &&
        [a.host.lowercaseString isEqualToString:b.host.lowercaseString] && aPort == bPort;
}
static NSString *BrowserMediaReferrer(NSURL *document, NSURL *media, NSString *policy) {
    if (!document.host.length || ![@[@"http", @"https"] containsObject:document.scheme.lowercaseString]) return nil;
    BOOL sameOrigin = BrowserMediaSameOrigin(document, media);
    BOOL downgrade = [document.scheme.lowercaseString isEqualToString:@"https"] && ![media.scheme.lowercaseString isEqualToString:@"https"];
    if ([policy isEqualToString:@"no-referrer"] || ([policy isEqualToString:@"same-origin"] && !sameOrigin)) return nil;
    BOOL full = NO;
    if ([policy isEqualToString:@"unsafe-url"]) full = YES;
    else if ([policy isEqualToString:@"no-referrer-when-downgrade"]) { if (downgrade) return nil; full = YES; }
    else if ([policy isEqualToString:@"same-origin"]) full = YES;
    else if ([policy isEqualToString:@"origin"]) full = NO;
    else if ([policy isEqualToString:@"origin-when-cross-origin"]) full = sameOrigin;
    else if ([policy isEqualToString:@"strict-origin"]) { if (downgrade) return nil; }
    else { if (downgrade) return nil; full = sameOrigin; }
    NSURLComponents *components = [NSURLComponents componentsWithURL:document resolvingAgainstBaseURL:NO];
    components.user = nil; components.password = nil; components.fragment = nil;
    if (!full) { components.path = @"/"; components.query = nil; }
    return components.URL.absoluteString;
}
static NSArray<NSHTTPCookie *> *BrowserMediaCookies(NSArray<NSHTTPCookie *> *cookies, NSURL *URL) {
    NSString *host = URL.host.lowercaseString;
    NSString *path = URL.path.length ? URL.path : @"/";
    return [cookies filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSHTTPCookie *cookie, NSDictionary *bindings) {
        NSString *domain = cookie.domain.lowercaseString;
        BOOL domainCookie = [domain hasPrefix:@"."];
        if (domainCookie) domain = [domain substringFromIndex:1];
        if (!domain.length || (![host isEqualToString:domain] &&
            !(domainCookie && [host hasSuffix:[@"." stringByAppendingString:domain]]))) return NO;
        NSString *cookiePath = cookie.path.length ? cookie.path : @"/";
        BOOL matchesPath = [path isEqualToString:cookiePath] || ([path hasPrefix:cookiePath] &&
            ([cookiePath hasSuffix:@"/"] || (path.length > cookiePath.length && [path characterAtIndex:cookiePath.length] == '/')));
        return matchesPath && (!cookie.isSecure || [URL.scheme.lowercaseString isEqualToString:@"https"]) &&
            (!cookie.expiresDate || [cookie.expiresDate timeIntervalSinceNow] > 0);
    }]];
}

static NSString * const kBrowserGlobalSelectPressEndedNotification = @"BrowserGlobalSelectPressEndedNotification";
static NSString * const kBrowserGlobalDirectionalPressBeganNotification = @"BrowserGlobalDirectionalPressBeganNotification";

static UIColor *kTextColor(void) {
    if (@available(tvOS 13, *)) {
        return UIColor.labelColor;
    } else {
        return UIColor.blackColor;
    }
}

@interface ViewController () <BrowserMenuCoordinatorHost, BrowserPageActionCoordinatorHost, BrowserRemoteInputControllerHost, BrowserTabCoordinatorHost, BrowserTabOverviewControllerHost>

@property (nonatomic) BOOL browserCursorMagnifierEnabled;
@property (nonatomic) BrowserFullscreenMediaControlsController *fullscreenMediaControls;
@property (nonatomic) NSUInteger webVideoOfferSerial;
@property (nonatomic, copy) NSString *webVideoHandoffSession;
@property (nonatomic) NSInteger mediaArrowSeekDirection;
@property (nonatomic) BrowserSeekButton *arrowPressDriver;
@property (nonatomic, weak) BrowserWebView *pageArrowWebView;
@property (nonatomic) NSUInteger pageArrowDocumentGeneration;
@property (nonatomic) UIPressType pageArrowType;
@property (nonatomic) BOOL pageArrowFullscreen;
@property (nonatomic, weak) BrowserWebView *fullscreenMediaWebView;
@property (nonatomic, copy) NSString *fullscreenMediaSession;
@property (nonatomic) NSUInteger fullscreenMediaGeneration;
@property (nonatomic) BOOL mediaRevealPress;
@property (nonatomic) NSTimeInterval mediaSelectIgnoreUntil;
@property (nonatomic) BrowserDOMInteractionService *domInteractionService;
@property (nonatomic) BrowserMenuCoordinator *menuCoordinator;
@property (nonatomic) BrowserNavigationService *navigationService;
@property (nonatomic) BrowserPageActionCoordinator *pageActionCoordinator;
@property (nonatomic) BrowserPreferencesStore *preferencesStore;
@property (nonatomic) BrowserRemoteInputController *remoteInputController;
@property (nonatomic) BrowserSessionStore *sessionStore;
@property (nonatomic) BrowserTabCoordinator *tabCoordinator;
@property (nonatomic) BrowserTabOverviewController *tabOverviewController;
@property (nonatomic) BrowserViewModel *viewModel;
@property (nonatomic) BOOL displayedHintsOnLaunch;
@property (nonatomic) BOOL scrollViewAllowBounces;
@property (nonatomic) BrowserNativeStartPageView *nativeStartPageView;
@property (nonatomic, weak) UIAlertController *addressInputAlert;

@end

@implementation ViewController

#pragma mark - Lifecycle

- (void)viewDidLoad {
    [super viewDidLoad];
    self.definesPresentationContext = YES;
    self.scrollViewAllowBounces = YES;

    self.preferencesStore = [BrowserPreferencesStore new];

    self.viewModel = [BrowserViewModel new];
    self.viewModel.textFontSize = 100;

    self.domInteractionService = [BrowserDOMInteractionService new];
    self.navigationService = [[BrowserNavigationService alloc] initWithPreferencesStore:self.preferencesStore];
    self.sessionStore = [BrowserSessionStore new];
    self.menuCoordinator = [[BrowserMenuCoordinator alloc] initWithHost:self preferencesStore:self.preferencesStore];
    self.remoteInputController = [[BrowserRemoteInputController alloc] initWithHost:self rootView:self.view];
    __weak typeof(self) cursorOwner = self;
    self.remoteInputController.cursorVisibilityDidChange = ^(BOOL visible) {
        typeof(self) owner = cursorOwner;
        owner.fullscreenMediaControls.cursorVisible = visible;
        if (!visible) [owner.webview resetFramePointer];
        if (visible && owner.fullscreenMediaControls) [owner.view bringSubviewToFront:owner.remoteInputController.cursorView];
    };
    [self.view addSubview:self.remoteInputController.cursorView];
    self.tabCoordinator = [[BrowserTabCoordinator alloc] initWithHost:self
                                                             viewModel:self.viewModel
                                                      preferencesStore:self.preferencesStore
                                                     navigationService:self.navigationService
                                                          sessionStore:self.sessionStore
                                                    browserContainerView:self.browserContainerView
                                                              rootView:self.view
                                                            cursorView:self.remoteInputController.cursorView
                                                           webViewDelegate:self
                                                       scrollViewAllowBounces:self.scrollViewAllowBounces];
    self.tabOverviewController = [[BrowserTabOverviewController alloc] initWithHost:self
                                                                            viewModel:self.viewModel
                                                                             rootView:self.view
                                                                           cursorView:self.remoteInputController.cursorView];
    self.pageActionCoordinator = [[BrowserPageActionCoordinator alloc] initWithHost:self
                                                               domInteractionService:self.domInteractionService
                                                                   navigationService:self.navigationService];

    self.remoteInputController.cursorView.hidden = NO;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleApplicationDidBecomeActive:)
                                               name:UIApplicationDidBecomeActiveNotification object:nil];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleApplicationWillResignActive:)
                                                 name:UIApplicationWillResignActiveNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleApplicationDidEnterBackground:)
                                                 name:UIApplicationDidEnterBackgroundNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleApplicationWillTerminate:)
                                                 name:UIApplicationWillTerminateNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleGlobalSelectPressEndedNotification:)
                                                 name:kBrowserGlobalSelectPressEndedNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleGlobalDirectionalPressBeganNotification:)
                                                 name:kBrowserGlobalDirectionalPressBeganNotification
                                               object:nil];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(addressInputDidEndEditing:)
                                               name:UITextFieldTextDidEndEditingNotification object:nil];

    [self.tabCoordinator restoreInitialStateOrCreateFirstTab];
#if DEBUG
    // A launch-only URL lets local device tools open a requested page without altering saved settings.
    NSString *launchURLString = NSProcessInfo.processInfo.environment[@"BROWSER_OPEN_URL"];
    NSURL *launchURL = launchURLString.length ? [NSURL URLWithString:launchURLString] : nil;
    if (launchURL.host.length && [@[@"http", @"https"] containsObject:launchURL.scheme.lowercaseString]) {
        BOOL opened = [self.tabCoordinator createNewTabWithRequest:[NSURLRequest requestWithURL:launchURL]];
        self.displayedHintsOnLaunch = opened;
    }
#endif
    self.remoteInputController.magnifierEnabled = self.preferencesStore.cursorMagnifierEnabled;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    // A modal can detach the WebView from its window without an app-level
    // foreground notification. Refresh the visible tab when the browser returns.
    [self handleApplicationDidBecomeActive:nil];
    [self.tabCoordinator webViewDidAppear];
    if (!self.preferencesStore.dontShowHintsOnLaunch && !self.displayedHintsOnLaunch) {
        [self showHintsAlert];
    }
    self.displayedHintsOnLaunch = YES;
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

#pragma mark - Notifications

- (void)handleApplicationWillResignActive:(NSNotification *)notification {
    // Invalidate preparation, but keep an already accepted VLC session valid
    // across temporary system interruptions so its later Next is not cancelled.
    if (![self.presentedViewController isKindOfClass:BrowserVLCPlayerViewController.class]) self.webVideoOfferSerial++;
    [self.arrowPressDriver handlePlaybackPressPhase:UIPressPhaseCancelled];
    [self.webview setFullscreenMediaControlsSuspended:YES];
    [self removeFullscreenMediaControls];
    (void)notification;
    [self.tabCoordinator persistSession];
}

- (void)handleApplicationDidBecomeActive:(NSNotification *)notification {
    BOOL nativePlayback = [self.presentedViewController isKindOfClass:BrowserVLCPlayerViewController.class];
    [self.webview setFullscreenMediaControlsSuspended:nativePlayback];
}

- (void)handleApplicationDidEnterBackground:(NSNotification *)notification {
    (void)notification;
    [self.tabCoordinator persistSession];
}

- (void)handleApplicationWillTerminate:(NSNotification *)notification {
    (void)notification;
    [self.tabCoordinator persistSession];
}

- (void)handleGlobalSelectPressEndedNotification:(NSNotification *)notification {
    (void)notification;
    if (NSDate.timeIntervalSinceReferenceDate < self.mediaSelectIgnoreUntil) return;
    if ([self fullscreenMediaInputActive]) {
        if (self.fullscreenMediaControls.controlsVisible) return;
        if (self.remoteInputController.cursorView.hidden) {
            [self.fullscreenMediaControls showControls];
            return;
        }
    }
    [self.remoteInputController handleGlobalSelectPressEndedNotification];
}

- (void)handleGlobalDirectionalPressBeganNotification:(NSNotification *)notification {
    if ([self fullscreenMediaInputActive]) return;
    UIPressType type = [notification.object integerValue];
    if ((type == UIPressTypeUpArrow || type == UIPressTypeDownArrow) && self.webview &&
        !self.presentedViewController && !self.tabOverviewController.visible &&
        ![self browserRemoteInputControllerNewTabVisible]) return;
    [self.remoteInputController hideCursorForDirectionalNavigation];
}

#pragma mark - Helpers

- (BrowserWebView *)webview {
    return self.tabCoordinator.activeWebView;
}

- (CGPoint)browserDOMPointForCursor {
    return [self.domInteractionService DOMPointForCursorOrigin:self.remoteInputController.cursorView.frame.origin
                                                        inView:self.view
                                                       webView:self.webview];
}

- (void)loadHomePage {
    [self.tabCoordinator loadHomePage];
}

- (void)showAdvancedMenu {
    [self.menuCoordinator showAdvancedMenu];
}

- (void)updateTextFontSize {
    self.webview.textZoomFactor = self.viewModel.textFontSize / 100.0;
}

- (void)showInputURLorSearchGoogleWithInitialText:(NSString *)initialText {
    if (@available(tvOS 14.0, *)) {
        __weak typeof(self) weakSelf = self;
        BrowserAddressSearchViewController *search = [[BrowserAddressSearchViewController alloc] initWithInitialText:initialText submit:^(NSString *text) {
            NSURLRequest *request = [weakSelf.navigationService requestForAddressOrSearchString:text];
            if (request) [weakSelf.webview loadRequest:request];
        }];
        [self presentViewController:search animated:YES completion:nil];
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Enter URL or Search Terms"
                                                                  message:nil
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.keyboardType = UIKeyboardTypeWebSearch;
        textField.placeholder = @"Enter URL or Search Terms";
        textField.text = initialText;
        textField.textColor = kTextColor();
        textField.returnKeyType = UIReturnKeyDone;
    }];

    __weak typeof(self) weakSelf = self;
    __weak UIAlertController *weakAlert = alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"Go" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        if (weakSelf.addressInputAlert != weakAlert) return;
        weakSelf.addressInputAlert = nil;
        NSURLRequest *request = [weakSelf.navigationService requestForAddressOrSearchString:weakAlert.textFields.firstObject.text];
        if (request) [weakSelf.webview loadRequest:request];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(__unused UIAlertAction *action) {
        if (weakSelf.addressInputAlert == weakAlert) weakSelf.addressInputAlert = nil;
    }]];
    self.addressInputAlert = alert;
    [self presentViewController:alert animated:YES completion:nil];
    [alert.textFields.firstObject becomeFirstResponder];
}

- (void)addressInputDidEndEditing:(NSNotification *)notification {
    UIAlertController *alert = self.addressInputAlert;
    if (!alert || notification.object != alert.textFields.firstObject) return;
    NSNumber *reason = notification.userInfo[UITextFieldDidEndEditingReasonKey];
    if (!reason || reason.integerValue != UITextFieldDidEndEditingReasonCommitted) return;
    NSURLRequest *request = [self.navigationService requestForAddressOrSearchString:alert.textFields.firstObject.text];
    if (!request) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.addressInputAlert != alert || self.presentedViewController != alert || alert.isBeingDismissed ||
            UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
        self.addressInputAlert = nil;
        [alert dismissViewControllerAnimated:YES completion:^{
            [self.webview loadRequest:request];
        }];
    });
}

- (void)showInputURLorSearchGoogle {
    [self showInputURLorSearchGoogleWithInitialText:nil];
}

- (void)requestURLorSearchInput {
    UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"Quick Menu"
                                                                             message:@""
                                                                      preferredStyle:UIAlertControllerStyleAlert];

    if ([self.tabCoordinator canGoForward]) {
        [alertController addAction:[UIAlertAction actionWithTitle:@"Go Forward"
                                                            style:UIAlertActionStyleDefault
                                                          handler:^(__unused UIAlertAction *action) {
            [self.tabCoordinator goForward];
        }]];
    }

    [alertController addAction:[UIAlertAction actionWithTitle:@"Input URL or Search with Google"
                                                        style:UIAlertActionStyleDefault
                                                      handler:^(__unused UIAlertAction *action) {
        [self showInputURLorSearchGoogle];
    }]];

    if (self.webview.request != nil && self.webview.request.URL.absoluteString.length > 0) {
        [alertController addAction:[UIAlertAction actionWithTitle:@"Reload Page"
                                                            style:UIAlertActionStyleDefault
                                                          handler:^(__unused UIAlertAction *action) {
            self.tabCoordinator.previousURL = @"";
            [self.webview reload];
        }]];
    }

    [alertController addAction:[UIAlertAction actionWithTitle:nil style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alertController animated:YES completion:nil];
}

- (void)showHintsAlert {
    BrowserUsageGuideViewController *guide = [[BrowserUsageGuideViewController alloc]
                                              initWithPreferencesStore:self.preferencesStore];
    [self presentViewController:guide animated:YES completion:nil];
}

- (void)browserHandlePrimaryAction {
    if (self.nativeStartPageView != nil && self.remoteInputController.cursorModeEnabled) {
        CGPoint point = [self.remoteInputController.cursorView.superview
            convertPoint:self.remoteInputController.cursorView.center toView:self.nativeStartPageView];
        [self.nativeStartPageView activateAtPoint:point];
        return;
    }
    if (!self.remoteInputController.cursorModeEnabled || self.webview == nil) {
        return;
    }

    CGPoint domPoint = [self browserDOMPointForCursor];
    [self.pageActionCoordinator handlePageSelectionAtDOMPoint:domPoint webView:self.webview];
}

#pragma mark - BrowserMenuCoordinatorHost

- (BOOL)browserPageActionCoordinatorCanSelectInWebView:(BrowserWebView *)webView {
    return self.webview == webView && !self.presentedViewController && !self.tabOverviewController.visible;
}

- (BOOL)browserPageActionCoordinatorIsActiveWebView:(BrowserWebView *)webView {
    return self.webview == webView;
}

- (BrowserWebView *)browserWebView {
    return self.webview;
}

- (NSString *)browserPreviousURL {
    return self.tabCoordinator.previousURL;
}

- (void)setBrowserPreviousURL:(NSString *)browserPreviousURL {
    self.tabCoordinator.previousURL = browserPreviousURL ?: @"";
}

- (NSUInteger)browserTextFontSize {
    return self.viewModel.textFontSize;
}

- (void)setBrowserTextFontSize:(NSUInteger)browserTextFontSize {
    self.viewModel.textFontSize = browserTextFontSize;
    self.preferencesStore.textFontSize = self.viewModel.textFontSize;
}

- (BOOL)browserCursorMagnifierEnabled {
    return self.preferencesStore.cursorMagnifierEnabled;
}

- (void)setBrowserCursorMagnifierEnabled:(BOOL)browserCursorMagnifierEnabled {
    self.preferencesStore.cursorMagnifierEnabled = browserCursorMagnifierEnabled;
    self.remoteInputController.magnifierEnabled = browserCursorMagnifierEnabled;
}

- (void)browserRemoteInputControllerToggleMagnifier {
    self.browserCursorMagnifierEnabled = !self.browserCursorMagnifierEnabled;
}

- (void)browserPresentViewController:(UIViewController *)viewController {
    if (![viewController isKindOfClass:BrowserVLCPlayerViewController.class]) self.webVideoOfferSerial++;
    [self presentViewController:viewController animated:YES completion:nil];
}

- (void)browserLoadHomePage {
    [self loadHomePage];
}

- (void)browserEditCurrentAddress {
    NSString *address = self.webview.request.URL.absoluteString;
    [self showInputURLorSearchGoogleWithInitialText:[address isEqualToString:@"about:blank"] ? nil : address];
}

- (void)browserShowHints {
    [self showHintsAlert];
}

- (void)browserShowTabOverview {
    [self removeFullscreenMediaControls];
    [self.tabCoordinator prepareTabOverviewThumbnails];
    [self.tabOverviewController show];
}

- (void)browserShowTorrents {
    [self presentTorrentLibrary];
}

- (BrowserTorrentLibraryViewController *)presentTorrentLibrary {
    if ([self.presentedViewController isKindOfClass:BrowserTorrentLibraryViewController.class]) {
        return (BrowserTorrentLibraryViewController *)self.presentedViewController;
    }
    BrowserTorrentLibraryViewController *library = [BrowserTorrentLibraryViewController new];
    [self browserPresentViewController:library];
    return library;
}

- (BOOL)handleTorrentRequest:(NSURLRequest *)request {
    NSURL *URL = request.URL;
    NSString *scheme = URL.scheme.lowercaseString;
    BOOL magnet = [scheme isEqualToString:@"magnet"];
    BOOL torrentFile = ([@[@"http", @"https"] containsObject:scheme ?: @""] &&
                        [URL.pathExtension.lowercaseString isEqualToString:@"torrent"]);
    if (!magnet && !torrentFile) return NO;

    BrowserTorrentLibraryViewController *library = [self presentTorrentLibrary];
    if (magnet) {
        NSError *error = nil;
        NSString *identifier = [[BrowserTorrentManager sharedManager] identifierForMagnetString:URL.absoluteString error:&error];
        if (identifier) [library focusTorrent:identifier];
        else [library showImportError:error.localizedDescription];
    } else {
        [library importTorrentRequest:request];
    }
    return YES;
}

- (void)browserCreateNewTab {
    [self.tabCoordinator createNewTabLoadingHomePage:NO];
}

- (BOOL)browserCanGoBack {
    return [self.tabCoordinator canGoBack];
}

- (BOOL)browserCanGoForward {
    return [self.tabCoordinator canGoForward];
}

- (void)browserGoBack {
    [self.tabCoordinator goBack];
}

- (void)browserGoForward {
    [self.tabCoordinator goForward];
}

- (void)browserOpenHistoryURLString:(NSString *)URLString {
    NSURLRequest *request = [self.navigationService requestForURLString:URLString];
    if (request != nil) {
        [self.webview loadRequest:request];
    }
}

- (void)browserUpdateTextFontSize {
    [self updateTextFontSize];
}

- (void)browserCaptureSnapshotForCurrentTab {
    [self.tabCoordinator captureSnapshotForCurrentTab];
}

- (void)browserClearSitePreviewsAndSettingsForURL:(NSURL *)URL {
    [self.tabCoordinator clearSitePreviewsAndSettingsForURL:URL];
}

- (void)browserRecreateActiveWebViewPreservingCurrentURL {
    [self.tabCoordinator recreateActiveWebViewPreservingCurrentURL];
}

- (void)browserReloadForWebsiteLanguageChange {
    [self.tabCoordinator reloadForWebsiteLanguageChange];
}

- (void)browserBringCursorToFront {
    [self.view bringSubviewToFront:self.remoteInputController.cursorView];
}

- (void)browserSetAdBlockEnabled:(BOOL)enabled {
    [self.tabCoordinator setAdBlockEnabledForAllWebViews:enabled];
}

#pragma mark - BrowserTabCoordinatorHost

- (void)browserTabCoordinatorDidChangeActiveWebView {
    self.webVideoOfferSerial++;
    if ([self.presentedViewController isKindOfClass:BrowserVLCPlayerViewController.class]) {
        [self.webview setFullscreenMediaControlsSuspended:YES];
        [self.webview pauseAllMediaPlayback];
    }
    if (self.fullscreenMediaWebView != self.webview) [self removeFullscreenMediaControls];
}

- (void)browserTabCoordinatorPresentViewController:(UIViewController *)viewController {
    [self browserPresentViewController:viewController];
}

- (BOOL)browserTabCoordinatorIsCursorModeEnabled {
    return self.remoteInputController.cursorModeEnabled;
}

- (BOOL)browserTabCoordinatorIsTabOverviewVisible {
    return self.tabOverviewController.visible;
}

- (void)browserTabCoordinatorShowNativeStartPageSelectingGroup:(NSString *)group index:(NSUInteger)index {
    if (!self.nativeStartPageView) {
        BrowserNativeStartPageView *startPage = [[BrowserNativeStartPageView alloc] initWithFrame:CGRectZero];
        startPage.translatesAutoresizingMaskIntoConstraints = NO;
        __weak typeof(self) weakSelf = self;
        startPage.openURLString = ^(NSString *URLString) {
            NSURL *URL = [NSURL URLWithString:URLString];
            if (!URL || ![@[@"http", @"https"] containsObject:URL.scheme.lowercaseString] || URL.host.length == 0) return;
            [weakSelf browserTabCoordinatorHideNativeStartPage];
            [weakSelf.webview loadRequest:[NSURLRequest requestWithURL:URL]];
        };
        startPage.openSearch = ^{ [weakSelf showInputURLorSearchGoogle]; };
        startPage.showAllHistory = ^{ [weakSelf.menuCoordinator presentAllHistory]; };
        startPage.manageFavorite = ^(NSUInteger storageIndex) {
            [weakSelf.menuCoordinator presentStoredItemActionsForKind:@"favorite" index:storageIndex];
        };
        startPage.deleteRecentVisit = ^(NSString *URLString) {
            NSURL *URL = [NSURL URLWithString:URLString];
            UIAlertController *actions = [UIAlertController alertControllerWithTitle:URL.host ?: @"Recent Visit"
                                                                             message:URLString preferredStyle:UIAlertControllerStyleAlert];
            if (URL.host.length > 0 && [@[@"http", @"https"] containsObject:URL.scheme.lowercaseString]) {
                [actions addAction:[UIAlertAction actionWithTitle:@"Open" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
                    [weakSelf browserTabCoordinatorHideNativeStartPage];
                    [weakSelf.webview loadRequest:[NSURLRequest requestWithURL:URL]];
                }]];
            }
            [actions addAction:[UIAlertAction actionWithTitle:@"Delete from History" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action) {
                [weakSelf.menuCoordinator deleteHistoryForURLString:URLString];
            }]];
            [actions addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
            [weakSelf presentViewController:actions animated:YES completion:nil];
        };
        [self.browserContainerView addSubview:startPage];
        [NSLayoutConstraint activateConstraints:@[
            [startPage.leadingAnchor constraintEqualToAnchor:self.browserContainerView.leadingAnchor],
            [startPage.trailingAnchor constraintEqualToAnchor:self.browserContainerView.trailingAnchor],
            [startPage.topAnchor constraintEqualToAnchor:self.browserContainerView.topAnchor],
            [startPage.bottomAnchor constraintEqualToAnchor:self.browserContainerView.bottomAnchor],
        ]];
        self.nativeStartPageView = startPage;
    }
    [self.nativeStartPageView reloadFavorites:[[BrowserHistoryStore sharedStore] favorites]
                                    recents:[[BrowserHistoryStore sharedStore] recentVisitsWithLimit:10]
                             selectingGroup:group index:index];
    [self.browserContainerView bringSubviewToFront:self.nativeStartPageView];
    [self.view bringSubviewToFront:self.remoteInputController.cursorView];
}

- (void)browserTabCoordinatorHideNativeStartPage {
    [self.nativeStartPageView removeFromSuperview];
    self.nativeStartPageView = nil;
}

#pragma mark - BrowserTabOverviewControllerHost

- (BOOL)browserTabOverviewControllerCursorModeEnabled {
    return self.remoteInputController.cursorModeEnabled;
}

- (void)browserTabOverviewControllerSetCursorModeEnabled:(BOOL)enabled {
    [self.remoteInputController setCursorModeEnabled:enabled];
}

- (void)browserTabOverviewControllerPresentViewController:(UIViewController *)viewController {
    [self presentViewController:viewController animated:YES completion:nil];
}

- (void)browserTabOverviewControllerCreateNewTabLoadingHomePage:(BOOL)loadHomePage {
    [self.tabCoordinator createNewTabLoadingHomePage:loadHomePage];
}

- (void)browserTabOverviewControllerSwitchToTabAtIndex:(NSInteger)tabIndex {
    [self.tabCoordinator switchToTabAtIndex:tabIndex];
}

- (void)browserTabOverviewControllerCloseTabAtIndex:(NSInteger)tabIndex {
    [self.tabCoordinator closeTabAtIndex:tabIndex];
}

- (void)browserTabOverviewControllerReturnToStartPage {
    [self.tabCoordinator reloadStartPageIfActive];
}

#pragma mark - BrowserPageActionCoordinatorHost

- (void)browserPageActionCoordinatorPresentViewController:(UIViewController *)viewController {
    [self browserPresentViewController:viewController];
}

- (BOOL)browserPageActionCoordinatorCreateNewTabWithRequest:(NSURLRequest *)request {
    if ([self handleTorrentRequest:request]) return YES;
    return [self.tabCoordinator createNewTabWithRequest:request];
}

#pragma mark - BrowserRemoteInputControllerHost

- (UIScrollView *)browserRemoteInputControllerActiveScrollView {
    return self.webview.scrollView;
}

- (void)browserRemoteInputControllerScrollWebBy:(CGFloat)delta
                                        smooth:(BOOL)smooth
                                    completion:(void (^)(BOOL applied))completion {
    BrowserWebView *webView = self.webview;
    if (webView == nil || CGRectGetWidth(webView.bounds) <= 0.0) {
        completion(NO);
        return;
    }
    CGPoint cursorOrigin = self.remoteInputController.cursorView.frame.origin;
    BOOL usePointer = self.remoteInputController.cursorVisible;
    CGPoint point = [self.domInteractionService DOMPointForCursorOrigin:cursorOrigin
                                                                inView:self.view webView:webView];
    __weak typeof(self) weakSelf = self;
    [self.domInteractionService scrollVerticallyBy:delta smooth:smooth usePointer:usePointer
                                       atDOMPoint:point webView:webView completion:^(BOOL applied, BOOL mainPage) {
        ViewController *owner = weakSelf;
        if (owner.webview != webView) { completion(NO); return; }
        BrowserRemoteInputController *remote = owner.remoteInputController;
        if (mainPage && usePointer && !owner.presentedViewController && remote.cursorVisible &&
            CGPointEqualToPoint(cursorOrigin, remote.cursorView.frame.origin)) {
            [remote hideCursorForDirectionalNavigation];
        }
        if (!applied || !smooth) {
            completion(applied);
            return;
        }
        // A short press animates in WebKit; save the offset after it settles.
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 350 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
            completion(weakSelf.webview == webView);
        });
    }];
}

- (UIViewController *)browserRemoteInputControllerPresentedViewController {
    return self.presentedViewController;
}

- (BOOL)browserRemoteInputControllerPageFullscreenActive {
    return self.webview.pageFullscreenActive || [self fullscreenMediaInputActive];
}

- (BOOL)browserRemoteInputControllerTabOverviewVisible {
    return self.tabOverviewController.visible;
}

- (BOOL)browserRemoteInputControllerTabOverviewContainsPoint:(CGPoint)point {
    return [self.tabOverviewController containsPoint:point];
}

- (BOOL)browserRemoteInputControllerHandleTabOverviewSelectionAtPoint:(CGPoint)point {
    return [self.tabOverviewController handleSelectionAtPoint:point];
}

- (void)browserRemoteInputControllerDismissTabOverview {
    [self.tabOverviewController dismiss];
}

- (void)browserRemoteInputControllerHandleTabOverviewAlternateAction {
    [self.tabOverviewController handleAlternateAction];
}

- (void)browserRemoteInputControllerHandlePrimaryAction {
    [self browserHandlePrimaryAction];
}

- (BOOL)browserRemoteInputControllerNewTabVisible {
    return [self.tabCoordinator.activeTab.URLString isEqualToString:@"about:blank"];
}

- (NSUInteger)browserRemoteInputControllerNewTabPageGeneration {
    return self.tabCoordinator.newTabPageGeneration;
}

- (void)browserRemoteInputControllerNavigateNewTabInDirection:(NSString *)direction {
    [self.nativeStartPageView navigateInDirection:direction];
}

- (void)browserRemoteInputControllerActivateNewTabSelection {
    [self.nativeStartPageView activateSelection];
}

- (void)browserRemoteInputControllerHandleTabOverviewPress {
    [self browserShowTabOverview];
}

- (void)browserRemoteInputControllerHandleMenuPress {
    if (!self.presentedViewController) self.webVideoOfferSerial++;
    // A retained iframe fullscreen must never consume Back ahead of visible VLC.
    UIViewController *presented = self.presentedViewController;
    if ([presented isKindOfClass:BrowserVLCPlayerViewController.class]) {
        UIViewController *child = presented.presentedViewController;
        if (child) [child dismissViewControllerAnimated:YES completion:nil];
        else [(BrowserVLCPlayerViewController *)presented closePlayer];
        return;
    }
    if ([self fullscreenMediaInputActive]) { [self.fullscreenMediaControls closePlayer]; return; }
    if (self.webview == nil) {
        [self handleMenuPressOutsideFullscreen];
        return;
    }
    __weak typeof(self) weakSelf = self;
    [self.webview evaluateJavaScript:@"window.__browserTVExitFullscreen ? window.__browserTVExitFullscreen() : false"
                           completion:^(NSString *result) {
        if ([result isEqualToString:@"true"]) {
            return;
        }
        [weakSelf handleMenuPressOutsideFullscreen];
    }];
}

- (void)handleMenuPressOutsideFullscreen {
    if (self.presentedViewController != nil) {
        [self.presentedViewController dismissViewControllerAnimated:YES completion:nil];
    } else if ([self.tabCoordinator returnToPreviousTabFromNewTab]) {
        return;
    } else if (self.browserCursorMagnifierEnabled) {
        self.browserCursorMagnifierEnabled = NO;
    } else {
        [self showAdvancedMenu];
    }
}

- (void)browserRemoteInputControllerHandlePlayPausePress {
    if ([self fullscreenMediaInputActive]) { [self.fullscreenMediaControls togglePlayback]; return; }
    __weak typeof(self) weakSelf = self;
    [self.webview evaluateJavaScript:@"window.__browserTVToggleVideo ? window.__browserTVToggleVideo() : false"
                           completion:^(NSString *result) {
        if ([result isEqualToString:@"true"]) {
            return;
        }
        if ([weakSelf.presentedViewController isKindOfClass:[UIAlertController class]]) {
            [weakSelf.presentedViewController dismissViewControllerAnimated:YES completion:nil];
        }
    }];
}

- (void)browserRemoteInputControllerHandleNewTabOptionUsingKeyboardSelection:(BOOL)keyboardSelection {
    if (![self browserRemoteInputControllerNewTabVisible]) return;
    if (keyboardSelection) {
        [self.nativeStartPageView showOptionForSelection];
    } else {
        CGPoint point = [self.remoteInputController.cursorView.superview
            convertPoint:self.remoteInputController.cursorView.center toView:self.nativeStartPageView];
        [self.nativeStartPageView showOptionAtPoint:point];
    }
}

- (void)browserRemoteInputControllerHoverStateAtCursorPoint:(CGPoint)point
                                                completion:(void (^)(BOOL))completion {
    BrowserWebView *webView = self.webview;
    if (webView.request == nil || !webView.window || !self.remoteInputController.cursorVisible || self.presentedViewController) {
        completion(NO);
        return;
    }
    [self.domInteractionService evaluateHoverStateAtCursorPoint:point
                                                          inView:self.view
                                                         webView:webView
                                                      completion:completion];
}

- (void)browserRemoteInputControllerCaptureMagnifierAtPoint:(CGPoint)point
                                                  completion:(void (^)(UIImage *))completion {
    BrowserWebView *webView = self.webview;
    if (webView == nil || webView.request == nil || CGRectIsEmpty(webView.bounds)) {
        completion(nil);
        return;
    }
    CGPoint webPoint = [self.view convertPoint:point toView:webView];
    if (!CGRectContainsPoint(webView.bounds, webPoint)) {
        completion(nil);
        return;
    }
    CGFloat cropSize = MIN(192.0, MIN(CGRectGetWidth(webView.bounds), CGRectGetHeight(webView.bounds)));
    CGRect centeredCrop = CGRectMake(webPoint.x - cropSize / 2.0,
                                     webPoint.y - cropSize / 2.0,
                                     cropSize, cropSize);
    CGRect visibleCrop = CGRectIntersection(centeredCrop, webView.bounds);
    if (CGRectIsEmpty(visibleCrop)) {
        completion(nil);
        return;
    }
    CGFloat magnification = 384.0 / cropSize;
    [webView captureSnapshotInRect:visibleCrop
                            width:CGRectGetWidth(visibleCrop) * magnification
                       completion:^(UIImage *snapshot) {
        if (snapshot == nil) {
            completion(nil);
            return;
        }
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc]
            initWithSize:CGSizeMake(384.0, 384.0)];
        UIImage *centeredImage = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [[UIColor colorWithWhite:0.1 alpha:1.0] setFill];
            UIRectFill(CGRectMake(0.0, 0.0, 384.0, 384.0));
            CGRect imageRect = CGRectMake((CGRectGetMinX(visibleCrop) - CGRectGetMinX(centeredCrop)) * magnification,
                                          (CGRectGetMinY(visibleCrop) - CGRectGetMinY(centeredCrop)) * magnification,
                                          CGRectGetWidth(visibleCrop) * magnification,
                                          CGRectGetHeight(visibleCrop) * magnification);
            [snapshot drawInRect:imageRect];
        }];
        completion(centeredImage);
    }];
}

- (void)browserRemoteInputControllerSetWebInteractionEnabled:(BOOL)enabled {
    self.webview.userInteractionEnabled = enabled;
}

- (void)browserRemoteInputControllerPersistSession {
    [self.tabCoordinator persistSession];
}

- (void)seekWebsiteFullscreenWithArrow:(UIPressType)pressType {
    NSString *direction = pressType == UIPressTypeRightArrow ? @"right" : @"left";
    NSString *script = [NSString stringWithFormat:
        @"window.__browserTVHandleMediaHorizontalPress ? window.__browserTVHandleMediaHorizontalPress('%@') : false",
        direction];
    [self.webview evaluateJavaScript:script completion:^(__unused NSString *result) {}];
}

#pragma mark - Fullscreen iframe media controls

- (void)removeFullscreenMediaControls {
    [self.arrowPressDriver handlePlaybackPressPhase:UIPressPhaseCancelled];
    self.mediaArrowSeekDirection = 0;
    if (!self.fullscreenMediaControls) return;
    [self.fullscreenMediaControls stopSeeking];
    [self.fullscreenMediaControls.playbackSession invalidate];
    [self.fullscreenMediaControls willMoveToParentViewController:nil];
    [self.fullscreenMediaControls.view removeFromSuperview];
    [self.fullscreenMediaControls removeFromParentViewController];
    self.fullscreenMediaControls = nil;
    self.fullscreenMediaWebView = nil; self.fullscreenMediaSession = nil;
    self.mediaRevealPress = NO;
    self.remoteInputController.cursorSuppressed = NO;
    [self.remoteInputController refreshInteractionState];
    [self setNeedsFocusUpdate];
}

- (BOOL)fullscreenMediaInputActive {
    if (self.fullscreenMediaControls && (self.fullscreenMediaWebView != self.webview ||
        self.fullscreenMediaGeneration != self.webview.playbackDocumentGeneration)) [self removeFullscreenMediaControls];
    return self.fullscreenMediaControls && !self.presentedViewController && !self.tabOverviewController.visible;
}

- (NSArray<id<UIFocusEnvironment>> *)preferredFocusEnvironments {
    if ([self fullscreenMediaInputActive] && self.fullscreenMediaControls.controlsVisible) return @[self.fullscreenMediaControls];
    return [super preferredFocusEnvironments];
}

- (void)webView:(id)webView didUpdateEpisodeMetadata:(NSDictionary *)state {
    if (webView != self.webview) return;
    if (![self.presentedViewController isKindOfClass:BrowserVLCPlayerViewController.class]) return;
    BrowserVLCPlayerViewController *player = (BrowserVLCPlayerViewController *)self.presentedViewController;
    if (![player.webVideoSourceSession isEqual:state[@"session"]]) return;
    [player updateWebVideoTitle:state[@"pageTitle"]];
}

- (void)webView:(id)webView didUpdateFullscreenMediaState:(NSDictionary *)state {
    if (webView != self.webview) {
        [webView setFullscreenMediaControlsSuspended:YES];
        if (webView == self.fullscreenMediaWebView) [self removeFullscreenMediaControls];
        return;
    }
    if (![state[@"active"] boolValue] || UIApplication.sharedApplication.applicationState != UIApplicationStateActive) {
        [self removeFullscreenMediaControls]; return;
    }
    if (self.presentedViewController || self.tabOverviewController.visible) {
        [self removeFullscreenMediaControls]; return;
    }
    NSString *session = state[@"session"];
    if (self.fullscreenMediaControls && (![session isEqual:self.fullscreenMediaSession] ||
        self.fullscreenMediaWebView != webView || self.fullscreenMediaGeneration != self.webview.playbackDocumentGeneration)) [self removeFullscreenMediaControls];
    if (!self.fullscreenMediaControls) {
        BrowserFullscreenMediaControlsController *controls = [BrowserFullscreenMediaControlsController new];
        self.fullscreenMediaControls = controls; self.fullscreenMediaWebView = webView;
        self.fullscreenMediaSession = session; self.fullscreenMediaGeneration = self.webview.playbackDocumentGeneration;
        __weak typeof(self) weakSelf = self;
        controls.playbackSession = [[BrowserPlaybackSession alloc] initWithRenderer:BrowserPlaybackRendererWebKit
            identifier:session dispatch:^(BrowserPlaybackCommand action, double value) {
            typeof(self) owner = weakSelf;
            if (![owner fullscreenMediaInputActive]) return;
            NSString *command = action == BrowserPlaybackCommandNext ? @"endNext" : BrowserPlaybackCommandName(action);
            owner.mediaSelectIgnoreUntil = NSDate.timeIntervalSinceReferenceDate + 0.4;
            NSArray *arguments = @[command, @(value), owner.fullscreenMediaSession ?: @""];
            NSData *data = [NSJSONSerialization dataWithJSONObject:arguments options:0 error:nil];
            NSString *json = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (!json) return;
            NSString *script = [NSString stringWithFormat:@"window.__browserTVSendFullscreenMediaCommand ? window.__browserTVSendFullscreenMediaCommand.apply(null,%@) : false", json];
            NSString *session = owner.fullscreenMediaSession;
            [owner.fullscreenMediaWebView evaluateVideoJavaScript:script frame:nil completionHandler:^(NSString *result, NSError *error) {
                if (error || ![owner fullscreenMediaInputActive] || ![session isEqual:owner.fullscreenMediaSession]) return;
                if ([result isEqualToString:@"false"] && ([command isEqualToString:@"previous"] || [command isEqualToString:@"endNext"]))
                    [owner.fullscreenMediaWebView sendSystemMediaTrackCommand:[command isEqualToString:@"endNext"]];
            }];
        }];
        [self addChildViewController:controls];
        controls.view.frame = self.view.bounds;
        controls.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self.view addSubview:controls.view]; [controls didMoveToParentViewController:self];
        self.remoteInputController.cursorSuppressed = YES;
        controls.cursorVisible = NO;
        [controls updateMediaState:state]; [controls showControls];
    } else [self.fullscreenMediaControls updateMediaState:state];
}

#pragma mark - BrowserWebViewDelegate

// WK evaluateJavaScript cannot return a page Promise. Poll the main-document
// acknowledgement against a two-second deadline; submission is not acceptance.
- (void)finishWebVideoHandoff:(BrowserWebView *)view sessionJSON:(NSString *)sessionJSON
                  generation:(NSUInteger)generation deadline:(NSTimeInterval)deadline
                  completion:(void (^)(NSString *, NSError *))completion {
    if (view.playbackDocumentGeneration != generation) { completion(nil, nil); return; }
    NSString *script = [NSString stringWithFormat:@"window.__browserTVVLCHandoffResult && window.__browserTVVLCHandoffResult.apply(null,%@)", sessionJSON];
    [view evaluateVideoJavaScript:script frame:nil completionHandler:^(NSString *result, NSError *error) {
        NSDictionary *reply = [result isKindOfClass:NSString.class] ? [NSJSONSerialization JSONObjectWithData:[result dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil] : nil;
        if (error || ![reply isKindOfClass:NSDictionary.class] || ![reply[@"pending"] boolValue] || [NSDate timeIntervalSinceReferenceDate] >= deadline) {
            completion(result, error); return;
        }
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self finishWebVideoHandoff:view sessionJSON:sessionJSON generation:generation deadline:deadline completion:completion];
        });
    }];
}

- (void)webView:(BrowserWebView *)webView didRequestVLCPlayback:(NSDictionary *)info {
    NSString *session = info[@"session"];
    id videoFrame = info[@"frame"];
    BOOL websiteHandoff = [info[@"websiteHandoff"] boolValue];
    NSUInteger generation = webView.playbackDocumentGeneration;
    NSURL *pageURL = webView.request.URL;
    __block NSUInteger offer = 0;
    NSData *sessionData = [NSJSONSerialization dataWithJSONObject:@[session] options:0 error:nil];
    NSString *sessionJSON = [[NSString alloc] initWithData:sessionData encoding:NSUTF8StringEncoding];
    if (!sessionJSON) return;
    __weak typeof(self) weakSelf = self;
    __weak BrowserWebView *weakWebView = webView;
    void (^finishOffer)(void) = ^{
        typeof(self) host = weakSelf;
        if ([host.webVideoHandoffSession isEqualToString:session]) host.webVideoHandoffSession = nil;
    };
    void (^sendResponse)(NSString *, double, double, BOOL, BOOL, void (^)(NSString *, NSError *)) =
        ^(NSString *action, double time, double volume, BOOL muted, BOOL exitFullscreen, void (^completion)(NSString *, NSError *)) {
        BrowserWebView *view = weakWebView;
        typeof(self) host = weakSelf;
        if (!view) { if (completion) completion(nil, nil); return; }
        BOOL stale = !host || view != host.webview || UIApplication.sharedApplication.applicationState != UIApplicationStateActive ||
            view.playbackDocumentGeneration != generation || (offer && offer != host.webVideoOfferSerial);
        if (stale) {
            if ([action isEqualToString:@"accepted"]) { if (completion) completion(nil, nil); return; }
            if ([action isEqualToString:@"closed"] || [action isEqualToString:@"ended"] ||
                [action isEqualToString:@"next"] || [action isEqualToString:@"previous"] ||
                [action isEqualToString:@"trackDone"] || [action isEqualToString:@"trackEnd"]) action = @"released";
        }
        // Cleanup is session-only, even after a lifecycle/generation change.
        // Rollback can restore the video; releasing a finished transfer cannot.
        NSData *data = [NSJSONSerialization dataWithJSONObject:@[session, action, @(time), @(volume), @(muted), @(exitFullscreen)] options:0 error:nil];
        NSString *json = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        if (json) [view evaluateVideoJavaScript:[NSString stringWithFormat:@"window.__browserTVVLCResponse && window.__browserTVVLCResponse.apply(null,%@)", json] frame:videoFrame
                          completionHandler:completion ?: ^(__unused NSString *result, __unused NSError *error) {}];
        else if (completion) completion(nil, nil);
    };
    void (^respond)(NSString *, double, double, BOOL) = ^(NSString *action, double time, double volume, BOOL muted) {
        BOOL exitFullscreen = [[BrowserPreferencesStore new] automaticallyExitIframeFullscreenForURL:pageURL];
        sendResponse(action, time, volume, muted, exitFullscreen, nil);
    };
    if ([self.webVideoHandoffSession isEqualToString:session]) return;
    if (webView != self.webview || self.presentedViewController || self.tabOverviewController.visible || self.webVideoHandoffSession ||
        UIApplication.sharedApplication.applicationState != UIApplicationStateActive) {
        respond(@"cancelled", 0, 0, NO); return;
    }
    self.webVideoHandoffSession = session;
    offer = ++self.webVideoOfferSerial;
    void (^failOffer)(NSString *) = ^(NSString *action) {
        respond(action, 0, 0, NO);
        finishOffer();
    };
    NSString *script = [NSString stringWithFormat:@"window.__browserTVVLCRequestIsCurrent && window.__browserTVVLCRequestIsCurrent.apply(null,%@)", sessionJSON];
    [BrowserWebView fetchCookiesWithResult:^(NSArray<NSHTTPCookie *> *cookies, NSError *cookieError) {
        if (cookieError) { failOffer(@"rejected"); return; }
        BrowserWebView *currentView = weakWebView;
        if (!currentView || currentView.playbackDocumentGeneration != generation) { failOffer(@"cancelled"); return; }
        [currentView evaluateVideoJavaScript:script frame:videoFrame completionHandler:^(NSString *result, NSError *error) {
            typeof(self) owner = weakSelf;
            BrowserWebView *view = weakWebView;
            if (!owner || !view || view.playbackDocumentGeneration != generation || view != owner.webview ||
                owner.presentedViewController || owner.tabOverviewController.visible || error ||
                offer != owner.webVideoOfferSerial || UIApplication.sharedApplication.applicationState != UIApplicationStateActive || ![result boolValue]) {
                failOffer(@"rejected"); return;
            }
            NSURL *URL = [NSURL URLWithString:info[@"url"]];
            NSURL *documentURL = [NSURL URLWithString:info[@"documentURL"]];
            if (!documentURL.host.length || ![@[@"http", @"https"] containsObject:documentURL.scheme.lowercaseString]) documentURL = view.request.URL;
            NSString *referrer = BrowserMediaReferrer(documentURL, URL, info[@"referrerPolicy"]);
            NSString *agent = view.userAgent;
            NSMutableDictionary *headers = [NSMutableDictionary dictionary];
            if (agent.length && [agent rangeOfCharacterFromSet:NSCharacterSet.newlineCharacterSet].location == NSNotFound) headers[@"User-Agent"] = agent;
            headers[@"Accept-Language"] = BrowserWebsiteAcceptLanguage(view.websiteLanguage);
            if (referrer.length) headers[@"Referer"] = referrer;
            BOOL anonymous = [info[@"crossOrigin"] isEqualToString:@"anonymous"] && !BrowserMediaSameOrigin(documentURL, URL);
            NSArray *mediaCookies = anonymous ? @[] : BrowserMediaCookies(cookies, URL);
            NSNumber *savedVolume = [owner.preferencesStore playerVolumeForURL:pageURL];
            NSString *offeredTitle = info[@"mediaTitle"];
            NSString *pageTitle = view.title;
            if (!pageTitle.length) pageTitle = view.request.URL.host ?: @"Video";
            BrowserVLCPlayerViewController *(^makePlayer)(double, NSString *) = ^BrowserVLCPlayerViewController *(double startTime, NSString *confirmedTitle) {
                NSString *title = confirmedTitle.length ? confirmedTitle : (offeredTitle.length ? offeredTitle : pageTitle);
                return [[BrowserVLCPlayerViewController alloc]
                     initWithWebVideoURL:URL pageURL:pageURL title:title currentTime:startTime
                    volume:[savedVolume ?: info[@"volume"] doubleValue] muted:[info[@"muted"] boolValue]
                    requestHeaders:headers cookies:mediaCookies];
            };
            if (!websiteHandoff) {
                BrowserVLCPlayerViewController *player = makePlayer([info[@"currentTime"] doubleValue], nil);
                player.webVideoDidClose = ^(double time, double volume, BOOL muted, __unused NSString *action) { respond(@"closed", time, volume, muted); };
                respond(@"accepted", 0, 0, NO);
                [owner removeFullscreenMediaControls];
                [owner browserPresentViewController:player];
                finishOffer();
                return;
            }
            BOOL (^stillActive)(void) = ^BOOL {
                typeof(self) host = weakSelf;
                BrowserWebView *target = weakWebView;
                return host && target && target.window && host.viewIfLoaded.window &&
                    target == host.webview && target.playbackDocumentGeneration == generation &&
                    offer == host.webVideoOfferSerial && !host.presentedViewController && !host.tabOverviewController.visible &&
                    UIApplication.sharedApplication.applicationState == UIApplicationStateActive && BrowserPreferencesStore.automaticWebVLCEnabled;
            };
            // Pause the bound source once; buffer visibly in the presented player.
            if (!stillActive()) { failOffer(@"cancelled"); return; }
            NSString *acceptScript = [NSString stringWithFormat:@"window.__browserTVVLCResponse && window.__browserTVVLCResponse(%@[0],'accepted',0,0,false)", sessionJSON];
            [view evaluateVideoJavaScript:acceptScript frame:nil completionHandler:^(NSString *submitted, NSError *submitError) {
                if (submitError || ![submitted boolValue]) {
                    failOffer(stillActive() ? @"aborted" : @"cancelled"); return;
                }
                [owner finishWebVideoHandoff:view sessionJSON:sessionJSON generation:generation deadline:[NSDate timeIntervalSinceReferenceDate] + 2 completion:^(NSString *checkpoint, NSError *checkpointError) {
                    NSDictionary *reply = [checkpoint isKindOfClass:NSString.class] ? [NSJSONSerialization JSONObjectWithData:[checkpoint dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil] : nil;
                    if (!stillActive()) {
                        failOffer(@"cancelled"); return;
                    }
                    if (checkpointError || ![reply isKindOfClass:NSDictionary.class] || ![reply[@"accepted"] boolValue]) {
                        failOffer(@"aborted"); return;
                    }
                    NSString *confirmedTitle = [reply[@"mediaTitle"] isKindOfClass:NSString.class] &&
                        [reply[@"mediaTitle"] length] <= 512 ? reply[@"mediaTitle"] : nil;
                    BrowserVLCPlayerViewController *player = makePlayer([reply[@"time"] doubleValue], confirmedTitle);
                    player.returnWebVideoOnEnd = YES;
                    player.webVideoSourceSession = session;
                    player.webVideoDidClose = ^(double time, double volume, BOOL muted, NSString *action) {
                        typeof(self) closingHost = weakSelf;
                        BrowserWebView *page = weakWebView;
                        if (page == closingHost.webview && page.playbackDocumentGeneration == generation &&
                            UIApplication.sharedApplication.applicationState == UIApplicationStateActive)
                            [page setFullscreenMediaControlsSuspended:NO];
                        BOOL next = [action isEqual:@"next"];
                        if (!next && ![action isEqual:@"previous"]) { respond(action, time, volume, muted); return; }
                        if (!stillActive()) { respond(@"released", 0, 0, NO); return; }
                        BOOL exitFullscreen = next && [[BrowserPreferencesStore new] automaticallyExitIframeFullscreenForURL:pageURL];
                        sendResponse(action, time, volume, muted, exitFullscreen, ^(NSString *submitted, NSError *submitError) {
                            if (submitError || ![submitted boolValue] || !stillActive()) { respond(@"released", 0, 0, NO); return; }
                            [closingHost finishWebVideoHandoff:page sessionJSON:sessionJSON generation:generation
                                deadline:[NSDate timeIntervalSinceReferenceDate] + 2 completion:^(NSString *result, NSError *error) {
                                 if (error || !stillActive()) { respond(@"released", 0, 0, NO); return; }
                                NSDictionary *reply = [result isKindOfClass:NSString.class] ?
                                    [NSJSONSerialization JSONObjectWithData:[result dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil] : nil;
                                NSString *track = [reply isKindOfClass:NSDictionary.class] ? reply[@"track"] : nil;
                                if ([track isEqual:@"unavailable"]) {
                                    [page sendSystemMediaTrackCommand:next unavailableCompletion:^(BOOL unavailable) {
                                        if (!stillActive()) { respond(@"released", 0, 0, NO); return; }
                                        sendResponse(next && unavailable ? @"trackEnd" : @"trackDone", 0, 0, NO, exitFullscreen, nil);
                                    }];
                                } else {
                                    sendResponse(@"trackDone", 0, 0, NO, NO, nil);
                                }
                            }];
                        });
                    };
                    [view setFullscreenMediaControlsSuspended:YES];
                    [owner removeFullscreenMediaControls];
                    [owner presentViewController:player animated:NO completion:^{
                        finishOffer();
                    }];
                    // UIKit may refuse presentation during a transition and
                    // never invoke its completion. Do not leave WebKit paused.
                    dispatch_async(dispatch_get_main_queue(), ^{
                        if (![owner.webVideoHandoffSession isEqualToString:session]) return;
                        if (owner.presentedViewController != player && !player.presentingViewController) {
                            [owner handleApplicationDidBecomeActive:nil];
                            failOffer(@"aborted");
                        } else finishOffer();
                    });
                }];
            }];
        }];
    }];
}

- (BOOL)webView:(id)webView shouldCreateNewTabWithRequest:(NSURLRequest *)request navigationType:(NSInteger)navigationType {
    (void)webView;
    if ([self handleTorrentRequest:request]) return YES;
    return [self.tabCoordinator createNewTabWithRequest:request];
}

- (BOOL)webView:(id)webView shouldImportTorrentResponse:(NSURLResponse *)response request:(NSURLRequest *)request {
    (void)webView;
    BOOL torrentMIME = [response.MIMEType.lowercaseString isEqualToString:@"application/x-bittorrent"];
    NSString *disposition = [response isKindOfClass:NSHTTPURLResponse.class]
        ? [(NSHTTPURLResponse *)response valueForHTTPHeaderField:@"Content-Disposition"] : nil;
    BOOL torrentFilename = [disposition.lowercaseString containsString:@"attachment"] &&
        [response.suggestedFilename.pathExtension.lowercaseString isEqualToString:@"torrent"];
    if (!torrentMIME && !torrentFilename) return NO;
    NSURL *URL = response.URL;
    if (![@[@"http", @"https"] containsObject:URL.scheme.lowercaseString ?: @""]) return NO;

    BrowserTorrentLibraryViewController *library = [self presentTorrentLibrary];
    BOOL sameURL = [request.URL isEqual:URL];
    NSString *method = request.HTTPMethod.uppercaseString ?: @"GET";
    if (![method isEqualToString:@"GET"] && !sameURL) {
        [library showImportError:@"This torrent download was redirected after a form submission. Open its direct .torrent URL instead."];
        return YES;
    }
    NSURLRequest *importRequest = sameURL ? request : [NSURLRequest requestWithURL:URL];
    [library importTorrentRequest:importRequest];
    return YES;
}

- (void)webView:(id)webView didBlockNavigationToURL:(NSURL *)URL rule:(NSString *)rule {
    // Never present a delayed background-tab decision over the active page.
    if (webView != self.webview) return;
    NSString *host = URL.host ?: @"this website";
    NSMutableString *message = [[NSString stringWithFormat:@"Ad Block stopped opening %@.", host] mutableCopy];
    if (rule.length) {
        // This is engine-provided filter text, not the visited URL. Keep long
        // filters readable on TV and never write them to diagnostic logs.
        NSString *displayRule = rule.length > 512 ? [[rule substringToIndex:512] stringByAppendingString:@"…"] : rule;
        [message appendFormat:@"\n\nMatched rule:\n%@", displayRule];
    }
    [message appendString:@"\n\nYou can change Ad Block in the browser menu to open this website."];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Page Blocked by Ad Block"
        message:message
        preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Done" style:UIAlertActionStyleCancel handler:nil]];
    // Present over an app-owned menu if navigation was initiated there.
    UIViewController *presenter = self;
    while (presenter.presentedViewController && !presenter.presentedViewController.isBeingDismissed) presenter = presenter.presentedViewController;
    if (presenter.isBeingDismissed || presenter.isBeingPresented) return;
    [presenter presentViewController:alert animated:YES completion:nil];
}

- (BOOL)webView:(id)webView shouldStartLoadWithRequest:(NSURLRequest *)request navigationType:(NSInteger)navigationType {
    (void)navigationType;
    if ([self handleTorrentRequest:request]) return NO;
    if ([request.URL.scheme.lowercaseString isEqualToString:@"tvosbrowser"] &&
        [request.URL.host.lowercaseString isEqualToString:@"manage"] &&
        [self browserRemoteInputControllerNewTabVisible]) {
        NSString *kind = nil;
        NSUInteger index = NSNotFound;
        for (NSURLQueryItem *item in [NSURLComponents componentsWithURL:request.URL resolvingAgainstBaseURL:NO].queryItems) {
            if ([item.name isEqualToString:@"kind"]) {
                kind = item.value;
            } else if ([item.name isEqualToString:@"index"] && item.value.length > 0) {
                NSScanner *scanner = [NSScanner scannerWithString:item.value];
                unsigned long long parsedIndex = 0;
                if ([scanner scanUnsignedLongLong:&parsedIndex] && scanner.isAtEnd && parsedIndex <= NSUIntegerMax) {
                    index = (NSUInteger)parsedIndex;
                }
            }
        }
        if (index != NSNotFound && [kind isEqualToString:@"favorite"]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self.menuCoordinator presentStoredItemActionsForKind:kind index:index];
            });
        }
        return NO;
    }
    if ([request.URL.scheme.lowercaseString isEqualToString:@"tvosbrowser"] &&
        [self browserRemoteInputControllerNewTabVisible]) {
        NSString *host = request.URL.host.lowercaseString;
        if ([host isEqualToString:@"history"]) {
            dispatch_async(dispatch_get_main_queue(), ^{ [self.menuCoordinator presentAllHistory]; });
            return NO;
        }
        if ([host isEqualToString:@"delete-history"]) {
            NSString *URLString = nil;
            for (NSURLQueryItem *item in [NSURLComponents componentsWithURL:request.URL resolvingAgainstBaseURL:NO].queryItems) {
                if ([item.name isEqualToString:@"url"]) URLString = item.value;
            }
            if (URLString.length > 0) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [self.menuCoordinator deleteHistoryForURLString:URLString];
                });
            }
            return NO;
        }
    }
    if ([request.URL.scheme.lowercaseString isEqualToString:@"tvosbrowser"] &&
        [request.URL.host.lowercaseString isEqualToString:@"search"] &&
        [self browserRemoteInputControllerNewTabVisible]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self showInputURLorSearchGoogle];
        });
        return NO;
    }
    [self.tabCoordinator prepareTabForRequest:request webView:webView navigationType:navigationType];
    return YES;
}

- (void)browserRefreshNewTabPageSelectingGroup:(NSString *)group index:(NSUInteger)index {
    [self.tabCoordinator refreshNewTabPageIfVisibleSelectingGroup:group index:index];
}

- (void)browserShowNewTabPageSelectingGroup:(NSString *)group {
    [self.tabCoordinator showNewTabPageSelectingGroup:group];
}

- (void)webViewDidStartLoad:(id)webView {
    if (webView == self.fullscreenMediaWebView) [self removeFullscreenMediaControls];
    [self.tabCoordinator webViewDidStartLoad:webView];
}

- (void)webViewWebContentProcessDidTerminate:(id)webView {
    if (webView == self.fullscreenMediaWebView) [self removeFullscreenMediaControls];
    [self.tabCoordinator webViewWebContentProcessDidTerminate:webView];
}

- (void)webViewDidChangeNavigationHistory:(id)webView {
    [self.tabCoordinator webViewDidChangeNavigationHistory:webView];
}

- (void)webViewDidFinishLoad:(id)webView {
    [self.tabCoordinator webViewDidFinishLoad:webView];
    if (self.tabOverviewController.visible) {
        BrowserTabViewModel *tab = [self.tabCoordinator tabForWebView:webView];
        NSInteger tabIndex = tab != nil ? [self.viewModel.tabs indexOfObject:tab] : NSNotFound;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!self.tabOverviewController.visible) {
                return;
            }
            if (tabIndex != NSNotFound) {
                [self.tabOverviewController updateCardAtIndex:tabIndex];
            } else {
                [self.tabOverviewController reload];
            }
        });
    }
}

- (void)browserTabCoordinatorSnapshotDidUpdateForTab:(BrowserTabViewModel *)tab {
    if (!self.tabOverviewController.visible) {
        return;
    }
    NSInteger tabIndex = [self.viewModel.tabs indexOfObject:tab];
    if (tabIndex != NSNotFound) {
        [self.tabOverviewController updateCardAtIndex:tabIndex];
    }
}

- (void)webView:(id)webView didFailLoadWithError:(NSError *)error {
    BrowserTabViewModel *tab = [self.tabCoordinator tabForWebView:webView];
    if (tab == nil) {
        return;
    }

    NSURL *failingURL = error.userInfo[NSURLErrorFailingURLErrorKey];
    NSURLRequest *currentRequest = [webView request];
    NSString *currentRequestURLString = currentRequest.URL.absoluteString ?: @"";
    if (failingURL != nil &&
        currentRequestURLString.length > 0 &&
        ![failingURL.absoluteString isEqualToString:currentRequestURLString]) {
        return;
    }

    if (![self.navigationService shouldIgnoreLoadError:error]) {
        [self.tabCoordinator webViewDidFailLoad:webView];
    }

    if (tab != self.tabCoordinator.activeTab) {
        return;
    }
    if ([self.navigationService shouldIgnoreLoadError:error]) {
        return;
    }

    UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"Could Not Load Webpage"
                                                                             message:error.localizedDescription
                                                                      preferredStyle:UIAlertControllerStyleAlert];
    __weak typeof(self) weakSelf = self;
    if (tab.requestURL.length > 1) {
        [alertController addAction:[UIAlertAction actionWithTitle:@"Google This Page"
                                                            style:UIAlertActionStyleDefault
                                                          handler:^(__unused UIAlertAction *action) {
            NSURLRequest *searchRequest = [weakSelf.navigationService googleSearchRequestForFailedRequestURLString:tab.requestURL];
            if (searchRequest != nil) {
                [weakSelf.webview loadRequest:searchRequest];
            }
        }]];
    }
    if (self.webview.request != nil && self.webview.request.URL.absoluteString.length > 0) {
        [alertController addAction:[UIAlertAction actionWithTitle:@"Reload Page"
                                                            style:UIAlertActionStyleDefault
                                                          handler:^(__unused UIAlertAction *action) {
            weakSelf.tabCoordinator.previousURL = @"";
            [weakSelf.webview reload];
        }]];
    } else {
        [alertController addAction:[UIAlertAction actionWithTitle:@"Enter a URL or Search"
                                                            style:UIAlertActionStyleDefault
                                                          handler:^(__unused UIAlertAction *action) {
            [weakSelf requestURLorSearchInput];
        }]];
    }
    [alertController addAction:[UIAlertAction actionWithTitle:nil style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alertController animated:YES completion:nil];
}

#pragma mark - Presses / Touches

- (void)arrowShortSeek { [self.fullscreenMediaControls seekWithDirection:self.mediaArrowSeekDirection]; }
- (BOOL)browserHandleHorizontalArrow:(UIPress *)press {
    UIPressType type = press.type;
    if (type != UIPressTypeLeftArrow && type != UIPressTypeRightArrow) return NO;

    if (press.phase == UIPressPhaseBegan) {
        if (![self fullscreenMediaInputActive]) {
            BrowserWebView *webView = self.webview;
            if (!webView.window || self.presentedViewController || self.tabOverviewController.visible ||
                [self browserRemoteInputControllerNewTabVisible]) return NO;
            self.pageArrowWebView = webView;
            self.pageArrowDocumentGeneration = webView.documentGeneration;
            self.pageArrowType = type;
            self.pageArrowFullscreen = webView.pageFullscreenActive;
            [self.remoteInputController hideCursorForDirectionalNavigation];
            return YES;
        }
        if (self.fullscreenMediaControls.controlsVisible) return NO;
        self.mediaArrowSeekDirection = type == UIPressTypeLeftArrow ? -1 : 1;
        if (!self.arrowPressDriver) {
            self.arrowPressDriver = [BrowserSeekButton new];
            self.arrowPressDriver.acceptsUnfocusedPress = YES;
            [self.arrowPressDriver addTarget:self action:@selector(arrowShortSeek) forControlEvents:UIControlEventPrimaryActionTriggered];
            __weak typeof(self) weakSelf = self;
            self.arrowPressDriver.holdBegan = ^{ [weakSelf.fullscreenMediaControls beginDirectionalSeek:weakSelf.mediaArrowSeekDirection]; };
            self.arrowPressDriver.holdEnded = ^{ [weakSelf.fullscreenMediaControls stopSeeking]; };
        }
    } else if (self.pageArrowWebView && self.pageArrowType == type) {
        BrowserWebView *webView = self.pageArrowWebView;
        if (press.phase == UIPressPhaseEnded || press.phase == UIPressPhaseCancelled) {
            self.pageArrowWebView = nil;
            if (press.phase == UIPressPhaseEnded && webView == self.webview &&
                UIApplication.sharedApplication.applicationState == UIApplicationStateActive &&
                webView.documentGeneration == self.pageArrowDocumentGeneration &&
                webView.pageFullscreenActive == self.pageArrowFullscreen && !self.presentedViewController &&
                !self.tabOverviewController.visible && ![self fullscreenMediaInputActive] &&
                ![self browserRemoteInputControllerNewTabVisible]) {
                if (self.pageArrowFullscreen) [self seekWebsiteFullscreenWithArrow:type];
                else if (type == UIPressTypeLeftArrow) [self.tabCoordinator goBack];
                else [self.tabCoordinator goForward];
            }
        }
        return YES;
    } else if (self.mediaArrowSeekDirection == 0) return NO;

    [self.arrowPressDriver handlePlaybackPressPhase:press.phase];
    if (press.phase == UIPressPhaseEnded || press.phase == UIPressPhaseCancelled) self.mediaArrowSeekDirection = 0;
    return YES;
}

- (void)pressesBegan:(NSSet<UIPress *> *)presses withEvent:(UIPressesEvent *)event {
    if ([self browserHandleHorizontalArrow:presses.anyObject]) return;
    if ([self fullscreenMediaInputActive]) {
        UIPress *press = presses.anyObject;
        if (press.type == UIPressTypeMenu || press.type == UIPressTypePlayPause) return;
        if (!self.fullscreenMediaControls.controlsVisible && self.remoteInputController.cursorView.hidden &&
            (press.type == UIPressTypeSelect || press.type == UIPressTypeUpArrow || press.type == UIPressTypeDownArrow)) {
            self.mediaRevealPress = YES; [self.fullscreenMediaControls showControls];
            return;
        }
        if (self.fullscreenMediaControls.controlsVisible) { [super pressesBegan:presses withEvent:event]; return; }
    }
    [self.remoteInputController handlePressesBegan:presses withEvent:event];
    [super pressesBegan:presses withEvent:event];
}

- (void)pressesEnded:(NSSet<UIPress *> *)presses withEvent:(UIPressesEvent *)event {
    if ([self browserHandleHorizontalArrow:presses.anyObject]) return;
    if ([self fullscreenMediaInputActive]) {
        UIPress *press = presses.anyObject;
        if (press.type == UIPressTypeMenu) { [self.fullscreenMediaControls closePlayer]; return; }
        if (press.type == UIPressTypePlayPause) { [self.fullscreenMediaControls togglePlayback]; return; }
        if (self.mediaRevealPress) { self.mediaRevealPress = NO; return; }
        if (self.fullscreenMediaControls.controlsVisible) { [super pressesEnded:presses withEvent:event]; return; }
    }
    if ([self.remoteInputController handlePressesEnded:presses withEvent:event]) {
        return;
    }
    [super pressesEnded:presses withEvent:event];
}

- (void)pressesCancelled:(NSSet<UIPress *> *)presses withEvent:(UIPressesEvent *)event {
    [self browserHandleHorizontalArrow:presses.anyObject];
    self.mediaRevealPress = NO; self.mediaArrowSeekDirection = 0;
    [self.fullscreenMediaControls stopSeeking];
    [self.remoteInputController handlePressesCancelled:presses];
    [super pressesCancelled:presses withEvent:event];
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if ([self fullscreenMediaInputActive]) { [super touchesBegan:touches withEvent:event]; return; }
    if ([self.remoteInputController handleTouchesBegan:touches withEvent:event]) {
        return;
    }
    [super touchesBegan:touches withEvent:event];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if ([self fullscreenMediaInputActive]) { [super touchesMoved:touches withEvent:event]; return; }
    if ([self.remoteInputController handleTouchesMoved:touches withEvent:event]) {
        return;
    }
    [super touchesMoved:touches withEvent:event];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)touches;
    (void)event;
    [self.remoteInputController handleTouchesEnded];
    [super touchesEnded:touches withEvent:event];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)touches;
    (void)event;
    [self.remoteInputController handleTouchesEnded];
    [super touchesCancelled:touches withEvent:event];
}

@end
