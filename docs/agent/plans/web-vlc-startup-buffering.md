# Web VLC startup buffering

## Outcome

Open fullscreen VLC immediately, show buffering without advancing the
position or playing audio, then start automatically from the captured
position and play smoothly. Avoid fixed startup delays. The reported
stutter affects Teleportal and UASerials across episodes; no specific
episode is required.

## Next checkpoint: rendition comparison

1. Use the latest beta containing the web player's **Video Quality** menu. With
   [Live Diagnostics](../LIVE_DIAGNOSTICS.md) recording, play the same
   episode twice on each site: Auto and Best Quality (fixed
   highest-bandwidth rendition). Start each pair at the same position and
   play past the original symptom window. Leave caching and decoder
   settings unchanged. The mode is saved per website, and Best Quality
   is the default.
2. Correlate audible or visible skips with media time, displayed/lost
   pictures, `ESAdded`, active track IDs, and demux discontinuities.
   `qualityMode=0` means Best Quality was requested, not that VLC honored it.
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

## Follow-up: enumerate available renditions

The player offers **Auto**, **Data Saver**, and **Best Quality** (the
default), preserving the original HLS master. The follow-up is to enrich
this menu with the resolutions actually available and compatible with the
device, including 1440p and 2160p when offered. An explicit resolution fixes a rendition at that resolution;
if several are compatible, prefer the highest advertised bitrate at
that resolution. Hide the selector when there is no choice of rendition.
Preserve the selected rendition's associated audio and subtitle groups.

Do not use a resolution cap as an exact rendition selection. Until the
playlist is enumerated, do not claim that individual resolutions are
selectable or that the menu detects single-rendition inputs.
