#import <TVServices/TVServices.h>
#import <UIKit/UIKit.h>
#import <math.h>

// Provisioning profiles are CMS envelopes containing an XML property list.
// Read only the expiry for display; this is not a signature validation mechanism.
static NSDate *ProvisioningExpiry(NSURL *appURL) {
    NSURL *profileURL = [appURL URLByAppendingPathComponent:@"embedded.mobileprovision"];
    NSData *profile = [NSData dataWithContentsOfURL:profileURL];
    if (!profile.length) return nil;
    NSData *startTag = [@"<?xml" dataUsingEncoding:NSUTF8StringEncoding];
    NSData *endTag = [@"</plist>" dataUsingEncoding:NSUTF8StringEncoding];
    NSRange start = [profile rangeOfData:startTag options:0 range:NSMakeRange(0, profile.length)];
    if (start.location == NSNotFound) return nil;
    NSRange end = [profile rangeOfData:endTag options:0 range:NSMakeRange(start.location, profile.length - start.location)];
    if (end.location == NSNotFound) return nil;
    NSData *plistData = [profile subdataWithRange:NSMakeRange(start.location, NSMaxRange(end) - start.location)];
    id plist = [NSPropertyListSerialization propertyListWithData:plistData options:NSPropertyListImmutable format:NULL error:NULL];
    if (![plist isKindOfClass:NSDictionary.class]) return nil;
    id expiry = plist[@"ExpirationDate"];
    return [expiry isKindOfClass:NSDate.class] ? expiry : nil;
}

static UIColor *RGB(NSUInteger rgb) {
    return [UIColor colorWithRed:((rgb >> 16) & 255) / 255.0 green:((rgb >> 8) & 255) / 255.0 blue:(rgb & 255) / 255.0 alpha:1];
}

static NSString *BannerResource(void) {
    NSBundle *bundle = NSBundle.mainBundle;
    NSString *iconName = [bundle objectForInfoDictionaryKey:@"TopShelfAppIconName"];
    return [iconName hasPrefix:@"Beta "] ? @"BannerBeta" : @"Banner";
}

static NSArray<NSURL *> *BundledBannerURLs(NSString *slot) {
    NSBundle *bundle = NSBundle.mainBundle;
    NSString *prefix = [NSString stringWithFormat:@"%@-%@-", BannerResource(), slot];
    NSArray<NSURL *> *urls = [bundle URLsForResourcesWithExtension:@"jpg" subdirectory:@"Countdown"];
    NSMutableArray<NSURL *> *selected = [NSMutableArray array];
    for (NSURL *url in urls) {
        if ([url.lastPathComponent hasPrefix:prefix]) [selected addObject:url];
    }
    [selected sortUsingComparator:^NSComparisonResult(NSURL *left, NSURL *right) {
        return [left.lastPathComponent compare:right.lastPathComponent];
    }];
    return selected;
}

static NSURL *LongProfileBannerURL(NSString *label) {
    NSBundle *bundle = NSBundle.mainBundle;
    NSString *resource = BannerResource();
    // Longer profiles retain the dynamic rendering path.
    NSString *path = [bundle pathForResource:resource ofType:@"jpg"];
    UIImage *banner = path ? [UIImage imageWithContentsOfFile:path] : nil;
    if (!banner) return nil;

    // 1940 x 692 artwork keeps the badge within the 1740 x 560 unfocused safe zone.
    CGSize size = CGSizeMake(1940, 692);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1;
    format.opaque = YES;
    format.preferredRange = UIGraphicsImageRendererFormatRangeStandard;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
    NSData *image = [renderer JPEGDataWithCompressionQuality:0.94 actions:^(UIGraphicsImageRendererContext *context) {
        [banner drawInRect:(CGRect){CGPointZero, size}];
        NSDictionary *attributes = @{NSFontAttributeName: [UIFont systemFontOfSize:34 weight:UIFontWeightBold],
                                     NSForegroundColorAttributeName: RGB(0x728918)};
        CGSize text = [label sizeWithAttributes:attributes];
        CGFloat width = ceil(text.width) + 48;
        CGRect pill = CGRectMake(size.width - 144 - width, 94, width, 64);
        UIBezierPath *outline = [UIBezierPath bezierPathWithRoundedRect:pill cornerRadius:32];
        [RGB(0xF8F9E5) setFill];
        [outline fill];
        [RGB(0xD3DD82) setStroke];
        outline.lineWidth = 2;
        [outline stroke];
        [label drawAtPoint:CGPointMake(CGRectGetMidX(pill) - text.width / 2, CGRectGetMidY(pill) - text.height / 2) withAttributes:attributes];
    }];
    if (!image.length) return nil;
    NSFileManager *files = NSFileManager.defaultManager;
    NSURL *cache = [[files URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask] firstObject];
    if (!cache) return nil;
    NSURL *directory = [cache URLByAppendingPathComponent:@"TopShelf" isDirectory:YES];
    if (![files createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:NULL]) return nil;
    // A distinct URL prevents the system from reusing the previous day's image.
    NSString *filename = [NSString stringWithFormat:@"%@-%@.jpg", resource, [label stringByReplacingOccurrencesOfString:@"<" withString:@"under-"]];
    NSURL *url = [directory URLByAppendingPathComponent:filename];
    if (![image writeToURL:url options:NSDataWritingAtomic error:NULL]) return nil;
    // Keep recent images long enough for the system to finish loading them.
    NSArray<NSURL *> *oldImages = [files contentsOfDirectoryAtURL:directory includingPropertiesForKeys:@[NSURLContentModificationDateKey] options:0 error:NULL];
    for (NSURL *old in oldImages) {
        id modified = nil;
        if (![old isEqual:url] && [old getResourceValue:&modified forKey:NSURLContentModificationDateKey error:NULL] &&
            [modified isKindOfClass:NSDate.class] && [modified timeIntervalSinceNow] < -172800) {
            [files removeItemAtURL:old error:NULL];
        }
    }
    return url;
}

@interface TopShelfProvider : TVTopShelfContentProvider
@end

@implementation TopShelfProvider
- (void)loadTopShelfContentWithCompletionHandler:(void (^)(id<TVTopShelfContent>))completionHandler {
    // The extension lives at Browser.app/PlugIns/TopShelf.appex; read the containing app
    // after it has actually been signed or re-signed, rather than its build-time details.
    NSURL *appURL = NSBundle.mainBundle.bundleURL.URLByDeletingLastPathComponent.URLByDeletingLastPathComponent;
    NSDate *expiry = ProvisioningExpiry(appURL);
    NSTimeInterval remaining = expiry ? [expiry timeIntervalSinceNow] : 0;
    const NSTimeInterval day = 86400;
    NSInteger days = remaining > 0 ? (NSInteger)ceil(remaining / day) : 0;
    NSString *label = !expiry ? nil : days == 0 ? @"EXPIRED" : remaining <= day ? @"<1 DAY" : [NSString stringWithFormat:@"%ld DAYS", (long)days];
    NSArray<NSURL *> *images = nil;
    if (days <= 7) {
        // Seven themed banners for the current Personal Team countdown state.
        // The system owns their automatic inset-banner rotation.
        NSString *slot = expiry ? [NSString stringWithFormat:@"%ld", (long)days] : @"unknown";
        images = BundledBannerURLs(slot);
    } else {
        NSURL *image = LongProfileBannerURL(label);
        if (image) images = @[image];
    }
    if (!images.count) {
        label = nil;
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
        NSString *identifier = [NSString stringWithFormat:@"signing-countdown-%@", image.lastPathComponent];
        TVTopShelfItem *item = [[TVTopShelfItem alloc] initWithIdentifier:identifier];
        item.title = label ? [NSString stringWithFormat:@"tvOSofaBrowse — %@", label] : @"tvOSofaBrowse";
        item.displayAction = action;
        [item setImageURL:image forTraits:TVTopShelfItemImageTraitScreenScale1x];
        [item setImageURL:image forTraits:TVTopShelfItemImageTraitScreenScale2x];
        // Expire the set at the next countdown boundary; tvOS owns reload timing.
        if (label && days > 0) item.expirationDate = [expiry dateByAddingTimeInterval:-(days - 1) * day];
        [items addObject:item];
    }
    completionHandler([[TVTopShelfInsetContent alloc] initWithItems:items]);
}
@end
