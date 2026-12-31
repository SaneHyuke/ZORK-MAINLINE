#!/usr/bin/env bash
# scripts/upload-gofile.sh
#
# Uploads a file to Gofile (free hosting) and prints its public
# download page URL (https://gofile.io/d/<CODE>).
#
# Usage:
#   [GOFILE_TOKEN=<token>] ./scripts/upload-gofile.sh <file>
#
# When GITHUB_OUTPUT is set, also writes `url=<downloadPage>`.
set -euo pipefail

FILE="${1:?Usage: upload-gofile.sh <file>}"
[ -f "$FILE" ] || { echo "ERROR: file not found: $FILE" >&2; exit 1; }
command -v curl >/dev/null || { echo "ERROR: curl is required" >&2; exit 1; }
command -v python3 >/dev/null || { echo "ERROR: python3 is required" >&2; exit 1; }

echo "==> Selecting a Gofile upload server" >&2
SERVERS="$(curl -fsS --max-time 30 https://api.gofile.io/servers \
  | python3 -c 'import json,sys; servers=json.load(sys.stdin)["data"]["servers"]; print(" ".join(s["name"] for s in servers[:3]))')"
[ -n "$SERVERS" ] || { echo "ERROR: no Gofile servers returned" >&2; exit 1; }

ARGS=(-F "file=@${FILE}")
if [ -n "${GOFILE_TOKEN:-}" ]; then
  ARGS+=(-H "Authorization: Bearer ${GOFILE_TOKEN}")
fi

RESP=""
for SERVER in $SERVERS; do
  echo "==> Uploading $(basename "$FILE") ($(du -h "$FILE" | cut -f1)) to ${SERVER}" >&2
  if RESP="$(curl -fsS --max-time 5400 "${ARGS[@]}" "https://${SERVER}.gofile.io/uploadFile")"; then
    break
  fi
  echo "    Upload to ${SERVER} failed; trying next server..." >&2
  RESP=""
done
[ -n "$RESP" ] || { echo "ERROR: all Gofile upload attempts failed" >&2; exit 1; }

URL="$(printf '%s' "$RESP" | python3 -c '
import json, sys
data = json.load(sys.stdin)
if data.get("status") != "ok":
    raise SystemExit("Gofile upload failed: " + json.dumps(data))
print(data["data"]["downloadPage"])
')"

echo "    Download page: $URL" >&2
if [ -n "${GITHUB_OUTPUT:-}" ]; then
  echo "url=$URL" >> "$GITHUB_OUTPUT"
fi
printf '%s\n' "$URL"
