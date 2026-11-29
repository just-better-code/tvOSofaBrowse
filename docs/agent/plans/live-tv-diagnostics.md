# Live Diagnostics transport

The paired outbound HTTPS transport is implemented. The operational and
instrumentation instructions live in [Live Diagnostics](../LIVE_DIAGNOSTICS.md).
This document records the retained architecture rather than an active backlog.

- The existing Debug options panel exposes independent Debug and Live Diagnostics
  toggles. Live Diagnostics defaults OFF; both switches must be ON to send.
- LAN discovery runs only for explicit pairing. Both sides confirm six digits
  derived from the receiver certificate and a fresh TV nonce before saving the
  credential. Later sessions can reuse that pairing.
- HTTPS batches pin the paired receiver certificate. The TV has no diagnostic
  listener and the receiver cannot issue app commands.
- A bounded in-memory queue retains up to 128 events for 60 seconds. Switching
  either control OFF cancels delivery and clears the queue. The receiver writes
  private JSONL under ignored `.data/live-diagnostics/`.
- Existing app event producers, local log persistence, reports and background
  probes are removed. The shared `BrowserDebugLog` function remains available
  for temporary instrumentation; there is no default media URL collection.

Earlier capture and implementation evidence remains in development history.
This cleanup did not build, deliver or exercise a paired TV session.
