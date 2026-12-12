#import <TVServices/TVServices.h>

@interface TopShelfProvider : TVTopShelfContentProvider
@end

@implementation TopShelfProvider
- (void)loadTopShelfContentWithCompletionHandler:(void (^)(id<TVTopShelfContent>))completionHandler {
    NSBundle *extension = NSBundle.mainBundle;
    NSURL *image = [extension URLForResource:@"Banner" withExtension:@"jpg"];
    if (!image) { completionHandler(nil); return; }
    NSURL *appURL = extension.bundleURL.URLByDeletingLastPathComponent.URLByDeletingLastPathComponent;
    NSBundle *appBundle = [NSBundle bundleWithURL:appURL];
    NSArray *urlTypes = [appBundle objectForInfoDictionaryKey:@"CFBundleURLTypes"];
    NSString *scheme = [urlTypes.firstObject[@"CFBundleURLSchemes"] firstObject];
    TVTopShelfAction *action = nil;
    if (scheme.length) {
        NSURL *launchURL = [NSURL URLWithString:[scheme stringByAppendingString:@"://top-shelf"]];
        if (launchURL) action = [[TVTopShelfAction alloc] initWithURL:launchURL];
    }
    NSString *identifier = [extension.bundleIdentifier stringByAppendingString:@".banner"];
    TVTopShelfItem *item = [[TVTopShelfItem alloc] initWithIdentifier:identifier];
    item.title = @"tvOSofaBrowse";
    item.displayAction = action;
    [item setImageURL:image forTraits:TVTopShelfItemImageTraitScreenScale1x];
    [item setImageURL:image forTraits:TVTopShelfItemImageTraitScreenScale2x];
    completionHandler([[TVTopShelfInsetContent alloc] initWithItems:@[item]]);
}
@end
