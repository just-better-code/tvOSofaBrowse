#!/usr/bin/env bash
set -euo pipefail

lab="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd -- "$lab/../.." && pwd)"
data="$root/.data/ipad-webkit-testbench"
deps="$root/.deps"
framework="$deps/MobileVLCKit.xcframework"
slice=ios-arm64_i386_x86_64-simulator
archive_name=MobileVLCKit-3.7.3-319ed2c0-79128878.tar.xz
archive="$data/$archive_name"
sha=0d04059906962ddc9a7bd1ebaa12e1f9ae85eb2466116a97a2f46886dd27a0a9

if [[ -x "$root/.data/tools/node/bin/node" ]]; then
    node="$root/.data/tools/node/bin/node"
else
    node=node
fi
if [[ "$(uname -s)" == Darwin ]]; then
    build=(xcodebuild)
else
    build=(x86sim tool xcodebuild)
    export PATH="$HOME/.local/share/x86sim-dev/swift/usr/bin:$PATH"
fi

mkdir -p "$data/Generated" "$deps"
if [[ ! -f "$framework/$slice/MobileVLCKit.framework/MobileVLCKit" ]]; then
    if [[ -e "$framework" ]]; then
        printf 'Existing MobileVLCKit does not contain %s: %s\n' "$slice" "$framework" >&2
        exit 1
    fi
    if [[ ! -f "$archive" ]]; then
        curl -fL --retry 3 -C - -o "$archive.part" "https://download.videolan.org/pub/cocoapods/prod/$archive_name"
        printf '%s  %s\n' "$sha" "$archive.part" | shasum -a 256 -c -
        mv "$archive.part" "$archive"
    fi
    printf '%s  %s\n' "$sha" "$archive" | shasum -a 256 -c -
    staging="$(mktemp -d "$deps/mobile-vlc.XXXXXX")"
    trap 'rm -rf -- "$staging"' EXIT
    base=MobileVLCKit-binary/MobileVLCKit.xcframework
    tar -xJf "$archive" -C "$staging" --exclude='*/dSYMs' --exclude='*/dSYMs/*' \
        "$base/Info.plist" "$base/$slice/MobileVLCKit.framework"
    python3 - "$staging/$base/Info.plist" "$slice" <<'PY'
import pathlib
import plistlib
import sys

path = pathlib.Path(sys.argv[1])
spec = plistlib.loads(path.read_bytes())
spec["AvailableLibraries"] = [
    {key: value for key, value in library.items() if key != "DebugSymbolsPath"}
    for library in spec["AvailableLibraries"]
    if library["LibraryIdentifier"] == sys.argv[2]
    and library["SupportedPlatform"] == "ios"
    and library.get("SupportedPlatformVariant") == "simulator"
    and "arm64" in library["SupportedArchitectures"]
]
if len(spec["AvailableLibraries"]) != 1:
    raise SystemExit("Expected one arm64 iOS Simulator slice")
path.write_bytes(plistlib.dumps(spec))
PY
    mv "$staging/$base" "$framework"
fi

"$node" "$lab/prepare-bridge.mjs" "$data/Generated/ProductionBridge.js"
"${build[@]}" build -project "$lab/IPadWebKitLab.xcodeproj" -scheme IPadWebKitLab \
    -configuration Debug -sdk iphonesimulator -derivedDataPath "$data/DerivedData" \
    ARCHS=arm64 CODE_SIGNING_ALLOWED=NO
