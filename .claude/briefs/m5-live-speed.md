TASK: m5-live-speed
CHECK: scripts/build.sh debug && Tests/test-start.sh && build/checks | tail -3
FILES: Sources/MacDiskStatsApp/Main.swift, Sources/MacDiskStatsApp/MapView.swift, Sources/DiskCore/Scanner.swift (LiveScan API and prioritize only), Tests/checks/ScanOrderChecks.swift (new checks only)
COVERS: Calm scanning view | Tests/test-start.sh

Goal: make the calm live view cheap on the main thread and in memory: fix findings P1-P12 in docs/audit/findings.md (read every row; WM line numbers there refer to Main.swift at d0fac7c and have shifted — find the code by name: refreshLive, drawCalmColumns, updatePinnedTypes, startColumnRender, columnTask, updateStatus). Also finish three leftovers: R6/X4 empty state, item 10a "Files here", and e2e checks for the scan-flow fixes.

Measure first: the auditor's fixtures and app copies are in /private/tmp/claude-501/s/976660564492/scratchpad (look for wide/flat/many-type fixtures); run the debug app with `--measure-live --scan <fixture>` and note "apply"/"tick"/"stall" before and after. Put before/after numbers in the commit message.

1. P1/P10/P11: refreshLive at zoom 0 must not snapshot children of every top folder; fetch only what the visible outline rows need (root's children + expanded ones). Move finishedTopFolders() and all per-folder formatting into the detached block; add `LiveScan.finishedTopFolderCount` (cheap) and only rebuild names/sizes for columns in the layout when the count changes. Path bar URL and types.reloadData only when their inputs change.
2. P2/P5: type totals per finished folder come from the scanner's existing per-top-folder map bytes (State.mapBytes / mapTypes in snapshot) instead of a full folderTree copy; call folderTree(of:) only for folders that get a big column, once; on a width change during the scan stretch the cached image (contentsGravity .resize) instead of re-copying; re-render at the end only.
3. P3: pinned top-6 types from running sums, partial selection (no full sort on main).
4. P4/P7: no folderTree jobs after publishTree(final:false); inner detached tasks check Task.isCancelled; use a generation number so an old columnTask can't clear a new one; reserveCapacity where sizes are known.
5. P6: draw the stripe pattern once per size and appearance (cache), update only text layers per tick.
6. P8: prioritize only touches the queue of folderIndex[levelOne[id]].
7. P9: free consumed job paths (pop from the per-folder FIFO properly); NSProcessInfo beginActivity(.userInitiated, reason: "Scanning") during a scan, end it on finish/cancel; elapsed timer tolerance 0.1 s.
8. P12: add an e2e budget check in the --e2e script on a wide fixture the test already makes (or make one with 2,000 top folders in the e2e fixture dir): worst live apply < 50 ms in debug. Name it "bug: live apply stays under budget on wide folders".
9. Leftovers: (a) R6/X4: when there is no tree and no scan, the map area shows a centered "No scan yet" label and a "Scan a Disk…" button calling showStart; hidden when a scan starts. (b) "Files here": root's direct files as their own column (id 0, name "Files here") once they exceed 4% of the denominator. (c) e2e checks: Frees shows "–" before step 2 finishes; Esc with the Top 100 window key does not cancel a scan; "Rescan Folder" menu item absent; empty state visible after cancelling the start sheet with no tree.
Do not change, skip or loosen existing checks. The "vanished live folder" unit check is load-flaky (logged); rerun once if only it fails and report both. Commit working pieces as you go. You have 40 minutes.
