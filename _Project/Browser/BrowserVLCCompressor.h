#import <Foundation/Foundation.h>

@class VLCMediaPlayer;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, BrowserVLCNightMode) {
    BrowserVLCNightModeOff = 0,
    BrowserVLCNightModeSoft = 1,
    BrowserVLCNightModeHard = 2,
};

FOUNDATION_EXPORT NSString *BrowserVLCNightModeTitle(BrowserVLCNightMode mode);
FOUNDATION_EXPORT void BrowserVLCLogCompressorSnapshot(VLCMediaPlayer *player);

// Configure a fresh player before attaching media. The optional output
// reports configuration success, not audible filter operation.
FOUNDATION_EXPORT VLCMediaPlayer *BrowserVLCCreatePlayer(BrowserVLCNightMode nightMode, BOOL * _Nullable configured);

NS_ASSUME_NONNULL_END
