TASK: m2-grant-rows
CHECK: scripts/build.sh debug && Tests/test-start.sh
FILES: Sources/MacDiskStatsApp/Main.swift (showStart and its helpers only), Sources/MacDiskStatsApp/Tokens.swift (only if a new size token is needed)
COVERS: Folder access | Tests/test-start.sh

Goal: in the App Store build, the start sheet lists folders the user already granted, so they can rescan them later without the Open panel. docs/contract.md: "The start sheet lists saved grant folders (FolderAccess.shared.grantedPaths that are not volume roots) as extra rows under the volumes."

Details:
- In showStart() (Main.swift ~250), after building the volume list, append rows for `FolderAccess.shared.grantedPaths` that are not already a volume path and still exist (FileManager.fileExists). Each row looks like a volume row: the folder icon (NSWorkspace.shared.icon(forFile:)), the display name, and the path in the muted second line where volume rows show capacity. They go into the same `volumePaths` array so arrow keys, double-click and Scan work unchanged. The sheet height uses the total row count (Tokens.sheetHeight(rows:)).
- Non-STORE builds: grantedPaths is [], so the sheet is unchanged; every existing start-sheet test must pass untouched.
- Do not change any test. Do not touch startScan/requestAccess or the live-scan code (another task will edit those parts of Main.swift later).
Commit before you stop (Main.swift, and Tokens.swift only if changed).
