# Contract: App Store build (branch build/app-store)

## Build modes
- `scripts/build.sh store [--out DIR]` (default out `build/store`) makes `DIR/FullDiskStats.app`.
  - Info.plist: CFBundleIdentifier `dev.yili.FullDiskStats`, CFBundleName and CFBundleDisplayName `FullDiskStats`, CFBundleExecutable `FullDiskStats`, CFBundlePackageType `APPL`, CFBundleIconFile `AppIcon`, CFBundleInfoDictionaryVersion `6.0`, CFBundleDevelopmentRegion `en`, CFBundleSupportedPlatforms [`MacOSX`], DTPlatformName `macosx`, DTSDKName/DTPlatformVersion/DTSDKBuild/DTXcode/DTXcodeBuild from `xcrun --show-sdk-version`/`xcodebuild -version` at build time, CFBundleShortVersionString `1.2.0`, CFBundleVersion `${MDS_BUILD_NUMBER:-1}`, LSMinimumSystemVersion `15.0`, LSApplicationCategoryType `public.app-category.utilities`, ITSAppUsesNonExemptEncryption false, NSHumanReadableCopyright, NSHighResolutionCapable, and the five purpose strings NSDesktopFolderUsageDescription, NSDocumentsFolderUsageDescription, NSDownloadsFolderUsageDescription, NSRemovableVolumesUsageDescription, NSNetworkVolumesUsageDescription ("FullDiskStats reads file names and sizes in your <place> to show what uses space. It never changes or uploads them.", <place> = Desktop, Documents, Downloads, removable volumes, network volumes).
  - Swift flags: release flags (`-O -wmo`) plus `-D STORE`.
  - Resources: `AppIcon.icns`, `PrivacyInfo.xcprivacy`.
  - Signs with `Resources/FullDiskStats-Store.entitlements`, identity `$MDS_STORE_SIGN_ID` or ad-hoc (`-`). If `$MDS_STORE_PROFILE` is set, copies it to `Contents/embedded.provisionprofile` before signing. A real identity without an existing `$MDS_STORE_PROFILE` file stops before compiling (exit 2, names the Mac App Store provisioning profile).
  - `xattr -cr` runs on the bundle right before codesign, so no quarantine or copied attributes ship. The binary is arm64 only.
- `scripts/make-store-pkg.sh APP OUT.pkg` passes `--product Resources/store-requirements.plist` (`arch` [arm64], `os` [15.0]) to productbuild.
- `debug`, `release`, `measure` modes do not change (website DMG keeps the `/` read-only exception).

## Store entitlements (Resources/FullDiskStats-Store.entitlements)
`com.apple.security.app-sandbox` true, `com.apple.security.files.user-selected.read-only` true, `com.apple.security.files.bookmarks.app-scope` true. Nothing else. No temporary exception. When signing with a real identity, the build adds `com.apple.application-identifier` = `$MDS_TEAM_ID.dev.yili.FullDiskStats` and `com.apple.developer.team-identifier` = `$MDS_TEAM_ID` to a generated copy of the entitlements (fails clearly if MDS_TEAM_ID is unset).

## Privacy manifest (Resources/PrivacyInfo.xcprivacy)
NSPrivacyTracking false; NSPrivacyTrackingDomains empty; NSPrivacyCollectedDataTypes empty; NSPrivacyAccessedAPITypes: FileTimestamp reason `3B52.1` (files the user granted; no `DDA9.1` because no file dates are shown), DiskSpace reason `85F4.1` (shown to the user), UserDefaults reason `CA92.1` (own app only). No SystemBootTime: the store binary calls neither `systemUptime` nor `mach_absolute_time` (checked with `strings` and `nm -u`, 2026-12-09). Add `35F9.1` only if it does; `check-store-build.sh` enforces the match.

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
      var grantedPaths: [String] { get }       // STORE: saved grant paths, sorted; non-STORE: []
      func begin(_ path: String) -> Bool       // STORE: resolve best grant, startAccessingSecurityScopedResource on it first; only on success stop the previously started ones (a failed begin leaves the old access running). Non-STORE: true.
      func endAll()                            // stop every resource this class started
      func save(_ url: URL) throws             // STORE: bookmark with [.withSecurityScope, .securityScopeAllowOnlyReadAccess], stored in UserDefaults key "folderGrants" as [path: Data]
  }
  ```
  Stale bookmarks are refreshed and re-saved. A bookmark that fails to resolve is removed and reported with a thrown error or a false result, never silently ignored.

## App flow (STORE only)
- `startScan(path)` calls `FolderAccess.shared.begin(path)`. If false, it shows the grant panel: NSOpenPanel, directoryURL = the path, canChooseDirectories true, files false, prompt "Scan", message "Choose the disk or folder to scan." On OK it saves the URL and scans the chosen URL's path. On Cancel, status "No scan yet" (or keeps the old result).
- Choose Folder… saves the panel URL before it scans.
- All user-visible app names come from `AppInfo.name`.
- If begin is true but the scan's root cannot be opened (EPERM or EACCES), show the same panel instead of the error alert.
- The start sheet lists saved grant folders (FolderAccess.shared.grantedPaths that are not volume roots) as extra rows under the volumes.
- The Full Disk Access banner stays in STORE as optional help.
- Debug builds take `MDS_DISPLAY_NAME` (env, read by build.sh) for CFBundleDisplayName, so screenshots can say FullDiskStats.

# M3: calm scanning view (concept A, user pick 2026-12-09)
Mockups: docs/design/scan-view/page/index.html (frames A1-A3, F1-F3).

## DiskCore
- `ScanOptions.focusTopFolders: Bool = true`. When true, the scan queue prefers jobs whose top-level folder (levelOne) was discovered earliest: idle workers always take a job from the earliest top folder that still has queued jobs, and only fall through to the next folder when it has none. priorityRoots (prioritize) still win over this. Phase-1 time on a big tree must stay within 15% of the old breadth-first order.
- `public struct FinishedFolder: Sendable { public let id: Int32; public let name: String; public let bytes: Int64; public let order: Int }` — order = 0,1,2… in the order top folders finished.
- `LiveScan.finishedTopFolders() -> [FinishedFolder]` — direct children of the root (directories) whose whole subtree is done (pendingWork == 0), in finish order. Direct child FILES of the root are not included.
- `LiveScan.readingTopFolder() -> LiveNode?` — the earliest unfinished top folder (the one being read), with its bytes so far.
- `LiveScan.folderTree(of id: Int32, typeOrder: [String]) -> FileTree?` — a FileTree whose node 0 is that folder (rootPath = its full path), holding only its descendants, with sizes, children and largestFileType computed the same way as `finish()` does for the whole tree. `extensions` are ordered by `typeOrder` first (names in typeOrder keep those indices), then the rest by bytes. nil if the folder is unfinished. Must not hold the state lock for long: copy the needed rows under the lock, build outside it.
- `public enum ScanColumns { public static func layout(finished: [(id: Int32, bytes: Int64)], denominator: Int64, width: Double, smallFraction: Double = 0.04, gap: Double = 2) -> ScanColumnLayout }`
  `public struct ScanColumnLayout: Sendable { public let columns: [ScanColumn]; public let small: ScanColumn?; public let stripe: (x: Double, width: Double) }`
  `public struct ScanColumn: Sendable { public let ids: [Int32]; public let bytes: Int64; public let x: Double; public let width: Double }`
  Big folders (bytes/denominator >= smallFraction) get one column each, left to right in the given (finish) order, width = width * bytes/denominator. Small folders share one `small` column pinned to the right edge. The stripe fills the gap between. Widths never shrink below 0; if finished bytes exceed denominator, scale so the total fits and stripe width = 0. Deterministic: same input, same output (so a column never moves when nothing new finished).
- Folder-scan scale (no known total): the app passes `denominator = ScanColumns.folderScale(finishedBytes:current:)`, computed only when a folder finishes. It keeps the current denominator while `finishedBytes <= current * 3 / 4`; otherwise it returns the smallest power-of-two multiple of 1 GiB that is >= `finishedBytes * 4 / 3` (at least 1 GiB). So the denominator only ever doubles and never shrinks.

## App
- `MapView.showColumns(_ layout: ScanColumnLayout, images: [Int32: CGImage], names: [Int32: String], sizes: [Int32: String], stripeTitle: String, stripeDetail: String, smallLabel: String?)` draws: each column's image (already shaded by Treemap at the column's pixel size), a vertical or top-left label "name · size", the small column, and a striped neutral block (Tokens.liveStripe colors, 45° stripes, light and dark) with two centered text lines. Replaces showPreview for the main scan; no animation inside; CATransaction actions disabled. `MapView.crossfadeToFinal()` arms a 250 ms fade for the next `show(_:width:height:)` (none if Reduce Motion).
- Status bar during scan: "Step 1 of 2 · Reading folders · <counted> of about <used> · <files> files" with its own bar; step 2: "Step 2 of 2 · Checking shared files" with a bar starting at 0. A "Stop" button (⌘.) at the right of the status bar while scanning.
- Lists during scan: % column is of volume used bytes (folder scans: blank until final). Folder list and type list re-sort only when finishedTopFolders() grows. Type colours are pinned by type name for the whole scan (first-seen top-6 order).
- Phase 2: map frozen; sizes and Frees update once at the end.
