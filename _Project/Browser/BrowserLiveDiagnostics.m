#import "BrowserLiveDiagnostics.h"
#import "BrowserPreferencesStore.h"
#import <CommonCrypto/CommonDigest.h>
#import <Security/Security.h>

static NSString * const ReceiverKey = @"BrowserLiveDiagnosticsReceiver";
static NSString * const PairingKey = @"BrowserLiveDiagnosticsPairing";
static NSString * const EnabledKey = @"BrowserLiveDiagnosticsEnabled";

@interface BrowserLiveDiagnostics () <NSURLSessionTaskDelegate>
@property (strong) dispatch_queue_t queue;
@property (strong) NSMutableArray<NSDictionary *> *records;
@property (strong) NSURLSessionDataTask *task;
@property (strong) NSURLSession *session;
@property (copy) NSString *revision;
@property (copy) NSString *streamID;
@property NSUInteger sequence;
@property NSUInteger generation;
@property NSUInteger dropped;
@end

@implementation BrowserLiveDiagnostics
+ (instancetype)shared {
    static BrowserLiveDiagnostics *shared;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        shared = [self new];
        shared.queue = dispatch_queue_create("BrowserLiveDiagnostics", DISPATCH_QUEUE_SERIAL);
        shared.records = [NSMutableArray array];
        shared.streamID = NSUUID.UUID.UUIDString;
        NSURL *url = [NSBundle.mainBundle URLForResource:@"BuildRevision" withExtension:@"txt"];
        shared.revision = url ? [[NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:nil]
            stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] : @"";
    });
    return shared;
}
+ (BOOL)enabled { return [NSUserDefaults.standardUserDefaults boolForKey:EnabledKey]; }
+ (NSString *)receiver { return [NSUserDefaults.standardUserDefaults stringForKey:ReceiverKey] ?: @""; }
+ (void)setEnabled:(BOOL)enabled {
    [NSUserDefaults.standardUserDefaults setBool:enabled && self.receiver.length > 0 forKey:EnabledKey];
    [self settingsChanged];
}
+ (BOOL)configureReceiver:(NSString *)receiver pairing:(NSString *)pairing {
    NSURLComponents *url = [NSURLComponents componentsWithString:receiver];
    if (!url || ![url.scheme.lowercaseString isEqualToString:@"https"] || !url.host.length ||
        !url.port || url.port.integerValue < 1 || url.port.integerValue > 65535 ||
        url.user || url.password || url.query || url.fragment ||
        (url.path.length && ![url.path isEqualToString:@"/"] && ![url.path isEqualToString:@"/diagnostics"])) return NO;
    pairing = [pairing stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].lowercaseString;
    if ([pairing rangeOfString:@"\\A[0-9a-f]{64}:[0-9a-f]{64}\\z" options:NSRegularExpressionSearch].location == NSNotFound)
        return NO;
    url.path = @"/diagnostics";
    NSString *endpoint = url.URL.absoluteString;
    if (!endpoint) return NO;
    [self setEnabled:NO];
    [NSUserDefaults.standardUserDefaults setObject:endpoint forKey:ReceiverKey];
    [NSUserDefaults.standardUserDefaults setObject:pairing forKey:PairingKey];
    return YES;
}
+ (BOOL)canSend { return self.enabled && BrowserPreferencesStore.debugEnabled; }
+ (void)settingsChanged {
    BrowserLiveDiagnostics *stream = self.shared;
    dispatch_async(stream.queue, ^{
        stream.generation++;
        [stream.session invalidateAndCancel];
        stream.session = nil;
        stream.task = nil;
        [stream.records removeAllObjects];
        stream.dropped = 0;
        stream.streamID = NSUUID.UUID.UUIDString;
        stream.sequence = 0;
    });
}
+ (void)record:(NSString *)message {
    if (!self.canSend) return;
    BrowserLiveDiagnostics *stream = self.shared;
    NSTimeInterval timestamp = NSDate.date.timeIntervalSince1970;
    if (message.length > 2048) return;
    dispatch_async(stream.queue, ^{
        if (![self canSend]) return;
        // Bound pre-roll by age as well as count. A disconnected receiver
        // cannot accumulate a disk backlog or block playback.
        while (stream.records.count && (stream.records.count >= 128 ||
               timestamp - [stream.records.firstObject[@"time"] doubleValue] > 60)) {
            [stream.records removeObjectAtIndex:0];
            stream.dropped++;
        }
        NSDictionary *info = NSBundle.mainBundle.infoDictionary;
        [stream.records addObject:@{@"schema":@1, @"time":@(timestamp),
            @"stream":stream.streamID, @"sequence":@(++stream.sequence),
            @"version":info[@"CFBundleShortVersionString"] ?: @"",
            @"build":info[@"CFBundleVersion"] ?: @"", @"revision":stream.revision ?: @"",
            @"event":message}];
        [stream flush];
    });
}
- (void)flush {
    if (self.task || !self.records.count || ![BrowserLiveDiagnostics canSend]) return;
    NSString *pairing = [NSUserDefaults.standardUserDefaults stringForKey:PairingKey];
    NSArray *parts = [pairing componentsSeparatedByString:@":"];
    NSURL *url = [NSURL URLWithString:BrowserLiveDiagnostics.receiver];
    if (!url || parts.count != 2) return;
    if (!self.session) {
        NSURLSessionConfiguration *configuration = NSURLSessionConfiguration.ephemeralSessionConfiguration;
        configuration.timeoutIntervalForRequest = 3;
        configuration.timeoutIntervalForResource = 5;
        configuration.HTTPShouldSetCookies = NO;
        configuration.URLCredentialStorage = nil;
        self.session = [NSURLSession sessionWithConfiguration:configuration delegate:self delegateQueue:nil];
    }
    while (self.records.count && NSDate.date.timeIntervalSince1970 -
           [self.records.firstObject[@"time"] doubleValue] > 60) {
        [self.records removeObjectAtIndex:0];
        self.dropped++;
    }
    if (!self.records.count) return;
    NSArray *batch = [self.records subarrayWithRange:NSMakeRange(0, MIN(16, self.records.count))];
    NSUInteger last = [batch.lastObject[@"sequence"] unsignedIntegerValue];
    NSUInteger dropped = self.dropped;
    NSData *body = [NSJSONSerialization dataWithJSONObject:@{@"dropped":@(dropped), @"records":batch} options:0 error:nil];
    if (!body) {
        [self.records removeObjectsInRange:NSMakeRange(0, batch.count)];
        self.dropped += batch.count;
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = @"POST";
    request.HTTPBody = body;
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [request setValue:[@"Bearer " stringByAppendingString:parts[1]] forHTTPHeaderField:@"Authorization"];
    NSUInteger generation = self.generation;
    self.task = [self.session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        dispatch_async(self.queue, ^{
            if (generation != self.generation) return;
            if (!error && [(NSHTTPURLResponse *)response statusCode] == 204) {
                self.task = nil;
                while (self.records.count && [self.records.firstObject[@"sequence"] unsignedIntegerValue] <= last)
                    [self.records removeObjectAtIndex:0];
                self.dropped -= MIN(self.dropped, dropped);
                [self flush];
            } else {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), self.queue, ^{
                    if (generation != self.generation) return;
                    self.task = nil;
                    [self flush];
                });
            }
        });
    }];
    [self.task resume];
}
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
    willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request
    completionHandler:(void (^)(NSURLRequest *))completionHandler {
    completionHandler(nil);
}
- (void)URLSession:(NSURLSession *)session didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge
    completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential *))completionHandler {
    SecTrustRef trust = challenge.protectionSpace.serverTrust;
    if (!trust || ![challenge.protectionSpace.authenticationMethod isEqualToString:NSURLAuthenticationMethodServerTrust]) {
        completionHandler(NSURLSessionAuthChallengeCancelAuthenticationChallenge, nil);
        return;
    }
    SecCertificateRef leaf = SecTrustGetCertificateAtIndex(trust, 0);
    NSData *certificate = leaf ? CFBridgingRelease(SecCertificateCopyData(leaf)) : nil;
    if (certificate.length) {
        unsigned char digest[CC_SHA256_DIGEST_LENGTH];
        CC_SHA256(certificate.bytes, (CC_LONG)certificate.length, digest);
        NSMutableString *pin = [NSMutableString string];
        for (NSUInteger i = 0; i < sizeof(digest); i++) [pin appendFormat:@"%02x", digest[i]];
        NSString *pairing = [NSUserDefaults.standardUserDefaults stringForKey:PairingKey];
        if ([BrowserLiveDiagnostics canSend] && [pin isEqualToString:[pairing componentsSeparatedByString:@":"].firstObject]) {
            completionHandler(NSURLSessionAuthChallengeUseCredential, [NSURLCredential credentialForTrust:trust]);
            return;
        }
    }
    completionHandler(NSURLSessionAuthChallengeCancelAuthenticationChallenge, nil);
}
@end
