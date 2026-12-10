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
