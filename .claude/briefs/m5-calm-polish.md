TASK: m5-calm-polish
CHECK: scripts/build.sh debug && Tests/test-start.sh && build/checks | tail -3
FILES: Sources/MacDiskStatsApp/Main.swift, Sources/MacDiskStatsApp/MapView.swift, Sources/MacDiskStatsApp/Tokens.swift, Sources/DiskCore/Scanner.swift (item 6 only)
COVERS: Calm scanning view | Tests/test-start.sh

Goal: make the live scanning view match the picked mockup. Compare build/shots/scanning-light.png and scanning-dark.png (Read them; regenerate with the screenshot script below after your change) against docs/design/scan-view/page/img/A2.jpg and F2.jpg. Fix exactly these:
1. Stripe text: title on top (semibold 15 pt), detail below (13 pt); colors are dark ink on the light stripe in light mode (Tokens: label color / secondaryLabelColor equivalents), light ink in dark mode — never white on light grey. Text must pass 4.5:1 contrast on the stripe base color in both modes.
2. "Smaller folders · <size>" label: readable in both modes — white with shadow only when drawn over a colored column image; if the small column has no image yet, use the stripe ink colors.
3. Size column for unfinished rows: "<size> so far" must not truncate at the default column width: drop the spinner for rows that show "so far" (or put the spinner in the Name cell trailing edge) and format as "74.9 MB so far"; if it still does not fit, show just "<size>…" in the muted color with a tooltip "Still reading".
4. Type list during step 1 counts finished folders only (sum their type totals), so its order and % are stable and correct between finishes; it re-sorts when a folder finishes.
Then run the screenshot script: `/private/tmp/claude-501/s/976660564492/scratchpad/shots/make.sh` (it builds debug with the store name and writes build/shots/*.png); Read the new scanning-light.png and scanning-dark.png and confirm each of 1-4 by eye; describe what you saw in the commit message.
Do not change, skip or loosen tests. Commit before you stop. 40 minutes.

Also (left from m5-live-speed; see docs/audit/findings.md speed section), after 1-4:
5. P11: set the path bar URL and call types.reloadData only when their inputs changed (compare the last values).
6. P4/P9: free consumed job path strings in the per-folder FIFOs (Scanner.swift: pop by moving the head and periodically dropping the consumed prefix); confirm no folderTree job starts after publishTree(final: false). (Scanner.swift is allowed for this item only.)
7. P12: add an e2e check in the --e2e script: on a fixture folder with 2,000 top-level subfolders (create it in the e2e fixture setup inside Main.swift's e2e code if test-all.sh doesn't make one — do not edit test-all.sh), worst live apply < 50 ms in debug. Name: "bug: live apply stays under budget on wide folders". Prove it fails on the old behavior by temporarily reverting the zoom-0 snapshot change, then restore.
8. Leftovers: (a) R6/X4 empty state: no tree and no scan → centered "No scan yet" + "Scan a Disk…" button in the map area calling showStart; hidden when a scan starts; (b) "Files here" column for the root's direct files once over 4% of the denominator; (c) e2e checks: Frees shows "–" before step 2 finishes; Esc with Top 100 key does not cancel a scan; "Rescan Folder" menu item absent; empty state visible after cancelling the start sheet with no tree. Write each e2e check first and see it fail where possible.
FILES for 5-8 add: Sources/DiskCore/Scanner.swift (item 6 only).
