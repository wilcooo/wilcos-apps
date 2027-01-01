#!/usr/bin/env bash
#
# Keeps one issue per app, "<app name> needs attention", in this repository: opens it or comments on it when a build
# failed or features were left out, and closes it after a complete build. Repeats nothing that's already in the issue.
#
# Usage: report.sh <app> <custom commit> <upstream commit> <directory with the output of build.sh> <publish outcome>
#
# GH_TOKEN should be the workflow's own token: GitHub doesn't notify you about issues you open yourself, and with a
# personal token that's what they'd be.

set -euo pipefail

APP=$1
CUSTOM=${2:0:10}
UPSTREAM=${3:0:10}
IN=$4
PUBLISHED=$5

SCRIPTS=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=/dev/null
source "$SCRIPTS/../apps/$APP.env"

TITLE="$APP_NAME needs attention"
RUN_URL="${GITHUB_SERVER_URL:-}/${GITHUB_REPOSITORY:-}/actions/runs/${GITHUB_RUN_ID:-}"
SUMMARY=""

if [ ! -f "$IN/app.apk" ]; then
  STATE=build-failed
  TEXT="The build failed, so there's no new version. The last release keeps working."
elif [ "$PUBLISHED" != success ]; then
  STATE=publish-failed
  TEXT="The build worked, but signing or publishing it failed. Maybe a secret is missing or the token expired."
elif [ -s "$IN/report.tsv" ] && ! SUMMARY=$("$SCRIPTS/summary.sh" "$IN/report.tsv" "$(cat "$IN/level")"); then
  STATE=incomplete
  TEXT="A new version was released, but without some features:"
else
  STATE=ok
fi
[ "$STATE" = build-failed ] && [ -s "$IN/report.tsv" ] &&
  SUMMARY=$("$SCRIPTS/summary.sh" "$IN/report.tsv" "$(cat "$IN/level")" || true)
echo "$APP: $STATE"

ISSUE=$(gh issue list --state open --limit 100 --json number,title |
  jq -r --arg title "$TITLE" '[.[] | select(.title == $title)][0].number // empty')

if [ "$STATE" = ok ]; then
  [ -z "$ISSUE" ] || gh issue close "$ISSUE" --comment "Fixed: a complete version was released."
  exit 0
fi

# The original changes often, so its version is left out: only a different problem, or a fix that didn't help, is news.
KEY="<!-- $(printf '%s' "$STATE $CUSTOM $SUMMARY" | sha256sum | cut -c 1-16) -->"
BODY=$(printf '%s\n\n%s\n\nOriginal `%s`, custom `%s`. [Build log](%s)\n\n%s\n' \
  "$TEXT" "$SUMMARY" "$UPSTREAM_REPO@$UPSTREAM" "$REPO@$CUSTOM" "$RUN_URL" "$KEY")

if [ -z "$ISSUE" ]; then
  gh issue create --title "$TITLE" --body "$BODY"
elif ! gh issue view "$ISSUE" --json body,comments --jq '.body, .comments[].body' | grep -qF -- "$KEY"; then
  gh issue comment "$ISSUE" --body "$BODY"
fi
