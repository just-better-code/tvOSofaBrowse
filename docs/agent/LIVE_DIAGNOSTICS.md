# Live Diagnostics on the local network

The Apple TV sends outbound HTTPS batches to one paired receiver. The TV does
not open a port and the receiver cannot send commands. Both **Debug** and
**Live Diagnostics** must be ON for sending. Live Diagnostics defaults OFF.

## Pair once

On the Linux computer with Avahi running (`avahi-publish-service` is provided
by `avahi-utils` on Debian/Ubuntu), substitute its actual local IPv4 address:

```sh
python3 scripts/live-diagnostics.py --bind 192.168.1.10 --pair
```

1. Leave the pairing command running in a terminal. It advertises the receiver
   on the LAN and accepts one pairing attempt, not diagnostic records.
2. On Apple TV turn on **Tools → Debug → Live Diagnostics**. If you already
   have a paired receiver and want to replace it, select **Pair Again**. Allow local
   network access if prompted. The TV and terminal show the same six-digit code.
   No IP address or code is entered on the TV.
3. If the codes match, type `y` and press Enter on the computer, then select
   **Confirm** on the TV. If the codes differ, cancel on both ends. On success,
   stop the pairing command with Ctrl-C. Successful pairing turns Live
   Diagnostics ON. Later, when turning it back on, choose **Use Paired
   Receiver** to reuse the saved pairing without restarting discovery. Use
   the same address and port to record.

## Record and stop

1. On “start recording,” run `python3 scripts/live-diagnostics.py --bind 192.168.1.10`
   in a long-running local terminal. Start a new run for each capture.
2. Reproduce the issue on Apple TV. The receiver records timestamped JSONL once
   diagnostic events are available; there is no connection test or traffic
   while both the queue and the event source are idle. Recent queued events
   can be delivered for up to 60 seconds after they were recorded.
3. On “done,” stop the listener with Ctrl-C and use the private file it prints.
   Turn **Live Diagnostics** off when done to discard the in-memory pre-roll.

Receiver identity and capture files are ignored under `.data/live-diagnostics/`.
Do not expose the port beyond the trusted LAN or attach raw logs to an issue.
The current sender includes existing diagnostic events, numerical HLS/VLC
telemetry and the exact media URL accepted by VLC (which may include a
temporary signature). The media URL is private-stream only. It does not
collect site cookies or page content.
Use `stream` and `sequence` to identify a duplicate batch or dropped events.
If the LAN address or receiver identity changes, pair again. The previous
manual pairing code is no longer accepted.


## Night Mode audio-filter evidence

`[TorrentVLC] compressor` uses `mode=0` for Off, `1` for Soft and `2` for Hard.
The configuration event includes the selected preset's threshold, ratio and
makeup gain. Configuration read-back alone does not establish filter operation.
Exact upstream module-selection, initialization and removal messages produce
`selected=1`, `initialized=1` and `removed=1`. A periodic `snapshot=1` repeats
cumulative counts for that player generation, plus skip/pipeline-error counts
and the latest observed output format's PCM status. Counts are cumulative,
not a direct inspection of the current filter graph. Compare them across
snapshots and with decoded-audio progress. Even successful initialization and
decoding do not measure sample processing or establish audible improvement.
