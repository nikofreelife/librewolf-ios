//
//  SessionDataCleaner.swift
//  LibreWolf
//

import Foundation
import SQLite3

/// Clears cookies, site data and caches left over from the previous session.
///
/// LibreWolf does this on exit, but iPadOS can end an app without telling it.
/// Working on the profile before Gecko opens it means the data is gone whichever
/// way the last session ended, and no page can load before it is.
enum SessionDataCleaner {
    private static let maximumSearchDepth = 6
    private static let databaseSuffixes = ["", "-wal", "-shm", "-journal"]
    
    static func clearPreviousSessionIfNeeded() {
        guard Prefs.LibreWolfSettings.clearsSessionData else {
            return
        }
        
        let exceptions = Prefs.LibreWolfSettings.sessionDataExceptions
        for profile in directories(in: .applicationSupportDirectory, containing: "prefs.js") {
            clearCookies(in: profile, keeping: exceptions)
            clearSiteStorage(in: profile, keeping: exceptions)
            remove("serviceworker.txt", in: profile)
            remove("AlternateServices.bin", in: profile)
        }
        
        for cacheParent in directories(in: .cachesDirectory, containing: "cache2") {
            remove("cache2", in: cacheParent)
        }
    }
    
    /// Turns what the user typed into a bare host, or returns nil if it is not one.
    static func normalizedException(from input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let candidate = trimmed.contains("://") ? trimmed : "https://\(trimmed)"
        guard let host = URLComponents(string: candidate)?.host else {
            return nil
        }
        
        let bareHost = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        guard bareHost.contains("."),
              !bareHost.hasPrefix("."),
              !bareHost.hasSuffix(".") else {
            return nil
        }
        return bareHost
    }
    
    // MARK: - Cookies
    
    private static func clearCookies(in profile: URL, keeping exceptions: [String]) {
        let databaseURL = profile.appendingPathComponent("cookies.sqlite", isDirectory: false)
        guard FileManager.default.fileExists(atPath: databaseURL.path) else {
            return
        }
        
        if !exceptions.isEmpty, deleteCookies(at: databaseURL, keeping: exceptions) {
            return
        }
        
        databaseSuffixes.forEach { remove("cookies.sqlite\($0)", in: profile) }
    }
    
    private static func deleteCookies(at databaseURL: URL, keeping exceptions: [String]) -> Bool {
        // A cookie is kept if an excepted site set it, or if it was set while
        // embedded in one. The latter stores the site in its partition key.
        let condition = exceptions.map { _ in
            "(host = ? OR host LIKE ? OR instr(originAttributes, ?) > 0)"
        }.joined(separator: " OR ")
        let parameters = exceptions.flatMap { [$0, "%.\($0)", "%2C\($0)%"] }
        
        return withDatabase(at: databaseURL) { database in
            execute("DELETE FROM moz_cookies WHERE NOT (\(condition))", parameters: parameters, in: database)
        }
    }
    
    // MARK: - Site Storage
    
    private static func clearSiteStorage(in profile: URL, keeping exceptions: [String]) {
        databaseSuffixes.forEach { remove("webappsstore.sqlite\($0)", in: profile) }
        
        let storage = profile.appendingPathComponent("storage", isDirectory: true)
        databaseSuffixes.forEach { remove("ls-archive.sqlite\($0)", in: storage) }
        
        // Gecko trusts its list of origins after a clean shutdown. Marking the list
        // stale makes it look at the directories again.
        _ = withDatabase(at: profile.appendingPathComponent("storage.sqlite", isDirectory: false)) { database in
            execute("UPDATE cache SET valid = 0", parameters: [], in: database)
        }
        
        for repository in ["default", "temporary"] {
            let repositoryURL = storage.appendingPathComponent(repository, isDirectory: true)
            let origins = (try? FileManager.default.contentsOfDirectory(atPath: repositoryURL.path)) ?? []
            for origin in origins where shouldRemoveStorage(named: origin, keeping: exceptions) {
                remove(origin, in: repositoryURL)
            }
        }
    }
    
    /// Origin directories look like `https+++www.example.com+8443^partitionKey=%28https%2Cexample.org%29`.
    /// Only websites are cleared, so extension storage such as uBlock Origin's stays.
    static func shouldRemoveStorage(named name: String, keeping exceptions: [String]) -> Bool {
        guard name.hasPrefix("http+++") || name.hasPrefix("https+++"),
              let separator = name.range(of: "+++") else {
            return false
        }
        
        let host = name[separator.upperBound...].prefix { $0 != "+" && $0 != "^" }
        return !exceptions.contains { exception in
            host == exception
            || host.hasSuffix(".\(exception)")
            || name.contains("%2C\(exception)%")
        }
    }
    
    // MARK: - Files
    
    private static func directories(in searchPath: FileManager.SearchPathDirectory, containing name: String) -> [URL] {
        guard let root = FileManager.default.urls(for: searchPath, in: .userDomainMask).first,
              let enumerator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.isDirectoryKey]) else {
            return []
        }
        
        var matches: [URL] = []
        for case let url as URL in enumerator {
            let isDirectory = (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
            guard isDirectory else {
                continue
            }
            
            if FileManager.default.fileExists(atPath: url.appendingPathComponent(name).path) {
                matches.append(url)
                enumerator.skipDescendants()
            } else if enumerator.level >= maximumSearchDepth {
                enumerator.skipDescendants()
            }
        }
        return matches
    }
    
    private static func remove(_ name: String, in directory: URL) {
        try? FileManager.default.removeItem(at: directory.appendingPathComponent(name))
    }
    
    // MARK: - SQLite
    
    private static func withDatabase(at url: URL, _ body: (OpaquePointer) -> Bool) -> Bool {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return false
        }
        
        var database: OpaquePointer?
        defer {
            sqlite3_close(database)
        }
        guard sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK,
              let database else {
            return false
        }
        return body(database)
    }
    
    private static func execute(_ sql: String, parameters: [String], in database: OpaquePointer) -> Bool {
        var statement: OpaquePointer?
        defer {
            sqlite3_finalize(statement)
        }
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK else {
            return false
        }
        
        let copiesText = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for (index, parameter) in parameters.enumerated() {
            guard sqlite3_bind_text(statement, Int32(index + 1), parameter, -1, copiesText) == SQLITE_OK else {
                return false
            }
        }
        return sqlite3_step(statement) == SQLITE_DONE
    }
}
