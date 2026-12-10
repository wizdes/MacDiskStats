GOAL: Ship MacDiskStats to the Mac App Store as "FullDiskStats": a calm scanning view, a sandbox that App Review accepts, a deep bug audit with fixes, and ready-to-paste store notes.

# Plan: App Store release (branch build/app-store)

## User decisions (2026-12-09)
- App Store build gets disk access by "pick a folder": the Open panel plus a saved security-scoped bookmark. No temporary-exception entitlement in the store build. The website DMG keeps today's read-all-of-/ behavior.
- Store name: FullDiskStats. Free. The free website DMG stays.
- The new scanning view: 3 to 4 rendered mockups, the user picks, then I build it.

## Map
docs/map.json (new): DiskCore (scanner, tree, treemap), MacDiskStatsApp (window, map view, start sheet), Tools, Tests, scripts (build, dmg, store package).

## Milestones
M1 Scan view mockups | TRY: open the page, compare the 4 concepts, pick one | SHOW: Artifact page with rendered mockups and critiques | NOT: no app code | BUDGET: 45
M2 Store build with folder access | TRY: run scripts/build.sh store, open the app, pick your home folder, scan, quit, reopen and rescan without a new prompt | SHOW: build/store/FullDiskStats.app + screenshots | NOT: upload to Apple (needs your certificates) | BUDGET: 90
M3 Calm scanning view | TRY: scan / and watch: boxes do not jump; scan a small folder; cancel with Esc | SHOW: before/after screenshots and a short frame strip | NOT: new features beyond the pick | BUDGET: 90
M4 Bug audit | TRY: read the findings page, ranked by severity | SHOW: Artifact page with each reviewer's findings, deduplicated | NOT: fixes (M5) | BUDGET: 45
M5 Fix and re-audit | TRY: retry the top 5 findings' steps; each now works | SHOW: fixes page, re-audit results, full suite count | NOT: cosmetic nits the re-audit ranks low go to follow-ups | BUDGET: 120
M6 Store notes and package | TRY: open the notes page; copy each field into App Store Connect; run the upload command once your certificates exist | SHOW: notes page, 2880x1800 screenshots, store package script dry run | NOT: the actual upload and submit (needs your Apple account) | BUDGET: 60

## Audit lenses (M4), all at once, each a fresh adversarial reviewer
1. UI: layout, clipping, dark mode, sizes, focus rings, VoiceOver labels.
2. User experience: first run, wording, empty and error states, the folder-pick flow, what a new user sees.
3. Corner cases: odd file names, symlinks, permissions, huge and tiny folders, removable and network volumes, files changing during a scan, cancel and rescan races.
4. App Review compliance: sandbox, entitlements, privacy manifest, guideline 2.x/4.x/5.x risks, Info.plist, crash on launch with no access.
5. Performance and memory: big scans, stalls on the main thread, memory peaks.

## Not in this version
- Deleting files (read-only stays).
- Saved scan cache.
- Intel build (arm64 only, as today) unless the compliance review says the store needs it.
- The upload, pricing and "Submit for Review" clicks: you do these in App Store Connect.

## What only you can do (listed in M6 notes)
1. Create "Apple Distribution" and "Mac Installer Distribution" certificates in your developer account.
2. Create the app record "FullDiskStats" with bundle id dev.yili.FullDiskStats.
3. Make a privacy policy URL live (I write the text; it can go on yili.dev).
