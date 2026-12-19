#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <MobileVLCKit/MobileVLCKit.h>
#import <AVKit/AVKit.h>
#import <AVFoundation/AVFoundation.h>
#import <math.h>
#import "../../_Project/Browser/BrowserWebsiteLanguage.h"

// Pinned MobileVLCKit 3.7.3 bridge to the libVLC 3 playback clock.
@interface VLCMediaPlayer (LabLibVLC)
- (void *)libVLCMediaPlayer;
@end
typedef struct libvlc_media_player_t libvlc_media_player_t;
extern int64_t libvlc_media_player_get_time(libvlc_media_player_t *);
extern int libvlc_media_player_get_state(libvlc_media_player_t *);

static NSURL *LabHTTPURL(NSString *text) {
    if (![text isKindOfClass:NSString.class] || text.length > 8192) return nil;
    NSURL *URL = [NSURL URLWithString:text];
    if (![@[@"http", @"https"] containsObject:URL.scheme.lowercaseString] ||
        !URL.host.length || URL.user.length || URL.password.length) return nil;
    return URL;
}

@interface LabHandoff : NSObject
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, strong) NSURL *sourceURL;
@property (nonatomic, strong) NSURL *documentURL;
@property (nonatomic) double position;
@property (nonatomic) double lastClock;
@property (nonatomic) double volume;
@property (nonatomic) BOOL muted;
@property (nonatomic) int decodedFrames;
@property (nonatomic, copy) NSString *desktopID;
@property (nonatomic, copy) NSString *referrerPolicy;
@property (nonatomic, copy) NSString *userAgent;
@property (nonatomic) BOOL desktopReady;
@property (nonatomic) BOOL appleReady;
@end
@implementation LabHandoff
@end

@interface LabViewController : UIViewController <WKNavigationDelegate, WKScriptMessageHandler, UITextFieldDelegate, VLCMediaPlayerDelegate>
@property (nonatomic, strong) UITextField *address;
@property (nonatomic, strong) UISegmentedControl *mode;
@property (nonatomic, strong) UILabel *status;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, copy) NSString *websiteLanguage;
@property (nonatomic, strong) WKWebView *languageProbeView;
@property (nonatomic, strong) UILabel *playerView;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, strong) VLCMediaPlayer *player;
@property (nonatomic, strong) AVPlayerViewController *applePlayer;
@property (nonatomic, strong) NSTimer *playbackSampleTimer;
@property (nonatomic, strong) LabHandoff *handoff;
@property (nonatomic, strong) LabHandoff *returning;
@property (nonatomic, copy) NSString *bridgeToken;
@property (nonatomic, copy) NSString *bridgeSHA;
@property (nonatomic) BOOL active;
@property (nonatomic) BOOL verifying;
@property (nonatomic) BOOL verificationFinished;
@property (nonatomic) BOOL captureEnabled;
@property (nonatomic) BOOL verifyWebKit;
@property (nonatomic) BOOL verifyApple;
@property (nonatomic, strong) NSURL *desktopDirectory;
- (void)setSceneActive:(BOOL)active;
@end

@implementation LabViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;

    NSArray<NSString *> *arguments = NSProcessInfo.processInfo.arguments;
    self.verifyWebKit = [arguments containsObject:@"--verify-webkit"];
    self.verifyApple = [arguments containsObject:@"--verify-avplayer"];
    BOOL useApple = self.verifyApple || [arguments containsObject:@"--avplayer"];
    BOOL verifyHandoff = [arguments containsObject:@"--verify-handoff"];
    self.verifying = self.verifyWebKit || verifyHandoff || self.verifyApple;
    NSUInteger desktopArgument = [arguments indexOfObject:@"--desktop-vlc"];
    if (desktopArgument != NSNotFound && desktopArgument + 1 < arguments.count) {
        NSString *token = arguments[desktopArgument + 1];
        if ([[NSUUID alloc] initWithUUIDString:token]) {
            NSURL *caches = [NSFileManager.defaultManager URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask].firstObject;
            self.desktopDirectory = [[caches URLByAppendingPathComponent:@"ipad-webkit-desktop-vlc"] URLByAppendingPathComponent:token];
        }
    }
    self.captureEnabled = !self.verifyWebKit && (useApple || self.desktopDirectory || verifyHandoff || [arguments containsObject:@"--vlc"]) &&
        ![arguments containsObject:@"--webkit-only"];
    NSString *defaultURL = @"http://127.0.0.1:8765/top";
    NSUInteger URLArgument = [arguments indexOfObject:@"--url"];
    if (URLArgument != NSNotFound && URLArgument + 1 < arguments.count)
        defaultURL = arguments[URLArgument + 1];

    NSUInteger languageArgument = [arguments indexOfObject:@"--language"];
    if (languageArgument != NSNotFound && languageArgument + 1 < arguments.count) {
        self.websiteLanguage = arguments[languageArgument + 1];
        BOOL native = BrowserSetWebKitPreferredLanguage(self.websiteLanguage);
        NSLog(@"Website language override: %@, native API %@", self.websiteLanguage, native ? @"available" : @"unavailable");
        if ([arguments containsObject:@"--verify-language"]) {
            NSArray *phrases = @[@"аватар семь убежищ", @"аватар легенда об аанге", @"аварійні відключення харків", @"аватар", @"big buck bunny"];
            NSMutableDictionary *result = [NSMutableDictionary dictionary];
            for (NSString *phrase in phrases) result[phrase] = @(BrowserSuggestionMatchesPreferredLanguages(phrase, self.websiteLanguage));
            NSDictionary *details = @{@"nativeAPI":@(native), @"languages":BrowserPreferredWebsiteLanguages(self.websiteLanguage), @"suggestions":result};
            NSData *data = [NSJSONSerialization dataWithJSONObject:details options:0 error:nil];
            NSURL *directory = [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
            [data writeToURL:[directory URLByAppendingPathComponent:@"language-result.json"] atomically:YES];
        }
    }

    WKWebViewConfiguration *configuration = [WKWebViewConfiguration new];
    configuration.websiteDataStore = WKWebsiteDataStore.nonPersistentDataStore;
    if (self.websiteLanguage.length) BrowserRestartWebKitLanguageProcesses(configuration.processPool, configuration.websiteDataStore);
    configuration.allowsInlineMediaPlayback = YES;
    configuration.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone;
    configuration.preferences.elementFullscreenEnabled = YES;
    NSString *languageScript = BrowserWebsiteLanguageScript(self.websiteLanguage);
    if (languageScript.length) [configuration.userContentController addUserScript:[[WKUserScript alloc] initWithSource:languageScript injectionTime:WKUserScriptInjectionTimeAtDocumentStart forMainFrameOnly:NO]];
    NSURL *bridgeURL = [NSBundle.mainBundle URLForResource:@"ProductionBridge" withExtension:@"js"];
    NSString *bridge = bridgeURL ? [NSString stringWithContentsOfURL:bridgeURL encoding:NSUTF8StringEncoding error:NULL] : nil;
    self.bridgeToken = NSUUID.UUID.UUIDString;
    NSString *secret = NSUUID.UUID.UUIDString;
    if (bridge) {
        NSString *line = [[bridge componentsSeparatedByString:@"\n"] firstObject];
        self.bridgeSHA = [line componentsSeparatedByString:@": "].lastObject;
        bridge = [[bridge stringByReplacingOccurrencesOfString:@"__IPAD_WEBKIT_LAB_SECRET__" withString:secret]
                          stringByReplacingOccurrencesOfString:@"__IPAD_WEBKIT_LAB_TOKEN__" withString:self.bridgeToken];
        WKUserContentController *content = configuration.userContentController;
        [content addScriptMessageHandler:self name:@"browserFullscreenMedia"];
        if (self.verifying) [content addScriptMessageHandler:self name:@"ipadLabFixture"];
        [content addUserScript:[[WKUserScript alloc] initWithSource:bridge injectionTime:WKUserScriptInjectionTimeAtDocumentStart forMainFrameOnly:NO]];
    }
    self.webView = [[WKWebView alloc] initWithFrame:CGRectZero configuration:configuration];
    NSUInteger userAgentArgument = [arguments indexOfObject:@"--user-agent"];
    if (userAgentArgument != NSNotFound && userAgentArgument + 1 < arguments.count)
        self.webView.customUserAgent = arguments[userAgentArgument + 1];
    self.webView.navigationDelegate = self;
    if (@available(iOS 16.4, *)) self.webView.inspectable = YES;

    self.address = [UITextField new];
    self.address.borderStyle = UITextBorderStyleRoundedRect;
    self.address.keyboardType = UIKeyboardTypeURL;
    self.address.textContentType = UITextContentTypeURL;
    self.address.returnKeyType = UIReturnKeyGo;
    self.address.autocorrectionType = UITextAutocorrectionTypeNo;
    self.address.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.address.text = defaultURL;
    self.address.delegate = self;
    UIButton *open = [UIButton buttonWithType:UIButtonTypeSystem];
    [open setTitle:@"Open" forState:UIControlStateNormal];
    [open addTarget:self action:@selector(openAddress) forControlEvents:UIControlEventTouchUpInside];
    self.mode = [[UISegmentedControl alloc] initWithItems:@[@"WebKit", @"AVPlayer", self.desktopDirectory ? @"Desktop VLC" : @"Mobile VLC (experimental)"]];
    self.mode.selectedSegmentIndex = self.captureEnabled ? (useApple ? 1 : 2) : 0;
    [self.mode addTarget:self action:@selector(modeChanged) forControlEvents:UIControlEventValueChanged];
    UIStackView *toolbar = [[UIStackView alloc] initWithArrangedSubviews:@[self.address, open, self.mode]];
    toolbar.spacing = 12;

    self.status = [UILabel new];
    self.status.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    self.status.numberOfLines = 2;
    self.status.text = bridge ? (self.captureEnabled ? @"WebKit · waiting for video" : @"WebKit · website playback") :
        @"Production bridge resource is missing";

    self.playerView = [UILabel new];
    self.playerView.backgroundColor = UIColor.blackColor;
    self.playerView.textColor = UIColor.whiteColor;
    self.playerView.textAlignment = NSTextAlignmentCenter;
    self.playerView.numberOfLines = 2;
    self.playerView.text = self.desktopDirectory ? @"Desktop VLC\nVideo plays on Linux" : @"MobileVLCKit\nDecoder only";
    self.playerView.hidden = YES;
    UIView *surface = [UIView new];
    self.closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.closeButton.configuration = [UIButtonConfiguration filledButtonConfiguration];
    [self.closeButton setTitle:@"Return to Website" forState:UIControlStateNormal];
    [self.closeButton addTarget:self action:@selector(closePlayer) forControlEvents:UIControlEventTouchUpInside];

    UIStackView *layout = [[UIStackView alloc] initWithArrangedSubviews:@[toolbar, self.status, surface]];
    layout.axis = UILayoutConstraintAxisVertical;
    layout.spacing = 8;
    [self.view addSubview:layout];
    [surface addSubview:self.webView];
    [surface addSubview:self.playerView];
    [surface addSubview:self.closeButton];
    self.closeButton.hidden = YES;
    for (UIView *view in @[layout, self.webView, self.playerView, self.closeButton]) view.translatesAutoresizingMaskIntoConstraints = NO;
    UILayoutGuide *guide = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [layout.topAnchor constraintEqualToAnchor:guide.topAnchor constant:8],
        [layout.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:12],
        [layout.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-12],
        [layout.bottomAnchor constraintEqualToAnchor:guide.bottomAnchor],
        [self.closeButton.topAnchor constraintEqualToAnchor:surface.topAnchor constant:12],
        [self.closeButton.leadingAnchor constraintEqualToAnchor:surface.leadingAnchor constant:12],
    ]];
    for (UIView *view in @[self.webView, self.playerView]) {
        [NSLayoutConstraint activateConstraints:@[
            [view.topAnchor constraintEqualToAnchor:surface.topAnchor],
            [view.bottomAnchor constraintEqualToAnchor:surface.bottomAnchor],
            [view.leadingAnchor constraintEqualToAnchor:surface.leadingAnchor],
            [view.trailingAnchor constraintEqualToAnchor:surface.trailingAnchor],
        ]];
    }

    if (self.verifying) {
        [NSFileManager.defaultManager removeItemAtURL:[self resultURL] error:NULL];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 40 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            if (self.verificationFinished) return;
            LabHandoff *handoff = self.handoff ?: self.returning;
            NSMutableDictionary *evidence = [NSMutableDictionary dictionary];
            if (handoff) {
                evidence[@"iframePauseTime"] = @(handoff.position);
                evidence[self.verifyApple ? @"avPlayerTime" : @"vlcTime"] = @(handoff.lastClock);
                if (self.verifyApple) evidence[@"avPlayerReadyForDisplay"] = @(handoff.appleReady);
                else evidence[@"vlcDecodedVideoBlocks"] = @(handoff.decodedFrames);
            }
            if (self.player) {
                libvlc_media_player_t *instance = [self.player libVLCMediaPlayer];
                evidence[@"vlcState"] = @(libvlc_media_player_get_state(instance));
                evidence[@"vlcRawClockMs"] = @(libvlc_media_player_get_time(instance));
            }
            [self finishVerification:(self.verifyWebKit ? @"WebKit fixture did not advance" : @"handoff timed out") evidence:evidence];
            [self finishHandoffWithAction:@"aborted"];
        });
    }
    if (bridge) [self openAddress];
    NSUInteger switchArgument = [arguments indexOfObject:@"--switch-language"];
    if (switchArgument != NSNotFound && switchArgument + 1 < arguments.count) {
        NSString *nextLanguage = arguments[switchArgument + 1];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            BrowserSetWebKitPreferredLanguage(nextLanguage);
            BrowserRestartWebKitLanguageProcesses(self.webView.configuration.processPool, self.webView.configuration.websiteDataStore);
            WKWebViewConfiguration *next = [WKWebViewConfiguration new];
            next.websiteDataStore = self.webView.configuration.websiteDataStore;
            NSString *script = BrowserWebsiteLanguageScript(nextLanguage);
            [next.userContentController addUserScript:[[WKUserScript alloc] initWithSource:script injectionTime:WKUserScriptInjectionTimeAtDocumentStart forMainFrameOnly:NO]];
            self.languageProbeView = [[WKWebView alloc] initWithFrame:self.webView.frame configuration:next];
            [self.webView.superview addSubview:self.languageProbeView];
            NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:defaultURL]];
            [request setValue:BrowserWebsiteAcceptLanguage(nextLanguage) forHTTPHeaderField:@"Accept-Language"];
            [self.languageProbeView loadRequest:request];
        });
    }
    else [self finishVerification:@"missing production bridge" evidence:@{}];
}

- (NSURL *)resultURL {
    NSURL *documents = [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    return [documents URLByAppendingPathComponent:@"handoff-result.json"];
}

- (void)finishVerification:(NSString *)failure evidence:(NSDictionary *)evidence {
    if (!self.verifying || self.verificationFinished) return;
    self.verificationFinished = YES;
    NSMutableDictionary *result = [evidence mutableCopy];
    result[@"passed"] = @(!failure);
    result[@"bridgeSHA256"] = self.bridgeSHA ?: @"";
    result[@"mode"] = self.verifyWebKit ? @"WebKit" : self.verifyApple ? @"WebKit to AVPlayer" :
        (self.desktopDirectory ? @"WebKit to Linux desktop VLC" : @"WebKit to MobileVLCKit");
    if (failure) result[@"error"] = failure;
    NSData *data = [NSJSONSerialization dataWithJSONObject:result options:NSJSONWritingPrettyPrinted error:NULL];
    [data writeToURL:[self resultURL] atomically:YES];
    NSLog(@"iPad WebKit Lab: %@", failure ?: @"fixture verified");
}

- (BOOL)textFieldShouldReturn:(UITextField *)field {
    [self openAddress];
    return YES;
}

- (void)openAddress {
    [self.address resignFirstResponder];
    if (self.handoff || self.returning) return;
    NSURL *url = LabHTTPURL(self.address.text);
    if (!url) {
        self.status.text = @"Enter an HTTP or HTTPS URL";
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    if (self.websiteLanguage.length) [request setValue:BrowserWebsiteAcceptLanguage(self.websiteLanguage) forHTTPHeaderField:@"Accept-Language"];
    [self.webView loadRequest:request];
}

- (void)modeChanged {
    self.captureEnabled = self.mode.selectedSegmentIndex != 0;
    if (self.handoff) [self finishHandoffWithAction:@"aborted"];
    self.status.text = self.captureEnabled ? @"WebKit · waiting for video" : @"WebKit · website playback";
    [self configureCapture];
}

- (void)setSceneActive:(BOOL)active {
    self.active = active;
    [self configureCapture];
}

- (void)configureCapture {
    NSString *flag = self.captureEnabled ? @"true" : @"false";
    NSString *active = self.active && !self.handoff && !self.returning ? @"true" : @"false";
    [self.webView evaluateJavaScript:[NSString stringWithFormat:@"window.__browserTVSetAutomaticVLCCapture?.(%@,%@)", flag, active]
                  completionHandler:nil];
}

- (void)webView:(WKWebView *)webView didStartProvisionalNavigation:(WKNavigation *)navigation {
    if (self.handoff) [self finishHandoffWithAction:@"released"];
    self.returning = nil;
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    self.address.text = webView.URL.absoluteString;
    [self configureCapture];
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if (error.code == NSURLErrorCancelled) return;
    self.status.text = @"WebKit could not open the page";
    [self finishVerification:@"WebKit navigation failed" evidence:@{@"errorCode":@(error.code)}];
}

- (void)userContentController:(WKUserContentController *)controller didReceiveScriptMessage:(WKScriptMessage *)message {
    if (message.webView != self.webView || ![message.body isKindOfClass:NSDictionary.class]) return;
    NSDictionary *body = message.body;
    if ([message.name isEqualToString:@"ipadLabFixture"]) {
        [self verifyFixtureReturn:message];
        return;
    }
    if (!message.frameInfo.mainFrame || ![body[@"token"] isEqual:self.bridgeToken]) return;
    if ([body[@"vlcConfigRequest"] isEqual:@YES]) {
        [self configureCapture];
        return;
    }
    if (![message.frameInfo.request.URL isEqual:self.webView.URL]) return;
    if ([body[@"loadVolume"] isEqual:@YES] && [body[@"session"] isKindOfClass:NSString.class]) {
        [self.webView callAsyncJavaScript:@"window.__browserTVRestoreFullscreenVolume?.(session, 1);"
                                arguments:@{@"session":body[@"session"]} inFrame:nil inContentWorld:WKContentWorld.pageWorld completionHandler:nil];
        return;
    }
    if (![body[@"vlcRequest"] isEqual:@YES] || !self.captureEnabled || !self.active || self.handoff || self.returning) return;

    NSString *identifier = body[@"session"];
    NSURL *source = LabHTTPURL(body[@"url"]);
    NSURL *document = LabHTTPURL(body[@"documentURL"]);
    if (![identifier isKindOfClass:NSString.class] || identifier.length > 128 || !source || !document ||
        (![body[@"iframeRelay"] isEqual:@YES] && ![document isEqual:self.webView.URL])) return;
    if (self.verifying && ![body[@"iframeRelay"] isEqual:@YES]) {
        [self finishVerification:@"fixture offer did not come through the iframe relay" evidence:@{}];
        return;
    }
    LabHandoff *handoff = [LabHandoff new];
    handoff.identifier = identifier;
    handoff.sourceURL = source;
    handoff.documentURL = document;
    NSNumber *volume = body[@"volume"];
    handoff.volume = [volume isKindOfClass:NSNumber.class] && isfinite(volume.doubleValue) ? MIN(1, MAX(0, volume.doubleValue)) : 1;
    handoff.muted = [body[@"muted"] isEqual:@YES];
    handoff.referrerPolicy = [body[@"referrerPolicy"] isKindOfClass:NSString.class] ?
        body[@"referrerPolicy"] : @"strict-origin-when-cross-origin";
    self.handoff = handoff;
    [self acceptHandoff:handoff];
}

- (void)acceptHandoff:(LabHandoff *)handoff {
    // The top-frame bridge relays to the original leaf. Do not present until that leaf acknowledges the pause.
    NSString *script = @"if (!window.__browserTVVLCRequestIsCurrent?.(session) || "
        " !window.__browserTVVLCResponse?.(session, 'accepted', 0, 0, false, false)) return null;"
        " for (let attempt = 0; attempt < 40; ++attempt) {"
        "   const result = JSON.parse(window.__browserTVVLCHandoffResult(session));"
        "   if (!result.pending) return {...result, userAgent:navigator.userAgent};"
        "   await new Promise(resolve => setTimeout(resolve, 50));"
        " } return null;";
    [self.webView callAsyncJavaScript:script arguments:@{@"session":handoff.identifier} inFrame:nil
                       inContentWorld:WKContentWorld.pageWorld completionHandler:^(id value, NSError *error) {
        if (self.handoff != handoff) return;
        NSDictionary *result = [value isKindOfClass:NSDictionary.class] ? value : @{};
        NSNumber *time = result[@"time"];
        if (error || !self.active || ![result[@"accepted"] isEqual:@YES] ||
            ![time isKindOfClass:NSNumber.class] || !isfinite(time.doubleValue) || time.doubleValue < 0) {
            [self finishHandoffWithAction:@"aborted"];
            self.status.text = @"The website did not acknowledge the pause";
            [self finishVerification:@"no iframe pause acknowledgement" evidence:@{}];
            return;
        }
        handoff.position = time.doubleValue;
        handoff.lastClock = handoff.position;
        handoff.userAgent = [result[@"userAgent"] isKindOfClass:NSString.class] ? result[@"userAgent"] : @"";
        NSLog(@"iPad WebKit Lab: source paused at %.2f s", handoff.position);
        [self startPlayer:handoff];
    }];
}

- (void)startPlayer:(LabHandoff *)handoff {
    BOOL useApple = self.mode.selectedSegmentIndex == 1;
    NSString *backend = useApple ? @"AVPlayer" : self.desktopDirectory ? @"Desktop VLC" : @"MobileVLCKit";
    self.playerView.hidden = NO;
    self.closeButton.hidden = NO;
    self.status.text = [backend stringByAppendingString:@" · opening video"];
    if (useApple) {
        [self startApplePlayer:handoff];
    } else if (self.desktopDirectory) {
        handoff.desktopID = NSUUID.UUID.UUIDString;
        NSDictionary *request = @{@"id":handoff.desktopID, @"action":@"start", @"url":handoff.sourceURL.absoluteString,
            @"documentURL":handoff.documentURL.absoluteString, @"time":@(handoff.position),
            @"referrerPolicy":handoff.referrerPolicy, @"userAgent":handoff.userAgent};
        if (![self sendDesktopRequest:request]) {
            [self finishHandoffWithAction:@"aborted"];
            self.status.text = @"Could not reach the desktop VLC host";
            [self finishVerification:@"could not send desktop VLC request" evidence:@{}];
            return;
        }
    } else {
        VLCMedia *media = [VLCMedia mediaWithURL:handoff.sourceURL];
        if (handoff.position > 0) [media addOption:[NSString stringWithFormat:@":start-time=%.3f", handoff.position]];
        // initWithOptions: also calls setDrawable:nil, which resets vout and avcodec-hw.
        VLCLibrary *library = [[VLCLibrary alloc] initWithOptions:@[@"--vout=dummy", @"--avcodec-hw=none", @"--stats"]];
        self.player = [[VLCMediaPlayer alloc] initWithLibrary:library];
        self.player.media = media;
        self.player.delegate = self;
        self.player.audio.volume = (int)lround(handoff.volume * 100);
        self.player.audio.muted = handoff.muted;
        [self.player play];
    }
    [self configureCapture];
    __weak LabViewController *weakController = self;
    self.playbackSampleTimer = [NSTimer scheduledTimerWithTimeInterval:0.25 repeats:YES block:^(__unused NSTimer *timer) {
        [weakController samplePlayback];
    }];
}

- (void)startApplePlayer:(LabHandoff *)handoff {
    AVPlayerViewController *controller = [AVPlayerViewController new];
    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:handoff.sourceURL];
    AVPlayer *player = [AVPlayer playerWithPlayerItem:item];
    player.volume = (float)handoff.volume;
    player.muted = handoff.muted;
    controller.player = player;
    controller.allowsPictureInPicturePlayback = NO;
    self.applePlayer = controller;

    [self addChildViewController:controller];
    UIView *surface = self.playerView.superview;
    UIView *video = controller.view;
    video.translatesAutoresizingMaskIntoConstraints = NO;
    [surface insertSubview:video belowSubview:self.closeButton];
    [NSLayoutConstraint activateConstraints:@[
        [video.topAnchor constraintEqualToAnchor:surface.topAnchor],
        [video.leadingAnchor constraintEqualToAnchor:surface.leadingAnchor],
        [video.bottomAnchor constraintEqualToAnchor:surface.bottomAnchor],
        [video.trailingAnchor constraintEqualToAnchor:surface.trailingAnchor],
    ]];
    [controller didMoveToParentViewController:self];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(applePlayerEnded:)
        name:AVPlayerItemDidPlayToEndTimeNotification object:item];

    if (handoff.position <= 0) {
        [player play];
        return;
    }
    CMTime position = CMTimeMakeWithSeconds(handoff.position, 600);
    [player seekToTime:position toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero completionHandler:^(BOOL finished) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (self.handoff != handoff || self.applePlayer.player != player) return;
            if (finished) {
                [player play];
            } else {
                [self finishHandoffWithAction:@"aborted"];
                self.status.text = @"AVPlayer could not seek to the website position";
                [self finishVerification:@"AVPlayer initial seek failed" evidence:@{}];
            }
        });
    }];
}

- (void)applePlayerEnded:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (notification.object == self.applePlayer.player.currentItem) [self finishHandoffWithAction:@"ended"];
    });
}

- (void)closeApplePlayer {
    AVPlayerViewController *controller = self.applePlayer;
    if (!controller) return;
    self.applePlayer = nil;
    AVPlayer *player = controller.player;
    [NSNotificationCenter.defaultCenter removeObserver:self name:AVPlayerItemDidPlayToEndTimeNotification object:player.currentItem];
    [player.currentItem cancelPendingSeeks];
    [player pause];
    controller.player = nil;
    [controller willMoveToParentViewController:nil];
    [controller.view removeFromSuperview];
    [controller removeFromParentViewController];
}

- (BOOL)sendDesktopRequest:(NSDictionary *)request {
    NSURL *URL = [self.desktopDirectory URLByAppendingPathComponent:@"request.json"];
    NSData *data = [NSJSONSerialization dataWithJSONObject:request options:0 error:NULL];
    return [data writeToURL:URL atomically:YES];
}

- (void)closePlayer {
    if (self.handoff.appleReady) {
        double latest = CMTimeGetSeconds(self.applePlayer.player.currentTime);
        if (isfinite(latest) && latest >= 0) self.handoff.lastClock = latest;
    }
    [self finishHandoffWithAction:@"closed"];
}

- (void)finishHandoffWithAction:(NSString *)action {
    LabHandoff *handoff = self.handoff;
    if (!handoff) return;
    self.handoff = nil;
    [self.playbackSampleTimer invalidate];
    self.playbackSampleTimer = nil;
    [self closeApplePlayer];
    self.player.delegate = nil;
    [self.player stop];
    self.player = nil;
    if (handoff.desktopID) [self sendDesktopRequest:@{@"id":handoff.desktopID, @"action":@"stop"}];
    self.playerView.hidden = YES;
    self.closeButton.hidden = YES;
    self.status.text = self.captureEnabled ? @"WebKit · waiting for video" : @"WebKit · website playback";
    if (self.verifying && !self.verificationFinished && [action isEqualToString:@"closed"]) self.returning = handoff;
    NSString *script = @"window.__browserTVSetAutomaticVLCCapture?.(enabled, active);"
        " return window.__browserTVVLCResponse?.(session, action, time, volume, muted, false);";
    NSDictionary *arguments = @{@"session":handoff.identifier, @"action":action, @"time":@(handoff.lastClock),
        @"volume":@(handoff.volume), @"muted":@(handoff.muted), @"enabled":@(self.captureEnabled), @"active":@(self.active)};
    [self.webView callAsyncJavaScript:script arguments:arguments inFrame:nil inContentWorld:WKContentWorld.pageWorld
                    completionHandler:^(id value, NSError *error) {
        if (self.returning == handoff && (error || ![value isEqual:@YES])) {
            self.returning = nil;
            [self finishVerification:@"bridge did not submit the return" evidence:@{}];
        }
    }];
}

- (void)samplePlayback {
    LabHandoff *handoff = self.handoff;
    if (!handoff) return;
    if (self.applePlayer) {
        [self sampleApplePlayback:handoff];
        return;
    }
    if (handoff.desktopID) {
        [self sampleDesktopPlayback:handoff];
        return;
    }
    if (!self.player) return;
    double seconds = libvlc_media_player_get_time([self.player libVLCMediaPlayer]) / 1000.0;
    if (seconds < handoff.position) return;
    handoff.lastClock = seconds;
    VLCMediaStats statistics = self.player.media.statistics;
    if (statistics.decodedVideo <= 0) return;
    handoff.decodedFrames = statistics.decodedVideo;
    self.status.text = [NSString stringWithFormat:@"MobileVLCKit · %.2f s · %d decoded blocks", seconds, handoff.decodedFrames];
    if (self.verifying && !self.verificationFinished && seconds >= handoff.position + 1.0) [self closePlayer];
}

- (void)sampleApplePlayback:(LabHandoff *)handoff {
    AVPlayer *player = self.applePlayer.player;
    if (player.currentItem.status == AVPlayerItemStatusFailed) {
        [self finishHandoffWithAction:@"aborted"];
        self.status.text = @"AVPlayer could not play this source";
        [self finishVerification:@"AVPlayer reported an error" evidence:@{}];
        return;
    }
    double seconds = CMTimeGetSeconds(player.currentTime);
    if (!self.applePlayer.readyForDisplay || !isfinite(seconds) || seconds < 0) return;
    handoff.appleReady = YES;
    handoff.lastClock = seconds;
    self.status.text = [NSString stringWithFormat:@"AVPlayer · %.2f s", seconds];
    if (self.verifying && !self.verificationFinished && player.timeControlStatus == AVPlayerTimeControlStatusPlaying &&
        seconds >= handoff.position + 1.0) [self closePlayer];
}

- (void)sampleDesktopPlayback:(LabHandoff *)handoff {
    NSURL *URL = [self.desktopDirectory URLByAppendingPathComponent:@"status.json"];
    NSData *data = [NSData dataWithContentsOfURL:URL];
    id value = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
    if (![value isKindOfClass:NSDictionary.class]) return;
    NSDictionary *status = value;
    if (![status[@"id"] isEqual:handoff.desktopID]) return;
    NSNumber *time = status[@"timeMs"];
    if ([time isKindOfClass:NSNumber.class] && isfinite(time.doubleValue) && time.doubleValue >= 0)
        handoff.lastClock = time.doubleValue / 1000.0;
    handoff.desktopReady = [status[@"ready"] isEqual:@YES];
    NSString *state = status[@"state"];
    if ([state isEqual:@"failed"]) {
        [self finishHandoffWithAction:@"aborted"];
        self.status.text = @"Desktop VLC did not play the source";
        [self finishVerification:@"desktop VLC did not advance" evidence:@{}];
    } else if ([state isEqual:@"closed"] || [state isEqual:@"ended"]) {
        [self finishHandoffWithAction:state];
    } else if (handoff.desktopReady) {
        self.status.text = [NSString stringWithFormat:@"Desktop VLC · %.0f s", handoff.lastClock];
        if (self.verifying && !self.verificationFinished && handoff.lastClock >= handoff.position + 1.0) [self closePlayer];
    }
}

- (void)mediaPlayerStateChanged:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (notification.object != self.player || !self.handoff) return;
        if (self.player.state == VLCMediaPlayerStateError) {
            self.status.text = @"MobileVLCKit could not play this source";
            [self finishVerification:@"MobileVLCKit reported an error" evidence:@{}];
        } else if (self.player.state == VLCMediaPlayerStateEnded) {
            [self finishHandoffWithAction:@"ended"];
        }
    });
}

- (void)verifyFixtureReturn:(WKScriptMessage *)message {
    if (!self.verifying || self.verificationFinished || message.frameInfo.mainFrame) return;
    NSDictionary *body = message.body;
    NSNumber *time = body[@"time"];
    if (![time isKindOfClass:NSNumber.class] || !isfinite(time.doubleValue)) return;
    CGSize size = self.view.bounds.size;
    BOOL landscape = size.width > size.height;
    if (self.verifyWebKit) {
        NSURL *leaf = message.frameInfo.request.URL;
        NSURL *source = LabHTTPURL(body[@"source"]);
        if (![body[@"event"] isEqual:@"advance"] || ![leaf.host isEqual:@"127.0.0.1"] ||
            ![leaf.path isEqual:@"/leaf"] || ![self.webView.URL.host isEqual:@"127.0.0.1"] ||
            [leaf.port isEqual:self.webView.URL.port] || ![source.host isEqual:leaf.host] ||
            ![source.port isEqual:leaf.port] || ![source.path isEqual:@"/fixture.mp4"] ||
            ![body[@"paused"] isEqual:@NO] || time.doubleValue < 3) return;
        self.status.text = @"Verified: landscape WebKit iframe playback";
        [self finishVerification:landscape ? nil : @"verified playback, but layout is not landscape"
                       evidence:@{@"crossOriginIframe":@YES, @"webVideoTime":time, @"landscape":@(landscape)}];
        return;
    }
    LabHandoff *handoff = self.returning;
    if (!handoff || ![message.frameInfo.request.URL isEqual:handoff.documentURL]) return;
    if (![body[@"event"] isEqual:@"seeked"] || ![body[@"paused"] isEqual:@YES] ||
        ![body[@"source"] isEqual:handoff.sourceURL.absoluteString]) return;
    if (fabs(time.doubleValue - handoff.lastClock) > 0.5 || time.doubleValue < handoff.position + 0.5) return;
    self.returning = nil;
    [self configureCapture];
    NSMutableDictionary *evidence = [@{@"iframePauseTime":@(handoff.position),
        @"iframeReturnTime":time, @"iframePaused":@YES, @"landscape":@(landscape)} mutableCopy];
    if (handoff.appleReady) {
        evidence[@"avPlayerTime"] = @(handoff.lastClock);
        evidence[@"avPlayerReadyForDisplay"] = @YES;
    } else {
        evidence[@"vlcTime"] = @(handoff.lastClock);
        if (handoff.desktopID) evidence[@"desktopVLCClockAdvanced"] = @(handoff.desktopReady);
        else evidence[@"vlcDecodedVideoBlocks"] = @(handoff.decodedFrames);
    }
    self.status.text = handoff.appleReady ? @"Verified: iframe → AVPlayer → paused iframe" : @"Verified: iframe → VLC → paused iframe";
    [self finishVerification:landscape ? nil : @"verified handoff, but layout is not landscape" evidence:evidence];
}

@end

@interface LabSceneDelegate : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) LabViewController *lab;
@end

@implementation LabSceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    if (![scene isKindOfClass:UIWindowScene.class]) return;
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.lab = [LabViewController new];
    self.window.rootViewController = self.lab;
    [self.window makeKeyAndVisible];
}
- (void)sceneDidBecomeActive:(UIScene *)scene {
    [self.lab setSceneActive:YES];
    UIWindowSceneGeometryPreferencesIOS *landscape = [[UIWindowSceneGeometryPreferencesIOS alloc]
        initWithInterfaceOrientations:UIInterfaceOrientationMaskLandscape];
    [(UIWindowScene *)scene requestGeometryUpdateWithPreferences:landscape errorHandler:^(NSError *error) {
        NSLog(@"iPad WebKit Lab: landscape request failed (%ld)", (long)error.code);
    }];
}
- (void)sceneWillResignActive:(UIScene *)scene { [self.lab setSceneActive:NO]; }
@end

@interface LabAppDelegate : UIResponder <UIApplicationDelegate>
@end
@implementation LabAppDelegate
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(LabAppDelegate.class));
    }
}
