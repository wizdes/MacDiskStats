TASK: m5-leftovers
CHECK: scripts/build.sh debug && Tests/test-start.sh && build/checks | tail -3
FILES: Sources/MacDiskStatsApp/Main.swift, Sources/MacDiskStatsApp/MapView.swift, Sources/DiskCore/Scanner.swift (per-folder FIFO code only, item 6)
COVERS: Bug fixes | Tests/test-start.sh

Goal: do items 5 to 8 of .claude/briefs/m5-calm-polish.md (items 1-4 are done in 091c425). Read that brief and docs/audit/findings.md rows P4, P9, P11, P12, R6, X4. Order: 8 (empty state, Files here, e2e checks) first, then 7 (wide-folder budget e2e), then 5, then 6. Write each e2e check first and see it fail where possible. Another builder edits Scanner.swift step 2 and size reading now; touch only the per-folder FIFO queue code. Do not change or loosen existing tests; the vanished live folder unit check is flaky, report its runs. Commit after each item. 40 minutes.
