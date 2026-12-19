import Foundation
import PublicSuffixList

@objc(BrowserSiteDomain)
final class BrowserSiteDomain: NSObject {
    @objc(registrableDomainForHost:)
    static func registrableDomain(forHost host: String) -> String {
        let parts = host.split(separator: ".")
        if host.contains(":") || (parts.count == 4 && parts.allSatisfy({ UInt8($0) != nil })) {
            return host
        }
        return PublicSuffixList.effectiveTLDPlusOne(host) ?? host
    }
}
