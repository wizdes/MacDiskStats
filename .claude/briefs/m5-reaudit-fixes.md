TASK: m5-reaudit-fixes
CHECK: scripts/build.sh debug && Tests/test-start.sh && build/checks | tail -3
FILES: Sources/MacDiskStatsApp/Main.swift, Sources/MacDiskStatsApp/MapView.swift, Sources/DiskCore/Scanner.swift (A4 API only), Tests/test-start.sh (add new names only), Tests/checks/CornerCaseChecks.swift
COVERS: Bug fixes | Tests/test-start.sh

Goal: fix the re-audit findings A1-A6 in docs/audit/findings.md (read the section). Test first for each; commit after each.
1. A1 (blocker crash): every Dictionary built from type or extension NAMES must tolerate duplicate keys — grep Main.swift and MapView.swift for `uniqueKeysWithValues` and replace with `Dictionary(_:uniquingKeysWith:)` (keep the first rank, or sum bytes where it is a total) wherever the keys are names or strings from the file system. Repro fixture: /private/tmp/claude-501/s/976660564492/scratchpad/fx/nfd2 (one folder with menu.café NFC and carte.café NFD). Add an e2e or unit check that runs a live scan of a fixture made the same way (create it in the test; NFD via "cafe\u{0301}") and passes without crashing; also a unit-level check if the dictionary building is in a helper.
2. A2: finishFailedScan (and the store permission-fail + cancelled-panel path) shows the empty state (call updateEmptyState()). e2e check: a scan of a missing folder ends with the "Scan a Disk…" button visible.
3. A3: re-ask the access panel at most once per path per scan attempt; if the same path fails again with EPERM/EACCES, show the readable error alert instead.
4. A4: pass finished top-folder ids to snapshot only for mapTypes, not for children rows (add a parameter or a separate LiveScan call if needed — if that needs Scanner.swift, put the minimal API in and say so); do not keep their children in liveRows unless expanded.
5. A5 lows: clear Top 100 ids at startScan; after a step-2 cancel or failure keep the "Scan stopped." text (hover must not overwrite it) and give the Frees "–" a tooltip "Frees needs the second step; rescan to see it."; the key monitor ignores ⌘↑/⌘Return when a sheet or panel is attached.
6. A6: make the U2 row-0 check meaningful (add fake rows in the e2e start test so the sheet has 6+ rows, e.g. via a DEBUG-only hook that appends test rows) and make the FAT check also assert Frees.
Do not loosen existing tests. The "vanished live folder" unit check is a known test race; report its runs. Use deadline 1800 with run_in_background. 40 minutes; A1 and A2 first.
