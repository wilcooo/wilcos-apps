#!/usr/bin/env bash
#
# Runs one step of an app's .wilco/app.sh: configure_app, test_app or build_app. Used by build.sh.
#
# Usage: step.sh <app.sh> <step> <result file>

set -euo pipefail

# Replaces text in a file, and fails loudly if the text isn't there, e.g. because upstream changed it.
replace() {
  local file=$1
  FROM=$2 TO=$3 perl -0pi -e '$n += s/\Q$ENV{FROM}\E/$ENV{TO}/g; END { exit($n ? 0 : 1) }' "$file" || {
    echo "::error::$file no longer contains: $2"
    return 1
  }
}

# shellcheck source=/dev/null
source "$1"
"$2"

# build_app sets these
if [ "$2" = build_app ]; then
  printf 'APK=%q\nVERSION_NAME=%q\n' "$APK" "$VERSION_NAME" > "$3"
fi
