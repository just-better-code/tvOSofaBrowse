# Live Diagnostics on the local network

The Apple TV sends outbound HTTPS batches to one paired receiver. The TV does
not open a port and the receiver cannot send commands. Both **Debug** and
**Live Diagnostics** must be ON for sending. Live Diagnostics defaults OFF.

## Pair once

On the Linux computer, substitute its actual local IPv4 address:

```sh
python3 scripts/live-diagnostics.py --bind 192.168.1.10 --pair
```

This creates a private receiver identity, prints the receiver URL and pairing
code, then exits. Keep the pairing code private. On Apple TV open
**Tools → Debug → Pair Diagnostics Receiver** and enter both values. Saving
leaves Live Diagnostics OFF; turn it on explicitly. Allow local network access
if prompted. Use the same address and port to record.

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
The current sender includes existing diagnostic events and numerical HLS/VLC
telemetry; it does not automatically collect cookies, URLs or page content.
Use `stream` and `sequence` to identify a duplicate batch or dropped events.
If the LAN address or receiver identity changes, pair again.
