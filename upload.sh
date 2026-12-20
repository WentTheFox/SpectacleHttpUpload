#!/usr/bin/env bash
# Uploads a file to an arbitrary HTTP endpoint, copies the resulting
# URL to the clipboard, and shows a desktop notification.
#
# Usage: upload.sh <file>

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
# the config lives in the user's config directory (a packaged script has no writable folder); a .env next to the script still works
ENV_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/spectacle-http-upload/env"
[[ -f "$ENV_FILE" ]] || ENV_FILE="$SCRIPT_DIR/.env"

notify_fail() {
	notify-send -u critical "Upload failed" "$1" 2>/dev/null || true
	echo "Error: $1" >&2
	exit 1
}

[[ -f "$ENV_FILE" ]] || notify_fail "Missing $ENV_FILE (copy .env.example and fill it in)"
set -a
# shellcheck source=.env.example
source "$ENV_FILE"
set +a

: "${UPLOAD_URL:?UPLOAD_URL not set in $ENV_FILE}"
: "${CUSTOM_FIELD_NAME:?CUSTOM_FIELD_NAME not set in $ENV_FILE}"
: "${CUSTOM_FIELD_VALUE:?CUSTOM_FIELD_VALUE not set in $ENV_FILE}"

FILE="${1:-}"
[[ -n "$FILE" ]] || notify_fail "No file given (usage: upload.sh <file>)"
[[ -f "$FILE" ]] || notify_fail "File not found: $FILE"

form_args=(-F "file=@${FILE}" -F "${CUSTOM_FIELD_NAME}=${CUSTOM_FIELD_VALUE}")
if [[ -n "${CUSTOM_FIELD2_NAME:-}" ]]; then
	: "${CUSTOM_FIELD2_VALUE:?CUSTOM_FIELD2_VALUE not set in $ENV_FILE (required when CUSTOM_FIELD2_NAME is set)}"
	form_args+=(-F "${CUSTOM_FIELD2_NAME}=${CUSTOM_FIELD2_VALUE}")
fi

if ! response="$(curl -sS -L --post301 --post302 --post303 -w '\n%{http_code}' \
	"${form_args[@]}" \
	"${UPLOAD_URL}")"; then
	notify_fail "Upload request failed"
fi

http_code="${response##*$'\n'}"
body="${response%$'\n'*}"

if [[ "$http_code" != "200" ]]; then
	message="$(jq -r 'if type == "object" and has("message") then .message else (.. | strings) end' <<<"$body" 2>/dev/null | head -n1 || true)"
	notify_fail "${message:-HTTP $http_code}"
fi

url="$(jq -r '.full' <<<"$body" 2>/dev/null || true)"
[[ -n "$url" && "$url" != "null" ]] || notify_fail "Unexpected response: $body"

if command -v wl-copy &>/dev/null; then
	printf '%s' "$url" | wl-copy
elif command -v xclip &>/dev/null; then
	printf '%s' "$url" | xclip -selection clipboard
elif command -v xsel &>/dev/null; then
	printf '%s' "$url" | xsel --clipboard --input
else
	echo "Warning: no clipboard tool found (wl-copy/xclip/xsel); URL not copied" >&2
fi

notify-send "Upload complete" "$url" 2>/dev/null || true
echo "$url"
