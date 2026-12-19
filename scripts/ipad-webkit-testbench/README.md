# iPad WebKit and VLC testbench

This separate iPad Simulator app hosts the current tvOSofaBrowse media bridge in an inspectable Apple `WKWebView`. It opens in **WebKit** mode. **AVPlayer** plays the transferred video inside the iPad using AVKit's native controls. **Desktop VLC** opens VLC on the Linux host. The separate MobileVLCKit 3.7.3 mode is experimental. This is a web-video stand, not a port of the tvOS application.

## Build

Run from the repository root. Linux requires x86Sim, Swift Build, and the iOS Simulator SDK imported from Xcode. On macOS the build command uses Xcode directly. The script needs Node.js (it prefers `.data/tools/node`), Python 3, and the usual `curl`, `tar` and `shasum` tools. It verifies the pinned VideoLAN archive and extracts its iOS Simulator slice to `.deps/`; it also generates the bundled scripts from the current checkout. No simulator runtime is required to compile the app.

```sh
scripts/ipad-webkit-testbench/build.sh
```

The product is `.data/ipad-webkit-testbench/DerivedData/Build/Products/Debug-iphonesimulator/IPadWebKitLab.app`.

## Run on Linux

Prepare the matching runtime and an iPad once. Skip the fetch and create steps when they have already been done.

```sh
x86sim runtime fetch 24B8117
x86sim device create --model 'iPad Pro 11-inch (M5)' --ios 24B8117 ipad-webkit
x86sim --phone ipad-webkit gpu set auto
x86sim start ipad-webkit --wait 180
```

On first boot, wait for the iPad Home Screen to appear before installing. The app requests full-screen landscape geometry and supports both landscape orientations.
Keep this device's GPU setting on `auto` for ordinary work; select a GPU explicitly only for a controlled comparison.

In a separate terminal, serve the controlled cross-origin iframe fixture. This requires FFmpeg with `libx264`; the media and two web origins are local.

```sh
scripts/ipad-webkit-testbench/fixture.sh
```

Install the app and launch it directly into the fixture:

```sh
app="$PWD/.data/ipad-webkit-testbench/DerivedData/Build/Products/Debug-iphonesimulator/IPadWebKitLab.app"
bundle=org.example.tvosofabrowse.ipadlab
x86sim --phone ipad-webkit install "$app"
x86sim --phone ipad-webkit launch --terminate-running-process "$bundle" --url http://127.0.0.1:8765/top
x86sim open ipad-webkit
```

Use the address bar to open another HTTP(S) URL. For Web Inspector, use `x86sim inspect ipad-webkit --list` and `x86sim inspect ipad-webkit --url <pattern>`.

Pass `--user-agent '<string>'` or `--language uk-UA` at launch for controlled language and UA comparisons. The language option reuses the app's WebKit override and document-start script, and sends the chosen tag on the initial request. Inspect the server's received headers and the page's JavaScript values separately.

### Native AVPlayer and AVKit on iPad

Select **AVPlayer** in the top bar, or pass `--avplayer` at launch. The production bridge waits for the iframe's pause acknowledgement, then the stand opens `AVPlayerViewController`, seeks to the acknowledged position and starts playback. **Return to Website** uses the actual AVPlayer clock and closes the native player. This mode is intended for public MP4 and HLS URLs; it does not import the site's cookies or private request headers.

To keep both AVPlayer and Desktop VLC available in the same session, start the companion and select AVPlayer initially:

```sh
scripts/ipad-webkit-testbench/desktop-vlc.sh ipad-webkit http://127.0.0.1:8765/top --avplayer
```

### Visible VLC on Linux

Use the installed iPad app and the running fixture. The launcher opens the iPad page and starts a local companion for the existing desktop VLC transport. Once the iframe confirms the source is paused, the companion plays the source in a real VLC window on Linux. Use **Return to Website** on the iPad, or close VLC to return the final position. Keep the companion terminal open; pressing Ctrl+C stops the companion and its VLC player.

```sh
scripts/ipad-webkit-testbench/desktop-vlc.sh ipad-webkit http://127.0.0.1:8765/top
```

The app and companion exchange one session's status through local files in the simulator's app container. They do not expose an HTTP control endpoint. The companion uses VLC's per-input referrer and user agent; it does not copy the site's cookies. Use public media or the fixture. Desktop VLC's reported clock has one-second resolution. This is real Apple WebKit and real **Linux VLC**, not MobileVLCKit playback inside iPadOS.

## Verify the fixture

Use `--verify-webkit` with the loopback fixture to verify real video advancement inside the cross-origin iframe and an actual landscape layout. The fixture starts muted to allow real inline playback without synthetic input.

```sh
bundle=org.example.tvosofabrowse.ipadlab
container=$(x86sim --phone ipad-webkit get_app_container "$bundle" data)
# Clear only the previous result so it cannot be mistaken for this run.
rm -f -- "${container:?}/Documents/handoff-result.json"
x86sim --phone ipad-webkit launch --terminate-running-process "$bundle" \
  --url http://127.0.0.1:8765/top --verify-webkit
```

After the app reports a result, read `$container/Documents/handoff-result.json`. The WebKit check records the iframe video clock and landscape layout. For the experimental VLC check, substitute `--verify-handoff`: a pass requires the iframe pause acknowledgement, an advancing VLC clock with positive decoded-video statistics, and the original iframe's `seeked` event and paused state at the returned position. Build or launch alone does not verify decoding.

For the native check, substitute `--verify-avplayer`. A pass requires AVKit to be ready for display, an advancing AVPlayer clock, and the original iframe to report the returned position while paused. On 2026-12-12 this passed with the MP4 fixture in landscape: the iframe paused at `3.100 s`, then AVPlayer and the returned iframe agreed at `4.106 s`.

The manual UASerials check also passed: after the site's preroll, *Dance Academy* season 1 episode 1 played in AVKit and returned to the same iframe paused at `0:42 / 23:49`. The launched app offered WebKit, AVPlayer and Desktop VLC together.

To exercise the visible desktop handoff instead, run:

```sh
scripts/ipad-webkit-testbench/desktop-vlc.sh ipad-webkit http://127.0.0.1:8765/top --verify-handoff
```

The desktop check requires a real advancing VLC clock and then returns to the iframe automatically. Its result reports the acknowledged pause, the desktop clock, and the paused iframe position after return.
On 2026-12-12 the desktop check passed on the x86Sim iPad: WebKit froze the iframe at `3.183 s`, Linux VLC's clock advanced to `5 s`, and the original iframe reported `5 s` and remained paused in landscape.

The same stand also passed the manual return on UASerials, *Dance Academy*, season 1 episode 2: the main HLS episode paused for capture at `25.565 s`, desktop VLC advanced to `27 s`, and the site displayed the same episode paused at `0:27 / 24:19` after return. With the site's ads enabled, the bridge can also capture a preroll; that is not evidence of main-episode playback.

Verified on 2026-12-12 with x86Sim iPadOS 27.2 and Intel Vulkan: H.264 playback in the cross-origin iframe advanced to 3.13 s, the app rendered in landscape at `1210 × 834`, and x86Sim listed the inspectable `WKWebView`. If the default fixture port is already occupied by an older fixture, run `scripts/ipad-webkit-testbench/fixture.sh 8767` and use the printed URL for the test.

MobileVLCKit decoding and return are still unverified on x86Sim. The stock OpenGL ES drawable attempted to update UIKit off the main thread on iPadOS 27.2; memory callbacks crashed too. The current opt-in path requests VLC's dummy output, but still exited with `SIGSEGV` on the same Intel iPad and fixture that passed in WebKit mode. It also failed on NVIDIA. The testbench does not import the tvOS view controllers, cookies or signed media context into VLC, the app's ad-blocking runtime, Top Shelf, or torrent code. Use the [Linux WebKit stand](../../docs/agent/WEBKIT_TESTBENCH.md) for verified VLC playback and physical tvOS for final verification of TV-specific behavior.
