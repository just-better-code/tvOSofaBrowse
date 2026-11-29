# Live Diagnostics transport

Both Debug and Live Diagnostics must be ON. Live Diagnostics defaults OFF.
Explicit LAN pairing verifies six digits and pins the receiver certificate.
Outbound HTTPS delivery has no TV command listener. The in-memory queue holds
up to 128 events for 60 seconds; disabling either switch clears it.

No event producers or local reports remain. Add temporary events through
`BrowserDebugLog`. Instructions: [Live Diagnostics](../LIVE_DIAGNOSTICS.md).
Implementation/capture history: [development history](../DEVELOPMENT_HISTORY.md).
