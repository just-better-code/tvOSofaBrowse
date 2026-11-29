# VLC Night Mode reference

One persistent ON/OFF choice applies to web video and torrents; default OFF.
Preset: threshold -24 dB, ratio 10:1, attack 6 ms, release 250 ms, knee 4 dB,
RMS/peak 0.2, makeup +12 dB. Toggle reopens the input with position, rate,
volume and pause state retained. Failed configuration preserves the active player.

`BrowserVLCCreatePlayer` uses a separate PCM library when ON. The core adapter
checks revision, symbols, audio output, variable writes and read-back before
attaching media. Partial configuration is discarded. Do not remove these checks
or introduce player-struct offsets. ABI declarations: `BrowserVLCCoreCompat.h`.

References: VLC `79128878ddb2c280bbb6c89c76a46b31a80ade1c`, VLCKit
`319ed2c0724e3d4c4d34889a62fef1ae269491bc`; inspected local framework string:
`3.0.23-2-47-g738f288a1c`. See [source provenance](../RESEARCH_SOURCES.md).

Research, reversals and evidence: [history](../DEVELOPMENT_HISTORY.md).
Old launch experiments, verbose logger and snapshots are removed.
Temporary logging: [guide](../LIVE_DIAGNOSTICS.md). Configuration success does
not establish audible compression or native interaction correctness.
