# Diagnostics cleanup

## Scope and acceptance

Retain opt-in LAN receiver pairing, bounded transport and a simple native logging
entry point. Remove existing app-owned event producers, diagnostic polling,
temporary probes and their report UI. Preserve playback, blocking, storage,
background transfers and upstream vendor sources. Document how to add a small,
temporary, sanitized event. Reconcile current documentation and the roadmap;
ask the user before deciding the status of uncertain old work.

No build or tests requested. Source review is the validation scope. Native
behavior remains unverified; do not claim runtime acceptance from this cleanup.

## Stages

1. Inventory producers and distinguish diagnostic state from functional state.
2. Remove instrumentation while retaining transport and receiver controls.
3. Update the logging guide, user guide and durable agent instructions.
4. Reconcile the roadmap with implementation evidence and user answers.
5. Review the complete diff and commit the finished stage.

## Checkpoint

Implementation and documentation cleanup are complete locally. Existing native
log calls, VLC verbose logger/snapshots/launch experiments, startup statistics
polling, website storage/DOM probes, saved-log reports, runtime-media reflection
reports and background probes/probe-only requests are removed. The Debug and
Live Diagnostics controls and certificate-pinned outbound transport remain.
BrowserDebugLog forwards arbitrary sanitized categories without local persistence.
Adblock preparation/coverage status remains an on-demand product view; upstream
runtime debug emission is disabled. Functional clocks, decoder startup-failure
checks, input guards, cookies, SQLite operations, torrent checkpoints and real
background transfer tasks remain.

Review: inspect the source diff and search app-owned source for remaining log
producers and deleted symbols; run git diff --check. No builds, automated tests,
WebKit runs, delivery or native verification were requested or performed. This
is instrumentation removal, with no media capture policy/algorithm changes.
Both marketing versions stay at the existing unreleased 2.22.4.

The roadmap is reduced to current user-reported issues and explicit questions;
do not mark old defects verified or resolved based on source alone. Pending user
answers: Teleportal/UASerials startup, cookies/login restart, tab restoration,
Keep Alive reliability; whether optional UI/uBlock ideas should remain deferred.
Once answered, edit ROADMAP.md and record the decision in development history.
Current local branch: feature/nignt-mode-fix. No open agreed beta PR destination;
keep the stage local under the current remote-push authorization boundary.
