//
//  AppDelegate.m
//  Browser
//
//  Created by Steven Troughton-Smith on 20/09/2015.
//  Improved by Jip van Akker on 14/10/2015 through 10/01/2019
//

#import "AppDelegate.h"
#import "BrowserPreferencesStore.h"
#import "BrowserTorrentKeepAlive.h"
#import "BrowserTorrentManager.h"
#import "BrowserWebView.h"
#import "BrowserAdBlockService.h"
#import <BackgroundTasks/BackgroundTasks.h>
#import <TVServices/TVServices.h>

static NSString * const kTorrentProcessingTaskIdentifier = @"org.justbettercode.browser.torrent-processing";
static NSString * const kTorrentRefreshTaskIdentifier = @"org.justbettercode.browser.torrent-refresh";

@interface AppDelegate ()
@property (nonatomic) NSUInteger cookieSaveGeneration;
@property (nonatomic) BOOL torrentProcessingRegistered;
@property (nonatomic) BOOL torrentRefreshRegistered;
@property (nonatomic) BGProcessingTask *torrentProcessingTask;
@property (nonatomic) BGAppRefreshTask *torrentRefreshTask;
@property (nonatomic) NSTimer *torrentProcessingTimer;
@property (nonatomic) NSTimer *torrentRefreshTimer;
@end

@implementation AppDelegate

- (void)restoreCookiesFromDefaults {
    NSData *cookieData = [[NSUserDefaults standardUserDefaults] objectForKey:@"ApplicationCookie"];
    if (cookieData.length == 0) {
        return;
    }

    [BrowserWebView restoreCookiesFromData:cookieData completion:nil];
}

- (void)saveCookiesToDefaults {
    NSUInteger generation = ++self.cookieSaveGeneration;
    __block UIBackgroundTaskIdentifier task = UIBackgroundTaskInvalid;
    void (^endTask)(void) = ^{
        if (task != UIBackgroundTaskInvalid) {
            [UIApplication.sharedApplication endBackgroundTask:task];
            task = UIBackgroundTaskInvalid;
        }
    };
    task = [UIApplication.sharedApplication beginBackgroundTaskWithName:@"Save browser cookies" expirationHandler:endTask];
    [BrowserWebView cookieDataRepresentationWithCompletion:^(NSData *cookieData) {
        if (cookieData && generation == self.cookieSaveGeneration) [[NSUserDefaults standardUserDefaults] setObject:cookieData forKey:@"ApplicationCookie"];
        endTask();
    }];
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
	// Override point for customization after application launch.
    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"MobileMode"]) {
        [[NSUserDefaults standardUserDefaults] setObject:BrowserPreferencesStore.mobileUserAgent forKey:@"UserAgent"];
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"MobileMode"];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
    else {
        [[NSUserDefaults standardUserDefaults] setObject:BrowserPreferencesStore.desktopUserAgent forKey:@"UserAgent"];
        [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"MobileMode"];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
    [self restoreCookiesFromDefaults];
    if ([NSUserDefaults.standardUserDefaults boolForKey:@"AdBlockEnabled"]) {
        [BrowserAdBlockService prepareForLaunch];
    }
    __weak typeof(self) weakSelf = self;
    self.torrentProcessingRegistered = [BGTaskScheduler.sharedScheduler
        registerForTaskWithIdentifier:kTorrentProcessingTaskIdentifier
        usingQueue:dispatch_get_main_queue() launchHandler:^(BGTask *task) {
            [weakSelf handleTorrentProcessingTask:(BGProcessingTask *)task];
        }];
    self.torrentRefreshRegistered = [BGTaskScheduler.sharedScheduler
        registerForTaskWithIdentifier:kTorrentRefreshTaskIdentifier
        usingQueue:dispatch_get_main_queue() launchHandler:^(BGTask *task) {
            [weakSelf handleTorrentRefreshTask:(BGAppRefreshTask *)task];
        }];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(backgroundRefreshStatusChanged:)
        name:UIApplicationBackgroundRefreshStatusDidChangeNotification object:nil];
    dispatch_async(dispatch_get_main_queue(), ^{
        (void)[BrowserTorrentManager sharedManager];
    });
    if (BrowserTorrentKeepAlive.sharedKeepAlive.enabled) {
        [BrowserTorrentKeepAlive.sharedKeepAlive setEnabled:YES];
    }
	return YES;
}

- (void)backgroundRefreshStatusChanged:(NSNotification *)notification {
    (void)notification;
    UIBackgroundRefreshStatus status = UIApplication.sharedApplication.backgroundRefreshStatus;
    if (status == UIBackgroundRefreshStatusAvailable) return;
    [BGTaskScheduler.sharedScheduler cancelTaskRequestWithIdentifier:kTorrentProcessingTaskIdentifier];
    [BGTaskScheduler.sharedScheduler cancelTaskRequestWithIdentifier:kTorrentRefreshTaskIdentifier];
    [self finishTorrentProcessingTask:NO];
    [self finishTorrentRefreshTask:NO];
}

- (void)scheduleTorrentRefreshIfNeeded {
    BOOL pending = NO;
    [[BrowserTorrentManager sharedManager] backgroundTransferPending:&pending downloadedBytes:nil];
    if (!pending) return;
    UIBackgroundRefreshStatus status = UIApplication.sharedApplication.backgroundRefreshStatus;
    if (!self.torrentRefreshRegistered || status != UIBackgroundRefreshStatusAvailable) {
        return;
    }
    BGAppRefreshTaskRequest *request = [[BGAppRefreshTaskRequest alloc] initWithIdentifier:kTorrentRefreshTaskIdentifier];
    request.earliestBeginDate = [NSDate dateWithTimeIntervalSinceNow:30];
    [BGTaskScheduler.sharedScheduler cancelTaskRequestWithIdentifier:kTorrentRefreshTaskIdentifier];
    [BGTaskScheduler.sharedScheduler submitTaskRequest:request error:nil];
}

- (void)handleTorrentRefreshTask:(BGAppRefreshTask *)task {
    if (self.torrentRefreshTask ||
        UIApplication.sharedApplication.backgroundRefreshStatus != UIBackgroundRefreshStatusAvailable) {
        [task setTaskCompletedWithSuccess:NO];
        return;
    }
    BOOL pending = NO;
    [[BrowserTorrentManager sharedManager] backgroundTransferPending:&pending downloadedBytes:nil];
    if (!pending) {
        [task setTaskCompletedWithSuccess:YES];
        return;
    }
    self.torrentRefreshTask = task;
    __weak typeof(self) weakSelf = self;
    task.expirationHandler = ^{
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf finishTorrentRefreshTask:NO]; });
    };
    if (pending) [self scheduleTorrentRefreshIfNeeded];
    self.torrentRefreshTimer = [NSTimer timerWithTimeInterval:15 target:self
        selector:@selector(torrentRefreshTick) userInfo:nil repeats:NO];
    [[NSRunLoop mainRunLoop] addTimer:self.torrentRefreshTimer forMode:NSRunLoopCommonModes];
}

- (void)torrentRefreshTick {
    BOOL pending = NO;
    [[BrowserTorrentManager sharedManager] backgroundTransferPending:&pending downloadedBytes:nil];
    if (pending) [[BrowserTorrentManager sharedManager] requestFastResumeCheckpoint];
    [self finishTorrentRefreshTask:YES];
}

- (void)finishTorrentRefreshTask:(BOOL)success {
    BGAppRefreshTask *task = self.torrentRefreshTask;
    if (!task) return;
    [self.torrentRefreshTimer invalidate];
    self.torrentRefreshTimer = nil;
    self.torrentRefreshTask = nil;
    [task setTaskCompletedWithSuccess:success];
}

- (void)scheduleTorrentProcessingIfNeeded {
    BOOL pending = NO;
    [[BrowserTorrentManager sharedManager] backgroundTransferPending:&pending downloadedBytes:nil];
    if (!pending) return;
    UIBackgroundRefreshStatus status = UIApplication.sharedApplication.backgroundRefreshStatus;
    if (!self.torrentProcessingRegistered || status != UIBackgroundRefreshStatusAvailable) {
        return;
    }
    BGProcessingTaskRequest *request = [[BGProcessingTaskRequest alloc] initWithIdentifier:kTorrentProcessingTaskIdentifier];
    request.requiresNetworkConnectivity = YES;
    request.earliestBeginDate = [NSDate dateWithTimeIntervalSinceNow:30];
    [BGTaskScheduler.sharedScheduler cancelTaskRequestWithIdentifier:kTorrentProcessingTaskIdentifier];
    [BGTaskScheduler.sharedScheduler submitTaskRequest:request error:nil];
}

- (void)handleTorrentProcessingTask:(BGProcessingTask *)task {
    if (self.torrentProcessingTask) {
        [task setTaskCompletedWithSuccess:NO];
        return;
    }
    if (UIApplication.sharedApplication.backgroundRefreshStatus != UIBackgroundRefreshStatusAvailable) {
        [task setTaskCompletedWithSuccess:NO];
        return;
    }
    BOOL pending = NO;
    [[BrowserTorrentManager sharedManager] backgroundTransferPending:&pending downloadedBytes:nil];
    if (!pending) {
        [task setTaskCompletedWithSuccess:YES];
        return;
    }
    self.torrentProcessingTask = task;
    __weak typeof(self) weakSelf = self;
    task.expirationHandler = ^{
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf finishTorrentProcessingTask:NO]; });
    };
    if (pending) [self scheduleTorrentProcessingIfNeeded];
    self.torrentProcessingTimer = [NSTimer timerWithTimeInterval:10 target:self
        selector:@selector(torrentProcessingTick) userInfo:nil repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:self.torrentProcessingTimer forMode:NSRunLoopCommonModes];
}

- (void)torrentProcessingTick {
    if (!self.torrentProcessingTask) return;
    if (UIApplication.sharedApplication.backgroundRefreshStatus != UIBackgroundRefreshStatusAvailable) {
        [self finishTorrentProcessingTask:NO];
        return;
    }
    BOOL pending = NO;
    [[BrowserTorrentManager sharedManager] backgroundTransferPending:&pending downloadedBytes:nil];
    if (!pending) {
        [self finishTorrentProcessingTask:YES];
    }
}

- (void)finishTorrentProcessingTask:(BOOL)success {
    BGProcessingTask *task = self.torrentProcessingTask;
    if (!task) return;
    [self.torrentProcessingTimer invalidate];
    self.torrentProcessingTimer = nil;
    BOOL pending = NO;
    BrowserTorrentManager *manager = [BrowserTorrentManager sharedManager];
    [manager backgroundTransferPending:&pending downloadedBytes:nil];
    if (pending) [manager requestFastResumeCheckpoint];
    self.torrentProcessingTask = nil;
    [task setTaskCompletedWithSuccess:success];
}

- (void)applicationWillResignActive:(UIApplication *)application {
	// Sent when the application is about to move from active to inactive state. This can occur for certain types of temporary interruptions (such as an incoming phone call or SMS message) or when the user quits the application and it begins the transition to the background state.
	// Use this method to pause ongoing tasks, disable timers, and throttle down OpenGL ES frame rates. Games should use this method to pause the game.
    [self saveCookiesToDefaults];
}

- (BOOL)application:(UIApplication *)application openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options {
    NSArray *urlTypes = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleURLTypes"];
    NSString *scheme = [urlTypes.firstObject[@"CFBundleURLSchemes"] firstObject];
    // The Top Shelf action only foregrounds the app, preserving the active tab.
    return scheme.length && url.scheme.length && [url.scheme caseInsensitiveCompare:scheme] == NSOrderedSame && [url.host isEqualToString:@"top-shelf"];
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
	// Use this method to release shared resources, save user data, invalidate timers, and store enough application state information to restore your application to its current state in case it is terminated later.
	// If your application supports background execution, this method is called instead of applicationWillTerminate: when the user quits.
    [self saveCookiesToDefaults];
    [self scheduleTorrentProcessingIfNeeded];
    [self scheduleTorrentRefreshIfNeeded];
    [TVTopShelfContentProvider topShelfContentDidChange];
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
	// Called as part of the transition from the background to the inactive state; here you can undo many of the changes made on entering the background.
    [self finishTorrentProcessingTask:YES];
    [self finishTorrentRefreshTask:YES];
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
	// Restart any tasks that were paused (or not yet started) while the application was inactive. If the application was previously in the background, optionally refresh the user interface.
}

- (void)applicationWillTerminate:(UIApplication *)application {
	// Called when the application is about to terminate. Save data if appropriate. See also applicationDidEnterBackground:.
    [self saveCookiesToDefaults];
}

@end
