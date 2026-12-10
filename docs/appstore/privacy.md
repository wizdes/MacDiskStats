# FullDiskStats: privacy answers and policy

## App Privacy (App Store Connect → your app → App Privacy)
1. "Do you or your third-party partners collect data from this app?" → **No, we do not collect data from this app.**
2. The label then shows **Data Not Collected**. Publish it.

This matches the app: it has no network code, no analytics, no crash reporter of its own, no account and no purchases. The privacy manifest in the app (`Resources/PrivacyInfo.xcprivacy`) also says it tracks nothing and collects nothing.

## Export compliance
The app uses no encryption. `ITSAppUsesNonExemptEncryption` is `false` in the store Info.plist (`scripts/build.sh`), so no export documents are needed.

## Privacy policy text
Host this at `https://yili.dev/projects/fulldiskstats/privacy` (or any URL you own). It must be live before you submit, and the URL goes in App Information → Privacy Policy URL.

```
FullDiskStats Privacy Policy
Last updated: December 9, 2026

FullDiskStats does not collect, store or share any personal data.

What the app reads
FullDiskStats reads the names and sizes of files and folders on disks and folders you choose, so it can show how your storage is used. It only reads; it never changes, moves, uploads or deletes your files.

What stays on your Mac
Scan results live only in the app's memory while it runs and are gone when you quit. The app saves one thing: a list of the disks and folders you allowed it to read, so it can rescan them without asking again. That list stays on your Mac, inside the app's own sandbox.

No network
FullDiskStats makes no network connections. It has no account, no ads, no analytics and no tracking.

Crash reports
If you choose to share crash reports with developers in macOS settings, Apple may send FullDiskStats crash reports to the developer. These do not include your files.

Contact
Questions: <your support email>
```
Replace `<your support email>` before you publish.
