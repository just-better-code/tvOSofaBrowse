#import "BrowserLiveDiagnostics.h"
#import "BrowserPreferencesStore.h"
#import <CommonCrypto/CommonDigest.h>
#import <Security/Security.h>

static NSString * const ReceiverKey = @"BrowserLiveDiagnosticsPairedReceiver";
static NSString * const PairingKey = @"BrowserLiveDiagnosticsPairedCredential";
static NSString * const EnabledKey = @"BrowserLiveDiagnosticsPairedEnabled";

static NSString *BrowserDiagnosticsFingerprint(NSURLAuthenticationChallenge *challenge) {
    if (![challenge.protectionSpace.authenticationMethod isEqualToString:NSURLAuthenticationMethodServerTrust]) return nil;
    SecTrustRef trust = challenge.protectionSpace.serverTrust;
    SecCertificateRef leaf = trust ? SecTrustGetCertificateAtIndex(trust, 0) : NULL;
    NSData *certificate = leaf ? CFBridgingRelease(SecCertificateCopyData(leaf)) : nil;
    if (!certificate.length) return nil;
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(certificate.bytes, (CC_LONG)certificate.length, digest);
    NSMutableString *pin = [NSMutableString string];
    for (NSUInteger i = 0; i < sizeof(digest); i++) [pin appendFormat:@"%02x", digest[i]];
    return pin;
}

@interface BrowserDiagnosticsPairing : NSObject <NSNetServiceBrowserDelegate, NSNetServiceDelegate, NSURLSessionTaskDelegate>
@property (strong) NSNetServiceBrowser *browser;
@property (strong) NSNetService *service;
@property (strong) NSURLSession *session;
@property (copy) NSString *receiver;
@property (copy) NSString *pin;
@property (copy) NSString *nonce;
@property (copy) void (^found)(NSString *, NSString *);
- (void)request:(NSString *)path method:(NSString *)method completion:(void (^)(NSInteger, NSData *))completion;
- (void)finish:(NSString *)code error:(NSString *)error;
- (void)stop;
@end

static BrowserDiagnosticsPairing *activePairing;

@implementation BrowserDiagnosticsPairing
- (void)finish:(NSString *)code error:(NSString *)error {
    void (^callback)(NSString *, NSString *) = self.found;
    self.found = nil;
    [self.browser stop];
    [self.service stop];
    if (callback) callback(code, error);
}
- (void)stop {
    self.found = nil;
    [self.browser stop];
    [self.service stop];
    [self.session invalidateAndCancel];
}
- (void)netServiceBrowser:(NSNetServiceBrowser *)browser didFindService:(NSNetService *)service moreComing:(BOOL)moreComing {
    if (self.service || !self.found || ![service.name hasPrefix:@"tvOSofaBrowse Diagnostics"]) return;
    self.service = service;
    service.delegate = self;
    [service resolveWithTimeout:5];
}
- (void)netServiceBrowser:(NSNetServiceBrowser *)browser didNotSearch:(NSDictionary *)errorDict {
    [self finish:nil error:@"Could not search the local network."];
}
- (void)netService:(NSNetService *)service didNotResolve:(NSDictionary *)errorDict {
    [self finish:nil error:@"Could not find the receiver address."];
}
- (void)netServiceDidResolveAddress:(NSNetService *)service {
    if (!self.found || self.receiver) return;
    NSData *ipData = [NSNetService dictionaryFromTXTRecordData:service.TXTRecordData ?: NSData.data][@"ip"];
    NSString *ip = ipData ? [[NSString alloc] initWithData:ipData encoding:NSASCIIStringEncoding] : nil;
    NSArray *octets = [ip componentsSeparatedByString:@"."];
    BOOL local = octets.count == 4 && ([octets[0] isEqual:@"10"] ||
        ([octets[0] isEqual:@"192"] && [octets[1] isEqual:@"168"]) ||
        ([octets[0] isEqual:@"172"] && [octets[1] intValue] >= 16 && [octets[1] intValue] <= 31));
    for (NSString *octet in octets) {
        if ([octet rangeOfString:@"\\A[0-9]{1,3}\\z" options:NSRegularExpressionSearch].location == NSNotFound ||
            octet.integerValue > 255) local = NO;
    }
    if (!local || service.port < 1 || service.port > 65535) {
        [self finish:nil error:@"The receiver did not advertise a private LAN address."];
        return;
    }
    self.receiver = [NSString stringWithFormat:@"https://%@:%ld", ip, (long)service.port];
    NSURLSessionConfiguration *config = NSURLSessionConfiguration.ephemeralSessionConfiguration;
    config.timeoutIntervalForRequest = 5;
    config.timeoutIntervalForResource = 5;
    config.HTTPShouldSetCookies = NO;
    config.URLCredentialStorage = nil;
    self.session = [NSURLSession sessionWithConfiguration:config delegate:self delegateQueue:NSOperationQueue.mainQueue];
    [self request:@"/pair" method:@"HEAD" completion:^(NSInteger status, NSData *data) {
        if (status != 204 || !self.pin) { [self finish:nil error:@"The receiver is not ready to pair."]; return; }
        // Choose a new unpredictable nonce after fixing the observed certificate.
        self.nonce = [[NSUUID.UUID.UUIDString stringByReplacingOccurrencesOfString:@"-" withString:@""] lowercaseString];
        [self request:@"/pair" method:@"POST" completion:^(NSInteger status, NSData *data) {
            if (status != 204) { [self finish:nil error:@"Restart pairing on the computer and try again."]; return; }
            NSData *input = [[NSString stringWithFormat:@"%@:%@", self.pin, self.nonce] dataUsingEncoding:NSASCIIStringEncoding];
            unsigned char digest[CC_SHA256_DIGEST_LENGTH];
            CC_SHA256(input.bytes, (CC_LONG)input.length, digest);
            uint32_t value = ((uint32_t)digest[0] << 24) | ((uint32_t)digest[1] << 16) |
                             ((uint32_t)digest[2] << 8) | digest[3];
            [self finish:[NSString stringWithFormat:@"%06u", value % 1000000] error:nil];
        }];
    }];
}
- (void)request:(NSString *)path method:(NSString *)method completion:(void (^)(NSInteger, NSData *))completion {
    NSURL *url = [NSURL URLWithString:[self.receiver stringByAppendingString:path]];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = method;
    if ([method isEqual:@"POST"]) request.HTTPBody = [self.nonce dataUsingEncoding:NSASCIIStringEncoding];
    [[self.session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger status = !error && [response isKindOfClass:NSHTTPURLResponse.class] ?
            [(NSHTTPURLResponse *)response statusCode] : 0;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (activePairing == self) completion(status, data);
        });
    }] resume];
}
- (void)URLSession:(NSURLSession *)session didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge
    completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential *))completionHandler {
    NSString *pin = BrowserDiagnosticsFingerprint(challenge);
    if (activePairing == self && pin && (!self.pin || [pin isEqual:self.pin])) {
        self.pin = pin;
        completionHandler(NSURLSessionAuthChallengeUseCredential,
            [NSURLCredential credentialForTrust:challenge.protectionSpace.serverTrust]);
        return;
    }
    completionHandler(NSURLSessionAuthChallengeCancelAuthenticationChallenge, nil);
}
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
    willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request
    completionHandler:(void (^)(NSURLRequest *))completionHandler { completionHandler(nil); }
@end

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
+ (void)findPairingReceiver:(void (^)(NSString *, NSString *))completion {
    [self cancelPairing];
    BrowserDiagnosticsPairing *pairing = [BrowserDiagnosticsPairing new];
    activePairing = pairing;
    pairing.found = completion;
    pairing.browser = [NSNetServiceBrowser new];
    pairing.browser.delegate = pairing;
    [pairing.browser searchForServicesOfType:@"_tvosofa-debug._tcp." inDomain:@"local."];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 15 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        if (activePairing == pairing && pairing.found)
            [pairing finish:nil error:@"No pairing receiver was found. Start pairing on the computer and try again."];
    });
}
+ (void)confirmPairing:(void (^)(NSString *))completion {
    BrowserDiagnosticsPairing *pairing = activePairing;
    if (!pairing.nonce) { completion(@"Start pairing again."); return; }
    [pairing request:@"/pair/confirm" method:@"POST" completion:^(NSInteger status, NSData *data) {
        NSString *token = data.length == 64 ? [[NSString alloc] initWithData:data encoding:NSASCIIStringEncoding] : nil;
        BOOL paired = status == 200 && token && [self configureReceiver:pairing.receiver
            pairing:[NSString stringWithFormat:@"%@:%@", pairing.pin, token]];
        if (status != 409) [self cancelPairing];
        completion(paired ? nil : status == 409 ? @"Confirm the matching code on the computer first." :
            @"Pairing failed. Restart pairing on the computer and try again.");
    }];
}
+ (void)cancelPairing {
    [activePairing stop];
    activePairing = nil;
}
+ (BOOL)pairingInProgress { return activePairing != nil; }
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
    NSUInteger messageLimit = [message hasPrefix:@"[WebVLC] sourceURL="] ? 8220 : 2048;
    if (message.length > messageLimit) return;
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
    // Worst-case JSON escaping for a long source URL must stay inside the
    // receiver's 256 KiB request cap. Normal numeric records are short.
    NSArray *batch = [self.records subarrayWithRange:NSMakeRange(0, MIN(4, self.records.count))];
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
    NSString *pin = BrowserDiagnosticsFingerprint(challenge);
    if (pin) {
        NSString *pairing = [NSUserDefaults.standardUserDefaults stringForKey:PairingKey];
        if ([BrowserLiveDiagnostics canSend] && [pin isEqualToString:[pairing componentsSeparatedByString:@":"].firstObject]) {
            completionHandler(NSURLSessionAuthChallengeUseCredential,
                [NSURLCredential credentialForTrust:challenge.protectionSpace.serverTrust]);
            return;
        }
    }
    completionHandler(NSURLSessionAuthChallengeCancelAuthenticationChallenge, nil);
}
@end
