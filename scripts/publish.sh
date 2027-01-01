#!/usr/bin/env bash
#
# Signs the APK that build.sh made and publishes it as a release in the app's repository.
#
# Usage: publish.sh <app> <custom commit> <upstream commit> <directory with the output of build.sh>
#
# Needs KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS and GH_TOKEN (may create releases in the app's repository).
# This is the only script that gets secrets, so it must never run code from an app: it only reads the files.

set -euo pipefail

APP=$1
CUSTOM_COMMIT=$2
UPSTREAM_COMMIT=$3
IN=$4

SCRIPTS=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=/dev/null
source "$SCRIPTS/../apps/$APP.env"

for name in KEYSTORE_BASE64 KEYSTORE_PASSWORD KEY_ALIAS GH_TOKEN; do
  [ -n "${!name:-}" ] || { echo "::error::$name is empty. See 'The secrets' in README.md."; exit 1; }
done
export KEYSTORE_PASSWORD GH_TOKEN

VERSION_NAME=$(cat "$IN/version")
[[ "$VERSION_NAME" =~ ^[A-Za-z0-9._+-]+$ ]] || { echo "::error::Strange version name"; exit 1; }

TOOLS=$(find "$ANDROID_HOME/build-tools" -name apksigner | sort -V | tail -n 1 | xargs dirname)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

BADGING=$("$TOOLS/aapt2" dump badging "$IN/app.apk")
head -n 1 <<< "$BADGING"
grep -q "^package: name='$APPLICATION_ID'" <<< "$BADGING" || { echo "::error::The APK isn't $APPLICATION_ID"; exit 1; }
grep -qF "application-label:'$APP_NAME'" <<< "$BADGING" || { echo "::error::The app isn't called $APP_NAME"; exit 1; }

base64 --decode <<< "$KEYSTORE_BASE64" > "$WORK/key"
APK="$WORK/wilcos-$APP-$VERSION_NAME.apk"
"$TOOLS/zipalign" -P 16 -f 4 "$IN/app.apk" "$WORK/aligned.apk"
"$TOOLS/apksigner" sign --ks "$WORK/key" --ks-key-alias "$KEY_ALIAS" \
  --ks-pass env:KEYSTORE_PASSWORD --key-pass env:KEYSTORE_PASSWORD --out "$APK" "$WORK/aligned.apk"

# The fingerprint (not secret) of Wilco's key. With any other key, phones would refuse every later update.
EXPECTED=${EXPECTED_CERTIFICATE:-93da7bc4711dbbd287294f6d8c45341a33e020ee1e311bb33d3a8ba7a8ee4a5f}
"$TOOLS/apksigner" verify --print-certs "$APK" | grep -q "certificate SHA-256 digest: $EXPECTED" ||
  { echo "::error::Signed with a different key than Wilco's other apps. Check the WILCO_KEY* secrets."; exit 1; }

{
  echo "Original: [$UPSTREAM_REPO@${UPSTREAM_COMMIT:0:10}](https://github.com/$UPSTREAM_REPO/commit/$UPSTREAM_COMMIT)"
  echo
  if [ -s "$IN/report.tsv" ]; then
    echo "**Wilco's features**"
    echo
    "$SCRIPTS/summary.sh" "$IN/report.tsv" "$(cat "$IN/level")" || true
  else
    echo "No custom features yet."
  fi
} > "$WORK/notes.md"

[ "${DRY_RUN:-false}" = true ] && { ls -l "$APK"; cat "$WORK/notes.md"; exit 0; }
gh release create "v$VERSION_NAME-${UPSTREAM_COMMIT:0:10}-${CUSTOM_COMMIT:0:10}" "$APK" --repo "$REPO" \
  --target "$CUSTOM_COMMIT" --latest --title "$APP_NAME $VERSION_NAME" --notes-file "$WORK/notes.md"
