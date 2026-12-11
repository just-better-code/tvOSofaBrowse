#!/usr/bin/env bash
set -euo pipefail
umask 077

lab="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd -- "$lab/../.." && pwd)"
device="${1:-ipad-webkit}"
url="${2:-http://127.0.0.1:8765/top}"
mode="${3:-}"
bundle=org.example.tvosofabrowse.ipadlab
node=node
if [[ -x "$root/.data/tools/node/bin/node" ]]; then node="$root/.data/tools/node/bin/node"; fi
container="$(x86sim --phone "$device" get_app_container "$bundle" data)"
token="$("$node" -p 'crypto.randomUUID()')"
directory="$container/Library/Caches/ipad-webkit-desktop-vlc/$token"
mkdir -p "$directory"
if [[ "$mode" == --verify-handoff || "$mode" == --verify-avplayer ]]; then
    rm -f -- "${container:?}/Documents/handoff-result.json"
fi

"$node" "$lab/desktop-vlc.mjs" "$directory" &
host=$!
trap 'kill "$host" 2>/dev/null || true; wait "$host" 2>/dev/null || true' EXIT
args=(--url "$url" --desktop-vlc "$token")
case "$mode" in
    --avplayer|--verify-avplayer|--verify-handoff) args+=("$mode") ;;
esac
x86sim --phone "$device" launch --terminate-running-process "$bundle" "${args[@]}"
printf 'Desktop VLC host running; keep this terminal open. Ctrl+C stops VLC.\n'
wait "$host"
