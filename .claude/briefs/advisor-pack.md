# Spec (user's words)
prep the app: MacDiskStats to be launched on the app store for the Mac. Feature: fix the "running" phase so it does not look weird - right now it just shows the expanding boxes; do some deep thinking around a better way to visualize this (try to fewer movement). 1. Do a thorough bug audit, with several types of adversarial review (e.g. UI, user experience, corner case issues, etc.) 2. Fix all these issues and iterate on this 3. Prep the notes so I can submit this on the App Store.

User answers: store access = pick a folder (bookmark), DMG keeps / exception; store name FullDiskStats; scan view = mockups then pick; free, keep DMG.

---- plan.md
GOAL: Ship MacDiskStats to the Mac App Store as "FullDiskStats": a calm scanning view, a sandbox that App Review accepts, a deep bug audit with fixes, and ready-to-paste store notes.

# Plan: App Store release (branch build/app-store)

## User decisions (2026-12-09)
- App Store build gets disk access by "pick a folder": the Open panel plus a saved security-scoped bookmark. No temporary-exception entitlement in the store build. The website DMG keeps today's read-all-of-/ behavior.
- Store name: FullDiskStats. Free. The free website DMG stays.
- The new scanning view: 3 to 4 rendered mockups, the user picks, then I build it.

## Map
docs/map.json (new): DiskCore (scanner, tree, treemap), MacDiskStatsApp (window, map view, start sheet), Tools, Tests, scripts (build, dmg, store package).

## Milestones
M1 Scan view mockups | TRY: open the page, compare the 4 concepts, pick one | SHOW: Artifact page with rendered mockups and critiques | NOT: no app code | BUDGET: 45
M2 Store build with folder access | TRY: run scripts/build.sh store, open the app, pick your home folder, scan, quit, reopen and rescan without a new prompt | SHOW: build/store/FullDiskStats.app + screenshots | NOT: upload to Apple (needs your certificates) | BUDGET: 90
M3 Calm scanning view | TRY: scan / and watch: boxes do not jump; scan a small folder; cancel with Esc | SHOW: before/after screenshots and a short frame strip | NOT: new features beyond the pick | BUDGET: 90
M4 Bug audit | TRY: read the findings page, ranked by severity | SHOW: Artifact page with each reviewer's findings, deduplicated | NOT: fixes (M5) | BUDGET: 45
M5 Fix and re-audit | TRY: retry the top 5 findings' steps; each now works | SHOW: fixes page, re-audit results, full suite count | NOT: cosmetic nits the re-audit ranks low go to follow-ups | BUDGET: 120
M6 Store notes and package | TRY: open the notes page; copy each field into App Store Connect; run the upload command once your certificates exist | SHOW: notes page, 2880x1800 screenshots, store package script dry run | NOT: the actual upload and submit (needs your Apple account) | BUDGET: 60

## Audit lenses (M4), all at once, each a fresh adversarial reviewer
1. UI: layout, clipping, dark mode, sizes, focus rings, VoiceOver labels.
2. User experience: first run, wording, empty and error states, the folder-pick flow, what a new user sees.
3. Corner cases: odd file names, symlinks, permissions, huge and tiny folders, removable and network volumes, files changing during a scan, cancel and rescan races.
4. App Review compliance: sandbox, entitlements, privacy manifest, guideline 2.x/4.x/5.x risks, Info.plist, crash on launch with no access.
5. Performance and memory: big scans, stalls on the main thread, memory peaks.

## Not in this version
- Deleting files (read-only stays).
- Saved scan cache.
- Intel build (arm64 only, as today) unless the compliance review says the store needs it.
- The upload, pricing and "Submit for Review" clicks: you do these in App Store Connect.

## What only you can do (listed in M6 notes)
1. Create "Apple Distribution" and "Mac Installer Distribution" certificates in your developer account.
2. Create the app record "FullDiskStats" with bundle id dev.yili.FullDiskStats.
3. Make a privacy policy URL live (I write the text; it can go on yili.dev).

---- ../../docs/contract.md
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

---- m2-folder-access.md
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

---- m2-store-build-script.md
TASK: m2-store-build-script
CHECK: scripts/build.sh store && scripts/check-store-build.sh build/store/FullDiskStats.app
FILES: scripts/build.sh, scripts/check-store-build.sh (new), scripts/make-store-pkg.sh (new), Resources/FullDiskStats-Store.entitlements (new), Resources/PrivacyInfo.xcprivacy (new)
COVERS: App Store build | -

Goal: add a `store` mode to scripts/build.sh that makes build/store/FullDiskStats.app for the Mac App Store, plus a checker and a package script. Read docs/contract.md first; match its "Build modes", "Store entitlements" and "Privacy manifest" sections word for word.

Details:
- build.sh: accept `store` as a mode (usage text too). Default out dir for store is `build/store` (still honors `--out`). Use release flags `-O -wmo` plus `-D STORE`. In store mode build DiskCore and the app only (skip bench, map, scan-lab, checks, make-icon; copy the existing Resources/AppIcon.icns). App bundle name, executable name and Info.plist values come from the contract. Copy Resources/PrivacyInfo.xcprivacy into Contents/Resources. If $MDS_STORE_PROFILE is set, copy it to Contents/embedded.provisionprofile. Sign: `codesign --force --timestamp --options runtime --sign "$MDS_STORE_SIGN_ID" --entitlements Resources/FullDiskStats-Store.entitlements` when the variable is set, else ad-hoc `--sign -` with the same entitlements (no --timestamp for ad-hoc). The debug, release and measure modes must produce exactly what they do today.
- Resources/FullDiskStats-Store.entitlements: copy the style of Resources/MacDiskStats.entitlements; keys from the contract only.
- Resources/PrivacyInfo.xcprivacy: a plist with the contract's keys. Validate with `plutil -lint`.
- scripts/check-store-build.sh <app>: fails (exit 1, prints FAIL lines) unless: Info.plist has every contract value (use `/usr/libexec/PlistBuddy`); `codesign -d --entitlements :- <app>` shows app-sandbox, user-selected.read-only and bookmarks.app-scope and does NOT contain `temporary-exception`; PrivacyInfo.xcprivacy exists and passes `plutil -lint`; `lipo -archs` of the binary is printed; the binary strings do not contain `--e2e` or `DebugSnapshot`. Prints PASS lines and a final count. Copy the PASS/FAIL style of scripts/check-entitlements.sh.
- scripts/make-store-pkg.sh <app> <out.pkg>: runs `productbuild --component <app> /Applications --sign "$MDS_STORE_INSTALLER_ID" <out.pkg>`. If MDS_STORE_INSTALLER_ID is unset, or `security find-identity -v` does not list it, print a clear message naming the missing "Mac Installer Distribution" certificate and exit 2. Also print the upload command the user will run later: `xcrun altool --upload-package <out.pkg> --type macos --apiKey <KEY_ID> --apiIssuer <ISSUER_ID>` (placeholders, never real values). Do not run the upload.
- Do not touch Sources/ (other tasks own it). The store build must compile against today's Sources even before those tasks land: `-D STORE` only adds code paths.
- Shell: zsh, `set -euo pipefail`, no rm -rf; use `trash` if you must delete.
Commit before you stop.

---- m2-store-flow.md
TASK: m2-store-flow
CHECK: scripts/build.sh debug && Tests/test-start.sh
FILES: Sources/MacDiskStatsApp/Main.swift
COVERS: Folder access | -

Goal: in the App Store build (`#if STORE`), every scan asks for folder access the first time, through the Open panel, and remembers it. Also show the app name from AppInfo.name everywhere. Read docs/contract.md sections "Shared code" and "App flow (STORE only)" and match them word for word.

Another task (m2-folder-access) is writing FolderAccess.swift and AppInfo.swift at the same time. So that your build compiles now, create those two files yourself with ONLY these stubs if they do not exist in your worktree, and do NOT commit them (leave them untracked; the other task's real files will merge in):
```
enum AppInfo { static var name: String { (Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String) ?? "MacDiskStats" } }
@MainActor final class FolderAccess { static let shared = FolderAccess(); static var isSandboxStore: Bool { false }; func canRead(_ path: String) -> Bool { true }; func begin(_ path: String) -> Bool { true }; func endAll() {}; func save(_ url: URL) throws {} }
```
Details in Main.swift:
- Replace every user-visible "MacDiskStats" string (window titles like "MacDiskStats — x", the app menu title, "Quit MacDiskStats", the start sheet note "MacDiskStats reads names and sizes only...", the alert "MacDiskStats could not finish") with interpolation of AppInfo.name. Leave code identifiers, log lines and test hooks alone. `grep -n '"MacDiskStats' Sources/MacDiskStatsApp/Main.swift` must find nothing user-visible afterwards.
- At the top of startScan(_:) (before any state is reset): `if !FolderAccess.shared.begin(path) { requestAccess(for: path); return }`. Add `private func requestAccess(for path: String)`: an NSOpenPanel as a sheet on the window, directoryURL = URL(fileURLWithPath: path), canChooseDirectories true, canChooseFiles false, allowsMultipleSelection false, prompt "Allow", message "\(AppInfo.name) only reads names and sizes. Choose “\(name)” to let it scan." where name is the volume or folder's display name (FileManager.default.displayName(atPath:)). On OK: `try FolderAccess.shared.save(url)` (on error call the existing showError with the message), then startScan(url.path). On cancel: if tree == nil && !isScanning, status "No scan yet". Close the start sheet first if it is open (copy how chooseFolder does it).
- chooseFolder(): on OK, call `try FolderAccess.shared.save(url)` before startScan (showError on failure).
- applicationWillTerminate: call FolderAccess.shared.endAll() (add the method to the delegate if missing).
- In non-STORE builds begin() is always true, so debug, release and every existing test behave exactly as before. Do not change any test.
Commit before you stop (only Main.swift).
