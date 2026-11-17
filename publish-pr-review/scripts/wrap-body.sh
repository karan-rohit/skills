#!/usr/bin/env bash
# Append idempotency marker to a comment body.
# Usage: wrap-body.sh COMMENT_ID < body.md > body-out.md
set -euo pipefail
ID="${1:?comment id required}"
BODY=$(cat)
printf '%s\n\n<!-- pr-review:id=%s -->\n' "$BODY" "$ID"
