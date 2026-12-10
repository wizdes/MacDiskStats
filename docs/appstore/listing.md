# FullDiskStats: App Store Connect listing

Paste each field as written. Counts were measured with `wc -c` (bytes; all text is plain ASCII except the bullets in the description). Limits come from Apple's pages "Creating Your Product Page" and "Platform version information" (checked 2026-12-09).

## App Information (App Store Connect → your app → App Information)

| Field | Text | Count / limit |
|---|---|---|
| Name | `FullDiskStats` | 13 / 30 |
| Subtitle | `See what fills your disk` | 24 / 30 |
| Bundle ID | `dev.yili.FullDiskStats` | — |
| SKU | `fulldiskstats-mac` (any unique text; only you see it) | — |
| Primary category | Utilities | — |
| Secondary category | Productivity (recommended; Developer Tools fits less well, since most buyers are not developers) | — |
| Content rights | "Does not contain, show or access third-party content" | — |
| Age rating | Answer **None** or **No** to every question → **4+** | — |
| Copyright | `2026 Yi Li` | — |

## Pricing and Availability

- Price: **Free** (Price Schedule → USD 0.00).
- Availability: **All countries or regions**.
- Leave "Make this app available on Apple Vision Pro / iPhone and iPad" off: this is a Mac-only build.

## Version 1.2.0 (macOS App → 1.2.0 Prepare for Submission)

### Promotional text (142 / 170)
```
Find what fills your disk in one picture. Every file is a box sized by its space, colored by its type. Read-only: it never changes your files.
```

### Keywords (97 / 100)
```
disk,space,storage,usage,analyzer,treemap,size,folder,map,large files,visualizer,drive,free up,du
```
No spaces after commas. No competitor names. "FullDiskStats" is left out because the name is searched already.

### Description (about 1,750 / 4,000)
```
FullDiskStats shows what fills your disk as one picture.

Every file is a box. The bigger the file, the bigger the box. Folders group their boxes, and each file type has its own color. In a few seconds you can see which folders and files take the most space.

WHAT YOU GET
• A map of the whole disk or any folder you choose, drawn with soft shaded boxes.
• A folder list sorted by size, with the share of the disk each one uses.
• A file type list: see how much space videos, apps, disk images or archives take. Click a type to light it up on the map.
• A "Frees" column: how much space would really come back if you deleted a folder. Hard links and APFS clones are counted once, so shared data is not counted twice.
• The 100 largest files in one list.
• Zoom into any folder. Click a box to find it in the list, or a row to find it on the map.
• Reveal in Finder, Copy Path and Quick Look for anything you select.
• A calm scanning view: each top folder appears once, at its final size, as soon as it has been read.
• Light and dark mode.

READ-ONLY BY DESIGN
FullDiskStats only reads file names and sizes. It never moves, changes or deletes anything. When you find something you want to remove, use Reveal in Finder and decide there.

PRIVATE
FullDiskStats makes no network connections. It has no account, no ads and no tracking. Nothing leaves your Mac.

YOU CHOOSE WHAT IT READS
The first time you scan a disk or folder, macOS asks you to confirm it. FullDiskStats remembers that choice, so a later rescan needs no new prompt. Some folders that macOS protects stay unreadable unless you also turn on Full Disk Access; that step is optional, and the map tells you what it could not read.

Requires a Mac with Apple silicon and macOS 15 or later.
```
Check before pasting: every feature named here must be in the build you upload. If the calm scanning view or the Frees column changes before release, edit those lines.

### What's New in This Version (232 / 4,000)
```
First release on the App Store. FullDiskStats maps your disk as boxes sized by space, with a calm scanning view, a file type list, the 100 largest files and a Frees column. It only reads names and sizes; it never changes your files.
```

### URLs
| Field | Suggested URL | Note |
|---|---|---|
| Support URL (required) | `https://yili.dev/projects/fulldiskstats/` | Must be live before you submit. It needs a way to contact you (an email address or form). |
| Marketing URL (optional) | `https://yili.dev/projects/fulldiskstats/` | Same page is fine. |
| Privacy Policy URL (required) | `https://yili.dev/projects/fulldiskstats/privacy` | Text is in privacy.md. Must be live before you submit. |

The pages should say "FullDiskStats", not the website app's older name, and should not link to a direct download of the App Store build. Apple reviewers open these links.

### Screenshots (required, 1 to 10)
- Size: one of 1280 × 800, 1440 × 900, 2560 × 1600 or 2880 × 1800 pixels (16:10). Use 2880 × 1800.
- PNG or JPEG, no transparency (alpha channel).
- The title bar must say FullDiskStats. Show real use: the finished map, the scanning view, the file type list, the 100 largest files, dark mode.
- Do not show other people's names or private file names.

### App Review Information
- Sign-in required: **No**.
- Contact: your name, email and phone (international format, starting with +).
- Notes: paste the text from review-notes.md.

### Build
- Select the build uploaded from `builds/FullDiskStats-1.2.0.pkg` (version 1.2.0, build number from `MDS_BUILD_NUMBER`).
- Export compliance: the Info.plist sets `ITSAppUsesNonExemptEncryption` to false, so App Store Connect should not ask. If it asks, answer that the app uses no encryption.
