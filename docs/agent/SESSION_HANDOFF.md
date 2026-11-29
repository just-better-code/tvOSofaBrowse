# Session handoff

Updated 2026-11-29. Read [AGENTS.md](../../AGENTS.md), inspect `git status` and
recent commits, then consult the [backlog](ROADMAP.md). Do not resume old plan
instructions without a current request.

- Development version: 2.22.5. Confirm both project settings before version changes.
- Fixes pending TV verification: Night Mode persistence, VLC session retention
  on temporary view disappearance, cursor-shape flicker.
- Routine logging is removed. Paired delivery remains; see [logging](LIVE_DIAGNOSTICS.md).
- Startup stuttering: user reports resolution with forced high bitrate.
  Further uBlock expansion is not planned. Other priorities are in the backlog.
- GitHub CI builds Apple TV Release. Default-branch pushes can publish a new stable
  version; manual dispatch creates artifacts. Labeled PRs use the separate test
  identity/feed. Simulator delivery is local. Check workflow source before use.
- Signing, device configuration and receiver credentials are private local data.
  Use [deployment](../DEPLOYMENT.md) and [delivery scripts](../../scripts/README.md).
- Git push does not deliver the app. This snapshot does not authorize merge,
  release publication or physical-TV delivery.

Earlier releases, measurements and session decisions remain in
[development history](DEVELOPMENT_HISTORY.md). Historical delivery is not current
device authorization.
