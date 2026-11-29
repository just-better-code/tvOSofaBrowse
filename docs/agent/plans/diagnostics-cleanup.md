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

The roadmap is reduced to current reports and explicit user decisions. The user
confirmed startup stuttering resolved by forced high bitrate and is satisfied
with uBlock; further expansion is off the active backlog. Keep Alive is unused
and deferred. Login persistence after restart is untested. Remove the generic
tab-restoration task without claiming device validation. Discuss remaining ideas
one at a time with concrete behavior and purpose. History search is rejected because typing
on TV is inconvenient. Period filters, date grouping and returning to the newest records are combined
as one low-priority history-navigation item, with no implementation request.
Keep existing history selection/bulk deletion in the backlog as unclear, per
user instruction; no specific improvement is defined. Contextual hints are rejected and removed from future work. Icon explanations on focus are also rejected. Nonmodal action feedback is retained at low priority, with no implementation
request. The user currently sees no focus-restoration problem, so remove that task
without claiming exhaustive verification. The user also confirms Back/Menu is
working correctly; remove that task. An optional favorites grid is retained for later at medium priority, with no
implementation request. Fallback thumbnails (site name/domain and icon when
a screenshot is unavailable) are included in that same item by user decision.
The user reports smooth movement but blinking cursor type and requests a fix.
A local fix removes the arrow reset before asynchronous hover replies; native
verification remains pending. Address suggestions from history/favorites are retained for later at medium
priority, with no implementation request. Listing torrent links found on the current page is also retained at medium
priority, with no implementation request. The old generic WebKit reorganization item is removed: the main component
separation and unified playback are already implemented, while further bridge
source splitting has no requested scope. All optional backlog questions in
this review are resolved; keep the recorded priorities and unclear item.
Current local branch: feature/nignt-mode-fix. No open agreed beta PR destination;
keep the stage local under the current remote-push authorization boundary.
