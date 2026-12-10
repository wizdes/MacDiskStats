TASK: m5-windows-menus
CHECK: scripts/build.sh debug && Tests/test-start.sh
FILES: Sources/MacDiskStatsApp/Main.swift (only: applicationDidFinishLaunching window setup, the keyDown monitor, buildMenu, showStart/sheet rows, Top 100 window code, refreshAppearance, table cell colors, banner close button, menu validation, chooseFolder guard), Sources/MacDiskStatsApp/Top100Window.swift (new, optional), Sources/MacDiskStatsApp/Tokens.swift, Sources/MacDiskStatsApp/MapView.swift (accessibility only: role and label)
COVERS: Bug fixes | Tests/test-start.sh

Goal: fix these audit findings from docs/audit/findings.md: U1-U13, X6, X7, X9, R8c, and the X10 items "Space doesn't close Quick Look", "⌘Space shortcut", "Top 100 isReleasedWhenClosed". Read each row there, then the code at the lines given.

Fix by finding (keep each small):
- U1: `isReleasedWhenClosed = false` on the main window and the Top 100 window. Reuse ONE Top 100 window (show and refresh it on ⌘L instead of making a new one) — this also fixes U7/X7's blank old windows. Center it on first show. Add `applicationShouldHandleReopen` to bring the main window back; keep `applicationShouldTerminateAfterLastWindowClosed` true only for the main window (if the main window closes while Top 100 is open, the app should quit or close Top 100 too — pick quit and say so).
- U2: the start sheet's document view must show row 0 at the top: use a flipped document view (isFlipped true) or scroll row 0 visible after beginSheet. Also the selected row must scroll into view on arrow keys (already done by moveVolumeSelection; keep it).
- U3: the Space handler acts only when the main window is key, no sheet is attached, and focus is not in a text field; it toggles Quick Look (close if QLPreviewPanel is visible).
- U4/X6/R8c: app menu: About FullDiskStats (orderFrontStandardAboutPanel), separator, Hide ⌘H, Hide Others ⌥⌘H, Show All, separator, Quit. File: add Close ⌘W (performClose). Edit menu with Copy (⌘C goes to Copy Path as today; keep it working) and Select All only if trivially supported — otherwise just Copy. Window menu: Minimize ⌘M, Zoom, Bring All to Front; set NSApp.windowsMenu. Help menu: one item "FullDiskStats Help" that opens nothing harmful — if there is no help, omit the Help menu (say so in the commit).
- U5: selected-row text uses NSColor.labelColor / secondaryLabelColor (dynamic) instead of fixed grays where cells are drawn; check Tokens.swift:116 and Main.swift:1067.
- U6: do not makeKeyAndOrderFront the main window when a Top 100 row is selected.
- U8: refreshAppearance reloads the Top 100 table; the open start sheet updates its colors (or uses dynamic system colors).
- U9: Quick Look menu item shows plain Space: keyEquivalentModifierMask = [].
- U10: implement validateMenuItem: Reveal/Copy Path/Quick Look need a selection; Rescan needs a rootPath and !isScanning; Cancel Scan needs isScanning; zoom items need a tree; 100 Largest Files needs a tree.
- U11: banner close button setAccessibilityLabel("Close"); sheet rows report selected state (setAccessibilityValue or a radio role); MapView: setAccessibilityRole(.image) and a label "Disk map" plus the hovered/selected item name if easy.
- U12/X9: the Frees tooltip goes on that column only (NSTableColumn.headerToolTip) and says "Space you would get back if you deleted this and emptied the Trash. Local snapshots can keep it longer."
- U13: chooseFolder returns early if window.attachedSheet != nil. minSize accounts for Tokens.bannerHeight so the map keeps minMapHeight.
Do not touch startScan, requestAccess, cancelScan, refreshLive, showLiveMap, publishTree or the status-bar layout (another task, m3-live-wiring, edits those now). Do not change or loosen any test; the e2e at Main.swift ~1477 reads `window` after close() — with isReleasedWhenClosed false that becomes safe; do not edit the test.
Commit before you stop.
