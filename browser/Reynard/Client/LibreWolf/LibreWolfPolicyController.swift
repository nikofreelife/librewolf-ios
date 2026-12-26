//
//  LibreWolfPolicyController.swift
//  LibreWolf
//

import GeckoView

/// Applies the LibreWolf settings that the user can change. Everything else from
/// librewolf.cfg is compiled into the engine.
enum LibreWolfPolicyController {
    static func apply() {
        let settings = Prefs.LibreWolfSettings.self
        GeckoRuntime.setDefaultPrefs([
            "privacy.resistFingerprinting": settings.resistsFingerprinting,
            "privacy.resistFingerprinting.letterboxing": settings.usesLetterboxing,
            "webgl.disabled": !settings.webGLEnabled,
            "network.http.referer.XOriginPolicy": settings.limitsCrossOriginReferrers ? 2 : 0,
            "network.dns.disableIPv6": !settings.ipv6Enabled,
        ])
    }
}
