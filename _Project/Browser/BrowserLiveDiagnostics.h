#import <Foundation/Foundation.h>

@interface BrowserLiveDiagnostics : NSObject
+ (BOOL)enabled;
+ (void)setEnabled:(BOOL)enabled;
+ (NSString *)receiver;
+ (void)findPairingReceiver:(void (^)(NSString *code, NSString *error))completion;
+ (void)confirmPairing:(void (^)(NSString *error))completion;
+ (void)cancelPairing;
+ (BOOL)pairingInProgress;
+ (void)settingsChanged;
+ (void)record:(NSString *)message;
@end
