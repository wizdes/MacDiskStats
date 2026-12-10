TASK: m3-column-layout
CHECK: scripts/build.sh debug && build/checks | tail -5
FILES: Sources/DiskCore/ScanColumns.swift (new), Tests/checks/ScanColumnsChecks.swift (new), Tests/checks/main.swift (one call line only)
COVERS: Calm scanning view | -

Goal: a pure function that places finished top folders as fixed columns on a known total, for the calm scanning map. Read docs/contract.md "M3 ... DiskCore" and implement `ScanColumns`, `ScanColumnLayout`, `ScanColumn` exactly as written there (public, Sendable, DiskCore module, Foundation only).

Rules (from the contract): big folders (bytes/denominator >= smallFraction) one column each, left to right in input order, width = width*bytes/denominator, separated by `gap`; small folders share one `small` column pinned to the right edge (its width = their summed share); `stripe` is the space between the last big column and the small column. If the finished bytes exceed the denominator, scale everything to fit and stripe width 0. denominator <= 0 → no columns, stripe is the full width. Deterministic. Adding a new finished folder never changes x or width of earlier big columns (as long as the total fits) — that is the whole point; test it.

Tests in Tests/checks/ScanColumnsChecks.swift, one call from Tests/checks/main.swift (copy how runExtendedChecks is called; another task adds a similar line, keep yours separate): empty input; one folder 25% → x 0 width 25% of width; adding a second folder keeps the first column's x and width identical; small folders go to the right edge and sum correctly; overflow scales to fit and stripe 0; denominator 0; gap applied between columns; widths never negative.
Neighbours: m3-scan-order edits Scanner.swift and adds ScanOrderChecks.swift; m3-mapview-columns edits MapView.swift/Tokens.swift. Do not touch them or Main.swift.
Commit before you stop.
