//
//  DNSOverHTTPSSettings.swift
//  Reynard
//
//  Created by Minh Ton on 4/9/26.
//

enum DNSOverHTTPSProtectionLevel: Int, CaseIterable {
    case defaultProtection = 0
    case increasedProtection = 2
    case maxProtection = 3
    case noProtection = 5
}

enum SecureDNSProvider: String, CaseIterable {
    case quad9Unfiltered
    case quad9
    case libreDNS
    case libreDNSAdblock
    case wikimedia
    case dns4All
    case mullvad
    case cloudflare
    case nextDNS
    case adGuardDNS
    case foundationForAppliedPrivacy
    case njalla
    case custom

    var url: String? {
        switch self {
        case .quad9Unfiltered:
            return "https://dns10.quad9.net/dns-query"
        case .libreDNS:
            return "https://doh.libredns.gr/dns-query"
        case .libreDNSAdblock:
            return "https://doh.libredns.gr/noads"
        case .wikimedia:
            return "https://wikimedia-dns.org/dns-query"
        case .dns4All:
            return "https://doh.dns4all.eu/dns-query"
        case .mullvad:
            return "https://dns.mullvad.net/dns-query"
        case .cloudflare:
            return "https://mozilla.cloudflare-dns.com/dns-query"
        case .nextDNS:
            return "https://firefox.dns.nextdns.io/"
        case .quad9:
            return "https://dns.quad9.net/dns-query"
        case .adGuardDNS:
            return "https://dns.adguard-dns.com/dns-query"
        case .foundationForAppliedPrivacy:
            return "https://doh.applied-privacy.net/query"
        case .njalla:
            return "https://dns.njal.la/dns-query"
        case .custom:
            return nil
        }
    }
}
