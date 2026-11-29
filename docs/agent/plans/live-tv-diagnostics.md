# Live Apple TV diagnostics

## Outcome

Add a separate **Live Diagnostics** ON/OFF row in the existing Debug menu.
It defaults OFF and does not enable itself when Debug is enabled. Both
switches must be ON for network diagnostics. Turning either OFF disconnects
the stream and clears any pending network records. Existing local reports
continue to follow the Debug switch alone.

1. The operator asks to start recording. Start a listener on the authorized
   computer and create a private JSONL file.
2. The opted-in app connects outbound to the paired listener over TLS. The
   operator reproduces the symptom. Include a short, bounded in-memory
   pre-roll for context.
3. When the operator says recording is done, stop the listener and report the
   saved file. Do not offer remote commands, a listener on Apple TV, public
   upload, or collection while the receiver is not running beyond the bounded
   pre-roll. An absent receiver must not interfere with playback.

## Data and pairing

- Turning Live Diagnostics on opens pairing if no receiver is saved; with a
  saved receiver, confirm reuse or choose to pair again. There is no separate
  pairing row. LAN discovery and the six-digit confirmation mean no IP address
  or long secret is typed
  with the remote. The short code is only for initial confirmation, not
  the persistent credential. Do not send diagnostics before confirmation.
- Pair the TV with an explicitly configured local receiver and verify the
  receiver's identity before sending any records. Do not silently trust a LAN
  advertisement or fall back to plaintext.
- The user permits sensitive data in this private stream, including URLs and
  cookies when relevant to an investigation. Do not collect unrelated
  credentials by default or reuse the local Debug log buffer for sensitive
  records. Keep pairing settings and capture files out of Git, CI artifacts
  and public reports. Sanitize any excerpts shared in chat or documentation.
- Use timestamped, versioned records with a category, sequence number and
  source revision. Bound buffering and record drops rather than blocking the
  UI, bridge or decoder for a slow receiver.

## Stages and acceptance

1. Implement the receiver, pairing, switches and transport; verify locally
   that toggling either switch OFF and stopping the receiver cuts the stream.
   Verify wrong receiver identity is rejected and files are owner-readable
   only. No physical TV access without authorization for the capture.
2. Connect existing numeric VLC startup records and source-bound HLS hold
   events. On a user-authorized TV session, capture one startup on Teleportal
   and one on UASerials using the agreed start/stop exchange. Check that media
   time, decoded and displayed pictures, state and HLS loader events can be
   correlated across the stutter.

Checkpoint: the user confirms that the Linux machine and Apple TV share the
LAN. The receiver advertises only during explicit pairing. Both sides derive
the six-digit confirmation from the leaf certificate and a fresh TV nonce;
the receiver accepts one challenge per run and the operator confirms at both
ends before storing the new credential. The old manual token is not used.
The application sends bounded HTTPS batches using a pinned leaf certificate
and the pairing token. The Python receiver writes private JSONL.
The Debug menu exposes independent opt-in and pairing, and the stream includes
numeric VLC startup and source-bound HLS-hold results. See the
[receiver runbook](../LIVE_DIAGNOSTICS.md). Native packaging and a real paired
session remain unverified.
