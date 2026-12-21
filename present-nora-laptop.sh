#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

PORT="${PORT:-8000}"
PAGE="Fixing%20PHP2Shell%20-%20A%20retrospective%20-%20CCC%20Hamburg%202026/index.html"

URL="http://localhost:${PORT}/${PAGE}"
echo "Slides: $URL"
( sleep 1; xdg-open "$URL" >/dev/null 2>&1 || true ) &
exec python3 -m http.server "$PORT" --bind 127.0.0.1
