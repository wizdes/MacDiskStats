TASK: m5-scanner-fixes-4
CHECK: scripts/build.sh debug && build/checks | tail -3
FILES: Sources/DiskCore/Scanner.swift (openDirectory/scanDirectory path opening, step 2 / enrich*, add() owner choice — NOT the per-folder FIFO queue code or the LiveScan API, another builder edits those), Tests/checks/CornerCaseChecks.swift
COVERS: Bug fixes | -

Goal: fix the last two corner-case findings in docs/audit/findings.md: C3 then C4 (C5 and C6 are done). Details in .claude/briefs/m5-scanner-fixes.md items 3 and 4.

3. C3: on volumes without clone support, step 2 sets privateSize = countedSize for files that are not hard-link duplicates (not 0). Check with an HFS+ image (`hdiutil create -size 16m -fs "HFS+" -volname T <scratch>/t.dmg`, `hdiutil attach -nobrowse -mountpoint <scratch>/mnt <dmg>`, detach in a trap). If hdiutil fails here, unit-test the decision as a pure function and say so.
4. C4: when allocated size is 0 but logical size > 0 (FAT), use st_blocks*512 from fstatat, or the logical size rounded up to the volume block size. Check with a FAT32 image the same way, or a pure-function test.
Write each check first and see it fail. Do not touch Main.swift, Extended.swift, the FIFO queue code or the LiveScan API. Do not add ScanError cases. Do not loosen existing checks. The "vanished live folder" unit check is known flaky (~1 in 6); if only it fails, rerun once and report both. 40 minutes.
