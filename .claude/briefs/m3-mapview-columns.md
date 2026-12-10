TASK: m3-mapview-columns
CHECK: scripts/build.sh debug
FILES: Sources/MacDiskStatsApp/MapView.swift, Sources/MacDiskStatsApp/Tokens.swift
COVERS: Calm scanning view | -

Goal: MapView can draw the calm scanning map (concept A): fixed columns with each finished folder's real treemap image, a striped "still to read" block with two centered lines, and labels; plus a one-time crossfade to the final map. Look at docs/design/scan-view/page/img/A1.jpg, A2.jpg and F2.jpg (Read them) — match their look. Read docs/contract.md "M3 ... App" for the exact `showColumns(...)` and `crossfadeToFinal()` signatures.

Dependency: `ScanColumnLayout`/`ScanColumn` live in DiskCore (task m3-column-layout, running in parallel). To compile now, add a TEMPORARY copy of exactly the contract's three types in a new file Sources/MacDiskStatsApp/ScanColumnsStub.swift but do NOT commit it (leave it untracked); your committed MapView code must only use the contract API, so it compiles once the real DiskCore file merges.

Details:
- Use CALayers like showPreview does (sublayers of previewLayer or a new columnsLayer above imageLayer). Each column: a CALayer with contents = the given CGImage (contentsGravity .resize), frame from the layout (x,width in points; full height), a 1 pt gap; a label "Name · 48.0 GB" in Tokens.statusFont-size semibold white with a soft shadow, top-left when the column is >= 120 pt wide, else rotated 90° along the bottom-left (like the mockup's "private · 22.0 GB"). Small column: same, label from smallLabel. Stripe: neutral fill Tokens.liveStripeBase(dark) with 45° stripes Tokens.liveStripeLine(dark) (draw once into a pattern image, or a CAReplicatorLayer; no animation), title in semibold 15 pt, detail in 13 pt muted, centered; hide text if the stripe is narrower than 140 pt.
- Hit testing: previewBoxes gets one entry per big column (rect, folder id) so hover/click/selection keep working during the scan; the small column maps to its first id.
- No implicit animations: wrap in CATransaction.setDisableActions(true). Never animate widths.
- crossfadeToFinal(): sets a flag so the next show(_:width:height:) adds a 0.25 s CATransition fade on imageLayer and removes the column layers in the same transaction; skip the fade when NSWorkspace.shared.accessibilityDisplayShouldReduceMotion.
- Tokens: add liveStripeBase/liveStripeLine colors for light and dark (mockup grey #E4E4E9 with lines #D8D8DE in light; pick matching dark values from Tokens' existing dark map background), stripe line width 6 pt spacing 14 pt, label font sizes. Keep existing tokens.
- Keep showPreview working (Main.swift still calls it until a later task switches over).
Neighbours: m3-scan-order (Scanner.swift), m3-column-layout (DiskCore/ScanColumns.swift). Main.swift is off limits.
Commit before you stop (MapView.swift and Tokens.swift only).
