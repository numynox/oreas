#!/bin/sh
# Writes the public runtime config (no secrets!) consumed by the app at startup.
set -eu
if [ -z "${AIRTABLE_API_KEY:-}" ]; then
  rm -f /usr/share/nginx/html/config.json
  echo "oreas: AIRTABLE_API_KEY is not set, so there is no Airtable proxy (direct mode)." >&2
  exit 0
fi
esc() { printf '%s' "$1" | sed 's/[\\"]/\\&/g'; }
cat > /usr/share/nginx/html/config.json <<JSON
{"mode":"proxy","baseId":"$(esc "${AIRTABLE_BASE_ID:-}")"}
JSON
echo "oreas: wrote config.json (base ${AIRTABLE_BASE_ID:-<unset>})"
