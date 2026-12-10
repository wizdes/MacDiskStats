import Foundation
import DiskCore

/// Remembers the folders the user let the App Store build read, as security-scoped bookmarks.
@MainActor final class FolderAccess {
    static let shared = FolderAccess()

    static var isSandboxStore: Bool {
        #if STORE
        return true
        #else
        return false
        #endif
    }

    #if STORE
    private static let defaultsKey = "folderGrants"
    private var grants: [String: Data]
    private var started: [URL] = []

    private init() {
        grants = (UserDefaults.standard.object(forKey: Self.defaultsKey) as? [String: Data]) ?? [:]
    }

    private func persist() {
        UserDefaults.standard.set(grants, forKey: Self.defaultsKey)
    }

    /// The stored key that covers `path`. Tries the canonical form first, then the raw path,
    /// so grants saved under an older key form still match.
    private func coveringGrant(_ path: String) -> String? {
        let keys = Array(grants.keys)
        return AccessPaths.bestGrant(for: AccessPaths.canonical(path), in: keys)
            ?? AccessPaths.bestGrant(for: path, in: keys)
    }

    func canRead(_ path: String) -> Bool {
        coveringGrant(path) != nil
    }

    var grantedPaths: [String] { grants.keys.sorted() }

    func begin(_ path: String) -> Bool {
        guard let grant = coveringGrant(path), let data = grants[grant] else { return false }
        let url: URL
        var stale = false
        do {
            url = try URL(resolvingBookmarkData: data, options: [.withSecurityScope], relativeTo: nil, bookmarkDataIsStale: &stale)
        } catch {
            NSLog("FolderAccess could not resolve grant %@: %@", grant, error.localizedDescription)
            grants.removeValue(forKey: grant)
            persist()
            return false
        }
        guard url.startAccessingSecurityScopedResource() else {
            NSLog("FolderAccess could not start access to %@", grant)
            return false
        }
        let previous = started
        started = [url]
        for old in previous { old.stopAccessingSecurityScopedResource() }
        if stale {
            do {
                try save(url)
                // The grant now lives under its canonical key; the old key must not linger.
                let refreshed = AccessPaths.canonical(url.path)
                if refreshed != grant { grants.removeValue(forKey: grant); persist() }
            } catch {
                NSLog("FolderAccess could not refresh stale grant %@: %@", grant, error.localizedDescription)
            }
        }
        return true
    }

    func endAll() {
        for url in started { url.stopAccessingSecurityScopedResource() }
        started.removeAll()
    }

    func save(_ url: URL) throws {
        let key = AccessPaths.canonical(url.path)
        let data = try url.bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
                                        includingResourceValuesForKeys: nil, relativeTo: nil)
        grants[key] = data
        persist()
    }
    #else
    private init() {}

    var grantedPaths: [String] { [] }

    func canRead(_ path: String) -> Bool { true }

    func begin(_ path: String) -> Bool { true }

    func endAll() {}

    func save(_ url: URL) throws {}
    #endif
}
