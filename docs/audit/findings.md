# Bug audit findings (M4), status tracked for M5

## Lens: App Review compliance (Fable, 2026-12-09)
| # | Finding | Where | Fix task | Status |
|---|---|---|---|---|
| R1 | pkg has no --product requirements: arm64-only app fails ITMS-90869 | scripts/make-store-pkg.sh:24 | m5-store-packaging | fixed a0b40e1 |
| R2 | profile optional when signing with real identity (ITMS-90287); cp keeps quarantine xattr (ITMS-91109) | scripts/build.sh:68-76 | m5-store-packaging | fixed a0b40e1 |
| R3 | permission fallback never fires: matches NSPOSIXErrorDomain, scanner throws ScanError.cannotOpen; raw "error 0" alert | Main.swift:581-586, Scanner.swift:379 | m5-main-fixes | fixed (scan-flow fixes) |
| R4 | Full Disk Access banner shows on every / scan, button unexplained | Main.swift:1251-1275 | m5-main-fixes | fixed (scan-flow fixes) |
| R5 | no NS…UsageDescription purpose strings (Desktop/Documents/Downloads/removable/network) | scripts/build.sh Info.plist | m5-store-packaging | fixed a0b40e1 |
| R6 | Cancel leaves blank window with no control; reopen start sheet | Main.swift:350,365 | m5-main-fixes | fixed 47cf48e |
| R7 | /private/tmp → /tmp path mismatch: grant key vs scan path, re-prompt loop | FolderAccess.swift:71, Main.swift:348,363 | m5-grant-path-keys | fixed 10876c0 |
| R8a | grantedPaths unused (start-sheet rows) | Main.swift | m2-grant-rows | fixed 98afeef |
| R8b | privacy manifest: DDA9.1 and SystemBootTime may be unneeded | Resources/PrivacyInfo.xcprivacy | m5-store-packaging | fixed a0b40e1 |
| R8c | app menu has only Quit (add About, Hide, Hide Others, Show All) | Main.swift buildMenu | m5-main-fixes | fixed a3abcd9 |
| R8d | --scan/--select/--appearance parsed in store build | Main.swift:214-221 | m5-main-fixes | fixed (scan-flow fixes) |
| R9 | test-all.sh never builds store mode or runs check-store-build.sh; checker misses arch, xattrs, exact entitlements | scripts/test-all.sh, check-store-build.sh | m5-store-packaging | fixed a0b40e1 |

Review-notes sentences from this lens are kept for M6.

## Lens: user experience (adversarial, 2026-12-09)
| # | Finding | Where | Fix task | Status |
|---|---|---|---|---|
| X1 | Cancel/failure in step 2 shows Frees "0 B" on every row (false); Esc in Quick Look cancels the scan | Main.swift:148,583,791,998,1118; Scanner.swift:280 | m5-main-fixes | fixed (scan-flow fixes) |
| X2 | ScanError not LocalizedError: "ScanError error 0" alerts; STORE re-ask never fires (same as R3) | Scanner.swift:379; Main.swift:589-596 | m5-main-fixes | fixed (scan-flow fixes) |
| X3 | "Rescan Folder" rescans the whole root | Main.swift:1320 | m5-main-fixes (rename to make honest, or real subtree rescan) | fixed (scan-flow fixes) |
| X4 | Cancel leaves blank window, only "No scan yet" text (same as R6) | Main.swift:365,380 | m5-main-fixes | fixed 47cf48e |
| X5 | First scan asks twice; picking a subfolder in the panel silently scans it instead | Main.swift:368-381 | m5-main-fixes | fixed (scan-flow fixes) |
| X6 | Missing About, Hide ⌘H, Close ⌘W, Minimize ⌘M, Window menu, Help; no reopen after main window closes (with R8c) | Main.swift:226 | m5-main-fixes | fixed a3abcd9 |
| X7 | Top 100 window: opens bottom-left; each ⌘L adds a window and old ones go blank; row click raises main window | Main.swift:1019,1051,1356 | m5-main-fixes | fixed a3abcd9 |
| X8 | Free uses volumeAvailableCapacity (no purgeable) vs Finder; "not counted" unexplained | Main.swift:506,1159 | m5-main-fixes | fixed (scan-flow fixes) |
| X9 | Frees tooltip overpromises (Trash, snapshots) and sits on the whole header | Main.swift:423,635 | m5-main-fixes | fixed (scan-flow fixes) |
| X10 | Low: Space doesn't close Quick Look; ⌘Space shortcut clashes with Spotlight; title "— /"; cancel text says folder after disk scan; "0 unreadable" always shown; Choose Folder panel has no message; README/screens say MacDiskStats; Top 100 window isReleasedWhenClosed | Main.swift various | m5-main-fixes / M6 | mostly fixed; README/shots in M6 |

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
| U12 | Frees tooltip on whole header (with X9) | Main.swift:423,635 | m5-windows-menus | fixed (scan-flow fixes) |
| U13 | Cmd-O has no attachedSheet guard; minSize lets map fall under minMapHeight with banner | Main.swift:356,159 | m5-windows-menus | fixed a3abcd9 |

## Lens: corner cases (Fable, 2026-12-09; fixtures in scratchpad/cc)
| # | Finding | Where | Fix task | Status |
|---|---|---|---|---|
| C1 | BLOCKER one folder removed/locked/replaced between steps fails all of step 2 (cannotOpen root, EIO) | Scanner.swift:992-996,1028,1088 | m5-scanner-fixes | fixed (scanner fixes) |
| C2 | BLOCKER 1200-deep folder chain overflows Treemap.layout recursion (SIGBUS) | Treemap.swift:128,181 | m5-scanner-fixes | fixed (scanner fixes) |
| C3 | Frees 0 B on every row of non-APFS volumes (exFAT, HFS+, FAT) after step 2 | Scanner.swift step 2 | m5-scanner-fixes | fixed (non-APFS fixes) |
| C4 | FAT: every file 0 bytes in step 1 (alloc 0, total > 0); blank map | Scanner.swift:694,422 | m5-scanner-fixes | fixed (non-APFS fixes) |
| C5 | Paths past PATH_MAX: each folder re-walks from root (1200 deep 3.3 min) | Scanner.swift:619-620 | m5-scanner-fixes | fixed 752ce35 |
| C6 | Hard-link/clone owner random per scan; folder sizes jump between rescans | Scanner.swift:426,430,908-910 | m5-scanner-fixes | fixed 752ce35 |
| C7 | Symlink root (/tmp) refused, O_NOFOLLOW | Scanner.swift:543 | m5-scanner-fixes | fixed (scanner fixes) |
| C8 | Zero-used volume refused as EIO (autofs home) | Scanner.swift:554 | m5-scanner-fixes | fixed 82612e8 |
| C9 | Root ending in // fails step 2 | Scanner.swift:542,979 | m5-scanner-fixes | fixed (scanner fixes) |
| C10 | Moved folder's old grant key never removed | FolderAccess.swift begin | m5-scanner-fixes | fixed 82612e8 |
| C11 | Wrong limitation text after a file vanishes in step 2 | Scanner.swift:1124 | m5-scanner-fixes | fixed (scanner fixes) |
| C12 | snapshot(childrenOf:) holds the lock 46-62 ms per 100k rows | Scanner.swift:95-99 | m5-scanner-fixes (if cheap) / follow-up | open |
| C13 | Uncertain: cancel may mark half-read folders finished; lossy UTF-8 root path in folderRows; ScanColumns overflow when gaps exceed width | Scanner.swift:564,647,518; ScanColumns.swift:62-80 | m5-scanner-fixes | cancel and gaps fixed 82612e8; raw-byte root path open |

## Lens: speed and memory (Fable, 2026-12-09)
WM = Main.swift at live-wiring commit d0fac7c (merged); SC = Scanner.swift.
| # | Finding | Where | Fix task | Status |
|---|---|---|---|---|
| P1 | BLOCKER per-top-folder main-thread work each tick: apply 193-629 ms on 20,000 folders vs 15 ms | WM:763,885,922-923; SC:127-132 | m5-live-speed | fixed (speed fixes 7eaf500) |
| P2 | full folderTree copy per finished folder just for type totals; lock waits | WM:903-909,939; SC:361,383 | m5-live-speed | fixed (speed fixes 7eaf500) |
| P3 | updatePinnedTypes re-sums and sorts all types on main each tick (163 ms at 60k types) | WM:871-878 | m5-live-speed | fixed (speed fixes 7eaf500) |
| P4 | memory peak at end of step 1 (+~750 MB est.); inner detached tasks ignore cancel | WM:704,864,938 | m5-live-speed | inner-task cancel and FIFO freeing done; peak not re-measured |
| P5 | width change re-copies folder trees (resize, scale doubling) | WM:907,939 | m5-live-speed | fixed (speed fixes 7eaf500) |
| P6 | stripe bitmap redrawn at Retina size on main per showColumns | MapView.swift:106,147,191 | m5-live-speed | fixed (speed fixes 7eaf500) |
| P7 | cancelled columnTask clears the new handle on Rescan; second chain starts | WM:957 | m5-live-speed | fixed (speed fixes 7eaf500) |
| P8 | prioritize filters every queue twice with parent walk, on main under lock | SC:148-173 | m5-live-speed | fixed (speed fixes 7eaf500) |
| P9 | low: consumed jobs never freed; completionOrder 8 B/node; no beginActivity (App Nap); 1 Hz timer without tolerance | SC:276-281,440; WM:1395 | m5-live-speed | beginActivity, timer tolerance, FIFO freeing done; completionOrder kept |
| P10 | each tick snapshots children of up to 48 top folders under lock (tick 989-1387 ms on flat fixture; step 1 9.0 s vs 5.7 s) — calm view doesn't need them at zoom 0 | WM:762; SC:96-122 | m5-live-speed | fixed (speed fixes 7eaf500) |
| P11 | updateStatus sets path bar URL every tick (LaunchServices on main); types.reloadData every tick | WM:805 | m5-live-speed | path bar fixed; types reload follow-up |
| P12 | no test gates tick/apply/peak memory | Tests | m5-live-speed (add an apply-time budget check on a wide fixture) | follow-up |

## Re-audit (Fable, 2026-12-10, HEAD af03dd5)
| # | Finding | Where | Fix task | Status |
|---|---|---|---|---|
| A1 | BLOCKER crash: Dictionary(uniqueKeysWithValues:) on type names; NFC/NFD "café" or invalid UTF-8 collapse to one key ("Duplicate values for key"). Same trap on main in MapView:215 | Main.swift:811,888; MapView.swift:215 | m5-reaudit-fixes | fixed 33199ff |
| A2 | failed scan leaves blank window with no control (finishFailedScan never calls updateEmptyState); store: permission fail + cancelled panel same | Main.swift:688,457 | m5-reaudit-fixes | fixed 60b83ca |
| A3 | endless re-ask panel on a folder that truly cannot be read (EACCES) | Main.swift:705 | m5-reaudit-fixes | fixed (once per path; STORE-only, typechecked, no test) |
| A4 | tick after a folder finishes copies all finished folders' children under the lock (39 ms per 200k nodes); liveRows keeps them | Main.swift:835-836 | m5-reaudit-fixes | fixed 22400a7 |
| A5 | low: Top 100 keeps old ids between startScan and step 1 publish; hover overwrites "Scan stopped." and Frees "–" has no reason; ⌘↑/⌘Return swallowed while the folder panel is open | Main.swift:1354,1471,177-178 | m5-reaudit-fixes | fixed ae09ea0 (Top 100 ids tested; hover, tooltip, keys untested) |
| A6 | tests that pass if fixes are reverted: U2 row-0 check vacuous under 6 volumes; FAT check asserts size not Frees | Tests | m5-reaudit-fixes | FAT Frees asserted; U2 row-0 hook follow-up |
