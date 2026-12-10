#!/bin/zsh
# Packs a store build into an installer package for App Store Connect.
#   scripts/make-store-pkg.sh APP OUT.pkg
# Environment: MDS_STORE_INSTALLER_ID ("Mac Installer Distribution" identity).
# Does not upload. Prints the upload command to run later.
set -euo pipefail

app="${1:-}"
out="${2:-}"
if [[ -z "$app" || -z "$out" || ! -d "$app" ]]; then
  echo 'usage: scripts/make-store-pkg.sh APP OUT.pkg' >&2
  exit 2
fi
id="${MDS_STORE_INSTALLER_ID:-}"
if [[ -z "$id" ]]; then
  echo 'MDS_STORE_INSTALLER_ID is not set. Set it to the "Mac Installer Distribution" certificate name, for example "3rd Party Mac Developer Installer: Name (TEAMID)".' >&2
  exit 2
fi
identities="$(security find-identity -v)"
if [[ "$identities" != *"$id"* ]]; then
  echo "the \"Mac Installer Distribution\" certificate '$id' is not listed by security find-identity -v. Install it, then retry." >&2
  exit 2
fi
# The product requirements keep the arm64-only, macOS 15 app off other Macs (ITMS-90869).
requirements="$(cd "$(dirname "$0")/.." && pwd)/Resources/store-requirements.plist"
mkdir -p "$(dirname "$out")"
productbuild --product "$requirements" --component "$app" /Applications --sign "$id" "$out"
echo "PASS: built $out"
echo 'Not uploaded. To upload later, run:'
echo "xcrun altool --validate-app -f $out -t macos --apiKey <KEY_ID> --apiIssuer <ISSUER_ID>"
echo "xcrun altool --upload-package $out -t macos --apiKey <KEY_ID> --apiIssuer <ISSUER_ID> --apple-id <APP_APPLE_ID> --bundle-id dev.yili.FullDiskStats --bundle-short-version-string <VERSION> --bundle-version <BUILD_NUMBER>"
