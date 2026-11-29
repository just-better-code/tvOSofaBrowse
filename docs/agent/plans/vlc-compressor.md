# VLC Night Mode implementation reference

Night Mode is implemented in the shared VLC player as one persistent ON/OFF
choice, initially OFF, for web video and torrents. The preset uses -24 dB
threshold, 10:1 ratio, 6 ms attack, 250 ms release, 4 dB knee, 0.2 RMS/peak and
+12 dB makeup. Changing it reopens the current input while preserving position,
rate, volume and pause state. Failed configuration retains the active player
and saved choice. See [Video](../../USER_GUIDE.md#video).

## Core adapter

`BrowserVLCCreatePlayer()` in `BrowserVLCCompressor.m` creates an ordinary player
when OFF. ON uses a separate library requesting PCM, discovers the supported
core symbols and audio output, and checks each variable write/read-back before
attaching media. The compatible ABI declarations live in `BrowserVLCCoreCompat.h`.
Do not replace those functional checks with assumed success or private player
struct offsets. A partial configuration is discarded before ordinary playback.

Reference revisions: VLC `79128878ddb2c280bbb6c89c76a46b31a80ade1c` and VLCKit
`319ed2c0724e3d4c4d34889a62fef1ae269491bc`. The inspected local framework also
contains the version string `3.0.23-2-47-g738f288a1c`; this is distinct from proving
it is the exact bootstrap archive. The existing runtime compatibility guard
remains. Source provenance and earlier binary comparisons are recorded in
[development history](../DEVELOPMENT_HISTORY.md) and the
[research source index](../RESEARCH_SOURCES.md).

## Diagnostics and evidence

The old launch-argument experiments, verbose VLC logger, message parser,
associated counters and periodic snapshots are removed. They are not required
to configure the compressor. Add temporary sanitized events only for a specific
investigation through [Live Diagnostics](../LIVE_DIAGNOSTICS.md#add-a-temporary-event).
Configuration read-back is not proof of audible compression. Native listening
and Home/return behavior are not established by this source cleanup.
