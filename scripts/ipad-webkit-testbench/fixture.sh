#!/usr/bin/env bash
set -euo pipefail

lab="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd -- "$lab/../.." && pwd)"
data="$root/.data/ipad-webkit-testbench"
node=node
if [[ -x "$root/.data/tools/node/bin/node" ]]; then node="$root/.data/tools/node/bin/node"; fi
mkdir -p "$data"
if [[ ! -s "$data/fixture.mp4" ]]; then
    ffmpeg -hide_banner -loglevel error -nostdin -y -f lavfi -i 'testsrc2=size=320x180:rate=24' \
        -t 18 -c:v libx264 -pix_fmt yuv420p -movflags +faststart -an "$data/fixture.partial.mp4"
    mv "$data/fixture.partial.mp4" "$data/fixture.mp4"
fi
exec "$node" "$lab/fixture.mjs" "$data/fixture.mp4" "${1:-8765}"
