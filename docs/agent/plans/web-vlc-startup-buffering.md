# Web VLC startup buffering

## Outcome

Open fullscreen VLC immediately, show buffering without advancing the
position or playing audio, then start automatically from the captured
position and play smoothly. Avoid fixed startup delays. The reported
stutter affects Teleportal and UASerials across episodes; no specific
episode is required.

## Next checkpoint: rendition comparison

1. Use the latest beta containing **Debug → Fixed HLS Quality**. With
   [Live Diagnostics](../LIVE_DIAGNOSTICS.md) recording, play the same
   episode twice on each site: OFF (automatic) and ON (fixed
   highest-bandwidth rendition). Start each pair at the same position and
   play past the original symptom window. Leave caching and decoder
   settings unchanged. Restore OFF afterward.
2. Correlate audible or visible skips with media time, displayed/lost
   pictures, `ESAdded`, active track IDs, and demux discontinuities.
   `highest=1` means the option was requested, not that VLC honored it.
   If startup bitrate changes, do not attribute any improvement solely to
   avoided switches. If both modes stutter, investigate track replacement
   and buffer readiness separately.
3. For any playback fix, preserve the website's 0.1-second eligibility,
   the acknowledged source pause, the original start position, Back and
   episode completion. Keep torrent startup unchanged. Do not add hidden
   decoder preparation or a second start seek.

## Acceptance

- Compare decoded frame cadence and startup wait on both sites. Cover Back
  during startup and ordinary episode completion.
- Confirm the result on Apple TV in an authorized session; Linux evidence
  does not establish tvOS decoder timing or UIKit behavior.
- Keep raw traces and signed URLs under ignored local storage. See
  [development history](../DEVELOPMENT_HISTORY.md#hls-startup-and-track-turnover)
  for completed investigations and evidence.
