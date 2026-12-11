---
name: apple-tv-build
description: Compile and link tvOSofaBrowse locally without installing or launching it. Use for build-only checks, including x86Sim and Swift Build on Linux.
---

# Build tvOSofaBrowse locally

From the repository root, use `_Project/Browser.xcodeproj` and the shared `Browser` scheme. Default to an unsigned Debug build for the Apple TV Simulator SDK. A successful build verifies compilation, linking and packaging. Installation, playback, and physical Apple TV delivery are separate workflows.

## Linux with x86Sim

The verified combination is x86Sim 0.12.9, Swift 6.4.3 for Ubuntu 26.04, Swift Build (sweetpad 0.1.29), and the tvOS Simulator 27.2 SDK from Xcode 27.2 (27B52).

### One-time setup

1. Install x86Sim from its [official releases](https://github.com/x86sim/x86sim/releases) and obtain the signed Xcode archive from [Apple Developer Downloads](https://developer.apple.com/download/all/?q=Xcode). Only the SDK is needed for the build; there is no need to create or boot a simulated device. The build does not use Apple Account signing.
2. Make sure x86Sim uses a Swift build for the host distribution. On Ubuntu 26.04, if x86Sim's managed Swift points to its Ubuntu 24.04 toolchain and reports `libxml2.so.2` or `LIBXML2_2.4.30` linker errors, install the [official Ubuntu 26.04 Swift tarball](https://www.swift.org/install/linux/ubuntu/26_04/) for the matching version and verify its signature. Check `readlink "$HOME/.local/share/x86sim-dev/swift"` before updating the managed symlink to the extracted toolchain root (the directory containing `usr/bin/swift`). Preserve the previous toolchain. Putting a different Swift first on the shell's `PATH` alone does not override x86Sim's managed toolchain.
3. Verify the Xcode archive and initialize the toolchain and SDK. Substitute the actual archive path:

   ```sh
   x86sim account verify-xip "$HOME/Downloads/Xcode_27.2.xip"
   x86sim dev setup toolchain
   x86sim dev setup sdk --xip "$HOME/Downloads/Xcode_27.2.xip"
   x86sim dev setup swiftbuild
   x86sim tool xcodebuild -version -sdk appletvsimulator
   ```

   Use `x86sim dev status` for missing host dependencies. Building `xtool` on the verified Ubuntu setup also required `liblzma-dev` for `lzma.h`. SDK import and Swift Build setup are separate from app compilation and may take several minutes on first use.
4. Ensure `.deps/` contains the simulator slices of TVVLCKit and libtorrent. If needed, run `scripts/bootstrap-vlc-deps.sh` and `scripts/bootstrap-torrent-deps.sh`.

### Repeatable build

```sh
PATH="$HOME/.local/share/x86sim-dev/swift/usr/bin:$PATH" \
  x86sim tool xcodebuild build \
  -project _Project/Browser.xcodeproj \
  -scheme Browser \
  -configuration Debug \
  -sdk appletvsimulator \
  -derivedDataPath "$PWD/.derived/x86sim" \
  CODE_SIGNING_ALLOWED=NO
```

The explicit `PATH` is needed by Swift Build on this setup; without it the build stopped at `'swift' not found on PATH` even after setup succeeded. Keep the same Derived Data path for incremental builds. The `bwrap` namespace warning did not block this project build. Diagnose an actual failing phase from the log before changing host settings.

Require exit status zero and `** BUILD SUCCEEDED **`. The product is `.derived/x86sim/Build/Products/Debug-appletvsimulator/Browser.app`. The verified product included the arm64 app, the Top Shelf extension and the bundled TVVLCKit framework. This result does not establish x86Sim runtime or private WebKit compatibility.

### Device build with the existing beta configuration

Use the identity from the [develop workflow](../../../.github/workflows/develop.yml) when the user requests the existing beta. This build does not require device discovery or an Apple Account.

```sh
PATH="$HOME/.local/share/x86sim-dev/swift/usr/bin:$PATH" \
  x86sim tool xcodebuild build \
  -project _Project/Browser.xcodeproj \
  -scheme Browser \
  -configuration Release \
  -sdk appletvos \
  -derivedDataPath "$PWD/.derived/x86sim-beta" \
  -onlyUsePackageVersionsFromResolvedFile \
  PRODUCT_BUNDLE_IDENTIFIER=org.example.tvosofabrowse.test \
  'ASSETCATALOG_COMPILER_APPICON_NAME=Beta App Icon & Top Shelf Image' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= DEVELOPMENT_TEAM=
```

The product is `.derived/x86sim-beta/Build/Products/Release-appletvos/Browser.app`. Match the CI packaging step by setting `CFBundleDisplayName` in the built app's `Info.plist` to `tvOSofaBrowse Test` before signing; use `plistlib` on Linux. Verify `AppleTVOS` in both plists, `org.example.tvosofabrowse.test` in the app, its `.topshelf` subidentifier in the extension, and the beta artwork. Pass the bundle identifier explicitly: on the verified Linux toolchain the device build could succeed without a `CFBundleIdentifier` in the app plist when no identifier was passed.

CI publishes an unsigned beta and assigns its own build number. Its metadata does not establish the signing team, effective application identifier, or profiles of an installed copy. Before signing an in-place beta update, match the installed identity and avoid replacing a certificate used by server-side renewal. A successful unsigned build does not verify signing or installation.

## macOS with Xcode

Use [the Simulator runbook](../../../docs/agent/SIMULATOR_RUNBOOK.md) for toolchain and dependency setup. For a build-only check on macOS, run `scripts/push-to-simulator.sh build`. Use the delivery workflow only when the user requests installation or launch.
