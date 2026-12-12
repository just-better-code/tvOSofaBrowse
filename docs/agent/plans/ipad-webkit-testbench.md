# iPad WebKit and VLC testbench

## Scope and acceptance

- Use a separate iOS Simulator project with a real `WKWebView` and inspectable page. Build on Linux using x86Sim; do not change the tvOS product or add torrents.
- Use the production all-frame media bridge from the checkout, never a second copy. A controlled cross-origin iframe must advance in WebKit, acknowledge its own pause, decode in MobileVLCKit, and return paused at the new position.
- Pin the official MobileVLCKit 3.7.3 iOS Simulator slice. Keep its archive, generated bridge, fixture media, runtime data, and raw logs local.
- Report simulator launch, actual WebKit and decoder evidence, and unresolved playback issues separately. This stand does not establish tvOS-specific WebKit, remote control or TVVLCKit behavior.

## Stages

1. Add the independent project, bridge extraction entry point, and local MP4 fixture.
2. Build for the iOS 27.2 Simulator SDK, install on an x86Sim iPad and run the controlled handoff. The executable must report source pause acknowledgement, actual VLC video decoding with advancing time, and paused HTML position on return.
3. Record the exact commands and observed results in the runbook. Leave platform-specific policy and torrent work out of this stand.

The official x86Sim runtime is iOS 27.2 build `24B8117`. The MobileVLCKit 3.7.3 archive passed its CocoaPods SHA-256 and contains `ios-arm64_i386_x86_64-simulator`.

## Checkpoint

- The independent arm64 Debug build succeeded on Ubuntu with `scripts/ipad-webkit-testbench/build.sh`. The product contains the iOS Simulator MobileVLCKit framework and generated production bridge.
- The controlled fixture served the iframe and returned HTTP 206 for the H.264 media. The original Linux WebKit `simple-takeover.mjs` scenario also passed with actual libVLC after sharing the extraction and range helper.
- The iPad finished its first boot and accepted the app. The first launch stopped without a fixture result. A console launch captured real WebKit H.264 playback in the leaf and its pause, then a MobileVLCKit failure in `VLCOpenGLES2VideoView`: its background thread changed a UIKit layer during `EAGLContext` buffer setup.
- MobileVLCKit memory output also failed in x86Sim: the first callback variant aborted in `LabLockVideo` during Objective-C dispatch. A pure C variant still exited with `SIGSEGV` without a result on both Intel Vulkan and the GTX 1660 Ti after restarting x86Sim on NVIDIA NVK. Removed both experimental drawable paths.
- The current simulator build requests full-screen landscape and uses real MobileVLCKit software decoding with dummy video output. It requires positive decoded-video statistics, not displayed pictures. `--webkit-only` provides a comparison without capture.
- The dummy-output build stayed up and its accessibility snapshot confirmed a `1210 × 834` landscape UIKit layout. WebKit loaded the cross-origin fixture and submitted the handoff; VLC remained at “opening video” with no decode result. The framebuffer screenshot still showed stale SpringBoard and was not used as evidence.
- Two explicit IPv4 loopback ports gave a real cross-origin iframe pause at `2.99 s`. MobileVLCKit reported native state `3` (Playing), but its clock remained `0 ms` and no positive decoded-video statistics were observed. The direct URL handoff is not verified.
- Both the HTTP run and a byte-identical local-file comparison logged `Creating OpenGL ES 2 view failed` despite dummy-output options. The pinned upstream source explains it: `VLCMediaPlayer.initWithOptions:` calls `setDrawable:nil`, and libVLC's `set_nsobject` clears the output and hardware-decoder options on the player. Use `VLCLibrary.initWithOptions:` followed by `VLCMediaPlayer.initWithLibrary:`, which does not set a drawable. The user resolved the NVIDIA display issue; x86Sim selected the GTX 1660 Ti again before this check.
- The library-based constructor avoided the logged OpenGL creation loop, but both HTTP and the local file case exited with `SIGSEGV` before reporting usable VLC evidence. The iPad app now defaults to WebKit, with a separate opt-in VLC mode and a `--verify-webkit` check for landscape cross-origin video playback.
- On 2026-12-12, the WebKit-only fixture passed on the Intel iPad after restarting: cross-origin H.264 video advanced to `3.127 s`, landscape was true, and the fresh screenshot showed the picture in the `1210 × 834` layout. x86Sim listed the app's inspectable WebKit target. The fresh fixture used port `8767` because an older fixture was still running on `8765`.
- With the same build, URL and Intel GPU as the passing WebKit baseline, `--verify-handoff` still exited with `SIGSEGV` and no report. The launcher reopened the stand in WebKit mode. The Intel result rules out NVIDIA as a sufficient explanation for the VLC failure. This stage delivers a verified WebKit testbench and an opt-in, unverified MobileVLCKit integration. For native comparison, run the same stand on Apple's iPad Simulator without x86Sim before redesigning the video host.

## Visible VLC fallback

Use the verified Linux desktop VLC transport with the real Apple `WKWebView` and production bridge hosted by the iPad. Keep MobileVLCKit as an independent experiment. Use a nonce-scoped app-container directory for the local desktop companion; the fixture HTTP server serves only pages and media. Require an acknowledged leaf pause, advancing real VLC clock, and the paused leaf's actual returned position in one controlled run. Report this as desktop VLC, not MobileVLCKit verification.

On 2026-12-12 the hybrid check passed: cross-origin iframe pause at `3.183 s`, Linux desktop VLC clock at `5 s`, and the same iframe returned paused at `5 s` in landscape. Verified with `desktop-vlc.sh ipad-webkit http://127.0.0.1:8767/top --verify-handoff`. LLDB connected to a fresh MobileVLCKit test launch but timed out without stopping at the remaining native failure; that is not a diagnosis of the native crash.

## Native AVPlayer comparison

Add `AVPlayerViewController` as an opt-in iPad playback mode. Keep the same production bridge and exact source-bound pause acknowledgement. Present AVKit before seeking to the paused website time, wait for the seek before starting playback, and return the player's time to the original iframe. The controlled check requires an actual landscape video surface ready for display, an advancing AVPlayer clock, and the original paused iframe at the returned position. This mode is limited to the stand; it does not change the tvOS playback engine.

The x86Sim MP4 fixture passed on 2026-12-12: the iframe acknowledged pause at `3.100 s`, AVKit reported ready for display, and the AVPlayer and paused iframe both reported `4.106 s` in landscape. The desktop launcher accepts `--avplayer` so the selected native mode and the desktop VLC option are available together.

The real-site HLS check also passed on UASerials, *Dance Academy* season 1 episode 1. After its preroll, the main picture rendered in AVKit with the clock at `42.13 s`, and the same episode returned paused at `0:42 / 23:49`. The iPad was left on that page with the three modes available.
