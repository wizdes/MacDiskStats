TASK: m2-folder-access
CHECK: scripts/build.sh debug && build/checks | tail -3
FILES: Sources/DiskCore/AccessPaths.swift (new), Sources/MacDiskStatsApp/FolderAccess.swift (new), Sources/MacDiskStatsApp/AppInfo.swift (new), Tests/checks/Extended.swift
COVERS: Folder access | -

Goal: the code that remembers which folders the user let the App Store build read (security-scoped bookmarks), and the app name helper. Read docs/contract.md "Shared code" and match the signatures word for word.

Details:
- AccessPaths (DiskCore, public, pure, no Foundation file access): `covers` and `bestGrant` exactly as the contract says. Standardize by dropping a trailing "/" except for "/" itself. "/Users/a" does not cover "/Users/ab".
- Tests: add checks in Tests/checks/Extended.swift using the existing `check("name", condition)` style (see Tests/checks/main.swift). At least: exact match, "/" covers everything, child covered, sibling prefix ("/Users/ab") not covered, trailing slash on either side, bestGrant picks the longest of ["/", "/Users", "/Users/a"] for "/Users/a/x", bestGrant nil when nothing covers. Make sure Extended.swift's checks actually run (find how main.swift calls it).
- FolderAccess (app, @MainActor): exactly the contract API. Wrap the STORE behavior in `#if STORE ... #else ... #endif`; the non-STORE branch: canRead/begin return true, save does nothing, endAll does nothing. STORE branch: UserDefaults key "folderGrants" holds [String: Data] (path → bookmark). save(url) creates bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess]) and stores it under url.standardizedFileURL.path. begin(path) finds bestGrant, resolves with [.withSecurityScope], re-saves when stale, calls startAccessingSecurityScopedResource and keeps the URL in a list; stops previously started URLs first. If resolving throws, remove that entry, print the error to stderr with NSLog, return false. No empty catch blocks.
- AppInfo: `enum AppInfo { static var name: String }` reading Bundle.main CFBundleDisplayName, else CFBundleName, else "MacDiskStats".
- Do not edit Main.swift (task m2-store-flow owns it) or scripts (m2-store-build-script owns them). Both new app files must compile in the debug build now: scripts/build.sh compiles Sources/MacDiskStatsApp/*.swift.
- Swift 6 language mode, strict concurrency: keep it compiling with no new warnings.
Commit before you stop.
