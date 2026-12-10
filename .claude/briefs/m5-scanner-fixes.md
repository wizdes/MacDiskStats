TASK: m5-scanner-fixes
CHECK: scripts/build.sh debug && build/checks | tail -3
FILES: Sources/DiskCore/Scanner.swift, Sources/DiskCore/Treemap.swift, Sources/DiskCore/ScanColumns.swift, Sources/MacDiskStatsApp/FolderAccess.swift, Tests/checks/CornerCaseChecks.swift (new), Tests/checks/main.swift (one call line only)
COVERS: Bug fixes | -

Goal: fix the corner-case findings C1-C13 in docs/audit/findings.md (read every row). Test first: for each fix that can be shown with a fixture, write the failing check in Tests/checks/CornerCaseChecks.swift (call it from Tests/checks/main.swift with one line, like runScanColumnsChecks), see it fail, then fix. Fixtures live under the checks' temp base (see how main.swift makes folders). The auditor's fixtures and drivers are in /private/tmp/claude-501/s/976660564492/scratchpad/cc — read them for exact repros.

Order (stop and commit after each):
1. C1: in step 2 (enrich*), a folder that can't be opened or changed type is skipped: mark it (and its files) unreadable for private/clone accounting, add one limitation line "Some folders changed during the scan; their Frees values are estimates.", keep going. Fail the scan only if the root itself can't be opened. Check: remove a subfolder holding a file inside the phase1 callback; the scan finishes and the tree has the limitation.
2. C2: Treemap.layout must not recurse per level: make `visit` iterative (explicit stack) or cap single-child chains. Check: a 1500-deep single-child chain lays out without crashing (run layout on a background Thread with stackSize 512 KB to prove it).
3. C3: on volumes without clone support (no VOL_CAP_INT_CLONE, check getattrlist volume caps or `URLResourceKey.volumeSupportsFileCloningKey`), step 2 sets privateSize = countedSize for non-hard-link-duplicate files instead of 0. Check with a small HFS+ or FAT disk image if you can create one with `hdiutil create -size 8m -fs "HFS+" -volname T <scratch>/t.dmg` + attach -nobrowse -mountpoint <scratch>/mnt (detach after) — if hdiutil is unavailable, unit-test the decision function.
4. C4: when alloc size is 0 but logical total > 0 on a non-APFS volume, use fstatat st_blocks*512 (or the logical size rounded up to the volume block size). Check with the FAT image if available.
5. C6: hard-link and clone owner is chosen deterministically: the node with the smallest path (or lowest id after a stable sort of children by name) gets the bytes. Check: 5 scans of the same fixture give identical countedSize per folder.
6. C7: Scanner.scan resolves a symlink root first (realpath) before opening with O_NOFOLLOW. Check: scanning a symlink to a temp dir works.
7. C9: strip trailing slashes from the root (keep "/"). Check: "dir//" scans through step 2.
8. C8: a volume reporting 0 used bytes is not an error; treat used as unknown (folder-scan mode). Check by unit-testing the decision.
9. C11: the limitation text after a file vanishes in step 2 says "Some files changed during the scan; their Frees values are estimates." (not "attributes disabled").
10. C13: cancel must not mark half-read folders finished (finishedTopFolders/folderTree only for truly complete folders); folderRows root path from raw bytes like FileTree does; ScanColumns: when gaps exceed width, drop gaps (no column past width) — add a check.
11. C10: FolderAccess.begin, when it re-saves a stale bookmark under a new canonical path, removes the old key.
12. C5 (only if time remains): open a child folder from its parent's fd when the full path is long; else leave a note in the commit.
13. C12 (only if trivial): skip.
Do NOT add or change cases of Scanner.ScanError (another task adds a LocalizedError extension for the existing three cases). Do not touch Main.swift or Extended.swift (another task owns them now). Do not change or loosen existing checks; the "vanished live folder" check is known load-flaky — if only it fails, rerun once and report both.
Commit after each numbered fix. You have 40 minutes; do them in order.
