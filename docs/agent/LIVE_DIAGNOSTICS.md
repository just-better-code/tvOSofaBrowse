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
The application has no built-in event producers after the diagnostics cleanup.
Enabling the switches alone produces no traffic. Pairing and the transport remain
available for focused investigations; add a temporary producer as described below.
The transport does not save logs in the app container or preferences. Existing
files from older versions are not automatically deleted.

Use `stream` and `sequence` to identify duplicate batches or dropped events.
If the LAN address or receiver identity changes, pair again.

## Add a temporary event

Import `BrowserPreferencesStore.h` in the native source being investigated and
call the existing entry point at a meaningful state transition:

```objc
BrowserDebugLog(@"[Playback] deactivated positionMs=%lld state=%ld",
    (long long)positionMs, (long)state);
```

This is an example, not an installed producer. `BrowserDebugLog` formats and
queues the message only while both Debug and Live Diagnostics are ON. The
transport adds time, app version/build, revision, stream and sequence metadata.
There is no category allowlist to edit and no need for a second logger, file,
network client, report screen or background task. Messages over 2048 UTF-16 code
units are discarded. The pre-roll is bounded to 128 events and 60 seconds;
delivery is asynchronous and an unavailable receiver does not block playback.

Prefer numeric facts and fixed event/category names. Do not pass raw error
objects, VLC messages, request headers, cookies, page content, storage values,
file paths or signed media URLs. If a specific investigation requires private
context, agree the exact scope with the user first and use only the paired
stream; never commit that context or publish it in console/CI output.

Function arguments are evaluated even when logging is disabled. For expensive
observations, guard collection at the call site:

```objc
#import "BrowserLiveDiagnostics.h"

if (BrowserPreferencesStore.debugEnabled && BrowserLiveDiagnostics.enabled) {
    // Collect only the bounded, sanitized facts needed for this investigation.
    BrowserDebugLog(@"[Playback] decodedVideo=%d", player.media.statistics.decodedVideo);
}
```

Use an existing event callback where possible. Add polling only for a concrete
measurement, with a bounded lifetime and cleanup on every exit. For page-side
facts, use Safari Web Inspector first. If native correlation is needed, add a
small temporary message handler with source/document validation and a fixed
payload schema; do not reinstall generic storage or DOM interception.

Record the question, producer locations and removal condition in development
history or a task plan. During an authorized capture, distinguish configuration
success from actual decoding, sound, UI behavior and device verification. Remove
the temporary producer and its counters/timers after the investigation, keeping
this shared transport available. Stand and deployment tools retain their own
private run artifacts; this cleanup concerns app-owned runtime logging.
