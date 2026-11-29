# Web VLC startup buffering

## Playback fix

Current user clarification: the stutter is not episode-specific. It occurs
across episodes, including on both Teleportal and UASerials. Earlier references
to the fourth episode describe the initial report, not a reproduction
prerequisite. Use any readily playable episode on each site and record both
starts in a single device capture.

- Treat the work as a playback bug fix for the next patch after stable 2.22.2,
  not a separate feature. Do not advance the version before a fix is in place.
- **Teleportal:** remove the reported interruption around the tenth second.
- **UASerials:** reproduce and remove the reported interruption on episode 4.
  The series and the exact point in the episode or transition are not yet known.
- **Expected experience:** fullscreen VLC opens immediately. The fullscreen
  player shows buffering without advancing the visible playback position or
  playing audio. Once enough media is ready, playback starts automatically at
  the captured position and continues smoothly through the reported failure.
  Readiness should follow actual input progress, not a fixed startup sleep.

## Baseline and sequence

1. Start from stable 2.22.2. Record the failing series/episode, whether the
   playback starts fresh or resumes, how episode 4 is reached, and elapsed time
   since VLC opened versus media position. Reproduce on the
   [WebKit stand](../WEBKIT_TESTBENCH.md) in `--app` mode with the production
   bridge and actual Linux libVLC. Keep a real-network baseline and a controlled
   slow-network comparison. Record buffer/input events, clock and decoded-frame
   progress, plus whether the paused website continues requesting HLS segments.
   Keep signed URLs and raw evidence private.
2. Compare both failures before choosing a fix. Prior UASerials network
   shaping showed less playback progress, stalled frames and continued
   website HLS requests, but did not establish the cause of either report.
   See [earlier evidence](automatic-web-video-vlc.md#session-stop--user-feedback-after-the-startup-fixes).
   Inspect the pinned VLC/VLCKit implementation for a readiness signal and
   verify whether pausing VLC still lets this HLS input fill its buffer.
   Do not infer readiness from `Playing` or an arbitrary pause duration. If
   literal pause stops input, evaluate a visible startup hold that lets input
   continue without audible or visibly advancing playback.
3. Implement the smallest supported change in the native VLC playback backend.
   Preserve the 0.1-second website eligibility, acknowledged source pause,
   initial position, and existing Back and episode lifecycle. Do not reintroduce
   hidden decoder preparation, duplicate the player, or add a second start
   seek. Cancel startup on Back or a stale source; a failed start must not
   trigger Next. Leave torrent startup unchanged.

## Acceptance and checkpoint

- Measure startup wait and the absence of the original stall using decoded
  frames and clock progress on both sites through the previously failing interval.
  Compare cold start, resume and the transition into UASerials episode 4 when
  applicable; check cancellation during buffering and normal episode completion.
- Confirm on Apple TV separately once authorized. The Linux stand cannot verify
  UIKit presentation or tvOS decoder timing.
- Research branch: `research/web-vlc-startup-buffering`. Unshaped Teleportal
  episode 92, run `2026-11-29T08-18-34.205Z-4f89beb8`: WebKit paused at
  0.371 s; first displayed frame after about 1.07 s. At 20.4 s wall time VLC
  reported 19.66 s of media progress and 470 displayed pictures, with no gap
  over 700 ms between frame-counter advances sampled at 250 ms. The reported
  tenth-second interruption did not reproduce in this run. WebKit completed
  24 segment requests in the first 3.62 s after VLC started; completion
  timestamps alone do not distinguish new requests from in-flight requests.
- Teleportal at 2000 kbit/s and +150 ms RTT, run
  `2026-11-29T08-19-17.039Z-7235b0a1`: first displayed picture after 8.36 s;
  by 20.44 s wall time the media clock was at 9.45 s. Sampled frame
  throughput after the first picture was 4.9/s versus 24.2/s unshaped,
  although VLC kept reporting Playing in both runs. This reproduces degraded
  playback under shaping but did not reach the tenth media second, and does
  not establish the TV cause. Repeat with a longer observation across the
  tenth media second and count request starts separately from completions.
- Extended shaped run `2026-11-29T08-20-45.139Z-84997951`: first frame at
  8.34 s wall time; first 10-second picture-counter gap began near 2.56 s
  media time. The clock crossed 10 s while frame progress was already badly
  degraded (just four additional displayed pictures from about 3 to 17.44 s
  media time). VLC continued reporting Playing. WebKit initiated four new
  segment requests after handoff despite the website video being paused.
  This establishes concurrent site fetching and inadequate frame cadence in
  the shaped run, not a repeatable stall starting at exactly 10 s of media.
  Next Teleportal experiment: independently vary the startup hold and the
  bound website loader's post-handoff traffic; compare frame cadence and
  media progress, not player state alone.
- Unshaped UASerials control, run `2026-11-29T08-19-04.660Z-7366d55e`:
  actual WebKit HLS and libVLC advanced 10.98 s in 11.53 s with no sampled
  buffering state. This used the previously known series at its initial
  episode; it is not evidence about the reported episode 4.
- Reference source `7912887` (`PlaylistManager::doControl`): VOD adaptive
  input re-enables the buffering thread after a pause, unlike live HLS.
  VLCKit reference `319ed2c` forwards the Buffering state but does not forward
  the raw cache percentage in that callback. A VOD startup hold remains
  plausible; neither source observation proves enough buffered media or
  uninterrupted playback on this app's pinned TVVLCKit.
- Isolated VOD HLS fixture with Linux libVLC 3.0.20 and 2-second segments:
  after pause at initial decoder readiness, playback stayed at 109 ms and
  nine displayed pictures for the five-second observation, while six new
  segment requests started. The final sampled state was Paused; the first
  briefly still reported Playing despite the frozen clock. After resuming,
  playback reached 3192 ms. This confirms downloading while held for this
  fixture, not a readiness threshold or pause-before-first-frame support.
  Reproduce with ignored `.data/webkit-testbench/probe-hls-pause.py`.
- Repeat that fixture with `START_PAUSED=1` and the stock VLC `:start-paused`
  per-input option: state Paused throughout the observation, media clock zero,
  zero displayed pictures, and six new segment requests. After explicit resume,
  VLC reached 2233 ms and 146 displayed pictures. This confirms the desired
  initial hold is feasible on this Linux fixture; next establish an actual
  buffered-media readiness signal and whether TVVLCKit supports the same behavior.
- Candidate implementation: in the production bridge hold the source-bound
  HLS.js loader on accepted VLC handoff. Release only the same instance,
  video, and source on close, episode action, or rollback. Restarting the
  loader does not call `video.play()` on an ordinary Back. Unsupported or
  native HLS is not modified. Keep VLC caching unchanged for the comparison.
  The user supplied AniTube as an additional real-site input; verify normal
  fallback if that player does not expose a supported loader.
- The controlled PlayerJS fixture (`08-35-09.412Z-b421dab9`) observed one
  stop and one restart, real decoder output, and paused Back return. The
  direct-input fixture (`08-35-54.564Z-c75f489e`) retained capture, Back,
  re-capture, and real website EOF fallback without a loader. Live Teleportal
  (`08-34-57.362Z-13bf16d1`) retained natural VLC EOF and exactly one Starlight
  Next action into episode 93 with decoded output and no old website EOF.
- Live Teleportal at the same 2000 kbit/s / +150 ms conditions
  (`08-34-57.452Z-8e1f1462`): zero new website segment requests during VLC,
  versus four in the extended baseline. First displayed picture at 4.55 s
  versus 8.34 s; 867 displayed pictures and 34.82 s media progress over
  41.76 s wall, versus 83 pictures and 17.44 s over 41.88 s wall. The first
  ten media seconds avoided the baseline picture stall. One 1.51 s
  frame-counter gap remained near 29.24 s. Back returned the original website
  video paused at 35.75 s. This is stand evidence for the loader fix, not TV
  verification or a claim that the network can sustain every stream.
- AniTube, user-supplied page, run `08-36-33.301Z-e24afecb`: episode
  selection opened an Ashdi iframe that loaded `playerjs.js`; the website
  requested an HLS manifest.
  The stand did not accept a VLC handoff in the observation window, so it
  did not test loader suspension for that player. Do not infer native HLS
  or add a new player adapter based only on the manifest request.
- AniTube follow-up `08-39-18.558Z-9ea272b9`: with an explicit Play on the
  selected embedded video, the existing bridge opened the content in VLC
  (185 displayed pictures, 7.075 s). No new `.ts` or `.m4s` browser
  requests were observed during the measurement window; Back returned to
  the paused embedded video at 7.075 s. This verifies the Linux round trip
  without a dedicated Ashdi adapter, but does not isolate the earlier
  timeout or show a before/after loader comparison for AniTube.
- UASerials post-change control, run `08-37-05.937Z-c20b4c97`: the known
  first episode advanced 11.01 s in 11.52 s with no sampled buffering state;
  paused return and re-capture worked. The original fourth-episode symptom
  remains unverified.
- No app build or device check yet. Next input: exact
  UASerials series and whether the failure is during episode 4 or on switching
  to it.

## Apple TV follow-up

The user confirmed testing beta 2.22.3 on Apple TV. Stutter persists on both
Teleportal and UASerials. Keep fullscreen is square in its selected (ON)
state on the first reveal. The exact build suffix and the UASerials title
were not separately confirmed. The Linux reduction in parallel requests
does not establish that the loader fix resolves the reported device stutter.

Separate the follow-up into two checks:

- Inspect the first-layout geometry and native prominent-glass configuration
  of the selected Keep fullscreen accessory. Compare ON and OFF on first
  reveal and re-reveal; preserve the approved light pressed surface and dark
  glyph. A successful compile is not a visual check.
- Correlate the device's playback clock, displayed/decoded picture counts and
  buffering events near the stutter on both websites. Where feasible, confirm
  whether the target site's loader is stopped on the TV path (Linux and
  WebKit may use different HLS backends). Do not infer the cause or pick a
  new caching constant solely from the symptom.

Replace the separate prominent-glass configuration with the same system
button and focus-appearance path as the other controls, using native selection
for ON. Check the selected surface and glyph contrast on Apple TV.
Add numeric `[WebVLC]`
startup samples for the first 45 seconds (at most once per second) under the
existing Debug preference: wall time, media clock, VLC state, decoded audio,
decoded video, presented and lost pictures. No website data is logged.
Capture the window around the stutter on both sites before changing playback.
Neither the shape candidate nor these diagnostics have been built or observed
on Apple TV yet.

Live Diagnostics device capture, beta 2.22.3 Build 53.1 (`8a4dd0b`):
64 unique records from the user-driven recording. Both handoffs reported
`hlsHeld=0`, so the Linux HLS.js stop path was not active for these attempts.
Both runs reached 26 lost pictures around 11–12 seconds of media time,
previously zero, while the sampled media clock continued advancing. The
nearby state 7 corresponds to `VLCMediaPlayerStateESAdded` in the saved
VLCKit header, not playback error. This evidence does not identify the
reason for the new stream event or rule out a shorter buffering gap.
Next compare stream changes and timing at that point, and distinguish a
native HLS source from a missing/ineligible software loader on the TV.

The follow-up beta keeps playback unchanged and logs resolution, audio/video
track counts, demux discontinuities, and frame counters once per second during
startup and at each `ESAdded` callback. Compare the event snapshot with the
following periodic samples: the output size may not update on the event itself.
`hlsState`: 0 not an automatic/iframe hold (or absent), 1 stopped bound HLS.js,
2 direct `.m3u8` URL (native playback path), 3 other direct URL (format unknown),
4 Blob without a supported bound loader, 5 loader already stopped, 6 stop or
state query threw. These are numerical diagnostics; no website URLs are sent.
Next capture one Teleportal startup on the new beta and correlate the
11–12-second window before trying a fixed rendition. No cache tuning in this
stage.

Device capture, beta 2.22.3 Build 54.1 (`c0468fb`): 63 unique records;
the first attempt stopped short of the symptom window. In the second,
at 9.993 s media time (11.695 s wall time), VLC reported `ESAdded` and the
audio/video track counts rose from one each to two each. By 11.994 s
media time both counts returned to one, with 26 lost pictures
(previously zero). Output remained 854×480 and the demux discontinuity
counter remained zero across this window. Both attempts reported
`hlsState=3`, a direct URL with no `.m3u8` suffix recognized by the current
heuristic; the actual input format is unknown in this trace. This
narrows the investigation to stream turnover but does not establish
whether it is a rendition change, track replacement within a rendition
or another input behavior. Identify the input format and correlate
stream IDs/codec metadata or an adaptive switch event before selecting
a fixed-rendition test.

Next capture refinement: add the active audio/video IDs to startup samples
and send the accepted media URL only over opted-in, paired Live Diagnostics.
Do not put the URL in tracked evidence, app-local recent logs or NSLog.
After the next user-driven TV capture, use only a bounded read of that
media response to recognize HLS master/media playlists or a direct media
container by content. If the URL expires or needs additional context, report
that limitation rather than inferring the format or collecting cookies by
default. Compare ID changes around 10 seconds before choosing an A/B.

Device capture, beta 2.22.3 Build 55.1 (`cc2b611`): 105 unique records,
three handoffs. A bounded HTTPS read identified all three exact inputs as
HLS master playlists (two variants for Starlight and three each for the
two other inputs); the Starlight URL has no `.m3u8` suffix. All handoffs
reported `hlsHeld=0`. Starlight added each track type at 10.211 s, the
selected audio ID changed from 3 to 5, and the loss counter rose from 0 to
26. The other inputs each added an audio/video pair and changed selected
audio ID from 1 to 3, with no counted lost pictures in these samples.
Their track events occurred at 2.901 s and 14.533 s of media time
(roughly four seconds after visible playback in both). No output-size
change or reported demux discontinuity accompanied these events; stream
IDs alone do not identify the selected HLS rendition. Since the exact
inputs are variant-bearing masters, a fixed-rendition A/B is now warranted:
keep caching, decoder settings, start position and episode unchanged, and
compare frame cadence and track events. Keep URLs and signatures private.

Implement a Debug-only control (the Debug setting, not a build-channel
check): **Fixed HLS Quality**, OFF by default. When ON, a new automatic web
VLC input requests `:adaptive-logic=lowest`. VLC reference `7912887` has
`AlwaysLowestAdaptationLogic::getNextRepresentation` select the lowest
bandwidth without considering the current representation or bandwidth
estimate. The log `fixedHLS=1` confirms that the option was requested, not
that the TV binary honored it. No changes to caching, VLC seek behavior,
torrents, or website loading. Compare one fresh start OFF and one fresh start
ON for the same episode on each site with Live Diagnostics recording. Check
frame progression and track IDs past the prior stall; if initial quality or
bitrate also differs, do not attribute an improvement to avoided switches
alone. Restore OFF after the comparison.

Using the exact captured Starlight master with Linux VLC 3.0.20 and
unchanged 2000 ms caching, both 12-second runs selected representation 1
first. Auto requested rendition 2 after the first segment and logged
one demux restart; `:adaptive-logic=lowest` continued requesting only
rendition 1 and logged no demux restart. Both set of advertised codecs
were the same. This confirms the bounded A/B control works on the
captured source in Linux VLC; it does not establish Apple TV frame
cadence or that the TV binary honored the option.

User correction: do not force the lowest variant on their gigabit
connection. **Fixed HLS Quality ON** now requests `:adaptive-logic=highest`
for new automatic web VLC inputs, so the A/B is Auto versus the fixed
highest-bandwidth variant. `highest=1` identifies the new option in the
capture. The prior Linux lowest-variant run is historical evidence of a
switch and demux restart, not validation of the highest-mode comparison.
