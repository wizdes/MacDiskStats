# FullDiskStats: what you do to submit

Only you can do these steps: they need your Apple Developer account, your keychain and App Store Connect. Do them in this order. The team id below, `8Q5V8XK85Y`, comes from your existing "Developer ID Application: Yi Li (8Q5V8XK85Y)" certificate. Check this matches your team in developer.apple.com → Membership details.

## 1. Reserve the bundle id
1. Open developer.apple.com → Account → Certificates, IDs & Profiles → Identifiers → **+**.
2. Choose **App IDs** → **App** → Continue.
3. Platform: macOS. Description: `FullDiskStats`. Bundle ID: **Explicit**, `dev.yili.FullDiskStats`.
4. Capabilities: leave all off. App Sandbox is set by the app's entitlements file, not here.
5. Register.

## 2. Create the app record (this reserves the name)
1. appstoreconnect.apple.com → Apps → **+** → New App.
2. Platform: **macOS**. Name: `FullDiskStats`. Primary language: English (U.S.). Bundle ID: `dev.yili.FullDiskStats`. SKU: `fulldiskstats-mac`. User access: Full Access.
3. If the name is taken, App Store Connect says so here. Pick another name, then tell the next session. The app's own name (`CFBundleDisplayName` in `scripts/build.sh`) must match.

## 3. Make two certificates
Easiest way: Xcode → Settings → Accounts → select your team → **Manage Certificates…** → **+**:
1. **Apple Distribution**.
2. **Mac Installer Distribution**.

Other way: developer.apple.com → Certificates → **+**, upload a certificate request made in Keychain Access (Certificate Assistant → Request a Certificate From a Certificate Authority → Saved to disk), then double-click the downloaded `.cer` file.

Check both are installed:
```
security find-identity -v -p codesigning     # shows "Apple Distribution: Yi Li (8Q5V8XK85Y)"
security find-identity -v                    # also shows the installer identity
```
The installer identity often shows as **"3rd Party Mac Developer Installer: Yi Li (8Q5V8XK85Y)"** even though the portal calls it "Mac Installer Distribution". Use the exact text `security find-identity -v` prints.

## 4. Make the provisioning profile
1. developer.apple.com → Profiles → **+** → Distribution → **Mac App Store Connect** → Continue.
2. App ID: `dev.yili.FullDiskStats`. Certificate: the Apple Distribution one from step 3.
3. Name: `FullDiskStats App Store`. Generate, then Download.
4. Keep the file somewhere you can name in a command, for example `~/keys/FullDiskStats_App_Store.provisionprofile`. Write its path into commands, never its contents.

## 5. Make an App Store Connect API key (for the upload)
1. App Store Connect → Users and Access → **Integrations** → App Store Connect API → Team Keys → **+**.
2. Name `FullDiskStats upload`, access **Developer** (enough to upload builds).
3. Download the `AuthKey_<KEY_ID>.p8` file. Apple lets you download it once.
4. Put it in `~/keys/` and note the Key ID and the Issuer ID shown on that page. Store their names in your notes; never paste the key file's contents anywhere.

You can skip this step and upload with the Transporter app instead (step 7, option B).

## 6. Build, check and package
From `~/work/Projects/MacDiskStats` on the release commit:
```
MDS_TEAM_ID=8Q5V8XK85Y \
MDS_STORE_SIGN_ID="Apple Distribution: Yi Li (8Q5V8XK85Y)" \
MDS_STORE_PROFILE=~/keys/FullDiskStats_App_Store.provisionprofile \
MDS_BUILD_NUMBER=1 \
scripts/build.sh store

scripts/check-store-build.sh build/store/FullDiskStats.app

MDS_STORE_INSTALLER_ID="3rd Party Mac Developer Installer: Yi Li (8Q5V8XK85Y)" \
scripts/make-store-pkg.sh build/store/FullDiskStats.app builds/FullDiskStats-1.2.0.pkg
```
- `build.sh store` stops with a clear message if `MDS_TEAM_ID` or the profile is missing.
- `check-store-build.sh` must end with 0 failed. On an Apple Distribution build it skips the launch test, because such a build may not open on your Mac. To try the app itself, run `scripts/build.sh store` once without `MDS_STORE_SIGN_ID` and open that copy, or install the build from TestFlight.
- Each later upload needs a higher `MDS_BUILD_NUMBER` (2, 3, …). The version stays `1.2.0` until you change it in `scripts/build.sh`.

## 7. Validate and upload
**Option A, command line** (Key ID and Issuer ID from step 5; the tool looks for the `.p8` file in `API_PRIVATE_KEYS_DIR`):
```
export API_PRIVATE_KEYS_DIR=~/keys
xcrun altool --validate-app -f builds/FullDiskStats-1.2.0.pkg -t macos --apiKey <KEY_ID> --apiIssuer <ISSUER_ID>
xcrun altool --upload-package builds/FullDiskStats-1.2.0.pkg -t macos \
  --apiKey <KEY_ID> --apiIssuer <ISSUER_ID> \
  --apple-id <APP_APPLE_ID> --bundle-id dev.yili.FullDiskStats \
  --bundle-short-version-string 1.2.0 --bundle-version 1
```
`<APP_APPLE_ID>` is the number in App Store Connect → your app → App Information → General → Apple ID. Apple's altool help lists `--apple-id`, `--bundle-id` and the two version options as required for `--upload-package`.

**Option B, Transporter app** (free on the Mac App Store): sign in, drag `builds/FullDiskStats-1.2.0.pkg` in, click **Deliver**. It validates first.

After upload, the build shows in App Store Connect → your app → TestFlight → macOS after processing (often 10 to 30 minutes). You get an email if Apple finds a problem (an "ITMS-" error code).

## 8. Optional: test it through TestFlight first
App Store Connect → TestFlight → add yourself as an internal tester → install the TestFlight app from the Mac App Store → install FullDiskStats from there. This is the real sandboxed store build. Check the first-scan Open panel, a rescan after quitting, and a scan of an external drive.

## 9. Fill in the version and submit
1. App Store Connect → your app → macOS App → **1.2.0**.
2. Paste every field from `listing.md`: promotional text, description, keywords, support and marketing URLs, What's New.
3. Screenshots: 1 to 10 images, each 2880 × 1800 (or 2560 × 1600, 1440 × 900, 1280 × 800), PNG or JPEG without transparency, showing "FullDiskStats" in the title bar.
4. App Information: subtitle, categories, content rights, age rating (all None → 4+), privacy policy URL.
5. App Privacy: "Data Not Collected" (see `privacy.md`). Publish.
6. Pricing and Availability: Free, all countries.
7. Build: click **+** next to Build and pick the uploaded build.
8. App Review Information: sign-in not required; your contact details; paste `review-notes.md` into Notes.
9. Version release: "Manually release this version" lets you choose the day.
10. Click **Add for Review**, then **Submit for Review**.

Before step 9 these must be live: the support URL and the privacy policy URL.

## 10. During and after review
- Review often takes 1 to 3 days for a first app; it can be faster or slower.
- If Apple rejects it, the reason and guideline number appear in App Store Connect → App Review (the message thread, formerly called Resolution Center). Reply there. If they misunderstood, explain with steps. If the build must change, fix it, raise `MDS_BUILD_NUMBER`, upload, select the new build and resubmit.
- The most likely questions: why the app asks for disk access (answer: it reads names and sizes only, user-selected, read-only), and what Full Disk Access is for (optional, never required).
