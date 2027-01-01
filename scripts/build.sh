#!/usr/bin/env bash
#
# Builds one app, unsigned: applies its features onto upstream, configures it, runs its tests and builds the APK. If
# that fails with all features, it's retried with only the basic features.
#
# Usage: build.sh <app> <custom commit> <upstream commit> <output directory>
#
# Run it inside a clone of the app's repository that contains both commits. It checks out other commits, so don't run
# it in a clone with uncommitted work. The app's own steps come from .wilco/app.sh in the custom commit.
#
# Writes to the output directory: app.apk, version (the version name), level, report.tsv and commits.md.

set -euo pipefail

APP=$1
CUSTOM_COMMIT=$2
UPSTREAM_COMMIT=$3
OUT=$4

SCRIPTS=$(cd "$(dirname "$0")" && pwd)
set -a
# shellcheck source=/dev/null
source "$SCRIPTS/../apps/$APP.env"
set +a

mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
WORK=$(mktemp -d)

# The custom commits aren't checked out during the build, so take the app's build steps out of them first.
git archive "$CUSTOM_COMMIT" .wilco | tar -x -C "$WORK"

# For app.sh. The version code always increases, so the app can be updated in place.
export STAMP VERSION_CODE CACHE_DIR
STAMP=$(date -u +%Y%m%d%H)
VERSION_CODE=$(date -u +%y%m%d%H)
CACHE_DIR=${CACHE_DIR:-$HOME/.cache/wilco/$APP}
mkdir -p "$CACHE_DIR"

# Runs a step of app.sh in its own shell, so that the step stops at the first command that fails.
run() {
  echo "::group::$1"
  local status=0
  "$SCRIPTS/step.sh" "$WORK/.wilco/app.sh" "$1" "$WORK/result" || status=$?
  echo "::endgroup::"
  return $status
}

applied_features() {
  awk -F '\t' '$2 == "applied" { print $1 }' "$1" | tr '\n' ' '
}

previous=""
for level in all basic; do
  report="$WORK/$level.tsv"
  echo "::group::Apply $level features"
  "$SCRIPTS/apply-features.sh" "$WORK/.wilco/features.txt" "$CUSTOM_COMMIT" "$UPSTREAM_COMMIT" "$level" "$report"
  echo "::endgroup::"
  cp "$report" "$OUT/report.tsv"
  echo "$level" > "$OUT/level"

  if [ -n "$previous" ] && [ "$(applied_features "$report")" = "$(applied_features "$previous")" ]; then
    break
  fi
  previous=$report

  git log --reverse --format='- %s' "$UPSTREAM_COMMIT..HEAD" > "$OUT/commits.md"
  if run configure_app && run test_app && run build_app; then
    # shellcheck source=/dev/null
    source "$WORK/result"
    cp "$APK" "$OUT/app.apk"
    echo "$VERSION_NAME" > "$OUT/version"
    echo "Built $APP_NAME $VERSION_NAME with $level features: $(applied_features "$report")"
    exit 0
  fi
  echo "::warning::The build with $level features failed."
done

echo "::error::$APP_NAME could not be built."
exit 1
