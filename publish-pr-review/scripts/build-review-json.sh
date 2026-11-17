#!/usr/bin/env bash
# Build GitHub "Create a review for a pull request" JSON safely (multiline bodies OK).
#
# Usage:
#   ./build-review-json.sh \
#     --commit-id SHA \
#     --event COMMENT|REQUEST_CHANGES \
#     --review-body "Summary text" \
#     --comment path/to/comment1.json \
#     --comment path/to/comment2.json \
#     > /tmp/pr-review-create.json
#
# Each --comment file is JSON with:
#   {"path":"file.go","side":"RIGHT","line":42,"body":"markdown..."}
# Optional: start_line, start_side
#
# Or pipe bodies via env when writing those small JSON files with jq:
#   jq -n --arg path "a.go" --arg side "RIGHT" --argjson line 42 --arg body "$BODY" \
#     '{path:$path,side:$side,line:$line,body:$body}' > /tmp/c1.json
#
set -euo pipefail

COMMIT_ID=""
EVENT="COMMENT"
REVIEW_BODY=""
COMMENT_FILES=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --commit-id) COMMIT_ID="$2"; shift 2 ;;
    --event) EVENT="$2"; shift 2 ;;
    --review-body) REVIEW_BODY="$2"; shift 2 ;;
    --comment) COMMENT_FILES+=("$2"); shift 2 ;;
    -h|--help)
      sed -n '2,25p' "$0"
      exit 0
      ;;
    *) echo "Unknown arg: $1" >&2; exit 2 ;;
  esac
done

if [[ -z "$COMMIT_ID" ]]; then
  echo "--commit-id required" >&2
  exit 2
fi

COMMENTS_JSON='[]'
for f in "${COMMENT_FILES[@]+"${COMMENT_FILES[@]}"}"; do
  if [[ ! -f "$f" ]]; then
    echo "Missing comment file: $f" >&2
    exit 2
  fi
  COMMENTS_JSON=$(jq -c --argjson acc "$COMMENTS_JSON" --slurpfile c "$f" '$acc + $c' <<<"$COMMENTS_JSON")
done

jq -n \
  --arg commit_id "$COMMIT_ID" \
  --arg event "$EVENT" \
  --arg body "$REVIEW_BODY" \
  --argjson comments "$COMMENTS_JSON" \
  '{commit_id:$commit_id, event:$event, body:$body, comments:$comments}'
