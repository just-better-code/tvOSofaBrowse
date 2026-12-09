#pragma once

#import <Foundation/Foundation.h>
#import <math.h>

static const NSTimeInterval BrowserProvisioningDay = 86400;

// Provisioning profiles are CMS envelopes containing an XML property list.
// Read only the expiry for display; this is not a signature validation mechanism.
static inline NSDate *BrowserProvisioningExpiry(NSURL *appURL) {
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

static inline NSInteger BrowserProvisioningRemainingDays(NSDate *expiry) {
    NSTimeInterval remaining = expiry ? [expiry timeIntervalSinceNow] : 0;
    return remaining > 0 ? (NSInteger)ceil(remaining / BrowserProvisioningDay) : 0;
}
