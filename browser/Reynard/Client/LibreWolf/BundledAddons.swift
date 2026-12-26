//
//  BundledAddons.swift
//  LibreWolf
//

import Foundation
import GeckoView

/// Installs uBlock Origin from the app bundle on first launch, the way
/// LibreWolf's enterprise policy does on desktop. The package is Mozilla's signed
/// one, so it updates from addons.mozilla.org like any other add-on. Removing it
/// is respected: it is only ever installed once.
enum BundledAddons {
    static let uBlockOriginID = "uBlock0@raymondhill.net"
    
    private static var isInstalling = false
    
    static func installIfNeeded() async {
        guard !Prefs.LibreWolfSettings.hasInstalledBundledAddons,
              !isInstalling,
              let packageURL = Bundle.main.url(forResource: uBlockOriginID, withExtension: "xpi") else {
            return
        }
        
        isInstalling = true
        defer {
            isInstalling = false
        }
        
        do {
            let installed = try await AddonRuntime.shared.list()
            if !installed.contains(where: { $0.id == uBlockOriginID }) {
                let temporaryURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent("\(UUID().uuidString).xpi", isDirectory: false)
                try FileManager.default.copyItem(at: packageURL, to: temporaryURL)
                defer {
                    try? FileManager.default.removeItem(at: temporaryURL)
                }
                
                let addon = try await AddonRuntime.shared.install(
                    url: temporaryURL.absoluteString,
                    installMethod: .manager
                )
                if !addon.metaData.allowedInPrivateBrowsing {
                    _ = try await AddonRuntime.shared.setAllowedInPrivateBrowsing(addon, allowed: true)
                }
            }
            Prefs.LibreWolfSettings.hasInstalledBundledAddons = true
        } catch {
            // Left unmarked, so the next launch tries again.
            NSLog("Could not install uBlock Origin: \(error)")
        }
    }
    
    static func installationResponse(for prompt: AddonPermissionPrompt) -> AddonPermissionPromptResponse? {
        guard isInstalling, prompt.kind == .install, prompt.addon.id == uBlockOriginID else {
            return nil
        }
        
        return AddonPermissionPromptResponse(allow: true, privateBrowsingAllowed: true)
    }
}
