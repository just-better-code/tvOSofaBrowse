#import <TVServices/TVServices.h>
#import <stdlib.h>

static NSArray<NSURL *> *RandomBannerURLs(void) {
    NSArray<NSURL *> *urls = [NSBundle.mainBundle URLsForResourcesWithExtension:@"jpg" subdirectory:@"Artwork"];
    NSMutableArray<NSURL *> *available = [NSMutableArray array];
    for (NSURL *url in urls) {
        if ([url.lastPathComponent hasPrefix:@"Banner-"]) [available addObject:url];
    }
    // Partial Fisher-Yates shuffle: eight distinct originals, in random order.
    NSUInteger count = MIN(available.count, 8u);
    for (NSUInteger i = 0; i < count; i++) {
        NSUInteger j = i + arc4random_uniform((uint32_t)(available.count - i));
        [available exchangeObjectAtIndex:i withObjectAtIndex:j];
    }
    return [available subarrayWithRange:NSMakeRange(0, count)];
}

@interface TopShelfProvider : TVTopShelfContentProvider
@end

@implementation TopShelfProvider
- (void)loadTopShelfContentWithCompletionHandler:(void (^)(id<TVTopShelfContent>))completionHandler {
    // tvOS requests content when needed; each provider invocation selects a
    // new random set. The Home Screen controls caching and refresh timing.
    NSArray<NSURL *> *images = RandomBannerURLs();
    if (!images.count) { completionHandler(nil); return; }
    NSURL *appURL = NSBundle.mainBundle.bundleURL.URLByDeletingLastPathComponent.URLByDeletingLastPathComponent;
    NSBundle *appBundle = [NSBundle bundleWithURL:appURL];
    NSArray *urlTypes = [appBundle objectForInfoDictionaryKey:@"CFBundleURLTypes"];
    NSString *scheme = [urlTypes.firstObject[@"CFBundleURLSchemes"] firstObject];
    TVTopShelfAction *action = nil;
    if (scheme.length) {
        NSURL *launchURL = [NSURL URLWithString:[scheme stringByAppendingString:@"://top-shelf"]];
        if (launchURL) action = [[TVTopShelfAction alloc] initWithURL:launchURL];
    }
    NSMutableArray<TVTopShelfItem *> *items = [NSMutableArray arrayWithCapacity:images.count];
    for (NSURL *image in images) {
        NSString *identifier = [NSString stringWithFormat:@"artwork-%@", image.lastPathComponent];
        TVTopShelfItem *item = [[TVTopShelfItem alloc] initWithIdentifier:identifier];
        item.title = @"tvOSofaBrowse";
        item.displayAction = action;
        [item setImageURL:image forTraits:TVTopShelfItemImageTraitScreenScale1x];
        [item setImageURL:image forTraits:TVTopShelfItemImageTraitScreenScale2x];
        [items addObject:item];
    }
    completionHandler([[TVTopShelfInsetContent alloc] initWithItems:items]);
}
@end
