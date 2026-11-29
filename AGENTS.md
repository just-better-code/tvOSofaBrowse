# Agent instructions

## Project TL;DR

**tvOSofaBrowse** is a local web browser for personal use on Apple TV, designed to make browsing and watching web video convenient with a TV remote. The source repository is public and the app is distributed for personal use outside the App Store. Do not assume a paid Apple Developer membership or introduce App Store publication requirements into implementation decisions.

## Working agreements

- Communicate with the user in Ukrainian.
- Use the Apple TV Simulator by default. Discovering, inspecting, installing, launching, or interacting with a physical Apple TV requires the user’s permission for that work. A request to deploy to a physical Apple TV grants permission for that device work. An instruction to push app changes immediately remains authorization to build, install and launch subsequent changes until explicitly revoked. Historical deliveries in development notes do not grant current device authorization.
- In app-delivery context, unqualified “push” / “запуш” means delivery to Apple TV; an explicit Simulator target takes precedence. A request to push the repository or GitHub means Git remote push.
- Commit completed implementation stages separately, after their requested build/delivery, so each stage can be reviewed and reverted independently.
- On local Linux, prefer a native graphical authorization dialog for necessary administrative actions; never request the system password in chat.
- Git commits are authorized. Immediately push completed implementation stages to the agreed beta PR branch until the user revokes this standing authorization; do not wait for a separate push request. Other Git remote pushes require an explicit request. Git authorization does not authorize merging the PR, updating master, or delivering to a physical Apple TV.
- For changes to web video capture, obtain meaningful evidence on the WebKit stand before pushing playback changes or asking the user to repeat a TV check. Syntax checks and CI success alone are insufficient. Keep unconfirmed fixes local and distinguish website discovery/bridge evidence from native tvOS/VLC verification.
- Preserve automatic signing and the effective local development-team and bundle-identifier settings. Personal values belong in the ignored `Signing.local.xcconfig`; shared configuration uses neutral defaults.
- Add or run tests only when the user asks for testing or verification. Run builds when requested. Report exactly what was checked; compilation or launch alone does not prove an interaction bug is fixed.
- When a task includes a build, finish the code and build before updating the changelog, user guide, or development history.
- Define completion in terms of the user's observable outcome. Ask for user participation when the required observation cannot be made locally; do not claim device verification without evidence.
- Record durable user instructions and confirmed, reusable project workflows here or in linked agent runbooks. Keep temporary task status, personal diagnostics, and implementation chronology in their appropriate documents.
- Stop an ineffective tool path and report its failure. Retry only after changed conditions or a new user instruction; continue independent work. Do not bypass an automatic approval rejection with another tool.

## Tools and task-specific references

- Prefer `rg` and `rg --files` for targeted text and file discovery.
- A local Node.js runtime, when installed, is available at `.data/tools/node/bin/node`; keep its binaries and research fixtures ignored.
- GitHub Actions builds Apple TV Release only. Simulator delivery remains a local, explicitly requested workflow.
- Updates to the default branch build Apple TV Release and automatically publish new marketing versions with their verified assets. Manual dispatch builds artifacts only. Never move stable tags, replace published assets, or republish the same version.
- The separate develop workflow builds PRs labeled `deploy to develop` and publishes an independent test app/source; see [test-channel delivery](docs/DEPLOYMENT.md#automatic-test-app-alongside-stable). Do not hardcode a PR branch or modify the stable release workflow for develop delivery. Keep the test identity/feed separate and retain immutable test tags. atvloadly setup and device observations remain user-side work unless explicitly authorized.
- Keep beta/stable routing in release delivery and package identity. Name features by their behavior, not their rollout status, and do not gate them by channel or app name. Retain feature preferences and explicit Debug-only diagnostic gates.
- Xcode project: `_Project/Browser.xcodeproj`; scheme: `Browser`. Use `xcodebuild` for requested builds and `xcrun devicectl` for device work only with the user’s permission.
- For simulator builds and screenshots, use the [Apple TV Simulator runbook](docs/agent/SIMULATOR_RUNBOOK.md). Keep simulator setup out of the public README.
- For requested device builds, installation, and launch, use the [delivery scripts](scripts/README.md), or the local apple-tv-deploy skill when installed. The device helper builds the local `stable` branch through `.data/stable-worktree`, not the branch currently checked out. Preserve the ignored signing settings. Device IDs and expected app identities belong in ignored `scripts/Deployment.local.env`.
- For history-container backups and Xcode service recovery, read the [Apple TV runbook](docs/agent/APPLE_TV_RUNBOOK.md).
- If a paired Apple TV appears in destination discovery but a sandboxed build cannot see it, follow the Xcode service recovery note in that runbook before changing signing or device settings.
- Torrent playback uses pinned [TVVLCKit](https://github.com/videolan/vlckit) 3.7.3 through a loopback HTTP range server backed by verified libtorrent pieces; completed files open locally. `scripts/bootstrap-vlc-deps.sh` installs the ignored binary. Diagnose playback with safe numeric `[TorrentHTTP]`, `[TorrentVLC]`, and `[TorrentState]` events; inspect [torrent architecture](docs/agent/TORRENTS.md) for resume behavior. Record device observations in development history.
- For streaming stalls, inspect [torrent architecture](docs/agent/TORRENTS.md): prioritize the file head, tail, and requested HTTP range pieces with libtorrent deadlines; sequential download may delay the pieces VLC needs. Do not add a separate media-duration parser without a confirmed format-specific failure.
- Torrent resume positions are app preferences keyed by torrent hash and file index; clear them when Reset, Remove, or Purge removes payloads. The player's held seek buttons must take priority over its general Center-hold context menu.
- Review the background-runtime limits in [torrent architecture](docs/agent/TORRENTS.md) and current Apple documentation before adding Background App Refresh or processing tasks; a system setting alone does not grant continuous libtorrent runtime.
- Keep torrent and VLC diagnostic scaffolding in Debug builds after feature finalization until a separate removal request.
- For complex features, substantial refactors, or work spanning sessions, keep a plan under `docs/agent/plans/` with acceptance criteria, staged work, decisions and evidence. Save resumable checkpoints in that plan and development history during implementation so an unexpected interruption does not lose the current state. Include concrete next edits, interfaces, invariants, unresolved defects and exact validation steps so another agent can resume without reconstructing the conversation. Small fixes and documentation edits do not need a plan file.
- For torrent file selection and cache removal, read [torrent architecture](docs/agent/TORRENTS.md): libtorrent 1.2 supports per-file priority but has no supported per-file delete operation; never unlink an active payload as a substitute.
- Follow the [tvOS interface style guide](docs/agent/TVOS_STYLE_GUIDE.md) for every app-owned screen, dialog, and playback control. Preserve the approved translucent browser menu layout and style. Do not invent a separate theme for a new feature. Prefer native UIKit controls and tvOS focus behavior over HTML for app UI. Keep actual website content in the web view. Use published anonymized references in `assets/readme/`; personal reference photos remain private.
- Use the browser menu's green ON and gray OFF badge for boolean controls in app-owned UI, except the playback panel's Keep fullscreen button: show it as pressed when selected and ordinary when off, without a badge. Align filter badges at the right edge with version text before them, and avoid an extra container around the Ad Block heading badge.
- For uBlock Origin adaptation, target maximum practical full-uBO functionality, not a Lite feature ceiling. Use mobile WKWebView/WebKit capabilities as the planning baseline; record concrete tvOS adapter differences rather than assuming limitations. Distinguish shared engine capabilities from Safari WebExtension host APIs. See [the reference review](docs/agent/UBLOCK_REFERENCE_REVIEW.md) and [roadmap](docs/agent/ROADMAP.md).
- Before implementing each uBlock roadmap stage, inspect relevant existing browser implementations (especially uBlock Origin, Brave and Firefox) and reuse or adapt their proven mechanisms where compatible. Prefer targeted source inspection over inventing an independent solution; record the chosen reference and concrete host differences in development history.
- On app-owned pages, Center activates or confirms the focused item; holding Center opens its context actions; Play/Pause performs that screen's contextual shortcut. In All History, Play/Pause marks a row. In Torrents, Center and Play/Pause both play a focused playable file. Do not impose this mapping on website content or change the existing browser menu controls.
- Keep iframe video in its website player with the website's controls and episode lifecycle unless the user enables automatic web VLC. Use shared VLC for direct main-document video and torrents; place Audio/Subtitles at the right edge. Do not reintroduce a separate native web player, Firefox Account/Sync or YouTube-specific extraction without a new request.
- Reuse `BrowserPlaybackPanel` and `BrowserPlaybackSession` for app-owned playback chrome, typed controls and visibility. Keep transport clocks and modal/video-surface lifecycles in the renderer backend, and share website episode adapters through the bridge rather than duplicating them per renderer. See [unified playback](docs/agent/plans/unified-playback.md).
- For automatic web VLC, use event-armed sampling and 0.1 s actual site playback before pausing the bound source and opening VLC visibly. Do not restore hidden decoder preparation. For manual Next/Previous use a recognized player adapter, then system media commands, then real website EOF as a Next-only last resort. Keep natural VLC EOF separate: completion or close in the last 2 s normally resumes the site 0.1 s before its own end; mid-close returns it paused. Only Teleportal may use the bound Starlight Next adapter instead of website EOF on natural VLC completion. Never submit both actions. Remember Keep fullscreen per top-level site without blocking website-owned fullscreen exit. Keep source/foreground guards and see [the web VLC plan](docs/agent/plans/automatic-web-video-vlc.md).
- Treat the touchpad as a mouse for hover, left click and dragging, without right click. Send directional Arrow keys to website content only in fullscreen; preserve browser directional behavior elsewhere. Use arrows for scrolling with the accepted 1.2-second held-scroll ramp and 1800 points/second maximum; keep swipe scrolling/inertia disabled and preserve pointer-edge scrolling. Preserve per-domain zoom.
- Use native WebKit content rules as the accepted fallback for HTTP(S) workers. Retain page/Blob-worker adapters; do not enable the legacy custom-protocol prototype or replace uBO with Brave's Rust matcher, trust permissions or exemptions without authorization.
- Use Safari Web Inspector for diagnostics; the local safari-tv-debug skill may assist when installed. Do not introduce a custom diagnostic HTTP backdoor. Keep the torrent range server. Gate app-owned Inspector controls to Debug, default ON on Simulator and OFF on physical TV.
- Console input and results can arrive late. Confirm output before repeating a command; an absent initial screenshot is not proof that nothing executed. Do not retry an ineffective Simulator Remote or keyboard-delivery path without changed conditions or a new request. Delivery alone is not proof of app interaction.
- Read `docs/USER_GUIDE.md` for existing user-facing controls, `docs/agent/ROADMAP.md` for planned and rejected directions, and `docs/agent/DEVELOPMENT_HISTORY.md` when past decisions or verification matter. Read only what the task needs.
- Use the [research source index](docs/agent/RESEARCH_SOURCES.md) for Firefox, Brave, uBlock and torrent reference provenance. Local `.references/` snapshots remain available for targeted reading; they may be incomplete or unpinned. Firefox TV is an Android/Fire TV reference, not a tvOS engine. Preserve upstream source integrity and the local saved libtorrent API reference.
- For upstream research, download the needed Git repositories into ignored `.references/` and use local searches instead of repeatedly downloading individual source files. Pin the relevant revision and preserve the upstream files unchanged.
- For Linux WebKit investigations, use the local `webkit-testbench` skill and the [tracked stand runbook](docs/agent/WEBKIT_TESTBENCH.md). Use `--app` for media handoff checks with production scripts, adblock and actual Linux libVLC; observational `--bridge` replies alone are insufficient. Keep real decoder evidence separate from modeled UIKit/modal state and native blocker differences. Keep profiles, signed media context and raw logs ignored under `.data/`.
- Repository skills live under `.codex/skills/`. Load a skill's `SKILL.md` when its workflow applies; keep reusable workflow details and supporting scripts with the skill.
- `.codex/hooks.json` configures a `PreToolUse` hook for `Bash` running `graphify hook-check`; a hook notice does not require a graph query or rebuild, or establish that the graph is current.

## Knowledge graph

The knowledge graph under `graphify-out/` is optional. Prefer `rg` and targeted source reads for routine questions and edits.

- Use graphify only when it helps with a complex architecture or cross-file relationship question, or when the user explicitly requests it. No graph-first query is required.
- Do not automatically update or rebuild the graph after code changes. Update it when explicitly requested or when fresh graph data is needed for a chosen architecture investigation.
- Keep queries focused and output bounded; confirm graph findings in the source because the graph can be stale or partially extracted.
- Local references remain useful through direct reading without graph indexing. Retain them independently of graph maintenance.
- Do not claim graph token savings without measurements against relevant targeted-source workflows; avoid indexing the full reference corpus merely to claim token efficiency.
- This user-selected policy takes precedence over the repository graphify skill's default graph-first and automatic-update workflow.

## Data protection and public documentation

- Preserve browsing history and tab state across ordinary launches. Do not introduce automatic age-based history deletion; history is cleared only through an explicit user action.
- Before changing database paths, fallback order, or retention, follow the device backup safeguards in the runbook. Without permission for physical TV work, do not bypass this requirement with assumptions about the live container; leave dependent migration work pending and explain the missing prerequisite.
- Website state should persist through the website's storage mechanisms; do not turn individual dropdown selections or episode choices into app-specific backup features.
- Keep credentials, cookies, authorization headers, signed URL query values, copied databases, and personal diagnostic logs out of tracked files. Redact sensitive runtime values before publishing diagnostic evidence.
- Use placeholders for machine paths and device identifiers in shared instructions. Keep personal setup details and scratch notes in ignored local files.
- Retain legitimate upstream copyright and attribution. File removal does not erase information already present in Git history; any history rewrite requires a separate user request.

## Agent file layout

- Root `AGENTS.md`: project context, durable rules, tool entry points, and links to task-specific procedures. Keep instructions concise and remove obsolete or conflicting rules. Keep history, dated outcomes, task status and pending questions out of all agent instruction files; record them in development history or the roadmap.
- Nested `AGENTS.md`: instructions specific to that directory, only when needed. `AGENTS.override.md` replaces the instruction file at its directory level; use it only for an intentional override.
- Keep one root instruction source. Personal deployment and signing values belong in ignored configuration files; scratch diagnostics belong in `.data/`, not in a second agent instruction file.
- `docs/agent/`: tracked, sanitized research notes, runbooks, plans, and development history, loaded for the relevant task. Keep personal setup in ignored configuration files and raw diagnostic evidence in `.data/`. Index external research sources instead of committing local upstream checkouts. The user guide lives at `docs/USER_GUIDE.md`; the single project changelog is the tracked root `CHANGELOG.md`. Do not maintain a separate local changelog.
- `SKILL.md`: a focused reusable workflow with a short, specific trigger description; put optional references and scripts beside it.
- `.codex/hooks.json`: executable hook configuration; keep explanatory project policy here. Do not add duplicate agent files or hooks without a concrete need.

## Documentation and versioning

- Write new project documentation in English; keep `docs/agent/ROADMAP.md` in Ukrainian and preserve the recorded language of historical notes. Use the fork name **tvOSofaBrowse**.
- Follow [Common Changelog](https://common-changelog.org/) in `CHANGELOG.md`: `# Changelog`, newest versions first, `## VERSION - YYYY-MM-DD`, and only `Changed`, `Added`, `Removed`, `Fixed` groups in that order, omitting empty groups.
- Write each change as one unnumbered, single-line item starting with an imperative verb, explaining its user impact and ending with relevant Markdown references in parentheses. Order changes by importance, with breaking changes first and prefixed `**Breaking:**`. Merge related changes; omit reverted experiments with no effect on the resulting version.
- Keep release bodies limited to change groups and, when needed, one single-sentence notice before them. Put long explanations in local linked documents; do not add roadmap, process, timeline or source-table sections to `CHANGELOG.md`.
- Keep detailed dialogue history, implementation reasoning, verification evidence and reversals in `docs/agent/DEVELOPMENT_HISTORY.md`; keep planned and rejected directions in `docs/agent/ROADMAP.md`; keep usage instructions in `docs/USER_GUIDE.md`. Link public documents from the changelog when useful.
- Keep process and versioning rules in `AGENTS.md`, rather than mixing them into the changelog or user documentation.
- Keep the installed application version and technical build number visible in the menu; include the actual CI revision when available so the user can identify test updates without logs.
- Use `major.minor.patch`: increment minor only for a substantial, distinct user-visible capability; small additions, refinements and fixes increment patch in the current minor line. The user explicitly classifies unified media controls and shared VLC web playback as minor features, but scoped clearing and Debug Inspector gating as patches. Bundle changes that jointly deliver one feature into one minor version, with patch reset to zero. For example, a feature at `2.16.0` is followed by its first fix or small extension at `2.16.1`.
- Consolidate changes to an unreleased version into its single changelog entry rather than inventing intermediate patch releases. Use the user-selected development version recorded in development history; resume release numbering only after release confirmation.
- Automatically update `CHANGELOG.md` and both Debug and Release `MARKETING_VERSION` settings whenever a user-visible feature or logical bug fix is completed, without waiting for a separate request. Record only the behavior delivered by the resulting version, and update the user guide or development history when needed.
- Documentation or formatting changes alone do not increment the application version. Keep Debug and Release `MARKETING_VERSION` consistent. Treat `CURRENT_PROJECT_VERSION` as a separate technical build number, not the user-facing fix number.
- Preserve the retrospective changelog baseline documented in development history. Do not reinterpret reconstructed logical versions or historical fix IDs as proof of release publication or implementation order.
- Distinguish commit/package dates from implementation dates in dialogue history. Do not invent release dates, Git tags, published releases or verification results. Retrospective changelog entries do not establish separately published releases or tags; distinguish them from actual GitHub releases in the release notice.

## Instruction maintenance references

- [OpenAI: AGENTS.md discovery and scope](https://learn.chatgpt.com/docs/agent-configuration/agents-md)
- [OpenAI: concise instructions and task-specific references](https://developers.openai.com/blog/rethinking-skills-and-prompts-for-gpt-6-astra)
- [OpenAI: skill structure and progressive disclosure](https://learn.chatgpt.com/docs/build-skills)
- [OpenAI: execution plans](https://developers.openai.com/cookbook/articles/codex_exec_plans) — an archived example, adapted to this project's working agreements rather than copied verbatim.
