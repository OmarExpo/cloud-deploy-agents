#!/usr/bin/env bash
# Check that the app answers. usage: smoke.sh https://host [expected-version]
set -euo pipefail

url="${1:?usage: smoke.sh url [expected-version]}" want="${2:-}"
url="${url%/}"
body=""
for _ in $(seq 1 "${SMOKE_TRIES:-20}"); do
  if curl -fsS -m 10 "$url/health" >/dev/null 2>&1 && body="$(curl -fsS -m 10 "$url/" 2>/dev/null)"; then
    if [[ -z "$want" || "$body" == *"\"version\": \"$want\""* ]]; then
      echo "OK $body"
      exit 0
    fi
  fi
  sleep "${SMOKE_WAIT:-6}"
done
echo "FAILED $url (last answer: ${body:-none})" >&2
exit 1
