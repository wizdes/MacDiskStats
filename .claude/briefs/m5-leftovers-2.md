TASK: m5-leftovers-2
CHECK: scripts/build.sh debug && Tests/test-start.sh && build/checks | tail -3
FILES: Sources/MacDiskStatsApp/Main.swift, Sources/MacDiskStatsApp/MapView.swift, Tests/test-start.sh (add new check names to its list only), Sources/DiskCore/Scanner.swift (per-folder FIFO code only)
COVERS: Bug fixes | Tests/test-start.sh

Goal: finish what m5-leftovers left (that task did only the empty state, 47cf48e). Items, in order, commit after each; details in .claude/briefs/m5-calm-polish.md items 5-8:
1. Item 8c e2e checks in Main.swift's --e2e script, each added to Tests/test-start.sh's name list if that script runs them (look at how it lists names): (a) "Frees shows – before step 2 finishes" — the previous builder saw 21 failures on a small fixture when it tried this; find out why before writing the check (read sharedFilesChecked and the Frees cell code; maybe the check ran after step 2 already finished on a tiny fixture — then check during step 2 via the existing phase-two hooks); if you find a real product bug, fix it and say so. (b) Esc with the Top 100 window key does not cancel a scan. (c) The "Rescan Folder" menu item is absent. Also re-add the four empty-state check names to Tests/test-start.sh that the previous builder had to revert.
2. Item 8b: "Files here" column for the root's direct files once over 4% of the denominator.
3. Item 7: wide-folder apply budget e2e check (2,000 top folders, worst live apply < 50 ms in debug), proven to fail on the old behavior.
4. Item 5: path bar URL and types.reloadData only when inputs change.
5. Item 6: free consumed FIFO path strings (Scanner.swift FIFO code only).
Do not change or loosen existing checks. The unit check "vanished live folder" fails often because its 1 ms poll misses the moment (known, root-caused, logged); report its runs, don't fix it. 40 minutes.
