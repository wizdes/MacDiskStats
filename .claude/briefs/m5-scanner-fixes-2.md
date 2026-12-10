TASK: m5-scanner-fixes-2
CHECK: scripts/build.sh debug && build/checks | tail -3 && swiftc -swift-version 6 -target arm64-apple-macos15.0 -D STORE -typecheck -I build Sources/MacDiskStatsApp/*.swift
FILES: Sources/DiskCore/Scanner.swift (step 2 / enrich*, add(), finished(), scanSingle root checks, folderRows — NOT the LiveScan public API or prioritize, another task edits those), Sources/DiskCore/ScanColumns.swift, Sources/MacDiskStatsApp/FolderAccess.swift, Tests/checks/CornerCaseChecks.swift
COVERS: Bug fixes | -

Goal: finish the corner-case findings left open in docs/audit/findings.md: C3, C4, C6, C8, C10, C13 (and C5 only if time remains). The earlier task's brief .claude/briefs/m5-scanner-fixes.md has the detailed fix for each (items 3, 4, 5, 8, 10, 11, 12) — follow it. Auditor fixtures: /private/tmp/claude-501/s/976660564492/scratchpad/cc. Test first in Tests/checks/CornerCaseChecks.swift (already wired into main.swift).
- C3/C4 need a non-APFS volume: create one with `hdiutil create -size 16m -fs "HFS+" -volname T <scratch>/t.dmg` and `-fs "MS-DOS FAT32"` (or ExFAT), `hdiutil attach -nobrowse -mountpoint <scratch>/mnt-x <dmg>`, then `hdiutil detach <mountpoint>` in a defer/trap. If hdiutil cannot run here, factor the decision into a pure function and unit-test that, and say so.
- C10 (FolderAccess, STORE-only code): prove it compiles with the STORE typecheck in CHECK; unit-test any pure helper you factor out (in DiskCore).
- C13: three parts — cancel must not mark half-read folders finished; folderRows builds the root path from raw bytes; ScanColumns drops gaps when they exceed the width (add a check).
Do not add or change Scanner.ScanError cases. Do not touch Main.swift, Extended.swift or the LiveScan public API/prioritize. Do not change or loosen existing checks; the "vanished live folder" check is under investigation — if it fails, report how many of 3 runs.
Commit after each finding. You have 40 minutes.
