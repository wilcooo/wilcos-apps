#!/usr/bin/env bash
#
# Decides which apps need a build: those without a release for the current upstream and custom commits.
#
# Usage: plan.sh <app|all> <force: true|false>
#
# Writes matrix (a JSON list of {app, upstream, custom}) to $GITHUB_OUTPUT.

set -euo pipefail

ONLY=${1:-all}
FORCE=${2:-false}
ROOT=$(cd "$(dirname "$0")/.." && pwd)

branch_head() {
  git ls-remote --exit-code "https://github.com/$1.git" "refs/heads/$2" | cut -f 1
}

matrix='[]'
for file in "$ROOT"/apps/*.env; do
  app=$(basename "$file" .env)
  [ "$ONLY" = all ] || [ "$ONLY" = "$app" ] || continue
  # shellcheck source=/dev/null
  source "$file"

  if ! upstream=$(branch_head "$UPSTREAM_REPO" "$UPSTREAM_BRANCH") || ! custom=$(branch_head "$REPO" main) ||
    ! tags=$(gh api "repos/$REPO/releases?per_page=100" --jq '.[].tag_name'); then
    echo "::warning::$app: could not read $UPSTREAM_REPO or $REPO, skipped this time."
    continue
  fi

  if [ "$FORCE" != true ] && grep -q -- "-${upstream:0:10}-${custom:0:10}\$" <<< "$tags"; then
    echo "$app: up to date"
    continue
  fi
  echo "$app: will be built (upstream ${upstream:0:10}, custom ${custom:0:10})"
  matrix=$(jq -c --arg app "$app" --arg upstream "$upstream" --arg custom "$custom" \
    '. + [{app: $app, upstream: $upstream, custom: $custom}]' <<< "$matrix")
done

echo "matrix=$matrix" >> "${GITHUB_OUTPUT:-/dev/stdout}"
