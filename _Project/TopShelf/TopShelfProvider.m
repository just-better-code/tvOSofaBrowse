#import <TVServices/TVServices.h>

@interface TopShelfProvider : TVTopShelfContentProvider
@end

@implementation TopShelfProvider
- (void)loadTopShelfContentWithCompletionHandler:(void (^)(id<TVTopShelfContent>))completionHandler {
    // Let the Home Screen display the app's edge-to-edge static artwork.
    completionHandler(nil);
}
@end
