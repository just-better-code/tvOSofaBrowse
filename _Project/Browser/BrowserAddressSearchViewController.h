#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

API_AVAILABLE(tvos(14.0))
@interface BrowserAddressSearchViewController : UISearchContainerViewController

- (instancetype)initWithInitialText:(nullable NSString *)text
                              submit:(void (^)(NSString *text))submit;

@end

NS_ASSUME_NONNULL_END
