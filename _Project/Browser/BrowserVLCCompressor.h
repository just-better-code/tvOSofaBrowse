#import <Foundation/Foundation.h>

@class VLCMediaPlayer;

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT void BrowserVLCLogCompressorSnapshot(VLCMediaPlayer *player);

// Configure a fresh player before attaching media. The optional output
// reports configuration success, not audible filter operation.
FOUNDATION_EXPORT VLCMediaPlayer *BrowserVLCCreatePlayer(BOOL nightMode, BOOL * _Nullable configured);

NS_ASSUME_NONNULL_END
