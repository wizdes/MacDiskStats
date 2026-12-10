# Bug audit findings (M4), status tracked for M5

## Lens: App Review compliance (Fable, 2026-12-09)
| # | Finding | Where | Fix task | Status |
|---|---|---|---|---|
| R1 | pkg has no --product requirements: arm64-only app fails ITMS-90869 | scripts/make-store-pkg.sh:24 | m5-store-packaging | fixed a0b40e1 |
| R2 | profile optional when signing with real identity (ITMS-90287); cp keeps quarantine xattr (ITMS-91109) | scripts/build.sh:68-76 | m5-store-packaging | fixed a0b40e1 |
| R3 | permission fallback never fires: matches NSPOSIXErrorDomain, scanner throws ScanError.cannotOpen; raw "error 0" alert | Main.swift:581-586, Scanner.swift:379 | m5-main-fixes | open |
| R4 | Full Disk Access banner shows on every / scan, button unexplained | Main.swift:1251-1275 | m5-main-fixes | open |
| R5 | no NS…UsageDescription purpose strings (Desktop/Documents/Downloads/removable/network) | scripts/build.sh Info.plist | m5-store-packaging | fixed a0b40e1 |
| R6 | Cancel leaves blank window with no control; reopen start sheet | Main.swift:350,365 | m5-main-fixes | open |
| R7 | /private/tmp → /tmp path mismatch: grant key vs scan path, re-prompt loop | FolderAccess.swift:71, Main.swift:348,363 | m5-grant-path-keys | fixed 10876c0 |
| R8a | grantedPaths unused (start-sheet rows) | Main.swift | m2-grant-rows | fixed 98afeef |
| R8b | privacy manifest: DDA9.1 and SystemBootTime may be unneeded | Resources/PrivacyInfo.xcprivacy | m5-store-packaging | fixed a0b40e1 |
| R8c | app menu has only Quit (add About, Hide, Hide Others, Show All) | Main.swift buildMenu | m5-main-fixes | fixed a3abcd9 |
| R8d | --scan/--select/--appearance parsed in store build | Main.swift:214-221 | m5-main-fixes | open |
| R9 | test-all.sh never builds store mode or runs check-store-build.sh; checker misses arch, xattrs, exact entitlements | scripts/test-all.sh, check-store-build.sh | m5-store-packaging | fixed a0b40e1 |

Review-notes sentences from this lens are kept for M6.

## Lens: user experience (adversarial, 2026-12-09)
| # | Finding | Where | Fix task | Status |
|---|---|---|---|---|
| X1 | Cancel/failure in step 2 shows Frees "0 B" on every row (false); Esc in Quick Look cancels the scan | Main.swift:148,583,791,998,1118; Scanner.swift:280 | m5-main-fixes | open |
| X2 | ScanError not LocalizedError: "ScanError error 0" alerts; STORE re-ask never fires (same as R3) | Scanner.swift:379; Main.swift:589-596 | m5-main-fixes | open |
| X3 | "Rescan Folder" rescans the whole root | Main.swift:1320 | m5-main-fixes (rename to make honest, or real subtree rescan) | open |
| X4 | Cancel leaves blank window, only "No scan yet" text (same as R6) | Main.swift:365,380 | m5-main-fixes | open |
| X5 | First scan asks twice; picking a subfolder in the panel silently scans it instead | Main.swift:368-381 | m5-main-fixes | open |
| X6 | Missing About, Hide ⌘H, Close ⌘W, Minimize ⌘M, Window menu, Help; no reopen after main window closes (with R8c) | Main.swift:226 | m5-main-fixes | fixed a3abcd9 |
| X7 | Top 100 window: opens bottom-left; each ⌘L adds a window and old ones go blank; row click raises main window | Main.swift:1019,1051,1356 | m5-main-fixes | fixed a3abcd9 |
| X8 | Free uses volumeAvailableCapacity (no purgeable) vs Finder; "not counted" unexplained | Main.swift:506,1159 | m5-main-fixes | open |
| X9 | Frees tooltip overpromises (Trash, snapshots) and sits on the whole header | Main.swift:423,635 | m5-main-fixes | open |
| X10 | Low: Space doesn't close Quick Look; ⌘Space shortcut clashes with Spotlight; title "— /"; cancel text says folder after disk scan; "0 unreadable" always shown; Choose Folder panel has no message; README/screens say MacDiskStats; Top 100 window isReleasedWhenClosed | Main.swift various | m5-main-fixes / M6 | open |

## Lens: UI (Fable, 2026-12-09)
| # | Finding | Where | Fix task | Status |
|---|---|---|---|---|
| U1 | BLOCKER use-after-free: main and Top 100 windows released on close while still referenced | Main.swift:157,1356,1375,1477 | m5-windows-menus | fixed a3abcd9 |
| U2 | BLOCKER start sheet with 6+ rows opens scrolled to bottom; selected row 0 hidden, Return scans it | Main.swift:273-285 | m5-windows-menus | fixed a3abcd9 |
| U3 | Space swallowed app-wide when a node is selected; Quick Look never closes; buttons can't be pressed with Space | Main.swift:151 | m5-windows-menus | fixed a3abcd9 |
| U4 | No Close/Minimize/Edit/Window menu items (with X6, R8c) | Main.swift:226-249 | m5-windows-menus | fixed a3abcd9 |
| U5 | Selected rows: dark text on blue highlight in light mode (2.8:1) | Main.swift:1067, Tokens.swift:116 | m5-windows-menus | fixed a3abcd9 |
| U6 | Top 100 row select makes main window key; arrows stop | Main.swift:1049-1051 | m5-windows-menus | fixed a3abcd9 |
| U7 | Top 100 opens bottom-left; new window per ⌘L; old ones blank (with X7) | Main.swift:1353-1375 | m5-windows-menus | fixed a3abcd9 |
| U8 | Top 100 and open start sheet keep old colors after light/dark switch | Main.swift:1291-1299,266-301 | m5-windows-menus | partly a3abcd9 |
| U9 | Quick Look menu shortcut shows ⌘Space | Main.swift:240 | m5-windows-menus | fixed a3abcd9 |
| U10 | Menu/context items always enabled with no tree (no validateMenuItem) | Main.swift:1334-1347 | m5-windows-menus | fixed a3abcd9 |
| U11 | VoiceOver: banner close "×", sheet rows no selected state, MapView no role/label | Main.swift:1281,287,330; MapView.swift | m5-windows-menus | partly a3abcd9 |
| U12 | Frees tooltip on whole header (with X9) | Main.swift:423,635 | m5-windows-menus | partly a3abcd9 |
| U13 | Cmd-O has no attachedSheet guard; minSize lets map fall under minMapHeight with banner | Main.swift:356,159 | m5-windows-menus | fixed a3abcd9 |
