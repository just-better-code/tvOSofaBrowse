#import <TVServices/TVServices.h>
#import "../Browser/BrowserProvisioningProfile.h"

static NSString *BannerResource(void) {
    NSBundle *bundle = NSBundle.mainBundle;
    NSString *iconName = [bundle objectForInfoDictionaryKey:@"TopShelfAppIconName"];
    return [iconName hasPrefix:@"Beta "] ? @"BannerBeta" : @"Banner";
}

static NSArray<NSURL *> *BundledBannerURLs(NSString *slot) {
    NSBundle *bundle = NSBundle.mainBundle;
    NSString *prefix = [NSString stringWithFormat:@"Banner-%@-", slot];
    NSArray<NSURL *> *urls = [bundle URLsForResourcesWithExtension:@"jpg" subdirectory:@"Rotation"];
    NSMutableArray<NSURL *> *selected = [NSMutableArray array];
    for (NSURL *url in urls) {
        if ([url.lastPathComponent hasPrefix:prefix]) [selected addObject:url];
    }
    [selected sortUsingComparator:^NSComparisonResult(NSURL *left, NSURL *right) {
        return [left.lastPathComponent compare:right.lastPathComponent];
    }];
    return selected;
}

static NSURL *LongProfileBannerURL(void) {
    // Longer profiles use the bundled banner without any runtime rendering.
    return [NSBundle.mainBundle URLForResource:BannerResource() withExtension:@"jpg"];
}

@interface TopShelfProvider : TVTopShelfContentProvider
@end

@implementation TopShelfProvider
- (void)loadTopShelfContentWithCompletionHandler:(void (^)(id<TVTopShelfContent>))completionHandler {
    // Use the containing app's actual provisioning expiry to select the daily
    // rotation, without displaying signing information on the artwork.
    NSURL *appURL = NSBundle.mainBundle.bundleURL.URLByDeletingLastPathComponent.URLByDeletingLastPathComponent;
    NSDate *expiry = BrowserProvisioningExpiry(appURL);
    NSInteger days = BrowserProvisioningRemainingDays(expiry);
    NSArray<NSURL *> *images = nil;
    if (days <= 7) {
        // Seven themed banners for the current Personal Team countdown state.
        // The system owns their automatic inset-banner rotation.
        NSString *slot = expiry ? [NSString stringWithFormat:@"%ld", (long)days] : @"unknown";
        images = BundledBannerURLs(slot);
    } else {
        NSURL *image = LongProfileBannerURL();
        if (image) images = @[image];
    }
    if (!images.count) {
        expiry = nil;
        images = BundledBannerURLs(@"unknown");
    }
    if (!images.count) { completionHandler(nil); return; }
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
        NSString *identifier = [NSString stringWithFormat:@"themed-banner-%@", image.lastPathComponent];
        TVTopShelfItem *item = [[TVTopShelfItem alloc] initWithIdentifier:identifier];
        item.title = @"tvOSofaBrowse";
        item.displayAction = action;
        [item setImageURL:image forTraits:TVTopShelfItemImageTraitScreenScale1x];
        [item setImageURL:image forTraits:TVTopShelfItemImageTraitScreenScale2x];
        // Expire the set at the next countdown boundary; tvOS owns reload timing.
        if (expiry && days > 0) item.expirationDate = [expiry dateByAddingTimeInterval:-(days - 1) * BrowserProvisioningDay];
        [items addObject:item];
    }
    completionHandler([[TVTopShelfInsetContent alloc] initWithItems:items]);
}
@end
