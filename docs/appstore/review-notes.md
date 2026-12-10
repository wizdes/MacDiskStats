# FullDiskStats: notes for App Review

Paste the block below into App Review Information → Notes (limit 4,000 bytes; this text is about 1,800).

```
FullDiskStats is a read-only disk space viewer. It reads file names and sizes and draws them as a map of boxes. It never modifies, moves or deletes files, and it has no delete or trash feature.

HOW TO TEST (about 2 minutes)
1. Launch the app. A sheet lists the Mac's disks.
2. Select "Macintosh HD" and click Scan.
3. macOS shows an Open panel already pointed at that disk. Click Scan in the panel to confirm read access. This is the standard user-selected file access for sandboxed apps.
4. The scan of a full disk takes about 30 to 70 seconds. Top folders appear on the map one by one, then the full map appears.
5. Click boxes or rows; try View > 100 Largest Files, Reveal in Finder, Copy Path and Quick Look (Space).
For a faster test, use File > Choose Folder… and pick any small folder, such as Downloads.

WHY THE ENTITLEMENTS
- com.apple.security.files.user-selected.read-only: the user picks the disk or folder to scan in the Open panel; the app only reads it.
- com.apple.security.files.bookmarks.app-scope: the app keeps a read-only security-scoped bookmark for each disk or folder the user picked, so File > Rescan and the start sheet can rescan it later without asking again.
No other entitlements and no temporary exceptions.

FULL DISK ACCESS IS OPTIONAL
Some folders that macOS protects (for example Mail or other apps' data) stay unreadable. The app lists them as unreadable and shows a small banner with a button that opens System Settings > Privacy & Security > Full Disk Access. The app works fully without it; the banner can be closed. Full Disk Access only widens what the app can read inside the disk or folder the user chose. During a whole-disk scan macOS may ask once whether FullDiskStats may access data from other apps or the Desktop, Documents or Downloads folders; answering Don't Allow only leaves those folders unread.

PRIVACY
No network connections, no account, no sign-in, no purchases, no ads, no analytics. Nothing leaves the Mac. Scan results are kept in memory only.

REQUIREMENTS
Apple silicon (arm64) only, macOS 15 or later.
```

Before pasting, check that each step still matches the build you upload (button names, menu names, the banner). Change the text if the build differs.
