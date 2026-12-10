# Contract: App Store build (branch build/app-store)

## Build modes
- `scripts/build.sh store [--out DIR]` (default out `build/store`) makes `DIR/FullDiskStats.app`.
  - Info.plist: CFBundleIdentifier `dev.yili.FullDiskStats`, CFBundleName and CFBundleDisplayName `FullDiskStats`, CFBundleExecutable `FullDiskStats`, CFBundleShortVersionString `1.2.0`, CFBundleVersion `${MDS_BUILD_NUMBER:-1}`, LSMinimumSystemVersion `15.0`, LSApplicationCategoryType `public.app-category.utilities`, ITSAppUsesNonExemptEncryption false, NSHumanReadableCopyright, NSHighResolutionCapable.
  - Swift flags: release flags (`-O -wmo`) plus `-D STORE`.
  - Resources: `AppIcon.icns`, `PrivacyInfo.xcprivacy`.
  - Signs with `Resources/FullDiskStats-Store.entitlements`, identity `$MDS_STORE_SIGN_ID` or ad-hoc (`-`). If `$MDS_STORE_PROFILE` is set, copies it to `Contents/embedded.provisionprofile` before signing.
- `debug`, `release`, `measure` modes do not change (website DMG keeps the `/` read-only exception).

## Store entitlements (Resources/FullDiskStats-Store.entitlements)
`com.apple.security.app-sandbox` true, `com.apple.security.files.user-selected.read-only` true, `com.apple.security.files.bookmarks.app-scope` true. Nothing else. No temporary exception.

## Privacy manifest (Resources/PrivacyInfo.xcprivacy)
NSPrivacyTracking false; NSPrivacyTrackingDomains empty; NSPrivacyCollectedDataTypes empty; NSPrivacyAccessedAPITypes: FileTimestamp reasons `3B52.1` (files the user granted) and `DDA9.1` (shown to the user), DiskSpace reason `85F4.1` (shown to the user), UserDefaults reason `CA92.1` (own app only). Add SystemBootTime `35F9.1` only if the store binary itself calls `systemUptime` or `mach_absolute_time`.

## Shared code
- `Sources/DiskCore/AccessPaths.swift`:
  `public enum AccessPaths { public static func covers(granted: String, path: String) -> Bool; public static func bestGrant(for path: String, in grants: [String]) -> String? }`
  `covers` is true when `path == granted`, or `granted == "/"`, or path starts with `granted + "/"`. Both paths are standardized first (trailing slash removed, except for "/"). `bestGrant` returns the longest covering grant.
- `Sources/MacDiskStatsApp/AppInfo.swift`: `enum AppInfo { static var name: String }` reads CFBundleDisplayName, falling back to "MacDiskStats".
- `Sources/MacDiskStatsApp/FolderAccess.swift`:
  ```
  @MainActor final class FolderAccess {
      static let shared: FolderAccess
      static var isSandboxStore: Bool          // true only when compiled with -D STORE
      func canRead(_ path: String) -> Bool     // non-STORE: always true. STORE: a saved grant covers path
      func begin(_ path: String) -> Bool       // STORE: resolve best grant, startAccessingSecurityScopedResource; stops the previous one first. Non-STORE: true.
      func endAll()                            // stop every resource this class started
      func save(_ url: URL) throws             // STORE: bookmark with [.withSecurityScope, .securityScopeAllowOnlyReadAccess], stored in UserDefaults key "folderGrants" as [path: Data]
  }
  ```
  Stale bookmarks are refreshed and re-saved. A bookmark that fails to resolve is removed and reported with a thrown error or a false result, never silently ignored.

## App flow (STORE only)
- `startScan(path)` calls `FolderAccess.shared.begin(path)`. If false, it shows the grant panel: NSOpenPanel, directoryURL = the path, canChooseDirectories true, files false, prompt "Allow", message "FullDiskStats only reads names and sizes. Choose “<name>” to let it scan." On OK it saves the URL and scans the chosen URL's path. On Cancel, status "No scan yet" (or keeps the old result).
- Choose Folder… saves the panel URL before it scans.
- All user-visible app names come from `AppInfo.name`.
