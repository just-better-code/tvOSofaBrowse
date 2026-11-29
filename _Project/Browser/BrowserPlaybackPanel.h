#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN
enum { BrowserPlaybackPanelIconTag = 9797 };

// Persistent toggle state is presentation data, not UIControlStateSelected.
@interface BrowserPlaybackToggleButton : UIButton
@property (nonatomic, getter=isOn) BOOL on;
@end

// Shared app-owned chrome; renderers keep their video surfaces and transport.
@interface BrowserPlaybackPanel : UIView
- (instancetype)initWithPlayerIcon:(nullable UIImage *)icon
           leadingAccessoryButtons:(NSArray<UIButton *> *)leading
            trailingAccessoryButtons:(NSArray<UIButton *> *)trailing;
@property (nonatomic, readonly) UIView *header;
@property (nonatomic, readonly) UIView *controls;
@property (nonatomic, readonly) UILabel *titleLabel;
@property (nonatomic, readonly) UILabel *statusLabel;
@property (nonatomic, readonly) UILabel *timeLabel;
@property (nonatomic, readonly) UIProgressView *progress;
@property (nonatomic, readonly) NSArray<UIButton *> *buttons;
@property (nonatomic, weak, nullable) UIViewController *focusController;
+ (UIButton *)buttonWithSymbol:(NSString *)symbol label:(NSString *)label target:(nullable id)target action:(SEL _Nullable)action;
+ (BrowserPlaybackToggleButton *)toggleButtonWithSymbol:(NSString *)symbol label:(NSString *)label target:(nullable id)target action:(SEL _Nullable)action;
- (void)setControlsVisible:(BOOL)visible;
- (void)updateState:(NSDictionary *)state;
- (void)updateFocusInContext:(UIFocusUpdateContext *)context coordinator:(UIFocusAnimationCoordinator *)coordinator;
@end
NS_ASSUME_NONNULL_END
