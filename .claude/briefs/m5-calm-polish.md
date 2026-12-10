TASK: m5-calm-polish
CHECK: scripts/build.sh debug && Tests/test-start.sh
FILES: Sources/MacDiskStatsApp/Main.swift, Sources/MacDiskStatsApp/MapView.swift, Sources/MacDiskStatsApp/Tokens.swift
COVERS: Calm scanning view | Tests/test-start.sh

Goal: make the live scanning view match the picked mockup. Compare build/shots/scanning-light.png and scanning-dark.png (Read them; regenerate with the screenshot script below after your change) against docs/design/scan-view/page/img/A2.jpg and F2.jpg. Fix exactly these:
1. Stripe text: title on top (semibold 15 pt), detail below (13 pt); colors are dark ink on the light stripe in light mode (Tokens: label color / secondaryLabelColor equivalents), light ink in dark mode — never white on light grey. Text must pass 4.5:1 contrast on the stripe base color in both modes.
2. "Smaller folders · <size>" label: readable in both modes — white with shadow only when drawn over a colored column image; if the small column has no image yet, use the stripe ink colors.
3. Size column for unfinished rows: "<size> so far" must not truncate at the default column width: drop the spinner for rows that show "so far" (or put the spinner in the Name cell trailing edge) and format as "74.9 MB so far"; if it still does not fit, show just "<size>…" in the muted color with a tooltip "Still reading".
4. Type list during step 1 counts finished folders only (sum their type totals), so its order and % are stable and correct between finishes; it re-sorts when a folder finishes.
Then run the screenshot script: `/private/tmp/claude-501/s/976660564492/scratchpad/shots/make.sh` (it builds debug with the store name and writes build/shots/*.png); Read the new scanning-light.png and scanning-dark.png and confirm each of 1-4 by eye; describe what you saw in the commit message.
Do not change, skip or loosen tests. Commit before you stop. 40 minutes.
