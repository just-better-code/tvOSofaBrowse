# Web VLC startup buffering

## Next milestone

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
- Planning only: no playback change, build, device check, or new reproduction
  has been performed for this milestone. Next input: exact UASerials series and
  whether the failure is during episode 4 or on switching to it.
