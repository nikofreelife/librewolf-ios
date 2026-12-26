//
//  BrowserUpdates.swift
//  Reynard
//
//  Created by Minh Ton on 21/4/26.
//

import Foundation

final class BrowserUpdates: NSObject {
    static let shared = BrowserUpdates()
    
    private(set) var hasUpdate: Bool = false
    private(set) var isUnsupported: Bool = false
    private(set) var latestVersion: String = ""
    private(set) var updateEntry: [String: Any]?
    private(set) var sourceData: Data?
    var cachedReleaseNotes: NSAttributedString?
    var needsOutdatedVersionAlert = false
    
    var installedThroughTrollStore: Bool {
        let containerPath = Bundle.main.bundlePath + "/.."
        let hasTrollStoreMarker = access(containerPath + "/_TrollStore", F_OK) == 0
        let hasTrollStoreLiteMarker = access(containerPath + "/_TrollStoreLite", F_OK) == 0
        return hasTrollStoreMarker || hasTrollStoreLiteMarker
    }
    
    var isJailbreakBuild: Bool {
        let markerPath = Bundle.main.bundlePath + "/jb_ptrace_jit"
        return access(markerPath, F_OK) == 0
    }
    
    
    private override init() {
        // LibreWolf does not check for updates on its own.
        super.init()
    }
}
