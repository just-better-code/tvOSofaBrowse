#import <Foundation/Foundation.h>

@interface BrowserLiveDiagnostics : NSObject
+ (BOOL)enabled;
+ (void)setEnabled:(BOOL)enabled;
+ (NSString *)receiver;
+ (BOOL)configureReceiver:(NSString *)receiver pairing:(NSString *)pairing;
+ (void)settingsChanged;
+ (void)record:(NSString *)message;
@end
