# Development history

Implementation evidence and decisions, organized by topic and then by development sequence. Dates below are the recorded implementation/observation dates; artifact numbers are retained where needed to identify what was actually built. They do not establish publication, release tags or current authorization. Completed scope and deferred work are not repeated as active tasks here: consult [ROADMAP.md](ROADMAP.md), [USER_GUIDE.md](../USER_GUIDE.md) and the [coverage matrix](plans/ublock-runtime.md).

Build/install/launch proves delivery only. Controlled fixtures, live Inspector observations and user reports are identified separately; missing or failed observations are not passes. Historical physical-TV deliveries do not renew device authorization. Personal URLs, query values, cookies and diagnostic files remain outside tracked documentation.

## Navigation

- [Filtering and workers](#ublock-and-network-adapters--2026-10-11), [JavaScript/input/cookies](#javascript-input-and-cookies).
- [Playback](#website-playback-unified-controls-and-shared-vlc), [UI and tabs](#browser-ui-tabs-scrolling-and-application-maintenance).
- [Delivery and diagnostics](#diagnostics-delivery-and-synchronization), [release/preparation records](#2026-11-07--brave-preparation-lifecycle-around-ubo-implementation-checkpoint).
- [Automatic VLC development](#2026-11-15--implement-an-opt-in-iframe-to-vlc-trial-2220), [latest fixes and backlog decisions](#2026-11-29--share-the-opt-in-vlc-feature-between-stable-and-beta-2222).

## Version interpretation and accepted direction

- Retrospective baseline: upstream `e245b8f` is represented as 2.0.0; the initial snapshot is 2.15.22, grouping 15 feature groups and 22 fix groups. These are reconstructed logical versions, not proof of individually published binaries or ordered fix chronology.
- On 2026-10-11, the user classified unified media controls and shared VLC web playback as minor features, and scoped clearing/Inspector gating as patches. Normalize scoped clearing 2.20.0 → 2.19.19; separate-player removal 2.20.1 → 2.19.20; shared VLC 2.21.0 → 2.20.0; Inspector gate 2.22.0 → 2.20.1; EOF fix 2.22.1 → 2.20.2; VLC cookie context 2.22.2 → 2.20.3.
- The async/uBlock development sequence was subsequently mapped from 2.22.0/2.23.0/2.23.1/2.24.0/2.24.1 to 2.21.8/9/10/11/12, then consolidated with later development artifacts into one unreleased 2.21.0 entry. Original artifact labels in evidence below identify historical packages, not additional releases. No tags or Git history were rewritten.
- The user finalized the current uBlock scope at 2.21.0 on 2026-10-11 and deferred its remaining adapters. This scope decision does not establish complete uBO equivalence or public publication; the earlier autonomous-completion request does not activate deferred work.
- Rejected directions: separate native AVPlayer fullscreen web playback (2026-10-11), iframe-to-VLC episode continuation after failed Next/EOF checks (2026-10-11), manual filter entry from the TV remote (2026-10-11), Firefox Account/Sync and YouTube-specific extraction (2026-10-10), PiP and iCloud synchronization (2026-10-01). Google Drive file sync is a separate implementation described below. Local backups remain intact.
- Accepted user outcomes: held scrolling at a 1.2-second ramp and 1800 points/second felt comfortable; per-domain zoom was accepted; the autoplay policy fix allowed the next episode to start with sound; saved player volume survived fullscreen transitions. These are scoped user observations, not exhaustive site/device tests.

## uBlock and network adapters — 2026-10-11

### 2026-10-11 — Full-uBO runtime foundations and broad filtering (2.21.0)

User authorized implementation of the Ad Block/uBlock roadmap and Simulator delivery. Preserve native WebKit protection and add a pinned parser, 153 registered scriptlet/helper descriptors with dependency closure, and the full uBO procedural task/action engine from the supplied 1.75.1.10 snapshot (exact commit unavailable). Vendor only required source, licenses and deterministic generated assets. Pin and flatten official uAssets filters.txt plus all ten include files by individual SHA-256; the bundled source is trusted, remote AdGuard and local custom filters are untrusted. This enables broad library selection, not proof that all scriptlets work on tvOS.

Use serialized JavaScriptCore compilation outside the page, native preprocessor environment for ublock/safari/mobile, source/line metadata and explicit unsupported accounting. Retain advancedRulesText and advanced-only converter results; compile full source lists independently for advanced selection/exception handling. Inject MAIN wrappers and isolated scripts/cosmetics at document start, preserving other user scripts. Add remembered hostname exceptions covering subdomains, global/effective policy separation, early navigation/response preparation, stale async callback rejection, page-cache policy markers/reload, capped redacted Debug events and native Coverage/My Filters controls. Batch CSS/procedural work; defer procedural full-document scans over 15,000 elements. Destructive DOM actions require reload to restore page content.

Build initially failed at sandboxed simulator discovery with CoreSimulator permission errors; an elevated build succeeded. Final 2.21.0 Debug Simulator build, install and launch succeeded. No app tests, filter behavior observations, Release build, Git remote push or physical-TV work. Later entries record network integration, extended scopes and subsequent coverage; broader adaptations are now deferred in the roadmap.

### 2026-10-11 — Preserve navigation during Ad Block preparation (2.21.4)

On feature/ublock after merging master iframe controls, the user requested the about:blank fix and explicitly prohibited physical-TV delivery. Source inspection found a navigation race: setAdBlockEnabled invalidated asynchronous loadRequest policy preparation, then reloaded the current WebKit document while it was still blank. Keep a pending request until WebKit navigation starts, defer source/setting refresh during preparation or loading, avoid initialization reloads of non-HTTP documents, and recheck current enabled/rules state before applying protection. Ignore completion/policy events from an older document while a replacement request is pending; stop, native start-page loading and history traversal cancel obsolete preparation.

Debug Simulator 2.21.4 build, install and launch succeeded. The first opening remained blank for roughly two minutes while WebKit compiled the enabled filter lists. A short process sample showed background ContentRuleListStore compilation with an idle main thread, rather than a main-thread deadlock. Safari Inspector subsequently showed the requested Example site C URL, document.readyState complete, a populated body and visible html/body. A direct simctl screenshot showed the actual Example site C page. The native Simulator window screenshot was stale/white and must not be used as evidence of the current rendered frame.

A second process launch restored 14 compiled chunks without filter conversion, compiled advanced coverage and recorded scriptlet/cosmetic observations. The process was running behind the simulator home screen, so a second foreground-page observation was not established. Cold filter compilation latency remains; do not claim instant first navigation or proof that every original TV failure shared this race. No automated app tests, repeat iframe playback checks, Release build, physical-TV delivery or Git remote push. Private diagnostic logs and samples remain under .data/; do not publish browsing or tracking values.

### 2026-10-11 — Remove manual filter entry from TV settings (2.21.5)

The user requested removal of custom-filter addition because typing filter syntax with a TV remote is inconvenient. Remove Edit My Filters, its entry/clear dialog and the unused filter-writing API. Hide the My Filters source row when no previously saved rules exist; retain existing saved rules and their enable/disable switch without deleting preferences. Keep the bundled requested-gap rules and preset filter sources. Debug Simulator build, install and launch succeeded. No menu interaction observation, automated tests, Release build, physical-TV delivery or Git remote push. The user explicitly prohibited TV delivery during this work.

### 2026-10-11 — Open pages before filter compilation (2.21.6)

The user requested immediate page navigation with currently available protection, followed by background filter preparation and reload. Replace navigation-action/response completion gates with immediate policy decisions. Retain installed rules while asynchronous preparation runs; apply the latest policy and reload only the matching requested URL when preparation changes rules/scripts. Defer the reload only until WebKit reaches that URL, rather than waiting for all resources/iframes to finish. Cached synchronous preparation still precedes the navigation decision and does not schedule an extra reload. Stop, start-page loads and history traversal invalidate obsolete preparation; redirects update the policy URL. Initial loading may expose ads before the protected reload, and reload can interrupt playback or unsaved site input; this is the user's requested tradeoff.

Final Debug Simulator 2.21.6 build, install and launch succeeded. Direct simulator frames showed Example site C populated with the banner before preparation, then populated without that banner after preparation. Private numeric/source logs showed restoration of 14 native chunks, advanced coverage and scriptlet events. This observation used existing compiled native caches; no deliberately forced cold-cache timing run, automated tests, playback checks, Release build, TV delivery or Git remote push. Keep the earlier roughly two-minute cold native compilation finding separate from this run.

The user asked whether compilation blocks remote control. Source inspection found no Ad Block/loading gates in BrowserRemoteInputController or BrowserDOMInteractionService; parser/native rule compilation runs on background queues. Installing prepared WebKit rules/scripts occurs on the main thread, and the resulting reload can briefly disrupt interaction. Existing loading guards remain for native media messages/system track commands; compilation itself does not set the page-loading flag. Remote responsiveness during compilation was not directly measured.

### 2026-10-11 — Full upstream network matching core (2.23.0)

Resume network work after the user's JS priority stage. Vendor the complete static network engine, dynamic hostname firewall and URL filtering engine with their dependency closure; preserve upstream sources/notices and record pinned digests. Bundle 20 modules separately from the page parser. Adapt top-level PSL discovery to the portable pinned implementation; supply JSCore timer, decoder and hostname-normalization host APIs without rewriting upstream modules. Use a dedicated serial worker, compiled-list caching and unchanged enabled-source/trust provenance. Include DNS/HOSTS lists, conditional sections, continued lines, parser error accounting and noop fallback to static filtering. Preserve dynamic URL, then firewall, then static priority. Keep direct resource redirects/URL transformations outside this limited hostname URL shim.

Hook the native navigation-action path with capability-checked frame access, current document generation and a 250 ms asynchronous fallback. Explicit main_frame/sub_frame matches can cancel navigation; disabled/site-excepted policies bypass the core. Do not block the UI while compiling or matching. Existing WebKit rule lists still handle other resource paths, so matching-core completeness does not establish full cross-backend allow/noop or strict generic document semantics. Fetch/XHR and site third-party controls were added in the later stages below. Coverage shows this boundary and core availability/count.

Initial build/install/launch succeeded but startup diagnostics reported core unavailable. Diagnose the generated export map: trailing commas in upstream named exports emitted an empty property. Skip empty export entries, regenerate assets, and rebuild. Swift Debug condition was missing; add it to Debug only for bootstrap diagnostics. Final Debug 2.23.0 Simulator build/install/launch succeeded and startup logged available=1, filters=230765, cached=0, error=0. This confirms actual core compilation, not request-rule correctness or playback/remote interaction. No app tests, warm-cache timing experiment, Release build, TV work or remote Git push.

### 2.24.0 — stage 1: fetch reply bridge (2026-10-11)

Added a capability-checked page-world reply handler and fetch preflight adapter in every frame. Native frame origin and current policy drive upstream matching; stale replies cancel, bounded missing replies allow native networking. Only URL/method/type reach the host, without bodies, headers or cookies. Simulator build, installation and launch succeeded. Normal startup reported bridge=1 and fetch=1, XHR=0. No application tests or request-blocking interaction checks were run. XHR follows in a separate stage commit within this feature version.

### 2.24.0 — stage 2: asynchronous XHR (2026-10-11)

Added native-prototype XHR interception through the shared network reply bridge. Request metadata comes from native frame context; bodies stay in-page and are snapshotted before waiting. Allowed requests retain WebKit responses/cookies/CORS; blocked requests use synthetic error/loadend, status 0 and DONE. Pending abort, reopen, pagehide and timeout cancel the gate; timeout includes the decision delay. Native constructor identity remains intact. Synthetic gate events have isTrusted=false, and allowed loadstart is delayed until native send. Sync XHR and workers remain native/outside this gate. Final Simulator 2.24.0 build, installation and launch succeeded; startup observed bridge=1 and fetch=1/XHR=1. No request-blocking interaction tests, application tests, Release build or physical TV work. Existing native rule lists can still block a core allow; cross-backend equivalence is not delivered.

### 2.24.1 — advanced script stack and startup stabilization (2026-10-11)

Read-only physical-TV Inspector exposed RangeError at the injected script closing IIFE. A reconstructed isolated runtime with 132844 records reproduces Maximum call stack size exceeded on JavaScriptCore with a 256 KiB thread stack; identical JSON-packed records execute. The standalone synthetic regression also checks escaped-string round-trip and succeeds. Pack records through JSON.parse rather than a giant object-array expression.

Apply ready native rule chunks before waiting for network/advanced compilation; reject late upgrades after policy/generation changes. Fingerprint bundled filters by content and length instead of delivery timestamps. One cache-key transition still requires cold compilation: observed native chunks at about 110 seconds after first launch; warm launch restored 14 chunks and applied them 4 ms later, with network cached=1 available about 0.5 seconds later. Advanced script compilation still takes additional time and may trigger a reload; no universal instant-start claim.

Debug Simulator build/install/launch succeeded. Example site D Inspector showed installed fetch/scriptlet sentinels; repeated reloads showed no RangeError, but external player syntax errors and failed requests remained. Live checks observed allowed data fetch, blocked analytics fetch, fetch abort, blocked XHR and allowed same-origin HTTP status 200. Matching correctness for every site request and physical-TV behavior after this fix are unverified. The user temporarily deferred workers while this stabilization was performed; later worker stages resumed that work.

### XHR cancellation stabilization and version correction (2026-10-11)

Live Simulator checks exposed OPENED (1) after aborting an XHR still waiting for a filter decision. Native abort does not reset a request that has never been sent; retain virtual UNSENT (0) after synthetic abort, including reentrant abort, and reject send after synthetic completion until open creates a new request. Ten isolated gate regression scenarios pass (allowed/blocked fetch, late reply after abort, missing reply fallback, XHR guards/abort, blocked completion, reopen, timeout, POST snapshot and pagehide/resume). These mocks do not establish all native XHR semantics.

On Simulator, WPT xhr/abort-after-send.any.html and xhr/event-loadstart.any.html each visibly reported harness OK and one PASS, with native startup reporting fetch=1/xhr=1. The abort-event-order.htm result was not observed (Simulator was on Home); no crash report was found and the available browser logs did not establish a cause. Do not count that attempt as a passed test. Full WPT, worker, physical-TV fixed-build behavior and episode automation remain unverified. Synthetic events remain untrusted and native loadstart remains delayed by the gate.

Final Debug artifact 2.21.12 was built, installed and launched only on Simulator; Example site D rendered visibly with its website player. No physical-TV deployment or Git remote push.

### 2.21.15 — classic Blob dedicated worker requests (2026-10-11)

Connect supported same-realm JavaScript Blob dedicated workers through private transferred MessageChannels. Inject the reusable installer before executing the original script with importScripts, preserving its directive prologue; retain a separate entry Blob URL so immediate site revocation does not race execution. Worker fetch and asynchronous XHR reuse full-core decisions, bounded fallback, cancellation and parent pagehide/pageshow control. Explicit terminate closes the channel and releases owned URLs. Diagnostics count readiness, bypasses and unready bridges without recording request URLs or payloads.

Coverage is limited to text/javascript and application/javascript Blob entries; HTTP/module/shared/service/nested/cross-realm Blob workers retain native paths. The worker observes a generated Blob location, and bootstrap importScripts is subject to site CSP; these are concrete compatibility limits, not transparent full worker coverage. No compatibility claim was verified on a real site worker.

Verification: ten controlled isolated-realm worker bridge scenarios and ten existing page fetch/XHR gate regressions passed. They cover initial requests, allowed/blocked fetch, blocked XHR, strict directives and site messages, lifecycle cancellation/resume, bounded fallback, termination cleanup, unchanged option getters on bypasses and MIME bypass. They do not model WebKit CSP, true thread scheduling or full Worker WebIDL behavior. Final Debug 2.21.15 build, install and launch succeeded on Simulator with the original Example site D URL requested at launch. Launch does not establish page rendering or live worker filtering. No physical-TV work, Release build or Git remote push. Cookie forced-restart investigation remains deferred.

### Live Simulator worker probe — 2026-10-11

The user opened Safari Inspector on Example site D for the classic-worker probe.

Executed a disposable classic JavaScript Blob worker from the Inspector console and revoked its original URL immediately. Screenshot visibly confirmed: worker adapter=true, original strict directive=true, ordinary echo preserved, allowed httpbingo fetch returned ok=true, DoubleClick fixture fetch rejected TypeError, and four probe messages before explicit termination. The stack-name probe for the blocked request returned false, so the rejection alone does not distinguish full-core adapter blocking from native WebKit blocking. Report Only CSP warnings for Blob worker/importScripts/connect appeared without preventing this probe. This is real WKWebView worker execution evidence for this page policy, not coverage of enforcing CSP, HTTP/module/shared/service/nested workers, lifecycle stress or every network decision. No source change, build, version bump or physical-TV action was needed.

### 2.21.16 — nested and module Blob workers (2026-10-11)

Enable the Blob worker adapter inside an instrumented worker whenever the runtime exposes Worker and the required Blob/channel APIs. Child transports relay only URL/method/API and event metadata through parent channels to the original native frame context. The full-core host keeps deriving origin/top context from WebKit. Readiness terminates at each parent record and reports one event, avoiding duplicate descendant counts at every hop.

Module Blob workers retain WorkerOptions.type=module, credentials and name. Their generated root imports a synchronous setup Blob dependency followed by a retained original Blob module entry, rather than concatenating site source into a classic wrapper or awaiting a dynamic loader. This preserves module strictness/scope and installs API interception before original static dependencies execute. HTTP entries are still not refetched or replaced; shared/service workers and foreign-realm Blob URLs remain outside this path. Module import fetches use native resource filtering, not the fetch/XHR adapter. Additional Blob loads remain subject to CSP; worker location and module import.meta.url expose generated aliases. No transparent identity/CSP equivalence claim. The module graph design follows the HTML worker module model: https://html.spec.whatwg.org/multipage/workers.html .

Add worker self-close notification/disposal, dispose channels on nonpersisted document pagehide, retain suspend/resume for back-forward cache, and roll back partially installed constructor/URL/terminate wrappers when descriptors are incompatible.

Verification: 16 isolated-realm worker scenarios passed with Node's experimental SourceTextModule harness (node --experimental-vm-modules scripts/check-ublock-workers.cjs); ten existing page fetch/XHR regressions also passed. New cases cover actual module linking/evaluation order, module-local declarations/strictness/import.meta, nested classic and nested module transport, inherited lifecycle cancellation, once-per-worker readiness, self-close cleanup and noncached document disposal. The fixture isolates constructor/URL/XHR prototypes across realms and models onmessage as well as listeners. These checks do not model real WebKit CSP, Worker WebIDL conversion, thread scheduling or native nested-worker support.

Final Debug 2.21.16 Simulator build/install/launch succeeded with the Banshee Example site D URL passed to launch. Live post-delivery interaction was not verified: two Safari CUA getApp calls timed out (-10005). The earlier 2.21.15 real classic-worker probe remains evidence only for that version/path. No TV work, Release build or Git remote push.

### Live verification of 2.21.16 — 2026-10-11

After user-assisted console input, Safari Inspector on the 1080p Apple TV Simulator showed all eight expected expanded-worker probe messages: dependency adapter=true; root module adapter=true, scoped=true, strict=true, nestedAvailable=true; ordinary fixture echo; blocked advertising fixture TypeError; classic child adapter=true; module child adapter=true; and successful httpbingo fetch ok=true from both children. The earlier inline run also displayed WORKER_EXPANDED_DONE with messages=8; the manually pasted file displayed the same eight results in the observed snapshot. No new worker error, adapter SyntaxError or RangeError appeared. Existing console errors were the previously investigated external fullscreen.js/player_down.js top-level returns and a page fetch rejection at the intentional adapter block branch.

This confirms live WKWebView module setup ordering before a static dependency, native nested-worker availability on this Simulator, successful classic/module child bootstrap and message/fetch operation on the current page. The advertising rejection does not independently distinguish full-core matching from native WebKit blocking. Enforcing CSP, broader lifecycle stress, HTTP/shared/service workers and physical TV remain unverified. No source change, new version, build or commit was needed for this observation.

Diagnostic correction: earlier CUA reads/screenshot did not show the test input/result, so it was reported as not executed. The later console contains that inline input and its successful results; delivery or observation was delayed. Do not treat absent initial AX/screenshot output alone as proof that input never executed, and never retype a potentially pending command merely because no result is visible. User instruction still requires stopping failed actions and reporting them rather than retry loops. The disposable manual probe is saved privately in .data/worker-check/live-probe.js.

### 2.21.17 — extended domain applicability

Remove the domain-pattern rejection for entity, regex/path and ancestor rules. The runtime uses the same pinned PSL as the full core, with its trie generated at asset build time; handle multi-label/public-private/exception suffixes and subdomain entities. Match regex/path targets according to upstream StaticExtFilteringHostnameDB and scriptlet ancestors from location.ancestorOrigins. Exclusions precede positives. Cosmetic ancestor matching is not introduced beyond upstream semantics.

Production parser/runtime checks passed for entity, private/exception PSL, hostname regex, path regex/literal path, scriptlet ancestor matches and exclusions, and misleading hostname suffixes; all ten page and sixteen worker regressions passed. Debug Simulator 2.21.17 build/install/launch succeeded. The first sandbox invocation could not access CoreSimulatorService; an authorized invocation outside sandbox succeeded. No live site correctness claim, physical TV work or Git remote push. HTTP-worker host adapters remain investigation, not delivered.

### 2.21.18 — native action observations and dynamic policy reuse

Connect WebKit _webView:contentRuleListWithIdentifier:performedAction:forURL: to Debug-only numeric/capped action records, capability-check each BOOL getter, omit URLs and chunk identifiers, and report native action counters in Coverage. This callback observes applied actions, not all allowed requests, request type, worker origin or exact filter source/line. Upstream references: WKNavigationDelegatePrivate.h, _WKContentRuleListAction.h and NavigationState.mm under https://github.com/WebKit/WebKit/tree/main/Source/WebKit/UIProcess . Retain no runtime URL/cookies in records.

Cache dynamic host/URL rule strings in the full core and reparse only when changed. The production network bundle passes static exception, dynamic URL/hostname precedence, noop, removal, repeated policy and compiled-cache restore checks. Debug Simulator 2.21.18 build/install/launch succeeded. Live Simulator unified-log observation showed eighteen Browser native-resource-action callbacks with blockedLoad=1; this confirms runtime callback delivery on Example site D, not HTTP-worker-specific coverage. Safari AX access succeeded but Develop Simulator selection closed its menu without opening Inspector; stop this path rather than retry. The alternate redacted unified-log read succeeded. No physical TV or remote push.

### 2.21.19 — fetch query pruning

Deliver upstream filterQuery/removeparam modifiers on nonblocked GET/HEAD fetch in pages and supported Blob worker descendants. Native reply and page reconstruction independently constrain changes to the query of the same origin/path/fragment. Preserve headers/credentials/cache/redirect options using native Request construction, keep POST bodies/native path unchanged, retain action/cancellation/fallback semantics and modifier exceptions. XHR, navigation and other native resources do not apply the modifier result through this adapter; this stage did not deliver general redirects or response changes.

Production full-core checks passed encoded and duplicate query parameters, fragments, removeparam exception, POST skip and blocked-request skip. Eleven page gate checks include Request option preservation and cross-origin/path rejection; sixteen worker regression scenarios passed. Debug Simulator 2.21.19 build/install/launch succeeded. No live modifier fixture verification or TV/remote push. No new diagnostic server.

### 2.21.20 — legacy scriptlet surrogates

Include the pinned upstream redirect resource registry and its 21 text-injectable JavaScript resources in generated scriptlet library (174 entries including helpers). Preserve original GPL notices, resource aliases and requiresTrust metadata; compile aliases before suffix normalization as well as through .js token names. No downloaded list code executes, no global eval injection, and this stage does not implement general network redirection.

All library code parses; controlled checks pass noeval/nofab/popads/popads-dummy/google-ima names, google-ima3 alias, google-ima3-dai trust restriction and exceptions, and functional anti-adblock/noeval/popads stubs. Bundled compilation now accepts 9468 scriptlet and 7354 cosmetic rules; unknown scriptlet-name rejections fall from 69 to zero. Remaining 137 extended rejections comprise 130 HTML response-filter capability rejections, one other syntax rejection and six response-header filters; the initial report grouped the first 131 as syntax; the response-delivery accounting stage below corrected this. Extended-domain regression checks pass. Debug Simulator 2.21.20 build/install/launch succeeded; broad site/advertisement API integration remains unverified. No TV or remote push.

### 2.21.21 — site third-party policy and requested Hraimo removal

Add persisted host policies Block/Allow/Noop/Use Parent, with longest-parent inheritance and the same host rules sent to the upstream dynamic core. Append third-party block or ignore-previous-rules to every native chunk; Noop uses standard chunks. Cache separate native variants without rebuilding the full core for policy-only changes. Preserve a standalone dynamic chunk when no source lists are enabled. WebKit rejects combining if-top-url and unless-top-url, so select policy variants per top-page view rather than invalid intersected triggers. This UI surface did not deliver general URL/destination/type policy reconciliation.

Remove the requested embedded Hraimo list, resource references, loader, blocked-host contribution and source identity; retain My Filters and downloaded lists. Bump native cache generation to v12 to avoid reusing removed rules.

Actual Foundation policy source passes validation, hierarchy/noop, host boundaries, native action shapes and JSON persistence checks. The generated full network core passes existing precedence/exception/cache/query-modifier regressions. Final Debug Simulator 2.21.21 build/install/launch succeeded. No complete menu/policy interaction observation was recorded for that initial delivery; the follow-up below establishes only a partial Allow result. The on-screen Simulator remote and unchanged ineffective Escape path were stopped. Its unreliability is recorded in AGENTS.md and .data/simulator-remote.md. No physical TV or Git remote push.

Follow-up live observation: user found the four technical action names unclear. Action rows were also discarding rowDetailProvider output, hiding the saved policy; support opted-in action detail, show effective/inherited mode and Preparing, use plain action names and mark the selected action. During user-assisted Allow testing, the Simulator preference contained allow while only the standard/block compiled manifests existed. Previous console blocks were still from the old document. Native compilation completed later and applied fourteen chunks; iframe navigation decisions used dynamic-host and allowed them. Final console evaluation failed with noWindowsAvailable and was not retried, so CryptoJS load completion and page correctness remain unverified. No stack-overflow message appeared in the initial observed snapshot. The previously diagnosed external SyntaxErrors were also visible.

Persist converted static chunks under their exact filter-source identity, validate cached shapes and regenerate on a changed identity. New policy variants reuse conversion output instead of parsing every source again; actual WebKit variant compilation still takes time. Final clarified-menu/cache build, install and launch succeeded on Simulator. Do not claim measured speedup or full live backend equivalence.

### 2.21.22 — distinguish parsing from response delivery limitations

Enable response-body parsing in the pinned parser, reject successfully parsed HTML and response-header rules under dedicated pending-delivery reasons, and expose bounded named counts in Coverage. Do not execute either response-filter class or treat this as implemented response rewriting. Fixtures distinguish valid HTML/header filters, unknown scriptlet and malformed HTML syntax. The full pinned list retains 137 unsupported rules: 130 response-body, six response-header and one syntax; no scriptlet-name rejection. Extended-domain regressions pass. Debug Simulator build/install/launch succeeded. No physical TV or remote push. Live popup layout has not been observed after delivery.

### 2.21.23 — strict-document decisions and requested simple default menu

Retain pinned upstream traffic.js strict-block and validateStrictBlock helpers with original GPL notice; call them for main_frame after dynamic URL/firewall evaluation. Preserve explicit/generic important/exception precedence, hostname boundary/end matching and rejection of tokenless or path-only generic strict blocks. Show a UIKit Page Blocked by Ad Block explanation via an optional delegate callback for the active tab; do not claim a temporary bypass. Cancel obsolete policy-generation navigation decisions and evaluate main-page site exceptions using the destination instead of the previous page.

Production bundle checks pass sixteen explicit/generic/important/exception combinations, generic path versus explicit document behavior, tokenless filters, FQDN and hostname boundaries and dynamic allow. Existing network-policy/modifier regressions passed before the native changes. Simulator build/install/launch succeeded; no live blocked-dialog interaction was recorded.

User found the third-party policy explanation unclear and requested its removal and explicit default. Remove the long description, show hostname only, rename the first inherited choice Default, keep the selected checkmark, effective setting row and Preparing. Default with a parent override reports the inherited action; without one it uses filter lists. Final 2.21.23 build/install/launch including this menu change succeeded. No physical TV or Git remote push. Previous Allow runtime preference is preserved rather than changing the user's selection silently.

### Final third-party labels — 2026-10-11

The intermediate Default/Follow Parent labels were superseded by **Block (Strict), Allow (Soft), Use Filters (Default) and Inherit**. Inherit is not Soft because it may inherit Block; no parent override means static filtering. The hostname-only message, selected-mode checkmark, effective-setting row and Preparing indicator remained. Preference values were preserved. Debug Simulator build/install/launch succeeded for the text-only change; no additional screenshot or interaction check was performed.

### Brave-inspired network-engine optimization — unreleased 2.21.0, 2026-10-11

Reviewed restored Brave iOS request_blocking.ts/JavaScriptFeature/native tab bridge, Swift WebFilters managers, Rust bridge and WebKit download wrapper. Brave's inspected request-blocking adapter injects in page frames and invokes original fetch/XHR after a native decision; no complete legacy-protocol HTTP-worker cookie/cancellation solution was found. The page-download helper keeps the native web-view session and completes once on cancellation, but is a download API rather than an all-resource interceptor. The useful engine pattern is a serialized ready-state cache, detached candidate construction, newest-group validation and continued use of the existing engine. Do not copy Brave's 60-second batching delay, first-party exemptions or full-permission mask into our uBO host.

Applied this pattern to the existing pinned full-uBO engine, not a replacement Rust matcher: persist its upstream toSelfie state with typed-array/Map/Set/RegExp reconstruction; validate host format, upstream selfie version and exact bundled engine/PSL fingerprint. Restore directly from the ready snapshot; corrupt snapshots fall back to compiled records, and incompatible caches rebuild from source. Each candidate owns a separate JSContext, serial queue and weakly held timer bridge; optimization and serialization finish before publication so the active decision queue remains responsive. Main-queue generation checks publish only the newest candidate. Failed candidates retain the previous engine; replies queued on a retired engine reevaluate on the installed one. Runtime loader now discards obsolete preparation replies before updating summaries or compiling page helpers.

Requested checks: Node full-core precedence, exceptions, modifiers, fresh-VM snapshot/corrupt-format fallback, strict-document cases, fetch/XHR lifecycle and classic/module/nested Blob-worker harnesses passed. New scripts/check-ublock-network-runtime.py extracts the actual production Swift class, changes only its cache directory, builds a disposable macOS JavaScriptCore bundle and verifies cold/snapshot/compiled-fallback branches, responsive old-engine matching during a 25,000-rule candidate, newest-generation wins and failed replacement retention. With --full, the bundled list plus one synthetic rule measured 1,981 ms cold, 163 ms snapshot, 404 ms compiled fallback in the last local run; these are single macOS fixture observations, not TV benchmarks or complete page-startup times. A Node/V8 comparison had slower JSON snapshot restoration than compiled records, so performance claims are explicitly JavaScriptCore-specific.

Final Debug 2.21.0 Simulator build, install and launch succeeded. The actual Simulator startup log confirmed network available=1, filters=230765, cached=0, snapshot=0, prepare-ms=2053, error=0 on first cache creation. A follow-up Simulator launch confirmed network available=1, filters=230765, cached=1, snapshot=1, prepare-ms=493, error=0: ready-engine preparation decreased from 2,053 ms to 493 ms. This measures engine preparation, not total app or website startup, and is not a physical-TV benchmark. No native app UI/physical-TV interaction was verified in the optimization delivery, no physical TV or Git remote push. Changelog remains one unreleased 2.21.0 entry, with the cache/background-rebuild changes merged into its existing startup fix.

### Reference-first roadmap work and navigation rule explanations — unreleased 2.21.0, 2026-10-11

User requested inspecting existing browsers before implementing uBlock roadmap stages and recording that instruction in AGENTS.md. Added a durable reference-first instruction. Targeted Brave iOS request_blocking.ts inspection still shows boolean native request decisions with original allowed fetch/XHR transport, not replacement-resource delivery. This does not establish that every Brave platform lacks redirects. Avoid inventing a new transport solely to fill this gap; general redirect/surrogate delivery remains pending.

For the decision-diagnostics substage, reused the pinned uBlock traffic.js pattern: its shouldStrictBlock returns the winning decision and logData together and passes logData.raw to the blocked-document explanation. The host previously discarded that data. Retain the winning raw filter for main-frame matches; use the upstream firewall/URL engine toLogData for dynamic decisions. Do not read the static engine's final probe after strict precedence has selected another result. The existing native alert displays that rule (maximum 512 UTF-16 units plus ellipsis); no visited URL, rule text or dynamic URL is added to console logs or page bridge replies. Existing active-tab, document/policy generation, bounded reply and site-exception guards remain in force. Rule text is reconstructed upstream syntax, not exact original list/line attribution. No temporary bypass or surrogate networking added.

Verification: network matcher checks and strict-document checks passed, including 16 precedence combinations, winning explicit/generic filter attribution, important/exception selection, dynamic host/URL rules, noop fallback, rejected strict probes, ready snapshot restoration and absence of reconstruction on ordinary resource matches. The fixture uses supported wildcard dynamic URL type; upstream rejects main_frame as an explicit dynamic URL rule type. Debug 2.21.0 build/install/launch on Simulator succeeded. Actual dialog display/focus with a real blocked navigation was not observed; no physical TV or Git remote push. Changelog stays consolidated at unreleased 2.21.0.

Optimization commit: `ccd79c3`. Winning-rule explanation commit: `bb849f8`.

### Scope acceptance and final delivery — 2026-10-11

The user accepted finalizing the delivered scope at 2.21.0 and deferred broader adapters to the roadmap. Both Debug and Release MARKETING_VERSION were checked as 2.21.0; the requested final Debug Simulator build, ready, installation and launch stages succeeded. No new runtime changes or application tests were needed for finalization; no physical TV or Git remote push occurred. Commit: `b9d7f37`. Earlier fixture/live evidence keeps its original scope and does not prove the still-unobserved dialog/policy/CSP cases.

## HTTP(S)-worker research and browser references — 2026-10-11

### Native HTTP-worker prototype — 2026-10-11

Continue from the detailed HTTP-workers handoff, not repeated Inspector input. Read-only runtime selector checks established legacy custom-protocol registration on the installed Simulator. A disposable WebExtension construction probe crashed and was stopped; use a separate UIKit fixture for the alternate custom-protocol path. The synthetic HTTPS worker kept its original URL and relative import, allowed fetch/XHR and rejected a request blocked by the actual shipped full matcher. Synthetic cookie transport is not faithful yet; the real Browser adapter is not enabled. Record the full evidence and open cookie/context/cancellation/redirect boundaries in plans/ublock-http-workers-handoff.md. The isolated test app has no Browser history/cookie store and is removed after its runner finishes. No physical TV or Git remote push.

### Native-host fidelity matrix — 2026-10-11

Extended the disposable fixture rather than enabling global HTTP(S) registration in Browser. Both nonpersistent and persistent stores of the isolated test bundle produced the same cookie gap: the WK cookie store contains worker_probe, intercepted requests lack it, and synthetic Set-Cookie does not enter WK storage. Persistence mode therefore does not fix the prototype. Credential intent survives: HTTPShouldHandleCookies is false for omit and true for same-origin/include in this same-origin fixture. No cookie values or Browser storage were read.

Confirmed in two fixture runs:
- Classic HTTP worker location and relative importScripts retain original HTTPS URLs.
- Module worker import.meta.url and static dependency retain original URLs; allowed module fetch succeeds.
- Nested HTTP worker location and allowed fetch succeed.
- Worker response CSP connect-src none rejects a forbidden fetch with TypeError before it reaches NSURLProtocol.
- Synthetic 302 redirect reaches its allowed target; another redirect to a static full-core blocked target rejects TypeError. Real-server redirect/authentication/referrer rules are still unverified.
- Abort returns AbortError to worker JavaScript. The delayed protocol still delivers its response; stopLoading arrives after delivery. JS rejection does not prove transport cancellation. The fixture reports transportCancellation=false separately rather than claiming success.

Fixture improvements: serialize matcher-result snapshots with its queue, guard protocol callbacks against stopLoading, distinguish early transport cancellation from normal completion, and preserve timeout output without automatic retry. Runner supports --persistent, uses only its own app/store, removes the test app, and records mode-specific ignored logs. Final Browser 2.21.0 launch succeeded after research. Changes are research harness only, no production behavior or changelog increment.

Production gate remains cookie/storage/credential fidelity, trustworthy frame/type/store attribution and transport lifecycle. Do not solve it by indiscriminately copying every WK cookie into a global request header or claiming the successful synthetic matrix proves ordinary-site compatibility. Shared/service worker coverage and real-network TLS/CORS/partitioning remain unverified.

### Prototype disposition and reference integrity

The HTTP-worker prototype (`bef26f9`) and fidelity matrix (`4016321`) were research-only; no production custom-protocol adapter was enabled. Reproduction: `scripts/check-ublock-http-worker-host.m` and `.py` (`--persistent` for the disposable fixture). After browser-reference review, the user accepted native WebKit fallback for HTTP(S) workers. Cookie/storage transfer and real transport cancellation remain unshipped defects; successful identity/import/CSP/redirect fixtures do not establish real-network TLS/CORS, partitioning, authenticated traffic, reliable frame attribution or Shared/service-worker equivalence. Full-core page/navigation and supported Blob adapters remain separate delivered paths.

Brave reference cleanup reduced 30,625 files / 731.58 MiB to 1,002 original files / 9.56 MiB; 29,623 irrelevant files were removed. Retained SHA-256 hashes and both root licenses passed integrity checks. The manifest is `.data/brave-reference-pruning.json`. The initial slice lacked iOS modules. Later, seven missing trees were restored from the unchanged complete Downloads extraction/archive: BraveShields, BraveShared, Data, Brave/WebFilters and native ios/browser, ios/web, ios/web_view. All 1,077 copied original files passed SHA-256 checks. Waiting-for-source instructions were therefore obsolete. `REFERENCE_SCOPE.md` documents the slice; the exact Brave archive commit remains unknown, and the slice is not a buildable checkout.

Targeted Firefox ContentBlocker used WKContentRuleList. Targeted Brave request_blocking.ts/JavaScriptFeature/bridge checked page fetch/async XHR and invoked the original allowed transport. Its WebKit download wrapper retained native session/cancellation but was not an all-resource interceptor. No faithful custom-protocol worker cookie/cancellation solution was found in those files; this is not a claim about every Brave platform. Brave's ready-state caching/background replacement pattern was adopted above; its 60-second batching, first-party exemptions, broad permission mask and Rust matcher were not copied.

Firefox iOS reference revision: `371a1b51c54645dbcbd7ad41d1479c7a9e5850f8`; the reduced `.references/firefox-ios-research/` preserves core source and provenance in FIREFOX_IOS_IFRAME_RESEARCH.md. Firefox TV is an archived Android/Fire TV reference with no established commit, not a tvOS engine. Source, UI resources, tests, architecture and licenses were retained; unrelated CI/translations/release tooling were removed.

Optional reference-graph work was authorized historically, but no graph update is implied by later code/reference edits. Structural/inventory helper details remain in the ignored graphify-out scripts. AST parsing is partial; token savings against targeted-source workflows were not measured.

## JavaScript, input and cookies

### 2026-10-10 — First asynchronous WebKit stage

Version 2.18.22 follows the completion result/error pattern in the local Firefox iOS WKWebViewExtensions.swift and MetadataFetcherHelper.swift at revision 371a1b51c54645dbcbd7ad41d1479c7a9e5850f8. Add a runtime-adapter API whose reply runs on the main queue exactly once, with a two-second asynchronous deadline. Track document generations across explicit loads, reload/history commands, provisional/committed navigation and web-process termination; changed generations, runtime identity or URL produce cancellation instead of delivering old data. No Firefox source was copied and content worlds were not changed.

Move media diagnostics presentation, fallback media pause and YouTube page configuration into completion flows. Preserve the order of YouTube configuration parsing and network extraction. Check the originating active web view, document generation and URL before delayed diagnostics or extraction completion can present UI/playback. Preserve no-page and failed-diagnostics feedback; suppress cancellation UI. Accepted scrolling constants and remote input are unchanged.

Scope: this completes the first staged migration discussed with the user. The legacy synchronous JavaScript method remains for DOM interaction; cookie collection/restoration and the DOM video-activation polling loops remain subsequent stages. No website-data fallback, storage path or retention changes were made.

Review: inspect the source diff, migrated call sites and remaining synchronous references; run git diff --check. No build, tests, simulator/device launch or interaction checks were requested or performed. The optional graph was not updated. Runtime responsiveness and delayed-result behavior was not observed in this stage. Plan: plans/async-webkit.md.

Following the user’s deployment request, the Debug build succeeded with unchanged automatic signing, and version 2.18.22 was installed and launched on the test Apple TV. No interaction tests were run; asynchronous diagnostics, media pause and stale-result behavior was not observed in this stage. The user clarified that agreed code changes in the ongoing roadmap work should include test-TV build, installation and launch without another reminder; that authorization applied to the then-active TV session, not to later revoked work.

### 2026-10-11 — Asynchronous WebKit operations and script registration (2.22.0)

The user prioritized the asynchronous-operations and managed-scripts roadmap items before continuing the full network engine. Remove BrowserPumpRunLoopUntil and the synchronous JS/cookie APIs. Convert DOM hit testing, target-blank handling, click sequencing and editable field collection to callbacks. Scale cursor coordinates inside the DOM request instead of a separate blocking innerWidth query. Fetch title, placeholder, value and submit metadata in one request. Apply document/URL/runtime cancellation and asynchronous timeouts to both JS entry points; check active tab, overlays and selection generation before delayed native actions. Guard Done/Submit against document changes. Keep the accepted iframe website-player bridge and event sequence.

Fetch, archive and restore cookies asynchronously. Preserve the stored archive on fetch failure; protect saves with a short application background task and save-generation checks. Restore the legacy archive at startup only, rather than overwriting the live persistent cookie store on every foreground/active callback. Gate initial loadRequest asynchronously until restoration completes (bounded at two seconds); no nested run loop or main-thread wait. Pending writes continue after a restoration timeout. Native WebKit storage paths and browsing history are unchanged. VLC requests and torrent imports handle cookie-fetch failures explicitly.

Register scripts under diagnostics, interaction-media-fullscreen and ublock components in a fixed order. Updates replace owned components rather than identify scripts by source prefixes. Centralize script construction with explicit timing, frame scope and optional named WKContentWorld capability checks. Retain page world for diagnostics that intercept site storage and the coupled interaction/media/fullscreen bridge that exposes page APIs and relays frame messages. Retain the named isolated uBlock world when runtime selectors are available; do not silently relocate page-dependent scriptlets. Physical runtime capability and separate extraction of the coupled bridge are not claimed verified.

Final Debug 2.22.0 Simulator build, install and launch succeeded. Source review found no remaining BrowserPumpRunLoopUntil or synchronous JS/cookie callers. No automated tests or remote/text-input/playback interaction checks, Release build, physical-TV delivery or Git remote push. Network integration was a separate subsequent stage.

### 2026-10-11 — JS lifecycle stage 1, 2.21.13

Confirmed stale-result hazards when same-document URL or selected tab changes A→B→A. Added an independent UI JavaScript epoch for tab selection and invalidated document results on URL KVO before queued replies execute. Network request lifecycles are not canceled by tab selection. Text dialogs now retain a token and original connected DOM element, rejecting replacement nodes, newer prompts and obsolete tab/document epochs.

Verification: nine native regression cases using extracted production Objective-C methods, deterministic runtime doubles and tvOS 18.2 Simulator Foundation passed: normal/duplicate delivery, document change, URL ABA, tab ABA, Back, Forward, Stop, timeout and late reply. Four production-JS prompt-body fixtures passed in Node: ordinary input/events, disconnected target, newer prompt and contenteditable. These do not establish full UIKit or real WKWebView interaction behavior. Debug 2.21.13 built, installed and launched on Simulator; no physical TV or remote Git push. Cookie archive compatibility was reproduced separately and fixed in the following cookie stage.

Firefox iOS local reference: BrowserKit/Sources/Shared/Extensions/WKWebViewExtensions.swift uses completion-based evaluation and explicit content worlds; Client/TabManagement/Tab.swift getSessionCookies uses the asynchronous native cookie store. This is source comparison to the retained snapshot, not a claim about current upstream.

### 2026-10-11 — cookie lifecycle stage 2, 2.21.14

The actual cookie archive produced by archivedDataWithRootObject:requiringSecureCoding:NO was rejected by the secure convenience decoder with NSCocoaErrorDomain 4864 because NSHTTPCookie does not adopt NSSecureCoding. Reproduced on macOS Foundation and tvOS 18.2 Simulator Foundation using synthetic fixtures and extracted production methods. Restore now uses the matching NSCoding decoder, validates the root array and every cookie, and handles malformed archives before opening a write batch. Storage paths, archive key/format and retention remain unchanged.

Full native harness passes with deterministic runtime/cookie-store doubles on Simulator: JS lifecycle guards, cookie read timeout/late reply/duplicate completion, archive properties including Secure and HttpOnly, restoration gate ordering, real production loadRequest waiting and latest-request-only delivery, bounded missing write completion, late completion and empty/corrupt/wrong-class archives. Four production prompt-body Node fixtures also passed in stage 1. These tests do not access personal cookies or establish actual website sign-in persistence. Debug 2.21.14 build/install/launch succeeded on Simulator with the original Example site D URL. CUA getScreenshot and Safari getApp calls returned timeoutReached, so no current visible page, UIKit prompt, actual tab-history or cookie-relaunch observation is claimed.  No physical TV work or Git remote push.

Follow-up observation: user reported Back/Forward, tab return and field editing seemed normal on 2.21.14 and opened the Simulator console. CUA access recovered; Simulator screenshot showed the requested Example site D page rendered. Inspector showed native content-blocker reports, one unhandled TypeError at UBlockRequests.js line 71 (the explicit fetch-blocked rejection), the previously confirmed external fullscreen.js/player_down.js top-level-return SyntaxErrors, blocked preroll fetch/XHR followed by VAST errors and eventual Playerjs playOk/fullscreen transitions. No RangeError or new lifecycle failure appeared in this observed console. This is one page/session and a user smoke-test report, not comprehensive lifecycle stress or signed-in cookie persistence verification. No raw URL parameters or cookie data retained here.

### Cookie restart investigation deferred — 2026-10-11

The user chose to defer the remaining cookie investigation and resume uBlock worker work. A live httpbingo fixture confirmed Secure/HttpOnly session cookies, persistent cookies and JavaScript-set persistent cookies before restart. After a forced process restart, the session fixture was absent while both persistent fixtures survived. This does not establish behavior after normal backgrounding, nor real account authentication persistence; no signed-in account was verified. No history-loss or app-crash evidence was observed in this investigation.

An uncommitted cookie-store observer candidate passed controlled harness cases but did not fix the live session-cookie restart fixture. It is not a delivered fix. Its tracked patch and harness are preserved privately in `.data/cookie-lifecycle-deferred/`; the candidate was removed from the source and the app version restored to 2.21.14. Do not publish cookie values or private diagnostics. Revisit native store snapshot/archive timing before proposing another fix. The earlier diagnostic claim that the observer was inactive was incorrect: a pointer-to-BOOL cast caused that reading; subsequent inspection confirmed it was registered.

### Example site D external script SyntaxError diagnosis (2026-10-11)

Simulator Safari Inspector reports Return statements are only valid inside functions at line 2 of templates/common/ajs/fullscreen.js and templates/common/ajs/player_down.js. Same-origin diagnostic fetches returned HTTP 200 and showed both files beginning with an isES6 guard containing a top-level return, followed by an IIFE. Independent direct HTTPS downloads outside tvOSofaBrowse and its filtering returned the same invalid leading guard; parsing each downloaded file as a classic script with Node vm.Script (without executing it) failed with SyntaxError: Illegal return statement. The invalid return is a parse-time error regardless of whether the guard would execute. This establishes an upstream source syntax defect, not a fetch/XHR or async-JS regression. Do not rewrite arbitrary website responses or suppress errors to hide it. No app code, version, build, commit, Simulator delivery or physical-TV work was needed for this diagnosis. Downloaded sources remain temporary and untracked.

### Consolidated live-console interpretation — 2026-10-11

Repeated Example site D console reads showed the independently confirmed external fullscreen.js/player_down.js top-level-return errors, blocked advertising/reporting resources, and TypeError at the intentional blocked-fetch branch. Later reads showed Playerjs playOk, seek and fullscreen transitions without a new RangeError or cache failure. These observations support the specific page/player session; they do not establish all policy decisions, broad lifecycle/CSP correctness or signed-in cookie restart persistence. Older “no live observation yet” comments in the initial delivery stages were superseded only to this scoped extent.

Tool limits: on-screen Simulator Remote and ineffective Escape paths were stopped. Inspector CUA sometimes timed out; user-assisted console input later produced eight worker messages. An initially absent AX/screenshot result was incorrectly classified as nonexecution; later output corrected that claim. Potentially pending commands were not safely repeatable. The archive-observer “inactive” diagnosis was also corrected: a pointer-to-BOOL cast caused the reading; registration was subsequently confirmed. The observer candidate still failed the live restart fixture and was removed, as recorded above.

## Website playback, unified controls and shared VLC

### Unified-control development sequence — 2026-10-11

| Artifact | Result or reversal |
| --- | --- |
| 2.19.0 | Native glass panel over website iframe playback; authenticated all-frame command relay, Media Session/local-video fallback, sanitized progress and seekable bounds, 500 ms polling only for active fullscreen, generation/session cancellation |
| 2.19.1–2 | Pause/cursor visibility experiments; five-second interaction reveal. Later suppress cursor/magnifier while native controls are active, use native focus and restore pointer handling on exit. Previous/Next stayed enabled; synthetic media keys failed to reproduce hardware behavior |
| 2.19.3 | Speaker track switching led to MRMediaRemoteSendCommandToApp NextTrack 4 / PreviousTrack 5 with NULL application/origin; WebKit's Now Playing client may be its GPU process. No second JS command after ambiguous native submission. User confirmed track switching; Next played immediately and Previous retained the site's paused state |
| 2.19.4–9 | Separate Beginning from Previous; short ±5/±10-second seeks, held repeats at twice the short interval and ten-second-button repeats increasing from 20 to 40 seconds after ten seconds of holding; shared native vector symbols, endpoint Previous/Next, Back/Menu exit instead of Close; final central buttons 81.6 points on an aligned stack |
| 2.19.10–14 | Near-end margin changed from 2 to 5 to 1 second; temporary VLC End removal and mute addition. These intermediate choices were later superseded by retained VLC Beginning/End and right-edge track selectors |
| 2.19.15–17 | Volume ±0.1 for iframe and ±10 VLC; player-volume percentage, independent mute; audio group separated from main-row centering, mute between volume buttons and 34-point gap |

All of these recorded Debug builds/installations/launches succeeded on the then-authorized test TV. Source/whitespace review was recorded where applicable; no automated app tests or complete visual/interaction check was performed per refinement. Preserve the specific later user confirmations rather than treating delivery as interaction proof. The stock icon image stayed ignored and was not packaged; BrowserPlaybackSymbols.h rendered vector primitives.

MediaRemote primary references: [WebKit MediaSession helper](https://github.com/WebKit/WebKit/blob/main/Tools/TestWebKitAPI/Tests/WebKit/WKWebView/MediaSession.mm), [ABI/constants](https://github.com/WebKit/WebKit/blob/main/Source/WebCore/PAL/pal/spi/mac/MediaRemoteSPI.h), [command listener](https://github.com/WebKit/WebKit/blob/main/Source/WebCore/platform/cocoa/RemoteCommandListenerCocoa.mm). Source confirms the route, not every tvOS symbol or player interaction.

### 2026-10-11 — Diagnose muted episode transitions and allow playback without a new DOM gesture

The user reproduced the loss of sound on the test Apple TV after Go to End in Example site C’s embedded PlayerJS player. Safari Web Inspector recorded playRejected with NotAllowedError, muted=false and volume=0.8, followed by volumechange with muted=true and volume=0. The inspected player source retries rejected playback by invoking its own mute action and setting video volume to zero. Ad resources were also blocked, but their causal role was not established; the directly observed trigger of the audio change was the playback rejection. A focused JS harness confirmed our near-end command preserves muted and volume and sends duration minus five to seekto.

Version 2.19.13 configures each runtime WKWebView with mediaTypesRequiringUserActionForPlayback=0 before initialization. The installed Xcode WKWebViewConfiguration header identifies zero as WKAudiovisualMediaTypeNone. This is independent of website host or player family and leaves website mute decisions intact. Add Debug-only inspectability and temporary all-frame audio diagnostics containing numeric playback state and a restricted error-name enum; do not log media URLs or page content. User authorized Safari’s developer menu and remote inspection, and asked to use Safari only for a concrete diagnostic purpose. Defer any player postMessage-first fallback while resolving the audio bug.

Validation: Debug 2.19.13 build, installation and launch succeeded on the test Apple TV. The user confirmed that the next episode starts with sound after Go to End. Temporary all-frame audio diagnostics were then removed, and the clean Debug 2.19.13 build, installation and launch also succeeded; Debug inspectability remains available.

### 2026-10-11 — Preserve domain player volume (2.19.18)

Store player volume in app preferences using the top-level HTTP(S) host, shared with the existing page-zoom host normalization. Retrieve it for each fullscreen iframe session before polling video state, forward it through the existing validated frame chain, and apply it once per session/video/source, with metadata changes allowing reapplication. Request immediate state after volume-button commands. Save valid observed volume without repeated identical preference writes. Native AVPlayer starts with the same page-host level and saves it when closing. Mute remains independent; torrent VLC has no page domain and is outside this preference.

Verification: final Debug build succeeded; version 2.19.18 was installed and launched on the test Apple TV after explicit user confirmation. The initial deploy attempt was rejected by automatic approval review because recorded standing permission was not accepted as direct authorization. No tests or playback interaction checks were run. Domain, episode and fullscreen-transition behavior was not observed in this stage on TV.

### 2026-10-11 — Scoped clearing confirmations (2.20.0)

Add a native confirmation to each main-menu Clear Cache, Clear Cookies and Clear History action with This Site, All and Cancel. Capture the page URL before presenting the dialog, disable This Site outside HTTP(S) pages, and avoid reloading a different document if navigation changes during asynchronous clearing. History deletes matching host/subdomain visit identifiers through the existing transaction and backup mutation path; Favorites and session data remain intact. Cookies use normalized domain-boundary matching, including parent-domain cookies. Cache deletion uses WebKit data records scoped to the matching website domain, which WebKit groups using the public suffix list; it may include sibling subdomains. Scoped cache removal never falls back to global clearing.

The user also requested that a relevant clearing action reset app-owned site data. Clear Cache now removes saved host volume and page zoom, resets matching live web views to 100% volume and zoom, and removes matching tab previews from memory and disk. Invalidate pending snapshot callbacks and thumbnail reads so stale previews cannot repopulate the cleared cache; serialize disk removal with thumbnail writes. Global browser settings, history, Favorites, tabs and torrent payloads remain untouched. Reloading/using pages may generate fresh previews.

Verification: final Debug build succeeded, and version 2.20.0 installed and launched successfully on the test Apple TV. No tests or data-deletion interaction checks were run. The initial device delivery was rejected by automatic approval review because it treated the prior confirmation as limited to the volume change; the user then explicitly authorized installation and launch of this and subsequent changes immediately on TV. This historical authorization was later revoked. Confirmation focus, selective clearing and reset behavior were not observed in that stage.

The subsequent user report confirmed 2.19.18 volume persistence across fullscreen transitions on TV.

### 2026-10-11 — Remove separate native fullscreen web player (2.20.1)

Following the direction decision, the user explicitly requested removal of the separate native fullscreen player and its menu setting, retaining unified media commands and the already bundled VLC torrent player. Remove BrowserNativeVideoPlayerViewController, BrowserNativeVideoAssetLoader and BrowserVideoPlaybackCoordinator from source and the Xcode project; remove Full Screen Player, its preference/model/host interfaces, and the AVPlayer path that intercepted page selection. Remove AVPlayer-only global remote touch/press interception and unused DOM media-URL extraction/activation helpers. Retain normal global browser menu/select notifications, website media bridge and shared fullscreen controls, and torrent VLC without changing its implementation. The removed preference key may remain inert in older installations; do not perform a broad preferences reset.

Verification: the final Debug build succeeded, and version 2.20.1 installed and launched on the test Apple TV under the explicit standing permission for subsequent changes. Targeted source reads found no remaining references to the removed classes, option or playback setting in _Project. No tests or playback interaction verification were run.

### 2026-10-11 — Shared VLC and Safari diagnostics (2.21.0 / 2.22.0)

At the user's request, rename the torrent VLC controller to BrowserVLCPlayerViewController and reuse it for accessible HTTP(S) web video on fullscreen. Center on a standard controlled video requests the same container to address the reported unresponsive MDN native widget. Preserve web time, saved containing-domain volume and mute; pass final state back only to the originating video/document. Retain website/unified controls for unsupported sources. Remove external VLC handoff, its file action, keep-alive dependency and URL scheme query; retain the internal torrent range server.

The user requested browser-wide diagnostics and then chose Safari Web Inspector over a custom HTTP channel. Remove the intermediate HTTP diagnostic listener and additional collector from the resulting source. Gate runtime inspectability by both DEBUG compilation and the existing Debug switch, including changes on open pages. Create the local safari-tv-debug skill with an open_url.py helper; the helper launches the already installed Debug app with BROWSER_OPEN_URL and no server token.

Build/install succeeded for 2.21.0 and final 2.22.0 Debug artifacts via the test deployment workflow. Final launch with the original MDN native-controls URL succeeded. Read the existing Debug preference privately: ON. Safari Develop exposed browser targets on the paired TV, including the MDN page; selecting a nested page initially returned AXError.invalidUIElement, and the user navigated the TV page afterward. Do not claim a full Inspector session or working video interaction from this evidence. No application tests or Release build were run. The initial skill validator lacked PyYAML in the default Python; that environment also lacked PyYAML, so validation succeeded with an isolated `uv run --with pyyaml` environment.

After final build/install/launch, the user said “на тв поки не пушим”; cancel standing automatic deliveries in AGENTS.md and apple-tv-deploy. Later device work required new user authorization. Retain all personal preferences and launch diagnostics only in ignored local storage.

### Simulator delivery follow-up

At the user's subsequent request, build 2.22.0 Debug for the 1080p tvOS 18.2 Simulator with signing disabled. Build succeeded; the new local scripts/push-to-simulator.sh then successfully installed and launched the artifact with the original MDN native-controls URL. The Simulator screenshot visibly showed the page, its standard audio controls and rabbit video poster; no playback or remote interaction was checked. Add deploy/build/install/launch modes, launch overrides, simulator selection, Debug --url and private stage logs to the script, and document it in apple-tv-deploy and the simulator runbook. These local workflow/documentation changes do not increment the app version. Validate safari-tv-debug successfully through the standard validator with isolated PyYAML. Physical-TV deliveries had been revoked before this Simulator-only follow-up.

### 2026-10-11 — VLC controls after EOF (2.22.1)

The user reported that controls worked until the video's first completion. Read private simulator unified logs: VLC moved from Ended (3) to Stopped (0), then reported a fixed 6618 ms position with playing=0 for the 7800 ms MDN clip. The simulator screenshot showed the shared VLC screen with Playback finished. Safari Web Inspector does not expose this native player; use existing native [TorrentVLC] logs for it.

Latch EOF through the subsequent Stopped state and recreate the VLC player/input for replay, restart and seeks, reusing its media options and existing torrent server. Preserve volume/mute, defer target seeks until the new input is seekable, route held seeks through the same recovery, and ignore queued callbacks from a replaced player. Keep controls visible at EOF.

Final 2.22.1 Debug simulator build, install and launch with the original MDN page succeeded via push-to-simulator.sh. No physical-TV delivery, automated tests or Release build were performed. The user replied “чудово” during delivery; this alone is not a documented repeat-playback observation. Interaction verification remains separate from the successful build/launch.

### 2026-10-11 — Browser authentication context for VLC (2.22.2)

Add asynchronous native WebKit cookie retrieval, including HttpOnly cookies, followed by document-generation and VLC-session revalidation. Pass only unexpired cookies matching the media host/domain and path, excluding Secure cookies for HTTP and cookies on anonymous cross-origin video. Store them through pinned TVVLCKit's native VLCMedia storeCookie API before play; preserve the media context across the EOF recovery. Never pass cookie values to page JavaScript or log values.

Forward the video's own document URL, referrer policy and crossOrigin mode through the existing validated frame chain. Compute policy-aware Referer (strip user/password/fragment, omit downgrade where required, use origin for cross-origin default), and use the configured User-Agent. The pinned binary/API exposes cookies, User-Agent and Referer, not a generic arbitrary-header option; do not claim JavaScript Bearer/Authorization or DRM support. No new HTTP server is introduced.

Automatic approval review rejected a combined implementation/build/launch command because it interpreted the proposed forwarding as sensitive egress without a named destination. Complete the local code separately; simulator build-only succeeded. Approval then accepted the narrower install/launch on the already requested public static MDN page without initiating VLC playback or transmitting authenticated-site cookies. Final 2.22.2 Debug simulator install and launch succeeded. No physical-TV work, app tests, Release build or authenticated-source playback check was performed. Authentication compatibility on a real site is not established by these stages.

### 2026-10-11 — Iframe video source discovery and routing correction (2.21.1)

During the Ad Block work, the user reported that previous changes had incorrectly moved an iframe player into the native-video player/control path and asked to restore its previous behavior. Static source inspection identified the concrete route: enterFullscreen called requestVLCFullscreen in every injected frame; that function read HTMLVideoElement.currentSrc/src (or a source child), accepted HTTP(S), then forwarded browserTVVLCRequest through the parent frame chain to the native BrowserFullscreenMedia handler. A cross-origin iframe can reveal an accessible direct video URL from its own injected script even when its parent cannot read its DOM.

The user specifically requested that this finding be retained because obtaining the native video stream is interesting. Preserve the distinction: this is an available media URL read from the element, not a universal extractor or network interception. Blob/MSE and DRM are not resolved by this route. Cookie/referrer compatibility and stream playback are not established solely by obtaining a URL. A future explicit Open in VLC action could use this discovery if separately requested.

Restrict controlled-video/VLC requests to the top document, remove iframe VLC relay/response paths, and validate the video document against the native main-frame request. Iframe fullscreen remains in the website, using its existing media bridge and panel including Go to End; top-document direct video and torrents retain VLC. Final 2.21.1 Debug Simulator build, install and launch succeeded. No app tests, iframe interaction verification, Release build or physical-TV work. The reported behavior is user evidence; the cause and correction above are source findings, and restoration was not observed in this stage.

### 2026-10-11 — Retain website episode lifecycle in shared VLC (2.21.2)

The user reversed the temporary iframe routing correction and explicitly selected VLC for available direct streams. Add Previous/Next using retained source-frame Media Session handlers, with system-command fallback for unhandled actions; retain validation through the frame chain after leaving website fullscreen. Watch for a changed HTTP(S) media source for up to 15 seconds, revalidate the document/session and cookie context, then replace the media in the existing VLC controller. Add Go to End beside Play/Pause; retain Go to Beginning and torrent track behavior.

The user clarified the purpose: determine why automatic next-episode navigation stopped under VLC. Source inspection showed that accepting VLC paused the website HTML video and never notified it on native EOF. Add a one-shot EOF callback to the original video, restore volume/mute, seek to its final 50 milliseconds and request playback so WebKit can generate a genuine ended event rather than an untrusted synthetic event. Arm the changed-source watcher before this action. This is an implementation hypothesis, not an observed Example site C episode-transition fix. Playback permission, finite duration, iframe replacement/navigation and unchanged media URLs can prevent continuation.

The first 2.21.2 delivery exposed an unavailable advanced Ad Block runtime in the private simulator log. A targeted Node compilation diagnostic of the pinned uBO list found that generic extended filters queried a missing domain iterator. Guard this path with hasOptions(), regenerate the bundled parser, and compile the pinned input successfully: 6335 cosmetic, 7754 scriptlet, 2870 rejected advanced and 6415 network rules. These are compilation counts, not runtime match counts. The second 2.21.2 Debug Simulator build/install/launch succeeded. Native logs then showed a cosmetic-match source/line event; the requested Example site C page was visibly rendered in Simulator. Safari Web Inspector connected to that simulator page, showing blocked advertising resources and a missing source map, without establishing episode behavior. Automated app tests, Release build, physical-TV work and Git remote push were not performed. The user reported keyboard scrolling unavailable, then confirmed it worked; no scrolling code or speed changes were made. The subsequent user report below rejected the episode-continuation hypothesis.

### 2026-10-11 — Restore website iframe playback and retain failed experiment (2.21.3)

The user reported that neither the 2.21.2 EOF attempt nor Next switched episodes. Safari Inspector read the live top-page PlayerNextCustom/autoplayer functions and the site's PlayerJS finish/next handlers. The website owns the outer playlist and navigates playerfr to another episode; generic Media Session commands and a watcher in the old frame document did not cover that mechanism. A matching Series 1 → Series 2 playlist boundary was observed; no successful native transition was observed. A site-specific adapter and new-frame handshake were drafted, but the user explicitly requested return to the working website iframe mechanism without repeat tests before this approach was built. Remove that draft and the previous native EOF/track/source continuation experiment. Exclude iframe direct URLs from automatic VLC routing and validate native direct-video requests against the main document. Preserve the existing iframe fullscreen controls and source-site lifecycle. Keep the requested VLC Go to Beginning/End controls and move Audio/Subtitles to the right edge.

Final 2.21.3 Debug Simulator build/install/launch succeeded with the requested Example site C URL. No repeat playback checks, automated app tests, Release build, physical-TV work or Git remote push. Retain observations, hypotheses, boundaries and the unbuilt draft distinction in plans/iframe-vlc-investigation.md; do not present the failed EOF hypothesis as a confirmed fix or resume the experiment without a new request.

### 2026-10-11 — Restore iframe controls on the 2.20.3 baseline (2.20.4)

Following restoration of the working copy to 2.20.3, the user requested the iframe controls in this version. Limit direct-VLC opening/request publishing to the main document, remove iframe VLC relays, and validate native direct-video requests against the main frame document URL. Retain the existing iframe website player, fullscreen panel and site episode lifecycle without the advanced uBO implementation or the failed native episode-continuation experiment. Debug and Release MARKETING_VERSION become 2.20.4. Build, install and launch on the explicitly authorized physical TV succeeded via the deployment script under a system-only PATH, using the repaired grep marker check. No repeat playback tests, Release build or Git remote push were performed. This delivery did not verify the about:blank report; later navigation/preparation stages address it.

## Browser UI, tabs, scrolling and application maintenance

### New Tab appearance — 2026-10-11

Artifacts 2.18.27–30 replaced the card with a 144-point circular New Tab button while preserving collection footprint/navigation/accessibility and reuse behavior, then shifted it left by 40 points, another 32, and another 72 (total 144). The middle interpretation used half the plus glyph; the user clarified half the button diameter. Source/whitespace checks and each authorized Debug TV build/install/launch succeeded. No screenshot or direct visual interaction verification was recorded for the final placement.

### 2026-10-11 — Tab previews without background page loading

Version 2.18.25 removes web-view creation, staging, saved-page loading and inactive snapshot requests from prepareTabOverviewThumbnails. Refresh only the active page snapshot; retain snapshots captured on page completion and tab switching. Request a reduced WebKit snapshot and normalize it to 584 × 347 pixels. Serialize JPEG encoding, atomic cache writes, reads and removals on a background queue. Cache entries use validated tab UUID filenames and carry the page URL so a restored preview is accepted only for its saved page. Discard snapshot replies after document changes, web-view replacement or tab closure, and prevent concurrent snapshot requests for one tab. Do not let a delayed cache read replace a newer in-memory image.

Keep previews under the disposable Caches/TabThumbnails directory, outside the history and session stores. Remove previews when tabs close and prune orphaned entries after session restoration. Missing previews show the domain in the existing card thumbnail area, with the title and address below. Preserve the existing focus and remote controls. The previous good-image/black-image heuristic roadmap proposal remains separate.

Validation: source diff reviewed and git diff --check passed. Following the user’s explicit deployment request, the Debug device build succeeded with preserved automatic signing; the built artifact reports 2.18.25. Installation over the existing app and launch on the test Apple TV succeeded with devicectl. No tests or simulator interaction were run. Opening the overview after a cold launch, cached preview restoration and first selection of an unloaded tab was not observed in this stage.

At the user’s request, add the project-local apple-tv-deploy skill and link it from AGENTS.md. Record the successful incremental device build, artifact version lookup, installation and launch commands; keep local target identifiers outside tracked instructions and distinguish ordinary delivery from the existing profile-renewal script. The previously linked Apple TV runbook is absent in this checkout; the skill provides the confirmed delivery workflow without inventing backup or service-recovery procedures.

### 2026-10-11 — Five-minute inactive tab lifetime

The user chose a fixed five-minute inactivity TTL after switching to another tab, without waiting for memory warnings. Version 2.18.26 records an independent uptime deadline when each live WebView becomes inactive. Returning cancels its deadline; leaving again starts a new interval. Document load completion, snapshots and repeated attachment of other tabs do not refresh existing deadlines. A single timer scheduled for the nearest deadline runs in common run-loop modes. Invalidate the timer when the app resigns active and sweep expired entries when it becomes active again; tvOS suspension prevents a guarantee of executing the release at the exact deadline while suspended.

Before releasing an expired WebView, preserve navigation and scroll state, mark the tab for lazy navigation/scroll restoration, detach its delegate, invalidate pending snapshot identity, stop loading and remove it from the staging view and live-view dictionary. Keep the tab and its preview. Snapshot completions use weak WebView references and per-request tokens, so an old callback cannot retain an unloaded view or clear a new request. Guard delayed scroll restoration by WebView identity and document generation, and preserve saved offsets while restoration is pending instead of writing a recreated view’s initial zero offset. Expiry is checked before switching or closing tabs so an overdue destination is recreated rather than reused.

Validation: source diff reviewed and git diff --check passed. Following the user’s explicit TV delivery request, push-to-tv.sh deploy completed successfully: Debug build, artifact version 2.18.26, installation over the existing app and launch on the test Apple TV. No application tests or simulator interaction were run. TTL expiry, release behavior and restored interaction was not observed in this stage. Plan: plans/inactive-tab-ttl.md.

### Held arrow scrolling and touchpad behavior — 2026-10-10 (artifact 2.18.21)

Short presses already felt ideal, but acceleration and maximum speed felt sluggish. The smoothstep ramp changed from 2.4 to 1.2 seconds and maximum speed from 1460 to 1800 points/second; initial speed 560, hold threshold 380 ms, short steps and repeat behavior were preserved. The custom touchpad pan recognizer and release-inertia display link were removed, native page panning stayed disabled, and mouse/drag routing remained.

Initial source review had no build; a subsequent authorized Debug TV build/install/launch succeeded. After deployment, the user confirmed comfort and accepted the tuning, found release stopping comfortable, reported no continuing scroll after menus/tab switches, and considered opposite-direction input unnecessary. No exhaustive interaction test was performed. This supersedes the earlier awaiting-feedback status; no further tuning was accepted without a new concrete report.

### 2026-10-11 — Scroll from the pointer edge (2.23.1)

The user requested vertical scrolling when the cursor reaches the page's upper or lower edge, excluding fullscreen. Convert only outward movement beyond the visible scroll viewport into bounded manual vertical scroll delta; keep the pointer pinned to the edge and leave inward/horizontal movement as cursor movement. Reuse the existing manual offset clamp, without touchpad panning, inertia, timers or changes to accepted arrow scrolling. Sample touches in the stationary root view to avoid contentOffset changes feeding back into the next cursor delta. Exclude native dialogs, tab overview, New Tab, cursor suppression, Center/vertical-button holds and inactive application state.

Report the existing main-frame fullscreen bridge scope through its authenticated native handler, including emulated iframe fullscreen, standard document fullscreen and native video begin/end events. Preserve the player's API substitutions, command routing and website episode lifecycle. Expose readonly pageFullscreenActive for the remote host; reset it on new navigation/native start-page loads. Existing media-control/presented-player gates additionally exclude fullscreen input. Fullscreen scope events may be accepted during loading, while existing VLC/media updates retain the previous loading guard.

Final Debug 2.23.1 Simulator build/install/launch succeeded. Startup reported network available=1, filters=230765, cached=1, error=0, confirming reuse of the network-stage cache after this ordinary delivery. No automated tests, gesture/edge/fullscreen interaction observation, Release build, physical-TV work or Git remote push.

### 2026-10-10 — Per-domain page zoom

The user requested zoom within a domain instead of one global app setting. Version 2.18.16 stores percentages by normalized top-level HTTP(S) host in preferences; paths, schemes and ports share a host setting, while different subdomains remain separate. The old global PageZoomPercent value is left untouched but no longer used, since it cannot be attributed to a particular site. Unsaved hosts and app-owned blank pages use 100%. Menu actions read and update the current host, and Reset Zoom removes only that host setting. Web views apply the saved value on explicit load, committed navigation, completed redirects and history URL changes; the tab coordinator restores it on tab selection. The existing viewScale rendering and 50–200% bounds are unchanged. On the subsequent authorized deployment request, the Debug device build succeeded with automatic signing; version 2.18.16 was installed and launched on the test Apple TV. No interaction tests were run. Cross-domain navigation, same-domain tabs, redirects and relaunch were not observed in that delivery; the later user accepted the zoom behavior.

### 2026-10-10 — Remove retired browser experiments and recover WebKit crashes

Version 2.18.20 removes both fullscreen-hook files whose enable constants were NO, the WKWebView proof-of-concept controller and its unreachable menu action, and unused cookieHeaderValue, prepareWebViewLayoutForSnapshot:, and playVideoUnderCursorAction helpers. Following the user's clarification, also remove BrowserTorrentAssetLoader, its browsertorrent URL branch and torrent-only AVPlayer diagnostics; retain BrowserTorrentManager range reads and prioritization because the current VLC HTTP server uses them. Remove all corresponding Xcode source and group entries.

Forward WebKit content-process termination from BrowserWebView through ViewController to BrowserTabCoordinator. Reload only the active ordinary tab while UIApplication is active, using per-tab transient crash counters and monotonic system uptime. Allow two automatic reloads, saturate the counter at the third termination, and reset the budget only after 60 seconds without a termination. Successful navigation does not reset the budget, preventing a page that crashes just after finishing from creating an unlimited reload loop. Reuse the existing reload and saved-scroll restoration paths. Session serialization, website data, signing, and CURRENT_PROJECT_VERSION remain unchanged.

The bounded active-tab reload is inspired by Mozilla's Firefox iOS BrowserViewController+WebViewDelegates.swift; the local implementation uses a quiet interval instead of resetting the counter at its limit. Reference: https://github.com/mozilla-mobile/firefox-ios/blob/main/firefox-ios/Client/Frontend/Browser/BrowserViewController/Extensions/BrowserViewController%2BWebViewDelegates.swift.

Review: inspect the source diff and remaining references. No build, tests, simulator launch, or physical Apple TV work was requested or performed. No actual termination/recovery/scroll-restoration check was recorded for that source-only change.

### 2026-10-10 — Remove disabled YouTube extraction

At the user’s request, version 2.18.23 removes BrowserYouTubeExtractor.h/.m and all Xcode entries, the disabled native-extraction branch, lazy extractor, YouTube-specific cookie/header helpers and extraction-error UI. Remove the associated user script and finish-navigation hook that captured YouTube player requests through fetch/XMLHttpRequest, despite the native extractor being disabled. Preserve generic native video playback, general media pause behavior, asynchronous diagnostics and accepted scrolling. The user does not use YouTube in this browser and does not want this experiment retained.

The authorized Debug tvOS build succeeded with unchanged automatic signing. Version 2.18.23 was installed and launched on the test Apple TV. Inspect remaining references and run git diff --check; no interaction tests were performed. Changelog and roadmap updated; optional graph not rebuilt.

### 2026-10-10 — Reset All and Delete All torrents

The user requested Reset All beside the former Purge All and clarified that Reset must perform the existing single-torrent Reset for every entry, while Delete must remove torrent entries and their files. Version 2.18.15 adds the two confirmed actions to the library header. Reset All calls the asynchronous reset operation for each listed torrent and keeps the bulk buttons disabled until callbacks finish; Delete All uses the existing libtorrent-backed removal operation for each listed torrent. Both show a count in the confirmation and report failures. Debug device compilation succeeded with automatic signing; version 2.18.15 was installed and launched on the authorized test Apple TV. It also includes the Ad Block header focus change from 2.18.14. No destructive interaction tests or visual focus verification were run; neither action was interaction-tested in that delivery.

### Background-download observation and retention boundary

The user observed playback starting on Apple TV and one 2 GB torrent completing in about five minutes while video played in another app with experimental Keep Alive. This is one successful background session, not a guarantee of sustained tvOS runtime. Wider interruption/seek/restart/delete/cache behavior remains future validation in the torrent roadmap. Whether history survives reinstalling or rebuilding, beyond ordinary launches, was an unresolved local question; no retention/deletion change or proof was recorded during these sessions.

## Ad Block source/backend and native settings foundations — 2026-10-07 to 10

### 2026-10-07 — Broader Ad Block rules

The user reported missed casino ads and clarified that the improvement should cover advertising generally. An initial bundled AdAway snapshot and StevenBlack online source were superseded after the user asked to keep locally only rules unavailable online. The resulting implementation downloads the AdGuard DNS filter, which includes the advertising hosts seen in `.data/site3.html`; the initially empty `AdBlockCustomRules.json` is reserved for requested additions not covered by that online source. The downloaded filter is validated, stored in purgeable cache, checked weekly while Ad Block is enabled, and compiled into WebKit rule lists of up to 25,000 rules each. Hostname matching respects domain boundaries. Existing tabs switch to updated lists after compilation. WebKit prepares rules off the main thread and reuses compiled lists from its cache when available. Script-created windows targeting another host are suppressed; ordinary links and same-host windows retain their existing tab behavior. The custom file is bundled, so future edits require an app rebuild and installation.

The user's `.data/site3.html` sample contains outer-page advertising loaded from `franecki.net`, `franeski.net`, and `ad2the.net`, all present in the online AdGuard DNS filter inspected on 2026-10-07. Its `embed-a.example.test` iframe loads a separate PlayerJS page whose inline configuration includes VAST `preroll` campaigns. The user rejected a site-specific `if-domain` cosmetic rule, so it was removed. Existing community filters handle this type of pre-roll using response substitution or JSON pruning; this implementation does not interpret those advanced rules. The sample does not prove which of the two mechanisms caused the user's observed video ad, and no live playback was observed. The empty custom file intentionally avoids duplicating downloadable host rules or inserting an unverified player rule.

Verification: no build, tests, or website interaction checks were run because none were requested. No ad-coverage, online-compilation or website-breakage observation was recorded for the initial source change.

### 2026-10-07 — AdGuard filter conversion and settings

Added the SafariConverterLib v4.3.0 converter target and a small Objective-C bridge to convert AdGuard Base and Ukrainian source filters downloaded by the Apple TV. The upstream package's unrelated FilterEngine target uses a tvOS 16-only API, so the complete unmodified converter target and upstream license are stored in `_Project/Vendor/AdGuardConverter`; the local Swift package exposes only that target and preserves the app's tvOS 15.6 minimum. Its WebKit-compatible network and cosmetic rules join the existing DNS and bundled custom rules. Each source has a persistent on/off setting, a cache status, a weekly refresh, and an explicit refresh action. Holding Center on the existing Ad Block menu tile opens a native settings alert; a short Center press still toggles protection. Advanced rules that the converter routes to Safari extension JavaScript are counted in Debug logs but are not applied by this integration, since the browser has no Safari extension runtime. The user subsequently confirmed that the player ad disappeared in their test.

Verification: Debug device build passed with automatic signing, and version 2.18.2 was installed and launched on the authorized Apple TV. The player-ad disappearance was a subsequent user report; delivery itself did not verify all menu/download/playback behavior.

### 2026-10-07 — Live Ad Block filter status

The user confirmed the Ad Block long press opens settings and filters do refresh, but the popup stayed on "Updating" until reopened. Added a filter-status notification on each download start and completion and made the currently open settings alert rebuild its status message. Status includes cache time and distinguishes a failed refresh from a cached copy. Verification: Debug device build passed and version 2.18.3 was installed and launched on the authorized Apple TV. The user then confirmed this fixed the popup status and removed the video player's ad in their test, while some other ads remain below the video container. A later photo matched `.data/site4.html` for Example site D.

### 2026-10-07 — Remaining banner and broader online filters

The user's `private-screenshot.jpg` showed an Hraimo.com banner and a Telegram promotion below a player. The matching saved markup is `.data/site4.html` for Example site D, rather than `.data/site3.html` for Example site C. The ad slot is `.rek1`, with a third-party `embed-d.example.test` iframe and a first-party `/templates/common/ajs/player_down.js` fallback; the Telegram promotion uses `.telegram`. Current inspected AdGuard DNS, Base, Ukrainian, and combined Annoyances lists lacked a rule for the ad host or slot. A proposed local rule was removed when the user asked to avoid a site- or banner-specific fix for now; the bundled custom file remains empty.

The user requested all useful, reputable additional sources and said they would disable any that cause trouble. Added the official AdGuard Tracking Protection, Social Media, Mobile Ads, and combined Annoyances sources, each enabled by default and separately switchable in the existing popup. The combined Annoyances source already contains its five specialized lists, so those were not duplicated. URL Tracking depends heavily on unsupported parameter removal rules; Experimental can deliberately break sites; unrelated language and mail filters do not serve this TV browser. The SafariConverterLib integration still applies only WebKit-compatible rules, not advanced scriptlets.

Verification: version 2.18.4 passed an authorized Debug device build, was installed, and was launched on the Apple TV. No additional filter-download or remaining-ad interaction observation was recorded in that delivery. The user also directed that future tasks complete the build before documentation updates.

### 2026-10-08 — Ad Block source selection, settings, and Hraimo rule

After version 2.18.4, the user reported that the player ad returned and clicking video opened Rozetka, despite all seven sources showing as updated. The cause was not established on device; a downloaded source does not prove that WebKit compiled or applied its rules. At the user's direction, retained AdGuard DNS, Base, Ukrainian, Social Media, Mobile Ads, and Annoyances; removed Tracking Protection. Replaced the settings alert's separate status summary with a compact table that shows each source's on/off state and its declared filter version in the same row. The DNS source lacks a version header, so the row shows its last-modified date. Downloads and failures update in place. Changed compilation to retain successful rule lists when another source fails, report conversion or compilation failures, and keep downloaded source files for later retries.

The user later authorized a manual Hraimo rule without limiting it to one website. The bundled rule blocks third-party requests to `embed-d.example.test` and hides iframes bearing the Hraimo title or that source URL on any page. The saved Example site D markup provided that host and iframe title; its first-party ad-rotation fallback may still show another creative. No site-specific `.rek1` or Telegram rule was added.

Verification: version 2.18.5 passed the authorized Debug Apple TV build, was installed, and launched on the physical TV. The first build attempt failed because `UITableView.separatorStyle` is unavailable on tvOS; removing that assignment allowed the build to pass. At that stage, the user had not confirmed settings layout, filter application, Hraimo removal, or the Rozetka click behavior in the installed version. No interaction tests were run.

### 2026-10-10 — Reuse compiled Ad Block rules before conversion

Version 2.18.13 adds a small manifest for complete, successfully compiled rule sets. When the enabled sources, local filter revisions, bundled custom rules, and cache format match, the app looks up all compiled WebKit chunks concurrently and skips filter parsing and AdGuard conversion. A missing chunk or incompatible manifest falls back to the existing preparation and compilation flow; partial failures retain the existing per-source handling and are not saved as a complete cache. An explicit stable fingerprint identifies the cache across launches. Generation and signature checks discard results when source files or settings change during preparation. The first preparation with this cache format still runs normally. The bundled custom file remains part of the rules. This change targets repeated startup work; first navigation can still begin before rules finish installing. Initially reviewed the source without a build. The user subsequently requested deployment to the test Apple TV. The Debug device build succeeded with the existing automatic signing configuration, and version 2.18.13 was installed and launched on that device. No interaction tests or startup timing measurements were run; the user subsequently confirmed that the optimization worked on the Apple TV. This is a user-observed outcome without quantitative startup measurements.

### Settings layout corrections — 2026-10-08 to 10

Artifacts 2.18.6–10 narrowed Options by 50%, made Done a centered 200-point button, placed Update Filters Now left of Done, moved the master control into the heading, replaced the unavailable tvOS UISwitch/drawn switch with menu-style green ON/gray OFF badges, and put versions before right-edge filter badges. Browser-menu styling was preserved after the user clarified that the complaint concerned Options.

Artifact 2.18.11 incorrectly moved the panel up 108 points; 2.18.12 reversed that and increased height by 108 points instead. Artifact 2.18.14 replaced the badge-only heading with one focusable title/badge control to address poor focus visibility, superseding the earlier heading rule.

Artifacts 2.18.6–12 had successful authorized Debug TV build/install/launch; final visual/Center interaction was not observed for each refinement. 2.18.14 itself had no build, but was included in the subsequently delivered 2.18.15 artifact. The user later reported substantially improved blocking after lists loaded; this was not an exhaustive site/policy test. The Hraimo source and custom editor were subsequently removed during the uBlock campaign above.

### 2026-10-11 — Compact site toggle in Ad Block header (2.21.7)

The user requested This Site without parenthesized text immediately to the left of the Ad Block toggle. Add an optional caller-configured leading toggle to BrowserOptionsViewController, reuse BrowserBadgeToggleControl and the shared ON/OFF badges, and remove the site row. Preserve the remembered site exception including subdomains and its independence from the global switch. Refresh both header states on status notifications. Widen only dialogs with two header toggles to at least 640 points so the existing heading and readable controls fit; Debug keeps its existing single-toggle layout. Final Debug Simulator build, install and launch succeeded. No menu interaction/visual observation, automated tests, Release build, physical-TV delivery or Git remote push.

## Diagnostics, delivery and synchronization

### 2026-10-10 — Debug toggle and long-press options

The user requested the same interaction as Ad Block for the Debug tile. Version 2.18.17 gives Debug the existing menu toggle state provider, so Center changes the persistent diagnostics preference and refreshes its shared green ON / gray OFF badge without closing the menu. Holding Center uses the existing long-press handler to open the unchanged diagnostic options. The Tools layout remains unchanged. On the subsequent authorized deployment request, the Debug device build succeeded with automatic signing; version 2.18.17 was installed and launched on the test Apple TV. No interaction tests or visual verification of the Debug toggle were run.

### Shared Debug switch and options controller — 2026-10-10 (artifact 2.18.18)

Make Debug the sole diagnostic switch after the user chose to omit individual settings. Route app-owned console calls through a guarded logger; keep numeric recent-log storage guarded and derive website logging directly from Debug, avoiding a stale independent preference. Stop active background probes on preference changes and reject or cancel probe-only tasks when off while preserving actual transfers. Extract a configurable BrowserOptionsViewController shared by Ad Block and Debug, with caller-supplied header toggle title/actions, rows, badge/detail providers, an optional footer action and optional status notification. Keep future menu options on this shared screen rather than adding feature-specific modes. Keep saved reports readable when off and require Debug on for fresh media/WebKit inspection.

Validation: the final Debug device build completed successfully with xcodebuild. No tests or interaction verification were run. The final shared-options build was installed and launched successfully on the test Apple TV with devicectl. Remote focus and runtime log suppression have not been observed on the device.

### Debug report label constraints — 2026-10-10 (artifact 2.18.19)

Fix truncated Debug report labels: the previous attempt searched contentView constraints for widths, but label width constraints remained active on the labels themselves. Use explicit alternate title constraints, preserving the accessory layout for toggle rows and extending action-row titles to the trailing content inset. This also restores the correct constraints when cells are configured again.

Validation: the Debug device build completed successfully. No tests or visual interaction verification were run.

Deployment: installed and launched version 2.18.19 successfully on the test Apple TV with devicectl. The title rendering was not observed in this stage on TV.

### 2026-10-10 — Website diagnostics on demand

Version 2.18.24 gates website diagnostic polling, player message collection and storage wrappers behind the existing Debug preference. Keep only a lightweight setting bridge installed while disabled. Broadcast setting changes through frame messages, including cross-origin and nested frames; newly loaded frames request the current setting from the top document. Replace the diagnostics bootstrap for future documents while preserving every other user script. Stop the timer and player listener on disable, and restore storage methods only if they still point to our wrappers, preserving subsequent website replacements. Capture each wrapper's original method locally to avoid recursion when a website wraps our wrapper across toggles. Exclude storage key names and use error names rather than exception messages. Native log gates remain in place.

This is a separate change on the restored 2.18.23 codebase after the user stashed the full asynchronous DOM/cookie migration following a reported white screen. Do not attribute the reverted migration to this version. No page loading or cookie behavior was changed. The user clarified that the separate tab proposal concerned thumbnail loading; its subsequent implementation is recorded above.

Review source changes and run git diff --check. No build or interaction tests were requested or performed. No TV deployment was performed for that source-only change. Runtime switching and frame propagation were not observed in that source-only stage.

### 2026-10-11 — Debug launch URL for requested device pages

The user requested opening a page with ordinary HTML5 video on the test TV, then explicitly requested an agent capability to open arbitrary pages in Debug. Existing launch paths had no URL handler or launch-page override. Add a DEBUG-only BROWSER_OPEN_URL process environment parameter in ViewController after normal session restoration, accept HTTP(S) hosts, create a new tab, and suppress initial hints only when the requested tab was accepted. Existing tabs/homepage are preserved; Release excludes the code.  This is agent debugging support, with no product menu change or version increment.

The Debug build succeeded and installed on the authorized test TV. Launch with the MDN native-controls demo URL through devicectl; process launch success alone does not establish page rendering or playback. No automated interaction tests were run.

### 2026-10-11 — Validate local Apple TV delivery scripts

At the user’s explicit request, run 22 isolated scenarios against copies of push-to-tv.sh and build-to-tv.sh with stubbed Xcode/device commands and isolated profile-cache paths. Verify mode routing, Debug/Release selection, optional launch, invalid arguments, missing/wrong-identity artifacts, build/marker/install/launch failure stops, single attempts without retries, scheduled renewal skipping, successful renewal state updates, and profile rollback with unchanged renewal state after build or install failure. All scenarios passed; fixture checks did not access a real device or change real provisioning caches.

Then run the actual push-to-tv.sh deploy on the authorized test Apple TV. The Debug build succeeded, the artifact reported version 2.18.25, installation succeeded, and launch succeeded. No application interaction verification was performed. The skill triggers the scripts directly; their source was inspected for the specifically requested script testing, not as a prerequisite to ordinary deployment.

### 2026-10-11 — Delivery script without ripgrep

The user reported build-to-tv.sh stopped after a successful build because rg was not on PATH, before installation. Replace the build-success-marker check with absolute /usr/bin/grep in both TV and Simulator delivery scripts. Run the TV deploy with PATH restricted to standard system directories, excluding ripgrep; build, artifact check, installation and launch all succeeded. At this point the working copy was clean at 7416ee4 and MARKETING_VERSION 2.20.3, rather than the previously delivered experimental 2.21.3. The delivered artifact was Debug 2.20.3; no app interaction tests or Git remote push. The delivery did not establish recovery of the reported white about:blank page; the later navigation/preparation entries contain the observed recovery evidence. This local workflow fix does not increment app version.

### 2026-10-07 — Google Drive synchronization

The user selected Google Drive as a free file store for up to 100 MB of browser data, with all transfer work performed by the Apple TV app. They clarified that sync should be automatic and bidirectional, and reported that no Google TV OAuth client ID was configured at implementation time.

Implemented Google OAuth device flow with the `drive.appdata` scope, a Keychain-held refresh token, per-device Drive files, stable history record IDs, Favorite revisions, deletion tombstones, and remote tab browsing. Files are JSON and exclude website storage. Changes are synchronized while the app is active; tvOS suspension prevents a continuous background guarantee. The OAuth ID is supplied through ignored local signing configuration.

Verification: no build or tests were run, in line with the project instruction to run these only when requested. No Google sign-in or remote-transfer observation was recorded; the missing OAuth client ID was the concrete verification prerequisite.

## Documentation and workflow reconciliation — 2026-10-11

- `979fdf4` consolidated the unreleased 2.21 changelog; `dc5cc03` removed an obsolete patch-line instruction. Intermediate artifacts/evidence were preserved, without tags or remote publication.
- `b9d7f37` finalized current uBlock coverage; `a83b9e2` removed task-finalization history from AGENTS.md; `cd7098e` kept durable agent rules and moved local chronology/provenance out of the instruction files. At that stage, machine-local instructions and developer notes were ignored and were not part of those tracked commit payloads.
- The roadmap was reduced to current proposals, deferred adapters and concrete validation work. Completed JS/worker/cache stages, deliveries, rejected experiments and stale “next” statements were removed from it; the missing TVOS_BACKGROUND_DOWNLOADS.md link was removed rather than treated as an available runbook.
- This history cleanup replaces duplicate full-file AGENTS/roadmap snapshots with the consolidated decisions, reference provenance and evidence above. No new app-code/version change, build, tests or deployment was performed. Current incomplete verification belongs in the roadmap/coverage matrix, not old awaiting-user status lines.

## 2026-10-11 — Branch stability before merge (unreleased 2.21.0)

At the user's request, coalesce native and extended-runtime preparation into one completion/reload; retain installed native rules on failed or partial replacements while allowing successful partial protection on a cold start. Do not cache a partial compilation as a complete successful policy. Keep the live document request token accepted until the next document commits; page-cache markers restore the cached document token. Background reloads check playback, dirty/focused inputs, native dialogs, foreground/window state and opaque iframe boundaries; defer to next navigation/manual reload when unsafe. Explicit preference changes retain intentional reload behavior. Queue Center clicks in order with captured point/document/URL/tab generation; release the queue on every callback/error and discard queued work across document changes or dialogs.

Two Debug Simulator deliveries succeeded; the second includes the final source refinements. Build, install and launch succeeded for 2.21.0. Source diff reviewed; no application tests, live input/playback/error-injection interaction verification, physical TV work, merge or remote push performed. The existing unreleased version is retained with matching Debug/Release MARKETING_VERSION. The user then authorized the three maintenance improvements as a separate next stage.

## 2026-10-11 — Ad Block service, candidate indexing and maintenance (unreleased 2.21.0)

The user expanded the request to all three review improvements. Extract shared lists/preferences, source updates, native policy compilation/cache state, runtime preparation and native application into BrowserAdBlockService; BrowserWebView retains document/script/UI lifecycle. Adapt hostname/entity retrieval from the local uBO cosmetic-filtering.js retrieveSpecificSelectors and scriptlet-filtering.js retrieve references; preserve broad generic/regex/ancestor candidates, path/exclusion matching and original order. The new lazy buckets reduce per-document rule-object materialization, not the shared WKUserScript source bytes; no timing/memory benchmark is claimed.

Add persistent extended-script snapshots with source/asset fingerprint and explicit generator schema, retaining the current successful snapshot and one predecessor. Network snapshots use the same bounded retention principle. Adapt native-store enumeration/removal from the retained Firefox iOS ContentBlocker.swift reference, preserving installed identifiers, policy manifests and in-flight work. Keep downloaded filters and website data outside cleanup. Add a standalone official-uAssets updater pinned to an explicit Git commit and retrieval date, preserving include/conditional order and licenses and recording input/output/license digests. Bundle its pin metadata for the Settings date. The existing uAssets content was not refreshed; exact legacy commit remains unknown.

At the user's fullscreen question, add another safe deferred-reload check on fullscreen exit; ongoing playback, edits and opaque iframes still defer. Track edits in all frames from document start, before Ad Block preparation. The Simulator build first exposed an incorrect Xcode path for the new pin resource; the log was inspected and the path corrected before the final delivery. Final Debug 2.21.0 build/install/launch succeeded. node --check accepted the maintenance script; git diff --check passed. No application tests, upstream retrieval run, live rapid-click/playback/failure-injection checks, cache retention measurement, Release build, physical TV work, merge or remote push were performed. Debug/Release MARKETING_VERSION remains the agreed unreleased 2.21.0.

The user's screenshot was a macOS Firewall incoming-connection prompt for Simulator Browser.app. The Simulator script uses CODE_SIGNING_ALLOWED=NO; changed reinstall identity is a plausible reason for repeated prompts, not an observed firewall diagnosis. TorrentHTTP binds loopback only; libtorrent also opens network listeners. Firewall settings were not changed.


## 2026-10-11 — TV recovery and extended compiler memory investigation

The user reported that Third-party Requests stayed at Preparing and that moving down through the main browser menu terminated the TV app. With explicit permission to read TV diagnostics, retrieve the fresh private jetsam report: Browser was frontmost and was killed for per-process-limit at 23:19:28 +0300, with 134,272 resident pages of 16,384 bytes (2,098 MiB). This is evidence of a memory-limit termination, not a menu exception stack trace or proof of a specific leak. No focus-handler change was made without evidence.

At the user's request, export master c4502da into an ignored isolated source directory, reuse the existing local signing settings/dependencies and local delivery scripts, and build/install/launch Debug 2.20.4 over the same app identity. All stages succeeded; the user confirmed the working version was on TV. Leave this master build on TV while investigating the feature branch. Copy only public downloaded filter lists and their generated static network snapshot for local memory profiling; keep all reports/fixtures private in .data/. No browsing databases, cookies or website content were copied, cleared or migrated.

Standalone macOS profiling of the production Swift/JSC extended compiler with bundled uAssets plus DNS, Base, Ukrainian, Social, Mobile and Annoyances lists found peak RSS of 1,770 MiB, including whole-result bridging and repeated large script copies. Network snapshot restoration in a separate process used about 233 MiB at the observed stages. Intermediate JS-only generation and normalization-pool experiments remained private and were not shipped. The user clarified that master capabilities and filter lists must remain, preferring optimization over removal.

Optimize the feature compiler by bridging 512 records at a time with autorelease pools, scoping serialization/world construction temporaries, constructing scripts in one final buffer, and discarding the compilation parser context afterward. The final production-source profile peaked at 759 MiB (about 57% lower); MAIN (7,565,176 bytes), ISOLATED (46,863,826 bytes) and serialized stats/rejections matched the original outputs byte-for-byte. No filter/default change or capability removal was made. Use extended-v2 to invalidate the native generator schema, retaining only the current and one previous generated snapshot across schemas.

Two Debug 2.21.0 Simulator build/install/launch deliveries succeeded, the second after the schema update. No application tests or menu/remote interaction checks were run. Profiling/byte comparisons are local compiler diagnostics, not full-app physical-TV validation; the reported jetsam trigger is not claimed fixed on the TV. The requested master build remains installed there. No merge or remote Git push was performed. The agreed unreleased version remains 2.21.0 in Debug and Release.


## 2026-10-12 — Further bounded extended compilation (unreleased 2.21.0)

The user requested lower memory than the prior 759 MiB while preserving all capabilities and leaving master on TV. Adapt the serialized-record approach from the local upstream static-filtering-io.js CompiledListWriter, retaining hostname/entity retrieval and authoritative applicability from the existing uBO adaptation. Add a bounded parser iterator (at most 512 records per batch) while preserving browserCompileUBlock's collecting API for existing tooling. Pull and consume every batch in one native autorelease pool. Transfer complete JSON plus routing metadata instead of a second full nested Swift rule graph; retain every record field, source order, exception, trust check and scriptlet dependency. Call upstream parser.finish(), release the parser context before final assembly, scope hostname-normalization objects, and escape bucket JSON directly into the final script buffer. Use extended-v3 for the changed generator; preserve the successful installed runtime and existing bounded cache retention.

The final standalone macOS production-source profile using the same seven sources peaked at 385 MiB, about 49% below 759 MiB and 78% below the original 1,770 MiB. An intermediate callback-based profile reached 315 MiB; this was a preliminary result, not the final implementation measurement. Final scripts contain 7,549,102 MAIN and 46,676,575 ISOLATED UTF-8 bytes. Decode and compare every bucket against the original diagnostic output: all 13,871 MAIN records in 9,100 buckets and 135,990 ISOLATED records in 49,938 buckets match, including ordinal and every record field. Non-payload runtime/index/fallback/declaration/function-map code matches exactly, and source counts/rejected reasons match byte-for-byte. JSON property order/escaping changes source bytes without dropping rules. node --check accepted both generated scripts; git diff --check passed. These are local compiler diagnostics, not application interaction tests or full-app/TV memory validation.

Debug 2.21.0 Simulator build, install and launch succeeded. No physical-device discovery, diagnostics, delivery, menu interaction check, application tests, merge or Git remote push occurred in this stage. Master 2.20.4 remains on TV. Keep the agreed unreleased 2.21.0 version in Debug and Release, consolidating the changelog item. The user accepted stopping further optimization for now and explicitly requested the next memory investigation be recorded in the roadmap; add cold network compilation/restoration, old/new engine overlap and WebKit script copies as deferred measurement candidates with no filter or capability removal.


## 2026-10-16 — Parallel filter preparation and coverage UI (2.21.1)

The user clarified that the slow first build means filter Preparing after launch, requested full CPU utilization, authorized TV delivery again, and asked for a subtle upper-right readiness badge and last-bake time in Coverage. They clarified that the badge must be absent when global/site protection is off, requested a table rather than prose, and authorized further tests after immediate test-build delivery. The workspace initially had master checked out; switch the clean workspace back to feature/ublock without changing master or pushing Git.

Start native conversion/WebKit compilation and full-runtime work independently in BrowserWebView. Within BrowserAdBlockService, start network preparation and extended-script preparation independently, join results on the main queue and preserve generation checks, installed protection and one final reload completion. Keep the native preprocessing VM locked and separate from each extended compilation VM so it cannot serialize the stages. Enable app Swift -O in Debug and separately add -O to the local AdGuardConverter target's Debug manifest; app settings alone do not propagate to packages. Retain Debug conditions and upstream converter implementation. Scope native conversion temporaries per list. No enabled list, filtering rule, trust gate, matcher precedence or website state is removed.

Add a noninteractive translucent UIKit page-corner label for enabled but unready protection, with Preparing / Reload pending / Not ready states; hide for global/site-off policies and completed document readiness. Replace the coverage alert with a native scrollable table using two label/value pairs per row, shared tvOS surfaces and native focus. Group existing metrics and rejected reasons without losing counts; retain partial-coverage limits in a short footer. Persist completion date and monotonic wall duration of the last successful rebuilt pipeline; cache-only starts leave the previous record intact. Notify an already-open table after recording completion.

Local macOS source probes with the same seven sources measured network cold compile/optimization/persistence at about 16.65 s. The earlier unoptimized extended source probe took 26.84 s; optimized extended code took 16.34 s. A final isolated-cache concurrent network/extended probe took 16.58 s wall and 32.85 s CPU (1.98 average cores), peaking at 748 MiB. This excludes native Safari conversion, WebKit compilation, app/WebKit processes and physical-TV timing; it is not a complete TV memory budget or a five-minute diagnosis. Every decoded rule and ordinal, bucket/index/fallback, scriptlet declaration/function map and source counter/rejection reason matched the original compiler outputs (13,871 MAIN and 135,990 ISOLATED records). The first standalone probes did not redirect the current cache-root expression; the final reported concurrent run explicitly uses an isolated private cache. Do not treat their intermediate paths as a device cache operation.

The first device build found a duplicate layoutSubviews introduced with the badge; merge the layout into the existing method, inspect the failed build log and rebuild. Subsequent Debug 2.21.1 TV build/install/launch succeeded, including the independent converter optimization. The user observed cache reuse rather than a cold bake, then explicitly requested a forced rebuild to measure it. Add Rebuild Filters to Coverage and a persistent generation salt used by all three generated-cache identities. Keep enabled source text, history, tabs, cookies and website data unchanged; retain installed protection until replacements succeed. A default-off Debug BROWSER_REBUILD_ADBLOCK environment variable invokes the same action. Deliver 2.21.1 with DEVICECTL_CHILD_BROWSER_REBUILD_ADBLOCK=1; build/install/launch succeeded, requesting a cold rebake on the TV without deleting app data. The user briefly paused Simulator work, then explicitly reauthorized it; no paused-interval Simulator action was initiated.

Post-delivery checks passed: check-ublock-scriptlets.cjs (pinned syntax, aliases, trust and rejection counts), check-ublock-domains.cjs (entity/PSL/regex/path/ancestor/exclusion behavior), check-ublock-network-runtime.py (actual Swift/JSC cold/ready snapshot/corrupt snapshot fallback, responsive old engine, newest candidate and failed replacement retention), complete output comparison and git diff --check. Successful installation/launch does not establish on-TV timing or visual/remote behavior. Await the user's Bake duration, badge and table observation. A Simulator Debug 2.21.1 build/install/launch also succeeded before the brief pause; a fresh forced-rebuild delivery follows the renewed authorization. No release publication, merge or remote push is implied.

For the Brave question, inspect the retained iOS adblock_engine.mm (single engine and serialize/deserialize APIs) and upstream static-filtering-io.js serialized-record mechanism. Verify current Brave primary sources: https://brave.com/privacy-updates/36-adblock-memory-reduction/ describes native Rust/FlatBuffers; https://github.com/brave/brave-browser/issues/27161 documents client-side serialized DAT cache and explicitly marks its old benchmark obsolete after FlatBuffers. Do not present those old milliseconds as current Apple TV timing or replace the uBO matcher. Explain the recurring macOS Browser.app incoming-connection dialog as the application firewall prompt, plausibly associated with torrent listeners and unsigned Simulator reinstalls; no firewall setting was modified.

The user's TV observation exposed a distinction in the first timing implementation: the bake completed while the old document retained loaded ads and displayed Reload pending for over five minutes. The manual rebuild had reused the guarded background-reload path, which intentionally defers on opaque frames. Correct explicit Rebuild Filters to carry a pending-application identity and perform one deliberate reload after all backends are ready; defer only while the current navigation is finishing. Keep ordinary background-update playback/edit/opaque-frame safeguards. Split coverage into Preparation time and Applied to page · total; set the latter only after a visible, enabled main page's matching pageshow policy marker, including elapsed time since the bake start. Increase metric/value and section fonts from 20 to 23 points, rows from 52 to 60, and the explanatory footer from 16 to 18.

At the user's request, remove the temporary BROWSER_REBUILD_ADBLOCK AppDelegate launch hook entirely. Keep only the native Rebuild Filters button as the explicit trigger. Rebuild and deliver Debug 2.21.1 successfully without the environment override. The user then reported the button title did not fit; widen it from 250 to 375 points (1.5×) and recenter the footer pair. Build/install/launch of the wider-button version succeeded on TV. The user observed ads gone while the badge was still Preparing, then reported the badge disappeared and accepted that all-backend readiness behavior. This is user-observed TV evidence, not an agent-measured numeric TV bake duration; no duration was supplied.

A permitted Simulator cold launch loaded the public example.org page; CUA screenshots first showed a black view during preparation and later the page without the readiness badge. Safe numeric logs showed native source conversion completing before a later 14-chunk WebKit readiness event; do not infer complete app timing from the earlier two-core standalone probe. Simulator Escape did not open the menu; stop that ineffective keyboard path without retrying the on-screen remote. The table's visual fit was assessed through the user's TV feedback rather than claiming a successful simulator table interaction. No Debug hook, custom diagnostic server, browsing-data deletion, filter-default change, Git remote push or merge is included in the final implementation.

The user then reported 191 seconds for the filter bake and asked how Brave avoids visible ads during that interval. Targeted inspection of the retained Brave iOS source, checked against current brave-core master, found a bundled `block-ads.json` fallback (5,824 WebKit rules in the retained copy). `AdBlockGroupsManager.loadBundledDataIfNeeded` compiles only missing bundled modes, `validBlocklistTypes` includes bundled ads only until the standard full-list rule set is ready, and `ContentBlockerHelper.set(ruleLists:)` installs available lists in the tab. Full engines first restore serialized DAT and fall back to cached TXT; content rules are looked up by identifier and version, with delayed recompilation for arriving sources. The retained reference is an incomplete research slice with no fixed upstream revision, so do not infer Brave's device startup time from it. Our native 14-chunk compiler currently calls the WebKit store serially, while network and extended preparation already run concurrently; neither the Brave fallback nor concurrent native chunk compilation is implemented here. For an equivalent early-protection path, derive a small bundled native baseline with preserved source exceptions and per-site policies, install it before full preparation, then replace it atomically without leaving an unprotected navigation. Measure native conversion and WebKit compilation separately on the TV before attributing the 191 seconds to a specific stage. No code, build, device action or interaction verification followed this research.

The user then requested 14-way native compilation and immediate TV delivery, citing spare CPU capacity. Replace the serial native chunk chain with a maximum of 14 outstanding WebKit lookup/compile requests. Store each result at its original index so application order and the manifest identity remain stable; collect failures only after every request finishes and refill slots if a ruleset has more than 14 chunks. This submits parallel work to WebKit, without claiming WebKit creates 14 CPU threads or that its internal compiler scales linearly. The first device build failed before compilation because sandboxed Xcode could not access CoreSimulator and temporary files. An authorized unsandboxed Debug 2.21.1 build, installation and launch on the Apple TV then succeeded. No forced cold rebuild, timing measurement, memory observation, interaction test or ad-visibility check was performed; the delivered launch may restore existing compiled chunks. The 191-second baseline is the user's TV reading, with no stage breakdown. Keep the existing unreleased 2.21.1 changelog entry; no Git remote push.

The user measured Preparation time at 91 seconds before 14-way submission and 90.9 seconds afterward. This is effectively no speed improvement and does not show that WebKit executes native compilation on 14 CPU threads. In an earlier Simulator numeric trace, the full network engine finished in 2.25 seconds, extended compilation in 5.2 seconds, native source conversion logged through roughly 11 seconds, and native protection was applied about 105 seconds after the first source log. These are different machines/runs but locate a substantial wait after conversion. The enabled DNS source has 178,353 valid distinct destination domains in the available local sample, previously emitted as one native regex rule per domain and about eight 25,000-rule DNS chunks. Group up to 32 escaped complete hosts per anchored regex, retaining subdomain, optional-port and third-party semantics and all domains; the sample would emit 5,574 DNS rules in one chunk. Existing complete compiled caches remain valid because the rules have equivalent intended matching; an explicit Rebuild Filters uses the new generator. Debug 2.21.1 built, installed and launched on the authorized Apple TV. No new cold-bake timing, WebKit rule-acceptance observation, website interaction test or memory measurement has yet followed. The retained Brave iOS bundled baseline remains a separate early-protection idea, not part of this speed stage.

At the user's request, add persisted per-stage wall durations to the last successful bake: native list conversion (including preparation and queue wait), native WebKit chunk lookup/compilation, full network engine preparation and extended page-rule/script preparation. Use monotonic uptime for all four durations, reset them when a new preparation begins, and publish only the current generation after network and extended work join. Show the values in a new Parallel preparation stages section of the existing two-pair Coverage table, using a dash for older records. The stages overlap and are not additive; the existing Preparation time remains the elapsed end-to-end measure. Debug 2.21.1 built, installed and launched on the authorized Apple TV. No new Rebuild Filters run, numeric stage reading, visible table observation or interaction test has yet followed. The agreed unreleased version remains 2.21.1; no remote Git push.

The user reported that the page badge remained Reload pending after the DNS grouping delivery. Source review found the grouping generated `url-filter` alternation with `|`, which WebKit's content-blocker regex subset does not support; WebKit bug 207539 specifically describes missing logical-or support. This is a strong cause for a rejected DNS chunk and incomplete bake, but no device error log was read and the user's badge observation alone does not prove the exact rejection. Revert grouped DNS rules to the prior one-host-per-rule form and require a new `individual-dns-v1` ConvertedRules.plist format marker, so the invalid grouped JSON cannot be restored on the next preparation. Preserve the current explicit rebuild identity, enabled sources, active protection and website data. Remove the reverted speed experiment from the unreleased changelog entry. Debug 2.21.1 build, installation and launch on the authorized Apple TV succeeded. No subsequent completion badge, stage timing, rule acceptance or page interaction was observed by the agent; user observation is needed to establish recovery.

The user then observed 91 s Preparation time and 79.9 s WebKit compilation on TV. For the requested memory measurement, an authorized read-only Activity Monitor attempt on the physical TV disconnected after 0.889 s; its sole pre-bake snapshot showed Browser physical footprint 719.7 MiB and the three WebKit processes together 226.3 MiB, so it is not a bake peak. The user explicitly revoked further TV pushes and directed the rest of this investigation to Simulator. Debug 2.21.1 built, installed and launched only in Simulator. To force a cold preparation without changing the app or filter lists, terminate the Simulator app, change only `AdBlockRebuildIdentity` in its private preferences, then relaunch. The Simulator run completed successfully with Preparation 68.83 s, list conversion 10.94 s, WebKit compilation 57.38 s, network 2.26 s and page rules/scripts 5.18 s; native protection applied all 14 chunks. A one-second macOS `footprint` sample from 18:48:17 to 18:49:57 measured Browser's sampled peak at 984.8 MiB and its lifetime peak at 988.0 MiB; the four-process summed peak was 1025.3 MiB. At the end, Browser was 527.6 MiB and Browser plus three WebKit processes was 777.9 MiB. The profiler began roughly 24 seconds after process launch, so its sampled peak and process lifetime peak have different observation windows. A parallel 0.5-second RSS series is private under `.data/memory-profile/`. Simulator macOS memory figures do not establish the physical TV's bake peak or jetsam margin. The TV Instruments disconnection and unavailable Activity Monitor service on tvOS Simulator ended those tool paths; no app code, TV delivery, filter setting, public documentation or Git remote changed.

## 2026-10-17 — Remove Third-party Requests and parallel filter bake

The user reported an unspecified regression in merge commit `fb46ce4d` and requested removal of the Third-party Requests control and multithreaded filter build. Removed the site override UI, stored-policy reads/writes, host-rule injection, native allow/block variants and their Objective-C policy helper. Existing saved preferences are left untouched but no longer used. The bundled and downloaded lists still apply their ordinary third-party filter rules. Restored sequential filter preparation: native WebKit chunks compile one at a time, then the full network engine prepares, then extended page rules/scripts. Removed the Debug Swift `-O` overrides that accompanied the parallel bake. Coverage keeps per-stage durations under Preparation stages. Updated the unreleased 2.21.1 changelog and user guide; no version increment. No build, tests, Simulator delivery, physical TV work or remote push was requested or performed. The reported regression remains unverified until the user checks the resulting build.

## 2026-10-17 — Iframe fullscreen scope during Ad Block preparation

The user reported that an embedded website player entered fullscreen, turned white and immediately collapsed in 2.21.0. Source inspection found a definite missing state update: the top-frame `browserTVFrameFullscreen` message branch enlarged the iframe and refreshed media controls but did not call `reportPageFullscreenState()`. The 2.21.0 deferred Ad Block reload checks `pageFullscreenActive`, so this omission allowed a pending filter upgrade to reload a page while its iframe player was fullscreen. Report scope now changes on both iframe enter and exit, using the existing authenticated bridge. This is a source-supported cause, not a reproduced device observation; site/domain, build and interaction verification are pending. The change is folded into unreleased 2.21.1; no physical TV work or remote push.
The user identified the affected page as the locally saved `site3` example, whose archived outer page includes an `embed-a.example.test` player iframe. The active live embed was not inspected; the saved outer HTML alone does not establish which player was active when the white-screen collapse occurred.
The user rejected that change and required preserving the fullscreen behavior that worked in 2.20.4. Revert commit `cad3f92` with `df5b581`. Further source review showed the ordinary background Ad Block reload already treats an opaque cross-origin iframe as busy, so the missing fullscreen report alone was insufficient evidence for the observed white-and-collapse sequence; withdraw the earlier causal claim. The installed Debug 2.21.1 Simulator app opened the public site3 page, but Safari's nested Inspector target returned `AXError.invalidUIElement`; the alternate menu navigation did not establish an Inspector session. No fullscreen interaction, crash log or navigation event was observed. Do not retry the same ineffective UI path without changed conditions. The regression remains undiagnosed; preserve the 2.20.4 iframe bridge while investigating 2.21.0 additions.


## 2026-11-04 — First public package and release-only CI

The application source remains 2.21.1 (build 3022); its feature implementation date is distinct from this package/publication date. User selected atvloadly on a home Linux host for signing, installation and automatic free-account provisioning renewal, and explicitly requested that builds start only after manual GitHub Release publication. The workflow has only release: published, validates the tag against both marketing versions, builds Simulator Debug and Apple TV Release without signing, checks the arm64 AppleTVOS IPA and attaches it with license notices and SHA-256 checksums after both builds succeed. No Apple credentials are stored in CI.

Published tag v2.21.1 points to 6737a106b94221534f606b32beaea0c6223f86bb from feature/ci-cd; master was not merged. Release title is tvOSofaBrowse 2.21.1. [Release CI 41897244825](https://github.com/just-better-code/tvOSofaBrowse/actions/runs/41897244825) completed successfully, including both builds and asset upload. Local validation covered actionlint, Docker Compose configuration, availability of the atvloadly v0.8.2 image for amd64/arm64, 13 tag/package scenarios and 19 documentation links. The downloaded CI IPA passed ZIP, version, platform, arm64 executable, permissions, framework and notice checks; its SHA-256 and the notices archive matched the manifest. IPA size: 20,520,150 bytes. Physical-TV installation, playback and a later automatic renewal were not observed.

The Linux setup instructions are in docs/DEPLOYMENT.md. User then requested publication of all sanitized research/development notes and reusable scripts, selecting a source index rather than uploading local upstream checkouts. Notes were removed from the ignore rules; specific browsing URLs and home-device labels were anonymized, and private page copies/logs/containers remained excluded. Machine-specific delivery defaults moved to ignored scripts/Deployment.local.env; the public helpers preserve stable-worktree delivery and expose a neutral push-to-tv.sh renewal entry point. The pre-existing local scheduler entry point and renewal-state location were retained privately. Root AGENTS.md now contains the merged durable rules; the separate machine-local instruction file was retired. No new app version or release tag is introduced by these documentation and publication changes.


## 2026-11-04 — Publish the historical 2.20.4 package

The user requested a tag and release for application version 2.20.4. Existing tag 2.20.4 already pointed to c4502dac9b7734defe8e3c802a3fd25acc0c5d53, which had no GitHub workflow. Preserve that tag and create release/2.20.4 from its commit, adding only release CI, the package verifier and dependency notices/licenses. The resulting v2.20.4 tag points to 082cf197adf615a04883c40e09e3fc7a5b22bbf6; _Project is unchanged from the historical base. Do not merge this release branch into master as a feature update.

Release title: tvOSofaBrowse 2.20.4. [CI 41901991988](https://github.com/just-better-code/tvOSofaBrowse/actions/runs/41901991988) passed version validation, Simulator Debug, Apple TV Release and asset upload. The published 19,189,997-byte unsigned IPA and notices archive were downloaded; SHA-256 checks passed, as did ZIP, version, arm64 AppleTVOS executable, permissions, framework and license-presence validation. The packaging verifier intentionally checks the dependencies of 2.20.4 rather than requiring the later uBlock assets. Latest remains v2.21.1. Publication on 2026-11-04 does not change the recorded feature implementation date of 2026-10-11. No physical-TV installation, playback or automatic signing renewal was observed.

A sanitized SESSION_HANDOFF.md on master supports continuing on another computer. It records both completed releases, private configuration boundaries and a starter prompt. No conversation transcript, private device identity or signing settings are committed.


## 2026-11-07 — Brave preparation lifecycle around uBO: implementation checkpoint

The user requested a deep Brave comparison, then authorized fast parallel implementation
with subagents. The final direction explicitly retains the existing uBO engines and
all supported rules; Rust replacement, slim-list substitution and softer first-party
policy are excluded. Full cold readiness remains a separate target of at most 30 s
on tvOS 27 with source lists already downloaded. Early protection or cache restoration
must not be reported as meeting that target.

Read Brave Core at `3281ce16a8846681c7b059be5d49debd97a806e2`, verify key local
reference files against that revision, and inspect LaunchHelper, navigation policy,
engine/content-blocker managers, PageData, ScriptFactory and resource downloaders.
The confirmed adaptation candidates are pre-navigation early readiness, ready-state
restoration, independent native artifacts, coalesced conditional updates and reusable
page-script preparation. Keep the original source/trust and website-state safeguards.

Implementation started on `feature/brave-preparation` from clean master
`248b9dcec59d49a2ccbda11cf2df51e1a2b7c7c7`. Extract the network runtime into its own
Swift source so subagents can work independently. Add an optional non-truncating
AdGuard conversion path and a host splitter that preserves later native exceptions.
Early-navigation and extended-v4/WKUserScript-cache changes are on disk; native
store dispatch, lazy inputs, source caches and last-good/update integration are still
in progress. This checkpoint does not establish a compiling or runnable app.

The user explicitly requested durable development checkpoints in case work is
interrupted. Current ownership, pending integration checks and resume instructions
are in [the execution plan](plans/brave-preparation-lifecycle.md). Preliminary adapter
syntax parsing and whitespace checks succeeded for the versions read; final checks
remain pending. No app build, app tests, Simulator/device action, release, Git remote
push or measured performance result has occurred. Linux has no local Xcode/tvOS SDK.
Application version and changelog have not yet been advanced at this checkpoint.

The initial resumable checkpoint was committed as `e312bb1`. Git had no author
configuration, so use the established public noreply identity from preceding commits
per command rather than changing global configuration. The user then explicitly asked
for detailed upcoming implementation instructions sufficient for another agent at
medium reasoning effort to continue without reconstructing the conversation. Expand
the execution plan with ownership, selectors, cache schemas, rule-preservation
invariants, known race/corruption defects, exact integration order, validation limits
and explicitly deferred work. Add this checkpoint detail requirement to AGENTS.md.

Later integration work regenerates the shipping network bundle through the standard
asset builder. Static peer review identifies malformed compiled-block reader risks,
source-cache integrity/provenance gaps, A-to-B-to-A publication races, last-good binding
and first-success early restoration ordering. These findings must be resolved before
the source integration is declared complete; no app/runtime verification is implied.

### Source integration completed — 2.21.2, commit 8d7681c

Integrate three subagents' work into `8d7681c` on `feature/brave-preparation`. Add shared
launch prewarm and a generation-checked early navigation/redirect barrier before the
ordinary bounded network/strict-document decision. Early readiness may use compatible
last-successful protection or the complete bundled uBO native artifact with an
available core/extended runtime. Full readiness separately requires exact current
identities and no stale network state. Native-only completion does not reload the
document; explicit rebuild and existing script-upgrade/player safeguards remain.

Cache converted sources and native chunks independently, retain unchanged identifiers,
and compile through four separate WebKit stores with one active request per shard.
Enqueue prepared chunks while subsequent source conversion continues and join shared
in-flight work for final collection. Use canonical case-sensitive HTTP(S) DNS host
patterns with the existing subdomain and third-party conditions. Add replacement
native lists before removing superseded identifiers. Extend the local AdGuard API
with optional non-truncating output and split oversized sources while retaining every
applicable following exception; unsupported capacity fails instead of dropping rules.

Move network preparation to its own Swift source. Read source text only when the
relevant ready cache misses, reuse per-source compiled blocks with separate upstream
readers and a single final freeze, and preserve source-spanning exceptions/badfilter.
Add canonical JSON integrity, source/engine provenance, balanced-block validation,
atomic caches, coherent last-good binding, conditional ETag downloads, short update
coalescing and safe-boundary cancellation. Fix the review-discovered A-to-B-to-A
publication race, corrupt/empty compiled-block paths, available-file read failures,
first-success early restoration ordering and current/stale readiness confusion.

Extended v4 separates fresh configuration from complete immutable MAIN/ISOLATED
sources. Consume a configurable own data property before running scriptlets and reuse
WKUserScript objects under a 64 MiB UTF-8-source/eight-entry budget. Memory warnings
clear recoverable script/resource/library caches, leaving active rules installed.
Retain complete universal delivery; per-frame specialization and generic-selector
retrieval were not delivered by this integration. Preserve BFcache behavior rather
than inventing a new document-token protocol. Root also aligned service startup's
WebKit loader with the host's public/private/staged fallback paths.

Set Debug and Release MARKETING_VERSION to 2.21.2, retain technical build 3022 and
local signing, and update the single changelog, user guide and component notes. Run
the standard asset generator through the available Node runtime after the final
adapter fixes: parser four modules, 174 scriptlet/helper entries, network 20 modules.
Final static checks accepted JavaScript syntax for runtime/adapter/network/parser/
domain assets, Python probe AST, exact maintained-adapter inclusion in the shipping
network bundle, both new Swift Xcode references, matching marketing versions and
`git diff --check`. The updated macOS probe was maintained but not executed.

Source integration and commit completed within the user's final 15-minute window.
No Apple SDK compilation, app tests, Simulator interaction, physical-TV action,
release/tag, merge or remote Git push occurred. The <=30 s full-cold goal, rule-level
runtime equivalence, real playback behavior and memory/jetsam effects remain
unverified. The detailed execution plan records exact next validation steps and the
deferred mechanisms so another agent can resume without reconstructing the chat.

### Follow-up implementation — generic cosmetics and network bundle loading

The user requested commits and clarified that fast subagents should take the next
implementation steps, then supplied an additional ten-minute window. Adapt Brave's
class/ID queue and uBO's generic DOM survey/Set-based exception mechanisms around the
existing engine. In standards-mode documents, defer only simple ASCII generic
`.class`/`#id` declarations until their exact token is observed. Retain domain-specific,
escaped, compound and procedural paths, all applicable exceptions, the complete
universal payload and native CSS. Use cooperative 8 ms batches and retain pending
work; do not copy upstream survey shutdown/node limits that could omit later rules.
Quirks documents retain eager CSS to preserve case-insensitive matching.

Peer review resolved duplicate/shared survey timers, missing BFcache resurvey,
mutation-flood starvation and CSSOM loss after document-root replacement. Changed
class/ID attributes inspect their element directly; added subtrees use a retained
walker. Index applicable exception keys by kind once per document, preserving exact
and wildcard behavior. A separate fast worker removed the second engine-bundle read
inside each network prepare/restore, passing one immutable resource value into the
new JS context while retaining the exact previous engine/PSL fingerprint formula.

Read the local Brave `cosmetic_filtering.ts` and uBO `contentscript.js`/
`cosmetic-filtering.js` implementations before adapting this stage. This implements
local installation selection, not native on-demand retrieval or smaller per-frame
injected sources. Keep version 2.21.2 as the same unreleased change set and consolidate
its changelog entry. Document the remaining shared-source and policy-variant work,
including memory/generation/order safeguards, in the execution plan.

Static JavaScript syntax and whitespace checks passed; focused peer review found no
remaining blocking defect in the final changed adapters. No app tests, Apple SDK
compilation, Simulator/device action or remote push ran. Performance and browser
equivalence, including the full-cold <=30 s target, remain unverified on tvOS.

The follow-up above is committed as `88d2933`; its final assembled ISOLATED runtime
also passed syntax parsing without execution. A final bounded stage adds a scoped
extended-parser cancellation hook, checked every 256 input lines and at source
boundaries, so network/DNS-only input cannot postpone cancellation until an accepted
extended-record batch. Exceptions reject partial output. Peer review caught the
cost of synchronous main-queue generation polling; replace that checker with an
atomic tag published at all three main-owned generation increment sites. Regenerate
the parser using the standard asset builder and confirm syntax plus exact maintained
adapter inclusion. No app tests or Apple build/device work ran.

At the user's request, inspect the original uBlock/third-party branch provenance.
The remote has master and release/2.20.4 heads; fetch the retained PR #15 head into a
local tracking ref. Head `451ca21` has zero code differences under `_Project/Browser`
and `_Project/Vendor` against the current base `248b9dc`; squash `fb46ce4` is already
an ancestor. Therefore the third-party implementation is in the actual base used
here. The historical removal entry is retained as history but does not match this
checkout's code. No feature merge or remote push occurred. The user then requested
finalization; no further feature scope was started.


## 2026-11-07 — Manual branch CI and Linux GitHub CLI

The user requested manual CI builds before release and installation of GitHub CLI
on Linux. Add workflow_dispatch to the existing build workflow, derive and validate
the shared semantic marketing version without a tag for manual runs, and retain
strict release-tag validation for release publication. Build both Simulator Debug
and Apple TV Release with the existing unsigned packaging and artifact retention.
Gate the release-upload job to the release event so manual runs only save artifacts.
Document branch selection, CLI dispatch/download and the default-branch workflow
registration prerequisite. Keep app version 2.21.2; this changes delivery tooling.

Install the official Linux amd64 gh release after SHA-256 verification. Passwordless
sudo was unavailable; the user explicitly preferred a graphical password dialog.
System authorization through pkexec succeeded and the verified binary was installed
system-wide. Record that reusable preference in AGENTS.md. gh reports version 2.103.3;
GitHub authentication is not configured. No credentials were requested in chat.

Python AST parsing, workflow YAML parsing, manual-dispatch/release-upload guard
inspection and whitespace checks passed. No workflow, Apple build, app tests, release,
Git remote push or physical device action ran. Publishing the workflow to the default
branch and GitHub authentication remain prerequisites for remote manual dispatch.


## 2026-11-07 — First CI build of Brave-inspired preparation

After GitHub authentication, the user authorized remote push/build and explicitly
withheld installation on TV. Push feature/brave-preparation and manually dispatch
run [42312524985](https://github.com/just-better-code/tvOSofaBrowse/actions/runs/42312524985)
at 254b13b. Existing workflow registration allowed dispatch from the feature branch
without changing master; correct the previously overstated default-branch prerequisite.

Device Release built successfully and the unsigned 2.21.2 IPA passed arm64 AppleTVOS,
version and packaged-notice checks. Simulator Debug initially failed before source
compilation when the runner could not resolve github.com for Swift package downloads.
Rerun only failed jobs on fresh runners; Simulator compilation and packaging then
succeeded, producing an overall successful run. No app code changed between attempts.
Release upload was skipped as intended for workflow_dispatch. Download artifacts to
ignored .data/ci-brave. At the user's request, copy the unsigned IPA to their Downloads
folder and verify its SHA256 against the CI manifest. Keep personal absolute paths
and raw logs out of tracked documentation.

No release, tag, merge to master, app tests, Simulator launch or physical-TV discovery,
installation or launch occurred. The user intends to install the IPA independently;
no installation/interaction result or <=30-second filter preparation is established.


## 2026-11-07 — Dark preparation feedback, native menu surfaces and 2.21.2 release preparation

The user reports the website opened in under ten seconds after independently
installing 2.21.2; this establishes their observed page-opening time, not measured
full-cold readiness. Their private photo shows duplicate rectangular backing under
unfocused native glass menu buttons, while the focused Home appearance is approved.
Do not publish the photo. The user requested a spinner, preparation text and a dark
metallic background instead of a blank/white initial page.

Add a native first-navigation backdrop in the shared blue-gray palette with darker
graphite/metallic tones, a spinner and preparation/opening labels. Track committed
website content separately from navigation waiting, retain the backdrop until the
first website commit, and dismiss it on stop/failure/content-process termination.
Keep loaded websites visible during background preparation; preserve website CSS,
protection requirements and document-start script timing. Remove browser-painted
backing from native system address/history/toolbar buttons when glass is available,
including focus transitions; retain legacy surfaces on older systems. This adapts
UIKit's system-owned control surfaces rather than replacing the accepted focus look.
See Apple's UIKit new-design session and UIButton configuration documentation.

Source commit dc574c3 passed both Device Release and Simulator Debug builds in
[Actions run 42317274608](https://github.com/just-better-code/tvOSofaBrowse/actions/runs/42317274608).
The downloaded Device package checksum matches its manifest and Info.plist confirms
2.21.2/build 3023 for AppleTVOS. Whitespace checks passed. No app tests, Simulator
interaction, physical-TV work or visual confirmation of these new fixes occurred.
The earlier <10-second observation belongs to the preceding package, not this UI fix.
Keep the unreleased marketing version at 2.21.2 and consolidate its changelog entry;
advance only the technical build from 3022 to 3023 to distinguish installations.

The user explicitly authorized pushing, merging their PR #17 and publishing 2.21.2.
The branch build passed before final documentation updates. Next, merge the exact
reviewed head, tag the resulting master commit and manually publish the release;
wait for verified release assets before reporting an installable package. TV delivery
remains withheld; the user intends to configure atvloadly updates themselves.


## 2026-11-07 — User-reported TV preparation result: 27 seconds

The user read Coverage and Diagnostics on their TV after installing 2.21.2 and
reported these values. Record the observations as given, separately from CI build
and package verification:

| Coverage metric | Reported elapsed time |
| --- | ---: |
| Preparation time | 27.0 s |
| List conversion | 11.4 s |
| WebKit compilation | 25.7 s |
| Network engine | 21.3 s |
| Page rules and scripts | 19.8 s |

The <=30 s complete-preparation target is met for this reported run. The stage
intervals overlap; adding them is not the end-to-end preparation time. The earlier
user-reported page opening under ten seconds is a separate observation. Numerically,
27 s is about 3.4 times faster than the prior 91 s TV observation, but identical
source digests, OS/cache conditions and controlled repeat runs were not recorded.
No peak-memory sample or broad rule-equivalence test accompanies this result.

These measurements were reported before delivery of the UI/build-3023 package. The
agent did not inspect or operate the physical TV. Preserve this first successful
result; further cold/warm/repeated measurements should be recorded as additional
runs rather than overwriting it.


## 2026-11-07 — Publish verified 2.21.2 packages

Merge PR #17 into master at 4474b4edd228f65092787b934f30780adfb696a7 after the
branch builds pass; confirm its tree matches reviewed head 56bf763. Create immutable
tag v2.21.2 on that merge and publish the stable/latest
[release](https://github.com/just-better-code/tvOSofaBrowse/releases/tag/v2.21.2).
[Release CI 42317891377](https://github.com/just-better-code/tvOSofaBrowse/actions/runs/42317891377)
passes version validation, Simulator Debug, Device Release and verified asset upload.
The release contains the unsigned IPA (20,575,416 bytes), notices and SHA256SUMS.
Download both package files and verify their checksums; the IPA reports 2.21.2/build
3023 and AppleTVOS. Copy it to the user's Downloads location, preserving the preceding
build-3022 IPA separately. Do not store personal absolute paths or signing values here.

The user initially sees 2.21.1 in atvloadly's source picker while release assets are
being produced. The v0.8.2 source adapter skips releases with no compatible IPA;
after upload, verify that the public unauthenticated releases feed lists 2.21.2 with
its IPA and ask the user to Fetch again. This does not establish the user's source
tracking or automatic renewal as working. The user configures updates independently.

No physical-TV installation, discovery or launch was performed by the agent. New
menu/placeholder appearance remains pending user observation. The preceding user TV
measurement of 27.0 s full preparation is recorded in the separate measurement entry.
Release work is complete; do not move v2.21.2 or recreate its published packages.
Future app fixes should advance the patch version rather than changing this release.


## 2026-11-07 — Urgent 2.21.3 rollback of the obstructing preparation backdrop

The user reports that the gray 2.21.2 waiting screen covers website content and
requests immediate removal and release; they confirm the menu buttons now look good.
Restore BrowserWebView.m and BrowserTVAppearance.h byte-for-byte from pre-overlay
b3d89de. Keep BrowserMenuCoordinator.m and all filter acceleration unchanged. Source
acef30c is published on master as immutable tag v2.21.3, version 2.21.3/build 3024.
The urgent release workflow itself builds the exact restored sources; no redundant
branch-only build is required before it. Update the changelog/guide/history after
that build, without moving the published tag.

[Release CI 42319189344](https://github.com/just-better-code/tvOSofaBrowse/actions/runs/42319189344)
passes version validation, Simulator Debug, Device Release and verified release
upload. The [release](https://github.com/just-better-code/tvOSofaBrowse/releases/tag/v2.21.3)
contains the unsigned IPA (20,574,073 bytes), notices and SHA256SUMS. The user explicitly
requests notification only, so no 2.21.3 package is downloaded/copied to Downloads.
The restored source matches the earlier compiled version; new physical-TV visual
behavior is not independently observed by the agent.

The user also reports that installation succeeds after rebooting TV and suspects the
running browser prevents replacement. Record reboot-then-update success as their
observation; a running-app dependency remains a hypothesis pending targeted checks.
Investigate atvloadly v0.8.2 settings and plumesign help without operating the TV.
No device reboot, force quit, install or launch is performed by the agent.


## 2026-11-07 — Unified seek steps and accelerating repeats (2.21.4)

Implement the agreed seek-control plan on `feature/seek-controls`: single triangles use ±10 seconds, double triangles use ±10% of full duration in VLC and iframe controls. Keep the 0.6-second hold threshold; after recognition perform the first jump and reduce the repeat interval linearly from 0.8 to 0.3 seconds over five seconds using a shared monotonic-time policy. Step sizes remain constant. Release/cancellation, focus loss, media changes and deactivation cancel repetition. Preserve native gesture cancellation and VLC seek-hold priority over its context menu.

Add an internal `seekPercent` command (±0.1), resolved in the actual video frame before the existing Media Session/HTML-video dispatch. This avoids the 120-second limit on ordinary second-based commands. Preserve session/frame validation and website-owned iframe playback. Report seekable boundary flags through the existing sanitized state so native repeats can stop at live-window edges. Unknown duration disables percentage controls. VLC retains accumulated held targets, pending seek targets during buffering and EOF reopening, with shared duration clamping.

Set Debug and Release marketing versions to 2.21.4; retain the technical build number. Update the guide and replace outdated torrent seek documentation. This is an unreleased development change; no tag or release is created. Validation is limited to source/diff inspection. No tests, build, Simulator delivery, physical-TV work or interaction verification were requested or performed. The original reason held seeking did not work in the user's session is not established by source inspection; real remote interaction remains unverified.


## 2026-11-07 — Player clicks, endpoint transport and page titles (2.21.5)

Implement queued original click timestamps and a common all-frame event dispatcher: detail 1/2 click followed by dblclick within 400 ms and 12 CSS pixels on the same target. DOM lifetime and suspended-page resets separate sessions. Retain controlled main-document video and native focus behavior.

Combine transport at row endpoints. Previous selects the previous track at <=5 seconds and restarts later; Next requests duration minus two seconds followed immediately by the existing next action. Use JavaScript Media Session handlers, recognized Starlight Next controls (preserving fetch_next), then system routing only after an explicit unsupported JS result, never after ambiguous delivery. Recognition checks player capabilities rather than Teleportal's hostname. Keep website iframe playback and its native episode lifecycle. Add a sanitized top-document pageTitle to media state and a matching translucent iframe header; direct VLC web title handling and torrent filename headers remain.

Public source inspection and runtime limitations are recorded in plans/teleportal-player.md. No tests, build, launch, physical-device work, Git push or release publication were performed. Actual double-click fullscreen, automatic transitions, combined End/Next double-advance risk, and title layout on tvOS remain unverified. No confirmed cause of a live auto-transition failure was available; do not describe that behavior as verified fixed. Version 2.21.5 is an unreleased development version with matching Debug/Release settings.


### 2.21.5 release publication — 2026-11-07

At the user's request publish immutable tag v2.21.5 on e398d2d from feature/teleportal-player, without merging master. Release run 42380744810 passed version validation, Simulator Debug, Apple TV Release, package verification and release-asset upload. Publish the unsigned IPA, notices and SHA256SUMS. No automated application tests or interaction verification were run; compilation does not confirm double-click behavior or episode switching.

The user reserved TV installation for themselves. The release was briefly made draft to avoid automated-source availability, then restored publicly as Latest at their explicit request. Cancel duplicate run 42380926939, triggered by republication of the same revision. No local signing, device installation, launch or atvloadly setting changes were performed. The earlier unreleased-development description is superseded by this confirmed publication; runtime acceptance remains pending.


## 2026-11-07 — TV feedback and transport follow-up (2.21.6)

After installing 2.21.5, the user confirmed Next, the page title and double click work on TV. Previous only restarted playback, and held seeking did not work. These observations establish the reported session, not all players or natural EOF transitions.

Source inspection found the recognized-player fallback exposed Next only; Previous therefore fell through to the system route. Extend the same capability-based adapter to Starlight's own Previous control (adt-w_4nLvJ), including routesPrevious reporting. The upstream control calls the player's previous-source action. No site-specific URL navigation or fabricated playlist is added; if the site's own previous action has no usable source, that remains a separate compatibility investigation.

Replace seek-button long-press recognizers with a shared UIButton subclass that owns Select began/ended/cancelled, starts the existing accelerating repeat after 0.6 seconds, and activates a short press once on release. Focus loss, removal and deactivation cancel pending/active holds. VLC's context recognizer rejects presses focused on this subclass so it cannot consume held seeking. Retain the same step sizes and repeat interval policy. This changes input delivery; source inspection alone does not establish why UIKit gestures failed in the user's session.

Set Debug/Release to unreleased 2.21.6. Source/diff inspection only; no build, tests, device delivery, release or Git push. Previous and held seeking fixes remain pending real remote verification. Preserve the confirmed 2.21.5 results above.

### 2.21.6 — Directional short-seek shortcuts

At the user's request, map completed Left/Right presses to the short ±10-second seek while native controls are hidden, in both iframe controls and VLC. Capture the direction at press begin, cancel on press cancellation, and keep controls hidden for repeated shortcut use. Visible controls retain directional focus navigation. Reuse the existing web seek dispatch and VLC seek/recovery path; arrow holding is not the Center-hold acceleration action. Consolidate into unreleased 2.21.6. Source inspection only; no tests, build, device work, release or remote push performed.


### 2.21.6 publication — 2026-11-07

At the user's explicit branch-push and release request, push feature/teleportal-player and publish v2.21.6 on immutable source commit 6b7c997. GitHub run 42381878649 passed version validation, Simulator Debug (4m20s), Apple TV Release (4m26s), package verification and asset upload. Confirm Latest is v2.21.6 with the unsigned IPA, notices and SHA256SUMS attached. This supersedes the preceding unreleased status. No application tests or interaction checks were run. Keep the user's manual TV installation preference; no local install/launch or atvloadly changes were made. Previous, held seeking and arrow shortcuts still require observed TV confirmation. Master remains unchanged.


## 2026-11-07 — Previous source discovery and remote press ownership (2.21.7)

User reports Previous still failed on 2.21.6, confirms Center button press/hold works, and reports Left/Right failure and actions on both press and release. Treat these as live observations; the precise duplicate-producing UIKit path is not proven. Public Starlight code shows the Previous control calls previous() without inserting its fetched source; the embedding page supplies fetch_next but no fetch_previous. Its extension exposes fetchPrevious using the site's existing source/referrer/language context. Add capability-gated source discovery only for this recognized API; reuse loaded predecessors, insert a resolved predecessor into the current group and select it through the existing source setter. Ignore stale asynchronous results after player/source/group replacement, coalesce requests, reject empty/same-source responses, and never send a second system command after accepting a fetch. Existing Next and Media Session handlers retain priority and behavior.

Route focused native seek-button Select and hidden-native-player horizontal presses before UIKit focus/control handling. Only these playback-owned events are consumed. Use the shared press lifecycle for arrows, including the same 0.6-second hold and accelerating repeats; visible-panel directional navigation and ordinary website input retain their paths. Short seek activates on release only. This targets duplicate control dispatch but still requires real remote verification. User explicitly requires preserving other working players; keep adapter recognition based on player capabilities and preserve existing routes elsewhere.

Unreleased 2.21.7, source inspection only. No build, tests, device work, remote push or release performed. Pending: Previous from a freshly opened series, Previous after Next, empty predecessor, Center single action, arrow single action/hold/release, visible-panel focus, and other-player regression observations.

### Generalize previous-source capability detection

The user explicitly requests capability detection beyond Starlight. Remove the vendor gate from the configured ui.fetch_previous callback route: any player exposing the compatible current source, group playlist, previous action and configured callback can use it. Keep the named Starlight extension as an optional resolver only when the configured callback is absent. Do not guess signatures for arbitrary similarly named methods. Retain existing Media Session priority and no domain restrictions. No build, tests, device verification or remote publication performed.


## 2026-11-07 — Build Apple TV Release only in GitHub Actions

At the user's request remove the Simulator Debug matrix entry and simulator archive packaging from the manual/release workflow. Keep a single Apple TV Release job, the established Intel/Xcode toolchain, unsigned IPA verification, artifact names, release attachment, caches and diagnostics. Update public deployment instructions and record the durable CI preference in AGENTS.md. Local Simulator scripts remain available by explicit request. No app-version increment for this CI/documentation change. Source/diff inspection only; no build or tests run. Already published tags retain their own immutable workflow; this edit applies to future runs using the updated source.


## 2026-11-07 — Investigate actual Starlight endpoints and active source titles (2.21.8)

User reports Previous still fails and confirms Next works, but its header remains on the initial episode. Earlier changes incorrectly assumed that a present fetchPrevious API implied a working endpoint. Public HTTP investigation now confirms get/prev=404, get/next=200 for episode 93, and get/ser has no seasons. Teleportal's actual host catalog identifies episode 91 and Starlight player-api returns 200 with the matching episode/hash. See plans/teleportal-player.md for bounded evidence and pending observations.

Replace the speculative generic source callback path with an explicit Starlight adapter and a separate Teleportal catalog provider. Carry the catalog through the existing protected frame chain, resolve the preceding same-project/season hash, fetch via Starlight fetchVideo, then use its source setter. Keep the confirmed working Next control and unrelated Media Session/player paths unchanged. Show current source.title as plain text through the native header, falling back to the main page title for other players. HTTP metadata research is not a tvOS playback check. No builds, automated tests, TV operations, Git push or release performed. Version is unreleased 2.21.8.

The user's restart observation is consistent with an unchanged host page URL during internal iframe transitions. No URL/session persistence changes were made in this stage; canonical episode mapping and preservation of website lifecycle require separate work. No app-specific episode selection backup is added.


### 2.21.8 — Verify ordered catalogs and remove episode-name assumptions

At the user's request investigate order-based selection with minimal title dependency. Actual episode galleries are recommendation lists: current hash is absent and ordering varies. The dedicated season API contains complete newest-first order. Inspect four seasons (K.O.D. 92 items, Kotlyarevskyi 6, Slipa 108, Shvydkari 12) and verify hashes against independently retrieved episode metadata. Replace episode-page catalog and numeric predecessor lookup with season-path fetch, current hash lookup and next array slot. Keep boundary/invalid entries from falling through to a wrapping site Previous control. Use a loaded chronological playlist predecessor only when current is absent from the host catalog. Display-title handling and working Next stay unchanged.

Run 225 assertions against extracted production functions and actual API catalogs, including nonnumeric display names and boundary/fallback cases; all passed. JavaScript syntax passed. On user authorization install official Node v26.13.0 LTS locally in ignored .data/tools with verified SHA-256. Repeat the assertions locally successfully. Private fixtures and runner remain ignored; details in plans/teleportal-player.md. No app build, TV interaction, Git push or release. Consolidate into unreleased 2.21.8.


## 2026-11-07 — Reproduce Starlight recognition failure (2.21.9)

User reports the 2.21.8 header does not acquire the title. Acknowledge that the 225 catalog assertions did not cover adapter recognition, title relaying or the native panel. Actual upstream factory investigation demonstrates the public window.player object has no source/group; video.engine holds the core. Fix that entry point, separate title recognition from extension availability, compare live cores for stale Previous results and reuse already loaded previous sources without requiring fetchVideo.

A jsdom integration harness with actual upstream scripts reproduces failure under released v2.21.8 and passes with the corrected complete production bridge: current title 92 then 93 crosses two nested frames to the native message boundary; absent-engine playback falls back to the host page title. Simulated source replacement, explicit video mounting and substituted postMessage delivery are documented in plans/teleportal-player.md. No real playback, native rendering, tvOS build, device work or release was performed. Consolidate as unreleased 2.21.9. This evidence corrects the earlier false confidence from isolated catalog checks.


### 2.21.9 — Synchronize catalogued episode URLs for ordinary tab restoration

At the user's explicit request, retain the active episode page through normal website history and the existing tab session. Include catalog videoSlug page paths, pass only current Starlight source ID upward, and resolve it against trusted top-frame season metadata before same-origin history.replaceState. Preserve history.state, query/fragment and history length, avoid navigation/iframe replacement, and update the document title for the new page. No app-specific episode preferences, storage path/retention/fallback/schema changes or physical-container access.

The extended production three-frame DOM harness passes known-episode 91 URL synchronization and reopen-path checks, unchanged video node/history, unknown episode 93 no-navigation, plus title/fallback checks. The existing 225 catalog assertions pass. Native URL observation/session-save source was inspected, but actual tvOS restart, native persistence and playback were not executed or verified. No build, remote push, release or TV work. Details and reproducible local checks are in plans/teleportal-player.md. Consolidate with the unreleased header correction as 2.21.9.


### 2.21.9 release and user confirmation

Publish immutable v2.21.9 on f1843dc from feature/teleportal-player. GitHub run 42387463543 completed successfully with Apple TV Release only; confirm the unsigned IPA, notices and SHA256SUMS are attached to the public release. The user subsequently reported “все чудово працює”. Record this as successful user confirmation of the reported playback workflow on TV; no agent-controlled device interaction, exhaustive other-player checks or separately enumerated restart/EOF cases were observed. This supersedes the earlier unreleased status and pending user confirmation for the reported workflow. The user then requested merging the branch into master. Keep the published tag unchanged.


## 2026-11-10 — Isolated Debug VLC compressor prototype

Implement the agreed prototype on a separate branch based on master `70f74eb`.
The user subsequently clarified that automatic iframe-stream discovery and
working website episode transitions are the primary goal, with compression an
optional follow-on. Rename the branch to `research/automatic-web-video-vlc`;
the selected scope remains the isolated compressor prototype plus a detailed
website integration investigation, not re-enabling iframe takeover now.

Create a common `BrowserVLCCreatePlayer` factory for initial playback and EOF
reopening. Without an explicit Debug launch argument, including all Release
builds, it returns the original shared-library player. Explicit Debug ON/OFF runs
use a private library, PCM and an allowlisted numeric logger. The enabled path
checks the core build identity and dynamically resolves checked variable access
and retained child enumeration. Match the unique existing audio output before
assigning media, set/read back the seven compressor parameters and append the
filter while preserving other filters on both player and output. Discard the
unplayed experimental player on setup failure; do not keep partial settings in
the normal fallback. No offsets into private player structures are used.

The existing local binary has a provenance discrepancy: the bootstrap URL names
VLC `79128878`, while every local slice contains VLC `3.0.23` and build changeset
`3.0.23-2-47-g738f288a1c`. Bootstrap skips existing binaries, so do not assert
that these local files came from that archive or that this describes released
packages. Fetch exact VLC/VLCKit Git revisions into ignored `.references/` with
user authorization. Relevant headers, player/object code, audio output/filter
management and compressor source are unchanged between `79128878` and the public
3.0.23 tag (`578d28f6`). The local build commit did not resolve through GitHub's
public commit API (HTTP 422); its patches are not established. Guard the
experiment to the reviewed archive changeset family or the exact local build.
Retain upstream attribution for the small namespaced ABI header.

Source/diff inspection only; no app tests, build, Simulator/TV work, listening
comparison, Git remote push or release. This Linux host has no Xcode. Neither
runtime filter activation nor audible effect is established. Keep version
2.21.9 because this disabled Debug research stage delivers no public feature or
logical bug fix. Exact launch arguments, reason codes and the pending runtime
matrix are recorded in [the prototype plan](plans/vlc-compressor.md).


### Automatic stream discovery is the primary feature; inspect the other sites

The user emphasized that the accidental automatic stream capture, rather than
compression, is the main feature to investigate. Clarify that the prior
"old PlayerJS" wording meant the previously investigated example, not an
assessment that PlayerJS itself is obsolete. Starlight recognition/title/Next
are not Teleportal-only, but its catalog-backed Previous and canonical episode
URL provider are Teleportal-specific; prior user confirmation does not establish
other hosts or VLC episode switching.

Read the retained failed iframe experiment and the current all-frame/native
paths. Preserve the distinction between discovering a direct element URL,
successfully playing it in VLC and keeping the website's episode lifecycle.
The old frame watcher, generic Media Session commands and the end-seek/play
hypothesis did not establish working transitions. The new design separates
discovery from renderer ownership and the website's episode owner, retains a
session across child-document replacement, and latches each transition to avoid
duplicate Next/EOF actions. Do not reactivate the reverted path in this stage.

Inspect the other saved examples and download their public host/player code
without cookies into ignored `.references/web-video-interception/`. A embeds
single-source PlayerJS but its outer host supplies its own Next/Previous,
progress tracker, `end` consumer and cancellable autonext countdown. C's outer
host instead consumes `finish`/`next` and navigates its iframe through its own
playlist. D's public `player-control` component uses an open shadow root,
`nextEpisode(true)`, an `ended` consumer respecting autoswitch, and correlated
`tortuga:getInfo` queries for progress. Its actual leaf source/protocol still
needs inspection before implementing takeover there. B's current public host
still embeds the saved path, but that embed returns a short nginx 404 HTML body;
stop this retrieval path without claiming player incompatibility.

Record source hashes, concrete JS/native/session interfaces, per-owner routes,
progress and completion responsibilities, website fallback and six staged
acceptance gates in [the integration plan](plans/automatic-web-video-vlc.md).
Automatic candidates require a known main-content contract; unknown owners or
Blob/MSE/DRM stay in the website until a compatible route is established. A's
website countdown must remain accessible rather than hidden behind VLC.
Compression remains a follow-on after successful stream handoff and transitions.

No website bridge behavior, iframe routing or adapter implementation is changed
by this research. No app tests, builds, live WebKit/VLC playback, Simulator/TV
interaction, listening, release or remote push. Check staged diffs for formatting
and review source only. Retain app version 2.21.9. Save the user's reusable
instruction to clone research repositories into ignored `.references/` for local
searches instead of repeatedly downloading individual upstream source files.


### Use and refine the user-provided Linux WebKit stand

The user supplied the local `webkit-testbench` skill and explicitly authorized
fixing an inconvenient or broken stand during this work. Read that skill and
its scenario instructions; use ephemeral browser profiles and the current
production bridge extractor. Sandboxed browser launch failed with a closed
context; the approved unsandboxed launch succeeded. No TV or Simulator access
was involved. Also apply the skill-creator workflow for the focused local skill
update, without changing invocation policy or installing other dependencies.

Collect passive live DOM inventories of A/C/D. C exposes `PlayerNextCustom` and
an iframe video with no source; D instantiates its component, data and open
shadow roots. With the production bridge, helper functions exist in their
observed child documents. A's snapshot did not acquire a ready page/player.
The C interaction scenario acquired no visible video box and no active episode
LI; it delivered no Play click. One direct Next submission produced no selected
episode change and the page logged a null playerfr access. This is insufficient
readiness evidence, not proof of an injection regression or working transport.
Stop that path instead of repeating the action blindly.

Add frame-existing/attached/navigated/detached logging to the ignored local
skill runtime, with stable per-run frame IDs, cached parent IDs and increasing
document generations, also on native stub messages. Update its documentation to
wait for the actual asynchronously populated playlist before invoking transport,
and to arm child-navigation observation before the action. The instrumented D
run recorded one existing frame, four attachments, five navigations and one
detachment, but no media source or transition. Node syntax inspection of the
runtime and the skill structure validator passed. No separate app tests or
native mocks/acceptance replies were added. Exact environment, source fingerprint,
private scripts/runs and limitations are in the integration plan.

No VLC playback, stream handoff, natural EOF, audible effect, tvOS interaction
or successfully switched episode is established. The primary deliverable remains
the staged integration plan plus the already isolated Debug compressor prototype.

## 2026-11-15 — Label-gated develop delivery beside stable

The user wants two independent TV installations and authorized repository-side
automation while retaining user-side atvloadly setup. After reviewing the initial
proposal, the user required a separate workflow for any PR, gated by the exact
label `deploy to develop`. Leave `.github/workflows/build.yml` unchanged; add
`develop.yml` for label application, commits to labeled PRs, opening and reopening.
No branch name or PR number is hardcoded. Build the GitHub PR merge revision and
record both merge and head commits; this includes base-side tooling without
requiring every PR to rebase just to acquire the scripts.

Build an unsigned Apple TV Release with fixed test identity
`org.example.tvosofabrowse.test`, display name `tvOSofaBrowse Test` and numeric
Actions run/attempt build number. Extend the existing package verifier with an
optional test-identity/build check; standard packaging behavior is preserved.
Publish immutable `test-pr-NUMBER-RUN_ID-ATTEMPT` prereleases without changing
Latest. Upload/inspect draft assets before publication, then advance one shared
AltStore-compatible feed on the isolated `develop-channel` data branch using the
repository token. atvloadly v0.8.2 reads its build-number metadata, allowing updates
with the same marketing version. The feed URL and one-time setup are documented
in `docs/DEPLOYMENT.md`; no separate hosting or Apple secrets are required in CI.

Serialize publication and recheck current PR head, open state and deployment label
before release upload and before feed advancement. Reject superseded revisions
and older artifact builds, preserve the embedded build number on publisher-only
reruns, and keep the last feed on failures. Repository PRs may publish; fork PRs
receive read-only build jobs and artifacts, without a write-token publisher.
Stable and test app data remain separate. Removing the label stops new publication
without uninstalling or rolling back the previous working test build.

Validation: source review, Python AST parsing, YAML parsing, embedded Bash syntax
checks and `git diff --check`. actionlint is not installed. No application tests,
Xcode build, Actions run, remote publication, Git remote push, atvloadly changes or
TV operations ran. No app-version/changelog increment: this changes CI delivery,
not the native app's default behavior or signing settings. The next user steps
are to push the commit and create/apply `deploy to develop`; first publication,
two-app coexistence, later automatic updating and renewal remain unobserved.
Resumption details and acceptance criteria are in `plans/test-channel.md`.

Source research found a concrete GitHub bootstrap limitation: release targets
changing `.github/workflows/` relative to default require Workflows:write, which
GITHUB_TOKEN cannot obtain. Add an explicit publisher preflight and document that
CI configuration must enter default before automatic publication; workflow-changing
PRs retain build artifacts with an explanatory publication failure. Do not add a
personal-token workaround, which would also trigger the unchanged stable release
workflow. Draft assets are inspected through authenticated release listing and
published by release ID, avoiding the published-release-by-tag lookup for drafts.


## 2026-11-15 — Implement an opt-in iframe-to-VLC trial (2.22.0)

The user requested an actual automatic-capture experiment after clarifying that
research plans and the disabled compressor gave the installed test copy no new
web-video behavior. The user reminded us of the accidental fullscreen stream
capture. This is new authorization to implement that bounded path, superseding
the earlier research-only scope; it is not authorization for physical-TV work.

Reuse the existing all-frame fullscreen hook for direct HTTP(S) video offers.
Add an OFF-by-default shared-style toggle under held-Center Debug options, exposed
in Debug and the named develop Release app. Bind child offers/replies to native
WKFrameInfo, validate the video document URL and current source, and fail closed
if frame-scoped WKContentWorld evaluation is unavailable. Keep cookie/UA/referrer
handling in the existing native helpers. No parent URL relay, network interceptor
or new native player is introduced.

Prepare shared VLC muted, wait for Playing and advancing time, then accept/pause
the exact website video, resample position, align seekable VLC and restore audio.
Retain iframe fullscreen behind VLC. Error/15-second startup timeout returns to
the website; Back returns position/audio and attempts website Play on the same
live source. Reject stale source/document replies and detected DRM/Blob/MSE.
This first trial does not provide Next/Previous, owner adapters or natural episode
continuation. Select episodes on the website after returning from VLC.

Advance both marketing versions to 2.22.0 and document the experimental feature
and exact enable/try steps. JavaScript syntax and diff/source inspection passed.
No app tests, Xcode/CI build, Simulator/TV interaction, installation, Git remote
push or playback observation ran. Native frame API support, stream authentication,
startup/audio and restoration are unverified until a built trial is observed.
The updated plan checkpoint records implementation interfaces and next checks.


## 2026-11-15 — Separate develop icon

The user requested a slightly different beta icon. Add the sibling asset catalog
`_Project/Browser/Assets.xcassets/Beta App Icon & Top Shelf Image.brandassets`,
retaining the original white compass layers and supplying a violet background
with an amber BETA badge. Provide Small (400x240) and Large (1280x768) stacks.
Use the built-in image_gen editor for the background, then standard asset sizing
and a flattened preview for visual inspection. Original stable assets and Xcode
configuration remain unchanged. The develop workflow selects the beta brand with
one ASSETCATALOG_COMPILER_APPICON_NAME override; that CI change also needs to enter
default before workflow-changing targets can pass the existing release preflight.
Keep this change isolated so it can be cherry-picked without the VLC prototype.
Consolidate with unreleased 2.22.0; no separate version/release is introduced.

Image prompt (built-in image_gen; original blue background was the edit target):
"Make a modest beta variant: change the blue gradient to a rich saturated violet
gradient (#5635BB upper left to #8054DA lower right). Keep a flat edge-to-edge 5:3
rectangle without rounded outer corners, margins, shadows or central objects.
Add a compact amber badge near the upper right with bold deep-purple uppercase
BETA. A white compass is composited separately. No other text or extra borders."
Final project assets are in the beta brand catalog above; private preview stays
under `.data/icon-preview/`. Visual preview and JSON/Bash/diff syntax inspection
only; no app tests, Xcode build, device action or Git remote push performed.


## 2026-11-15 — Trial Back recovery and renderer identification

User reports black fullscreen and Back not returning on the reported website, and asks
for a way to identify VLC. Exact page and visible-control evidence were requested;
no physical-TV access is authorized by this report. Source review found the
browser's global Menu path could consume Back through the retained website
fullscreen before dismissing visible VLC. Prioritize that modal, add a VLC Menu
recognizer and restore ancestor iframe layout immediately on exit rather than
waiting for child acknowledgement. Experimental close/fallback also exits the
parent fullscreen. Require hasVideoOut/nonzero videoSize plus advancing time for
handoff acceptance; keep a visible startup countdown and independent 15-second
deadline. Label native/website headers VLC/Website, including native loading.

Consolidate into unreleased 2.22.0; develop run/build metadata distinguishes this
trial update. Validate the production bridge via the webkit-testbench extractor
and syntax compilation, plus source/diff inspection. No app tests, native build,
website/TV playback reproduction or Git remote push in this turn. These are
code-path fixes and diagnostic UI, not proof the site's missing picture is fixed.
See the trial feedback checkpoint in plans/automatic-web-video-vlc.md.


## 2026-11-15 — Find and restore the accidental iframe capture entry

At the user's request search Git history after the trial still failed to capture.
The committed 7416ee4 bridge opened controlled video on Center in all frames as
well as on fullscreen, relaying child offers through the selected parent chain.
45862ce restricted both entry points to top. The 6dd2e7c trial restored child
fullscreen offers but left __browserTVOpenControlledVideo top-only. Restore that
missing controlled-click entry under the experiment flag. Deliver native settings
at document start, propagate them through validated parent/child relationships
and broadcast menu changes; keep native preference/window checks authoritative.
Add numeric native offer/document-mismatch logs. Keep frame-bound native context
validation and single-source behavior; do not revive the unbuilt continuation draft.

Consolidate into unreleased 2.22.0. Current bridge extraction/JavaScript syntax and
diff/source checks passed. No app tests, native build or real-site/TV reproduction.
The historical code difference is established; success on the user's site remains
unverified. Push this completed stage to the working PR under standing permission.
The integration plan records exact commits, differences and next observations.


## 2026-11-15 — Make the installed trial build identifiable

The user reports another unsuccessful capture attempt, then asks to see whether
the installed app is fresh. The precise installed trial build was not identified
in that report. Keep capture failure unresolved rather than claiming success from
CI or source changes. Show marketing version, CFBundleVersion and the available
short CI checkout SHA in the native menu footer; mark the separately named test
IPA as Beta. The develop workflow already supplies a unique run.attempt build
number, so no workflow change or master synchronization is necessary.

Replace the retired archive-only no-op version phase with an always-running
metadata phase declaring BuildRevision.txt as its sole bundle output, compatible
with the existing script sandbox. Record only a validated hexadecimal GITHUB_SHA;
local builds without it write an empty stamp and omit the SHA in UI. This is the
actual PR merge revision built by Actions, not an invented PR-head identifier.
No source checkout access, signing change, online updater or credentials are used.
Consolidate menu identification into unreleased 2.22.0; retain the technical source
build number and the existing CI override.

Validation: decoded build-script sh syntax and diff/source inspection. No app
tests, local Xcode build or on-device footer observation. Push the completed
stage to the working PR; CI must establish the build before the user's next
atvloadly update. The earlier failed site-capture observation remains pending
exact-page and renderer/native-stage evidence.


## 2026-11-15 — Confirm the historical accidental capture route on live WebKit

The user rejected further unconfirmed trial pushes and requested the original
context rather than another designed extractor. Existing history places the
observation during Ad Block work, after shared VLC was attached to the generic
all-frame fullscreen hook for ordinary web video/MDN controls. 7416ee4 is the first
committed all-frame VLC path; 45862ce later restricts it. The original accidental
iframe route was not a site-specific stream extractor or the unbuilt later draft.

Run live Example C on visible Linux WebKit. Scrolling into the player triggers
lazy playlist/iframe loading, revealing 440 items and a direct HTTPS source.
PlayerJS controls=false disproves treating the standard-controlled-video Center
entry as the sole explanation. Ordinary Play returns media error 4/not found on
Linux for two voice sources; that backend failure does not establish TV failure.
With current production JS and only an ON setting simulation, a real fullscreen
click emits a child-frame native request matching the real video URL. With the
complete unchanged 7416ee4 bridge, the same action emits a matching request from
the top document, relayed through the real iframe chain. No native acceptance or
playback is simulated. This is meaningful discovery/transport evidence, not a
VLC playback success or a proved native rejection cause.

Correct the earlier overconfident focus on Center. Preserve the run IDs, private
driver and native-vs-web boundary in plans/automatic-web-video-vlc.md. No app code,
version change, native build, physical-TV action or remote push during this work.
Keep the user out of another TV trial until the relevant correction has evidence.


## 2026-11-15 — Restore experimental iframe capture through the main document

Restore the selected-frame relay from the original 7416ee4 fullscreen bridge,
retaining the opt-in gate and validated HTTP(S) media context. Replace direct
child-frame native evaluation with main-document requests and routed replies.
Wait for a leaf acknowledgement and resample its position after pausing before
activating prepared VLC audio. Keep the existing bounded startup and Back recovery.

Live UAKino with the production bridge emitted one main-document offer containing
the exact real video URL and leaf document URL. Explicitly simulated native replies
confirmed pending -> pause acknowledgement, close position/volume/mute restoration,
and deleted-session rejection. A supplied two-hop iframe fixture additionally
confirmed changed-source rejection and experiment-OFF suppression. These are WebKit
bridge observations; native tvOS receipt, compilation and VLC playback remain
unverified. The stand's Linux media backend is not a TV playback verdict.
See [the implementation checkpoint](plans/automatic-web-video-vlc.md).

## 2026-11-15 — User confirms iframe capture on TV

After delivery of successful develop Build 10.1 (2.22.0, source 688d411), the
user reported that capture worked. This confirms the user-observed capture
outcome for the restored main-document relay. Playback continuity, audio,
Back restoration and episode changes were not separately reported. No agent
inspection of the physical TV was performed.


## 2026-11-15 — Generic iframe completion and less intrusive preparation

User reports roughly five seconds of black during capture and End/Next leaving
VLC stopped in fullscreen; Back lets the website advance. The user asks to remove
VLC/Website prefixes and explicitly prefers generic video behavior before any
player-specific integration.

Keep the website visible beneath muted VLC preparation, shorten experimental
buffering/readiness polling and avoid a redundant seek for small drift. Return
experimental End/Next and natural EOF to the same HTML video near its end outside
fullscreen, allowing its real ended listener to run. Preserve direct-main replay
and torrent behavior. Remove temporary player-identification title prefixes.

The unchanged live UAKino still supplies the exact media URL through the relay.
A supplied decoded HTML video fixture produced a trusted ended event after the
production completion reply and passed fullscreen/audio/repeat-completion checks;
nested-frame regression checks also passed. Native replies were simulated. Attempts
to substitute media inside real PlayerJS failed to establish a site transition on
Linux and were stopped; no PlayerJS-specific code entered the implementation.
Native transition duration and UAKino episode advancement require user observations.
See [the checkpoint](plans/automatic-web-video-vlc.md).


## 2026-11-15 — Restore the original VLC cone in the shared player header

The user withheld further pushes after f46c163 and requested the earlier torrent
VLC icon in the shared player's header. Recover the original monochrome vector
cone geometry from BrowserVLCButtonIcon in 7416ee4's parent, reuse the existing
cached template-glyph renderer, and place a 30-point cone before the title with a
12-point gap. This applies to both web and torrent playback; website panels keep
their plain titles. No raster generation, new playback behavior, native build or
UI verification was performed for this small visual change. Keep it local until
an explicit push request; Build 11.1 already in CI contains f46c163 and excludes it.

## 2026-11-15 — Use the browser page title in VLC

The user requested the page title from the browser's top bar beside the VLC cone.
Read the originating BrowserWebView.title when opening shared web playback,
falling back to its page host, instead of the iframe-supplied document title.
Torrent file titles remain unchanged. This small local UI change was not built
or tested; no push was performed under the current hold. Keep version 2.22.0.


## 2026-11-15 — Contextual track icons and optional fullscreen exit

The user asks whether completion must leave fullscreen, requests hiding irrelevant
Audio/Subtitles controls, and confirms the third icon should toggle automatic exit
rather than exit immediately. Keep all changes local under the existing push hold.

Replace text track selectors with shared 68-point icon buttons. Show Audio for more
than one nonnegative track ID; show Subtitles for at least one. Retain named menus,
selected-track checks and accessibility labels/values. Hidden arranged views use
collapsible width constraints. Keep transport centered and the track/toggle group
at the right edge. Show an inward-arrow exit toggle only for experimental iframe
return-on-end playback. Persist AutomaticallyExitIframeFullscreen globally, default
ON. Use green/gray icon tint with accessibility ON/OFF; the user explicitly requests
icons for all three controls rather than a visible textual toggle badge.

At Next/EOF return, apply the setting to parent fullscreen cleanup. Back and failed
startup still always clean up. The website's own fullscreen decisions are retained;
no player-specific adapter or synthetic ended event is added.

A generic decoded WebM fixture passed both exit and retain-fullscreen completion
paths with one trusted ended event, restored audio and duplicate-completion
rejection. Native replies and the native preference branch were modeled in the
stand. This verifies bridge compatibility, not UIKit menus, preference persistence,
focus, native compilation or a specific website's next episode. No native build,
device work or push. Private evidence: WebKit run
2026-11-15T14-35-44.494Z-8fdc6fb7, check-fullscreen-completion.mjs.


## 2026-11-15 — Live Teleportal and UASerials HLS capture

At the user's request, test both real sites before any further push. The user
clarifies that Teleportal must enter VLC: shared VLC is the foundation for future
features, so website-only playback is insufficient. Extend the generic bridge with
source-bound Starlight and documented PlayerJS HLS capabilities, rejecting ads and
unrelated/detached loaders. Track PlayerJS constructor results only while the
experiment is enabled; reload pages whose unexposed instance already existed.

Distinguish explicit Next from EOF in the native close callback. Submit the site's
Media Session/existing Starlight control/registered PlayerJS playlist command once;
use near-end HTML playback only when no track route exists. Keep natural EOF and
optional fullscreen behavior, source/session guards and direct HTTP capture.

Actual Teleportal main HLS was offered, acknowledged, decoded with Linux libVLC
and sought to 120 seconds. Simulated native Next switched 92 -> 93 with actual
content playing and fullscreen retained, then 93 -> 94 with fullscreen exit.
Actual UASerials production bridge emitted main HLS that Linux libVLC decoded and
sought. Next selected episode 2 without an old-video ended event; the site's ad
held further website playback on this stand. Its HTTP ad failed source eligibility.
The visible UAKino regression emitted the exact original HTTPS video URL after
transient headless/readiness failures were investigated. All raw logs and signed
media context remain ignored. See [the detailed checkpoint](plans/automatic-web-video-vlc.md)
and [primary source index](RESEARCH_SOURCES.md).

These are actual-site WebKit observations plus Linux libVLC verification, with
explicit simulated native replies. They do not verify tvOS/TVVLCKit UI, startup
latency or seamless native episode playback. No native build or push; all changes
remain local under the user's hold. Keep 2.22.0 consolidated.

Follow-up within the same local stage: complete the UASerials PlayerJS path using
its documented HLS getter and a bounded opt-in constructor registry. A fresh
production-only bridge emitted the real main HLS offer, paused the original Blob
video on acknowledgement and selected episode 2 via explicit Next, without an EOF
or duplicate transition. The exact production URL decoded and sought in local
libVLC; ads remained ineligible. Post-Next website content was still behind an ad,
so seamless native playback of the next episode is pending. Final generic/nested
regressions and actual UAKino fullscreen capture passed. No push or native build.

## 2026-11-15 — Automatic VLC preparation and Teleportal Next after dismissal

The user reports that native Build 13.1 displays white -> VLC -> website, frequently
returns to inline/background playback and fails Next despite a visible VLC cone.
Do not treat earlier Linux success as native verification. Implement automatic
foreground/visible playing-video offers, a source-bound prepare/pause acknowledgement,
and muted VLC preparation as an attached child behind the browser. Require fresh
post-seek decoded/displayed frames, video output and advancing time, then acknowledge
acceptance before transferring the prepared opaque surface into native fullscreen.
Use a 2000 ms network cache; keep the 15-second preparation limit. Stop late site
Play before its clock advances. Cancel on background/tab change; Back/failure resume
once, while inactive pages stay paused. Website fullscreen is no longer a prerequisite.

Move close/Next delivery after modal disappearance and restore foreground capture
permission before asking the site's real track control. A new source can then offer
VLC automatically. Actual Teleportal 92 -> 93 -> 94 played and emitted new automatic
offers without website fullscreen in the WebKit stand, using simulated native
prepare/accept/close and active-page permission. Nested decoded-video checks passed
prepare/accept, held late Play, Back/no-loop, source changes, failure rollback,
inactive playback prevention and offscreen -> visible retry. That last case exposed
a stale visibility message consuming a source attempt; add a deferred relay reply.
Generic main-document and iframe EOF/Next-without-track-API each produced exactly
one real trusted ended event. The unsupported MSE/late-ad regression passed.
Linux libVLC 3.0.20 decoded the actual Teleportal offer with 2000 ms cache, sought to
120 s, produced fresh displayed frames and held time on pause. Logs and signed
media context remain ignored; detailed run identifiers are in the
[experiment checkpoint](plans/automatic-web-video-vlc.md).

Commit f02cce4 was pushed to beta PR #20 under standing authorization. GitHub Actions
run 43738492640 compiled the native Release app and packaged/verified its unsigned
IPA as 2.22.0 Build 14.1 before these documentation updates. Keep the unreleased
2.22.0 entry consolidated. No local native build, Simulator or physical TV work was
performed. Linux checks plus CI do not verify UIKit child-to-modal rendering,
first-frame latency or consecutive Next on TV; those observations remain pending.

## 2026-11-15 — Reusable libVLC stand and capture lifecycle corrections

The user reports that UAKino pauses after about a second without visible VLC,
UASerials loses native capture after Next, and Teleportal Next stops without advancing.
They did not wait for the 15-second UAKino preparation deadline, so a permanent
native hang is not established. Fullscreen-retention/per-site preference work is
explicitly deferred. Move the experiment directly to the main Settings VLC tile,
replacing Magnifier in Debug/develop while retaining its remote shortcut; remove
the Debug submenu entry. Ordinary stable builds retain their existing Magnifier tile.

At the user's explicit delegation request, create the tracked reusable stand and
expand the existing local skill. It uses production source, default app adblock,
actual Linux libVLC and explicit host state instead of manual optimistic replies.
See [the runbook](WEBKIT_TESTBENCH.md) and [parity evidence](plans/webkit-testbench-parity.md).
An early close callback while the modeled modal remains occupied reproduces lost
recapture; completion delivery permits the next real source to decode. The app now
uses dismissal completion for explicit close/Next. Preserve an accepted offer serial
across temporary application inactivity. Separately, a cancelled prepared source
consumed its automatic attempt forever; clear only that attempt so a later real Play
can retry. Existing accepted Back/failure suppression remains intact.

Nested decoded-media lifecycle, inactive/active, Play/Pause, completion Next, deliberate
early-callback failure, cancelled warm-up retry, Back without loops, changed source
and rollback checks passed. An actual stalled HTTP decoder timed out at 15115 ms,
then resumed HTML once. Actual Teleportal with adblock decoded episode 92 and then
93; UASerials with adblock passed initial capture, a ten-second hold and Next with
a new actual ready decoder. UAKino without adblock passed the same capture/Next path;
with adblock, its video stayed at readyState 0 before any offer. Attribution remains
unproven: do not label this a stand defect or a confirmed TV capture failure. Per the
user's working assumption, investigate our blocker behavior/rules first. The user
will compare Ad Block ON/OFF on TV. No persistent exceptions were added.

Stand commit d756a57 and app commit 42d9f2e were pushed to beta PR #20. Actions run
43743814825 successfully compiled and packaged native Release 2.22.0 Build 16.1
before this documentation update. Keep 2.22.0 consolidated. No device or Simulator
work was performed; UIKit presentation remains unverified by the Linux evidence.

## 2026-11-15 — User-approved simple takeover baseline and beta Build 18.1

The user manually confirms the simplified stand on UAKino (also called Юафільм),
UASerials and Teleportal, explicitly says TV has not been tested, and requests push
and build as a working baseline. Preserve that distinction. Move the proved behavior
into production source: event-armed 50 ms sampling, at least 100 ms real playback,
one accepted leaf pause acknowledgement, then immediate visible VLC presentation.
Remove background-child decoder preparation, muted readiness presentation gates and
the app startup deadline. Actual decoding now follows presentation, as requested.
Keep source/document/foreground checks and native per-media UA/referrer/cookie context.
Input start-time preserves the site position without a second unnecessary decoder seek.

Mid-close returns the website to the VLC position paused; a new manual Play rearms
capture. Completion or close within the final two seconds seeks the website to its
final 100 ms and Play so its own real end listener handles episodes. Per the user's
clarification, Next seeks VLC itself to its final 100 ms and plays; natural VLC EOF
alone performs the same closure/return mechanism. Remove the separate JS Next action.
A real resumed WebKit fixture emitted play/timeupdate but delayed playing until EOF;
arm on play too while still requiring real advancement. Fullscreen metadata cannot
bypass that threshold.

Final production bridge/actual libVLC fixture passed position roundtrip, paused
mid-close, same-source replay, single accepted ACK, presentation-before-readiness,
actual-VLC Next EOF and trusted HTML completion with new-source capture. Final runs:
19-45-54.475Z-9f 3d 4018 and fullscreen 19-45-58.466Z-c 30cc 55d. Cancellation/source-change
and stalled HTTP checks also pass. A controlled actual Teleportal leaf passes capture,
actual decoding, paused return 12 s, manual recapture, actual VLC EOF and actual HTML EOF;
episode 93 does not start there within 35 s. Do not describe Teleportal auto-advance as
fixed or infer behavior of its full host or TV from that isolated embed.

Correct earlier stand conclusions: the UAKino adblock-OFF decode may have been preroll,
not main content. Later causal A/B proves PlayerJS's Safari-UA native-HLS choice fails
on Linux WebKit; HLS.js plays actual main content. Desktop VLC's ignored global UA flag
caused 403, while per-input :http-user-agent fixed actual decoding. These are stand
issues with direct evidence, not explanations of the TV reports. Native code already
uses per-media options. Stand helpers/skill and [the runbook](WEBKIT_TESTBENCH.md) now
use current production bridge source rather than the private prototype as a second
implementation. Private raw logs and signed media values remain ignored.

Atomic source/stand contract commit 7743352 was pushed to PR #20. Actions run 43754626533
successfully compiled Apple TV Release, packaged/verified the unsigned IPA and published
2.22.0 Build 18.1 before this documentation update. Both marketing versions remain 2.22.0,
consolidated as the unreleased minor feature. No device or Simulator work was performed.
Native fullscreen/focus and website episode behavior now require the user's TV check.

## 2026-11-15 — Interrupted VLC retries and standard slow-network stand

The user confirms the simplified TV baseline, then reports an early playback hiccup
and intermittent UASerials startup, especially after Home: a click produces less
than a second of activity and then nothing. They cannot distinguish whether VLC
briefly appears. These observations supersede the earlier pending-TV baseline.

Production JS has a reproducible orphan-offer defect: deliberately dropping one
native reply, then inactive/active and manual Play of the same source, emits no new
offer until the source changes. Clear automatic unaccepted requests/attempts when
capture becomes inactive or invisible; retain accepted ownership and in-flight
pause acknowledgements. The before/after controls and healthy/accepted-ACK Home
checks use actual WebKit/libVLC, with UIKit/application lifecycle explicitly modeled.
Actual UASerials also passes those modeled Home/close/replay cases. See the
[parity evidence](plans/webkit-testbench-parity.md).

Remove initial web pendingResumeMs and rely on per-media start-time. VLCKit's time
getter returns a cache initially set to null; a Playing event can otherwise cause
our fallback to flush the decoder a second time. Retain queued explicit/torrent
seeks and use the frozen site position until a real cached time is available.
Separately, actual libVLC reports Ended with zero decoded audio/video for403, empty
HLS and denied segments. Keep that failed start visible instead of sending website
EOF. The denied-start regression verifies Back/Play recovery without false completion.
None of these injected failures establishes what occurred on the user's TV.

Commit ae35c6e was pushed under standing PR20 authorization. Actions43758023991
successfully compiled, packaged, verified and published 2.22.0 Build20.1 before this
documentation update. Keep both marketing versions at the consolidated2.22.0.
No physical TV or Simulator work was performed.

At the user's request, add standard Linux tc/netem with rootless slirp4netns in a
private network namespace for WebKit and its VLC children. Remove the custom-proxy
prototype after the user asks about standard tooling. No host qdisc changes or TLS
interception are needed. The controlled512kbit/s,+150ms check transfers128KiB in2458ms
and passes the actual media roundtrip. UASerials at2000kbit/s,+150ms captures/replays,
but a12s observation exposes early clock/output stalls and continued paused-browser
TS downloads. This is useful stand evidence; attribution and the user's TV hiccup
remain unresolved. The wrapper, dependency boundary and commands are recorded in
[the stand runbook](WEBKIT_TESTBENCH.md); raw evidence remains ignored.

### Session-end user confirmation

The user reports that the change works, while a playback hiccup at approximately
the tenth second remains. Record startup/capture as working in this user check;
the exact installed build and all individual Home scenarios were not separately
confirmed. The hiccup is still open. The unshaped UASerials control advances10995ms
over11515ms versus8313ms over11519ms under the slow connection, but raw backward
clock updates also occur without shaping and do not establish the TV cause.
The user explicitly ends work for today. Save the resumable checkpoint in
[the experiment plan](plans/automatic-web-video-vlc.md) and stop further work.
This is a progress-only update; application code and version are unchanged.

## 2026-11-18 — UASerials pauses before VLC opens

The user clarifies that UASerials briefly plays on the site, then pauses and no
VLC appears. This is a startup failure, not the separate tenth-second VLC hiccup.
The earlier orphan-offer fix handled missing replies before an accepted pause.
Here, discard a real leaf pause acknowledgement in the modeled host before
presentation: production WebKit leaves the 1429.36 s UASerials episode paused at
0.194 s (`16-35-53.147Z-c7f800b5`). The unmodified healthy control opens LibVLC
and decodes the episode (`16-36-04.339Z-ecb495f9`).

Separate active handoff abort from inactive/stale cancellation. On abort, release
the paused leaf and resume only the same visible, still-current source, once;
suppress immediate recapture while it plays. Manual pause/Play can retry. The
same fault after the change resumes website playback (0.262 to 1.749 s, just one
offer), then manual pause/Play opens actual Linux libVLC with decoded and displayed
frames (`16-36-37.062Z-df05a1f6`). Keep the physical TV cause unconfirmed; the
lost host acknowledgement was injected, and UIKit is modeled. Native debug
markers distinguish submit failure, missing acknowledgement, cancellation and
UIKit presentation. Keep both marketing versions at the consolidated 2.22.0.
The stand's Home interruption (`16-36-45.595Z-805dd30d`) and canonical capture,
paused close, replay and real Next/EOF checks (`16-36-47.217Z-6fcf5e39`) also
passed with actual Linux libVLC.

The develop workflow published that revision (`02a3f8f`, Actions 44349420463)
as 2.22.0 Build 22.1. The user reports that the startup symptom persists.

### Visible video paused by inactive capture permission

Inject inactive capture permission while actual UASerials remains visible.
Before the change, the bridge pauses the main episode at 0 s without any VLC
offer (`16-48-02.854Z-c3abf9f7`). This is independent of acknowledgement
delivery. Inactive capture still blocks offers, but no longer pauses visible
unowned video; retain the inactive/hidden guard and the hold for VLC-owned video.
Do not add an unverified UIKit appearance-time refresh. Allow existing `[WebVLC]`
stage markers through the debug logger; the prefix filter previously dropped them.

The first live run after the change remained unpaused but had no clock advance
in the short sample (`16-49-07.003Z-8169a7a1`). An instrumented longer run observed
actual UASerials playback from 6.468 to 7.472 s without an offer, then restored
permission and confirmed actual Linux libVLC decoded and displayed the same
episode (`16-49-34.133Z-dd73e0ed`). Cross-origin Home regression with the injected
permission mismatch and the canonical capture/return/Next checks passed
(`16-49-25.759Z-9e22c447`, `16-49-27.235Z-554478ea`). The origin of the physical
TV pause is still unconfirmed. Keep both marketing versions at 2.22.0.

### Capture baseline and handoff to episode navigation

At the user's direction, record `c30aef7` as the working baseline for the basic
website-to-VLC capture flow and move on to Previous/Next. This checkpoint is not
confirmation of every TV lifecycle case, seamless playback, or episode
navigation. The separate early playback hiccup is not marked fixed.

Review the generic routes first, independently of Teleportal: the existing
website controls try registered `navigator.mediaSession` track handlers and
recognized player capabilities, then send system MediaRemote track commands
only after a definite unsupported JS result. The historical PlayerJS capability
path demonstrated Next, not Previous; the official API lists `prev`, which still
needs actual-site validation. The older VLC beta explicitly submitted
website Next after dismissal; the current button instead uses real VLC EOF.
Record the staged investigation in the
[episode-navigation plan](plans/automatic-web-video-vlc.md#episode-navigation-after-the-capture-baseline).
No runtime behavior changed in this checkpoint.

### Generic VLC episode navigation and per-site fullscreen exit

The user chose the order player adapter → system media keys → real website
completion as a last resort for Next. Manual track actions run after dismissal
using the accepted source/frame and one acknowledged result. Prefer PlayerJS's
documented `next`/`prev` for the bound playlist; treat the player's own boundary
as handled, not grounds for a duplicate command. If Previous changes the selected
ID but does not start playback, call the same player's documented `play` once.
System MediaRemote is only a fallback. A definite "no actionable item" can fall
through; ambiguous replies cannot. Keep natural VLC EOF independent. No
Teleportal-specific adapter was added in this stage.

Restore the fullscreen-exit control with the shared ON/OFF badge and persist its
value by top-level page host, default ON. It applies to manual Next and
completion; mid-video Back still restores layout. The older global value is not
applied to every site.

Actual UASerials in production WebKit with adblock and actual Linux libVLC
selected the previous episode without starting it before the PlayerJS `play`
follow-up (`17-13-00.594Z-178a99a3`). The adjusted path passed `1 → 2 → 1` with
displayed decoder frames on each new source and no modeled media-key submissions;
Previous on the initial episode did not change the selected item
(`17-15-21.146Z-48f1c517`). The cross-origin fixture passed adapter navigation,
fullscreen keep/exit, exclusive modeled system submission, and unavailable Prev
(`17-15-41.102Z-9385b09c`). Home (`17-13-45.135Z-51eb84b8`) and separate real
website/native EOF checks (`17-13-00.598Z-e876726b`) passed on Linux.

The user reported a capture regression in published Build 23.1, then paused the
requested rollback. Retain `c30aef7`; this stage does not change capture eligibility
or claim that regression fixed. UIKit, actual tvOS MediaRemote routing, and
native persistence/focus are not verified by the Linux stand. Keep the
consolidated development version 2.22.0.

### Starlight Next adapter only

At the user's request, connect Starlight Next to the same ordered VLC adapter
registry without implementing Previous. Reuse the recognized SkipNext button,
bound to the accepted video's `engine.placement.container` and original source.
The retained upstream core's SkipNext control inserts its `fetch_next` result
before calling next; calling the lower-level engine method alone bypasses that.
Do not add catalog fetching or source rewriting.

Actual public Teleportal passed `92 → 93 → 94` with production scripts, adblock,
fresh offers and displayed Linux libVLC output for all three episodes
(`17-23-17.363Z-5469ea04`). Both track acknowledgements were `submitted`; zero
modeled system media commands were used. An earlier driver failed on a transient
empty frame URL before checking playback; correct that driver rather than
changing app recognition. A separate actual-page close/replay/Next run passed
(`17-21-57.690Z-485d685c`). No UIKit or physical TV interaction was performed.

The prior navigation revision `ed40974` failed Apple TV CI run 44356855134
(Build 24.1): a block invocation in ViewController ended with `}];` instead of
`});`. Commit `d4ab217` corrects that syntax independently. Build 24.1 was not
published. This does not change the unconfirmed Build 23.1 capture report.

### Natural EOF with website fullscreen retained

The user asks whether keeping fullscreen interferes with website-owned automatic
episode changes, and whether the app explicitly sends Next at completion.
The production `ended` response is distinct from manual Next: return the bound
HTML video to duration minus 0.1 s and play it, without a player track API call.
The OFF preference omits our own fullscreen exit; it does not block website
calls to exit fullscreen.

Separate ephemeral WebKit/app/adblock/Linux-libVLC sessions on actual UASerials
confirmed actual VLC EOF, a trusted HTML ended event, website playlist selection
`1-1 → 1-2`, a changed media source and displayed output from the new VLC input.
OFF retained fullscreen through the website ended event and new capture
(`17-33-16.676Z-1ddcd6a5`); ON exited it before website completion
(`17-33-16.658Z-6e7dba23`). Native response order in both cases was only
`accepted, ended, accepted`; no manual Next/Previous response was sent.
The website's reported PlayerJS `autonext` value was 0 in both successful runs:
that one setting is not sufficient to infer the entire site's completion
behavior.
An additional OFF control explicitly setting the site's own documented
`autonext` option to 1 also passed the same genuine EOF, retained-fullscreen,
next-source decode path (`17-34-00.105Z-7f4120f3`).

UAKino did not reach this acceptance gate: the current page did not expose the
expected visible `#playerfr` in the stand. Do not infer either interference or
working fullscreen auto-advance from those load-stage failures. Initial
UASerials drivers also failed before EOF because they enabled constructor
observation too late; the successful runs kept the experiment enabled at document
start and deferred only active capture until fullscreen was established.
The user's visible stand was not touched. tvOS/UIKit and native per-host
preference persistence are not established by these Linux observations.

### Present fullscreen retention as a positive feature

The user requests **Keep fullscreen** rather than an exit-fullscreen control.
Invert the displayed selection, badge and accessibility value: ON keeps website
fullscreen after Next/completion, OFF exits it. Use outward arrows. Keep the
existing per-host exit preference and invert only its UI presentation, preserving
every saved site's playback behavior without migration. Default Keep fullscreen
is OFF, equivalent to the existing default exit behavior. No capture, navigation
or completion-path change. Consolidate in unreleased 2.22.0; no tests or native
build were requested for this UI inversion.

### Complete the actual UAKino fullscreen/EOF check

The user rejects the earlier load-stage failure as insufficient investigation
and requests an actual UAKino test. Inspect the live host loader: its
IntersectionObserver activates `.playlists-ajax` with a 50 px root margin and
only then creates `#playerfr`. Scroll that precise block, not a surrounding
section. The current outer page's `finish` consumer selects the next LI in the
same group and schedules the site's own play command after three seconds;
it does not require leaving fullscreen.

With production scripts, adblock, ephemeral Linux WebKit and actual Linux
libVLC, "Cunk on Cinema" advances episode 1 (810.16 s) to 2 (950.52 s)
with both exit modes (`17-42-49.438Z-47f5e15b`,
`17-42-49.451Z-30fd9aec`). "Naruto" advances episode 1 (1417.05 s) to
2 (1410.04 s) after starting normal playback before entering fullscreen
(`17-44-17.070Z-4acb17f2`, `17-44-17.085Z-d51cf74e`). The previous Naruto
driver's fullscreen-before-start sequence stalled at 0.1 s; no app playback
change was needed to complete the check.

Both Naruto controls observed actual VLC EOF, a trusted HTML ended event and
the website's `finish` message, then active episode index 0 → 1, a changed source
and displayed output from the new Linux VLC input. Host responses were
`accepted, ended, accepted` only: no manual Next command was submitted.
Keeping fullscreen therefore does not prevent website auto-advance.

However, **Keep fullscreen ON is not retained across the UAKino iframe
navigation**. In that control, ended and finish occur while fullscreen is true,
but the replacement episode starts with it false. The production bridge's
pagehide handler sends fullscreen exit up the parent chain when the outgoing
leaf navigates. The same retention failure occurred on both tested series.
Record this as an open app defect, not a passing fullscreen test; see the
[transition checkpoint](plans/automatic-web-video-vlc.md#open-keep-fullscreen-across-uakino-iframe-navigation).
No application code changed, no native build or physical TV verification was
performed, and the user's visible stand was not touched.

### Remaining locally testable navigation and interruption cases

The user asks to complete the outstanding checks without overriding website
episode/fullscreen behavior. No application runtime changes are made in this
stage. Add `episode-navigation-guards.mjs` and retain the site's choice to stop
at natural completion rather than sending a second manual Next.

- Actual UAKino manual Next reaches episode 2 through the last-resort genuine
  website end and recaptures decoded output: Naruto with Keep fullscreen ON
  (`17-53-43.923Z-3136a36c`) and Cunk with it OFF
  (`17-55-26.720Z-5d157a49`). These explicitly model MediaRemote as unavailable;
  they do not verify the real Apple system route. UAKino's iframe-navigation
  fullscreen reset remains unchanged. A separate Naruto OFF attempt stalled
  during initial HTML playback at 0.1 s before capture
  (`17-53-43.883Z-762be2e8`); do not hide that intermittent startup observation
  behind the successful Cunk control.
- Actual UAKino Previous at the first episode, with modeled system commands
  unavailable, does not wrap, seek to the end, or fabricate an episode switch;
  the website remains paused (`17-55-17.183Z-2a069985`). This is not evidence
  that the actual tvOS media-key route supports UAKino Previous.
- Actual Teleportal manual Next selects 92 → 93 and decodes the new source
  with Keep fullscreen ON (`17-55-26.729Z-5f6b25ad`) and OFF
  (`17-55-26.679Z-fa334786`). Only the Starlight adapter is used.
- Actual Teleportal natural VLC EOF returns a trusted website ended event but
  does not select episode 93 during the 35-second window. Keep fullscreen ON
  retains the expanded page (`17-53-43.925Z-56744577`); OFF exits it
  (`17-53-43.916Z-fb40660f`). With capture inactive, the same actual website
  also reaches its real ended state without changing episode
  (`17-56-16.117Z-bbc387d2`). Do not turn this website-owned stop into an
  automatic manual Next.
  A further plain WebKit control with production adblock but **no app media
  bridge at all** reproduces the same trusted ended/unchanged episode result
  (`17-57-56.612Z-b1a65f3c`).
- The new guard scenario passes adapter boundary/no-op, an adapter throwing
  after dispatch, stale source, detached iframe, ambiguous modeled system
  submission and foreground loss during the track acknowledgement
  (`17-54-53.947Z-6638193e`): no duplicated or fallback action is observed.

The standard actual-libVLC checks pass capture/paused return/manual replay and
separate natural versus fallback EOF (`17-54-09.402Z-7e6e4fae`), modeled Home
and lost-offer recovery (`17-54-47.601Z-5bf7e3ab`), injected HTTP403 failed-start
recovery without false completion (`17-55-20.185Z-f359e45b`), adapter/system-model
navigation (`17-55-54.111Z-ce189474`), and existing-fullscreen eligibility
(`17-57-09.729Z-dbf8e759`).

The older interruption test assumed inactive capture pauses visible HTML.
Update that assertion to the accepted visible-site behavior and use an actual
pause/Play cycle when retrying. Calling play() on the already-playing video
did not produce a fresh capture in the initial run
(`17-56-34.846Z-0505e2c4`). The corrected manual-cycle test recaptures and rejects
a source replaced before acceptance (`17-58-17.272Z-cde4b859`). This distinguishes
manual recovery from automatic foreground recapture; it does not establish the
user's physical TV startup cause.

CI for the previous application revision successfully published 2.22.0 Build
29.1 (Actions 44362188857). These Linux checks cannot verify UIKit focus,
MediaRemote destination/status delivery, native preference persistence or
physical-device interruptions. The reported Build 23.1 capture regression and
early playback hiccup remain unconfirmed at the device boundary.

## 2026-11-18 — Unified playback, stage 1: shared episode routes and metadata

The user approves the staged unification plan: shared website episode routing
and metadata first, then a shared playback-session interface and native panel.
Keep WebKit and VLC separate engines and leave website playlist/fullscreen
decisions alone. Store implementation checkpoints in
[the tracked plan](plans/unified-playback.md).

Both existing control paths now use one capability-based episode adapter
registry. Preserve WebKit's existing catalog-backed Teleportal Previous without
enabling it for VLC. Registered Media Session track handlers are shared too,
after recognized player actions and before native system fallback. Submitted
or boundary results never cause a second action.

Carry verified Starlight episode metadata in the accepted leaf pause reply
through the existing frame chain. Apply its title independently of WebKit panel
visibility; resolve canonical Teleportal URLs only against the host catalog,
including a catalog response arriving after capture. Unknown entries do not
invent a page URL. Native title-only updates are bound to the accepted source
session and cannot create a WebKit panel or overwrite VLC's transport clock.

Source inspection also exposed a native integration constraint: the generic
document generation intentionally changes on every same-document URL update.
Keep that generic DOM/input safety rule, but give media calls a separate
playback-document generation. Explicit load/reload/back/forward, navigation
start/commit, process loss and tab invalidation still expire media operations;
replaceState alone must not orphan the accepted capture or its close callback.
Linux can exercise the JS contract, not WK's KVO/callback ordering.

Actual public Teleportal passed 92 → 93 → 94 in WebKit
(`18-33-23.095Z-5d664205`) and Linux libVLC
(`18-33-23.075Z-54d9b7f1`). Both paths updated page title and canonical path,
kept history length and top-document token, and retained the same video node.
Actual UASerials passed 1 → 2 → 1 with Linux libVLC
(`18-36-45.630Z-746b9899`). The delayed-catalog fixture passed unchanged
history state/query/fragment, title delivery with the panel suspended and no URL
guess for an unknown source (`18-36-45.679Z-32bff80f`).

Shared adapter/Media Session/system-model navigation passes
(`18-36-45.625Z-ae0c318b`), as do duplicate/stale/boundary/throw guards
(`18-36-45.694Z-1cc48f3d`). An initial guard run expected a system submission
despite its fixture already registering a Media Session handler. Isolate the
fallback cases by removing that fixture handler and add an explicit shared
Media Session case instead; do not remove the working handler route from app
code to preserve the old test expectation.

Both marketing settings remain at the consolidated unreleased 2.22.0. Shared
native session and panel extraction remain subsequent stages. No physical TV
or Simulator interaction has been performed.

### Unified playback, native adoption: shared session and panel

Stage 1 commit `7e7f0ed` compiled, packaged and published through develop Actions
44372176857 as 2.22.0 Build 31.1. Final stage-1 UAKino Next recaptured the next
episode (`18-38-06.304Z-2f5292b6`) and the canonical capture/return/separate EOF
scenario passed (`18-38-06.304Z-d57296ee`).

Adopt the native session interface and common panel together so neither consumer
ships an unused intermediate UI abstraction. `BrowserPlaybackSession` owns typed
control commands, immutable per-renderer state, the shared Previous/restart
threshold, five-second visibility requests, pause/buffer/cursor/seek/menu pins,
and action/timer invalidation. Backend callbacks retain document/source guards
and authoritative clocks; no paused HTML time is transferred into VLC.

`BrowserPlaybackPanel` is now the only native header/transport/volume layout,
glass/button factory, progress/time/capability rendering and focus-color code.
WebKit uses the ordinary page header; VLC uses the same component with its cone,
status text and Audio/Subtitles/Keep fullscreen accessories. Preserve the existing
sizes, order and relative layout. Torrent payloads, playback preparation,
HTTP context and modal return remain in the VLC controller.

Retain the existing shared Select press driver and seek-ramp helpers. The small
renderer-specific repeat loops remain intentional: VLC accumulates an explicit
seek target to avoid cached-clock under-seeking, whereas WebKit updates its live
HTML media element. A common panel must not erase that proven backend difference.
The site's own controls, episode algorithms, natural-completion decision and
fullscreen/pagehide behavior are not changed in this native adoption.

This host cannot execute UIKit or TVVLCKit. Native focus/layout/remote behavior,
track menus, saved per-site settings and torrent playback require tvOS observation
after compilation. Do not treat the Linux bridge/decoder tests as UI verification.

### Shared PlayerJS controls with experimental capture disabled

The shared registry must also serve ordinary WebKit playback. Observe PlayerJS
instances independently of the capture toggle, but retain the opt-in check
before extracting Blob/HLS for VLC. Derive WebKit Next/Previous capability
reporting from the same adapter probes as dispatch; an independent old capability
list would otherwise send supported Previous actions to system fallback.

Actual UASerials in WebKit with experimental capture OFF passed 1 → 2 → 1 with
advancing website playback, no native player and zero VLC offers
(`18-57-19.629Z-37c63a3e`). Delayed catalog/metadata
(`18-57-19.631Z-54ba5704`), modeled Home/orphan recovery
(`18-57-40.247Z-d4f6a9ba`), HTTP403 failed-start recovery
(`18-58-04.141Z-adee260e`) and interruption/source replacement
(`18-58-19.348Z-d043f52f`) passed against the final bridge with actual Linux
libVLC. These remain distinct from native panel interaction and MediaRemote
verification.

Native adoption commit `fe1185d` successfully compiled and published 2.22.0
Build 32.1 through Actions 44374879556. No native panel interaction was observed;
the compiler/package result does not close the UI/remote/torrent acceptance
items above.

### Native capture feedback during completion

The user reports that capture no longer works, first mentions Build 32, then
corrects it to **31**. They clarify that UASerials still captures while the other
tested sites continue playing on the website. This is new native regression
evidence, not a confirmed cause and not the earlier pause-without-VLC symptom.
Linux bridge/decoder success and Build 31/32 compilation cannot close it.

The user directs finishing the unification first and investigating capture
afterward. Retain the completed session/panel adoption, finish the tested
ordinary-PlayerJS adapter follow-up, and keep capture fixes separate. No blind
rollback, site-specific workaround, new capture timing or device action has
been performed. Resume capture diagnosis from the concrete checkpoint in the
[unification plan](plans/unified-playback.md#open-native-capture-regression-and-next-task).

### Reproduce the existing-tab PlayerJS capture gap before requesting TV logs

The user asks to exhaust the stand first, then suggests that the failing video
was already loaded and paused in an existing tab. Pin detached source worktrees
for pre-unification `90003cb` and Build 31 `7e7f0ed`. Confirm that published Build
31's merge target `33cbdc23a6ac54267a7030ebd191cde9ae302072` has identical app and
stand source files to the tested head. Use each pinned bridge/model and record
hashes with real website playback, production adblock and Linux libVLC.

The fresh-page TV symptom was not reproduced: Teleportal captures on both
revisions and Build 31 passes inline, fullscreen and modeled Home/manual-Play
recovery. UAKino has an intermittent HTML-clock stall at 0.1 s, including in
plain WebKit with no app media bridge; do not mislabel it as the user's advancing
website/no-VLC symptom. The visible desktop CLI launch succeeded, but its
unlabeled RC replies misassociated time and duration, so rely on worker decoder
stats rather than that run's clock for playback evidence.

The **warm tab with capture enabled after player creation** does reproduce the
reported behavior on actual UAKino: the same paused video/document survives the
tab switch, then Play advances 0.334 → 18.325 s with zero offers and no VLC
(`19-17-39.150Z-131b3130`). Pre-unification code also reproduces it
(`19-20-23.024Z-9eab4ade`). Current `97fb98d` captures the same retained video
without reload and Linux VLC displays output (`19-17-57.234Z-c39ef28d`).

The constructor registry used to ignore private PlayerJS instances while
experimental capture was OFF. Enabling it later wrapped only future
constructors, leaving the already-playing Blob video unbound. The independent
registration added in the unification follow-up already fixes this case;
capture permissions, source validation and the website's own player remain
unchanged. Add `scenarios/warm-playerjs.mjs`: actual Blob/HTTP media and real
Linux libVLC with a controlled PlayerJS capability and modeled tab ownership.
It fails against Build 31 after OFF-time construction, passes the Build-31
always-ON control, and passes current OFF → ON without source/video replacement.
Exact run IDs and scope limitations are in the
[plan checkpoint](plans/unified-playback.md#reproduced-previously-created-playerjs-instance-missing-after-opt-in).

Actual Teleportal existing-tab controls capture with initial VLC ON and OFF;
this specific PlayerJS diagnosis does not establish the cause of every native
TV failure. No TV logs or physical-device work were required for this
reproduction. Build 33.1 compiled and passed IPA verification, but publication
failed because GitHub's comparison API returned HTTP500. The later read-only
comparison succeeded with HTTP200; do not confuse that infrastructure failure
with an application build failure.

## 2026-11-18 — Extend the native system-button surface fix to secondary screens

Before this cosmetic delivery, Actions 44381819743 successfully compiled,
packaged and published `b7b15b4` as 2.22.0 Build 34.1, including the verified
PlayerJS registration fix. Build 34.1 does not include the surface changes below.

The user sees the earlier duplicate button-surface defect in the startup guide
and requests a source audit of analogous app-owned UI. Reuse the established
native-glass detection from the accepted browser-menu fix, rather than changing
the main menu or introducing a new theme.

Add shared system-button surface helpers in BrowserTVAppearance.h: when UIKit
owns the glass capsule, leave the button's own backing clear, remove the manual
root corner radius and avoid clipping its system focus surface. Preserve the
existing color/radius fallback on older tvOS. Apply the same conditional rule
during custom focus transitions so focusing cannot repaint the extra rectangle.

Apply this to Start Browsing in the guide, action buttons in Favorites editing
and All History, torrent toolbar/row actions, settings and coverage footer
actions, and the shared playback button factory. Playback buttons no longer
stack a second app glass view underneath modern system glass. Retain destructive
action text cues, shared ON/OFF badges, layout, callbacks and focus routing.
Leave intentionally custom cards, panel containers, text fields, collection
cells and UIControl-based badge toggles rounded; they are not system buttons.
The main browser menu already guards its native backing and remains unchanged.

This is a source-level UI correction on Linux. No interaction tests, Simulator
or physical-TV work were requested or performed, and no visual fix is claimed
from source inspection alone. Keep both marketing settings at consolidated
unreleased 2.22.0. This stage does not change media discovery, capture, episode
selection, storage or signing.

## 2026-11-23 — Retry automatic VLC capture from live playback

The user wants the active video to determine automatic capture, not attempt
history. The earlier actual UASerials run `20-10-30.466Z-6c7b2b66` sent one
offer that the modeled host rejected, then continued website playback with
no second offer, even after OFF/ON. The bridge deleted the request but kept
the attempted-source entry.

Remove attempted/unsupported source caches. Actual media progress can re-arm
capture; unacknowledged offers expire and retries are paced without remembering
which video was refused. Only final handoff pauses the source. Native serializes
offers through presentation; a failed transfer resumes the exact source once
visible, whereas release of successfully opened VLC never acts as rollback.
Preserve the 0.1-second actual-play threshold, paused Back and genuine website
EOF for completion. Keep both marketing settings at unreleased 2.22.0.

Clean-source Linux WebKit with production adblock and actual libVLC verified
same-source retries on actual UASerials after modeled modal refusal and modeled
Home after pause, without a new Play, plus the controlled [lifecycle and return
cases](plans/automatic-web-video-vlc.md#simplify-automatic-capture-around-the-live-video).
These are not device results. The separate in-progress Live Logs changes were
not included.

### User confirmation and Keep fullscreen appearance

The user confirms that playback works and separately reports that the
Play/Pause focus change works. The exact installed build, full site coverage
and Teleportal episode restoration after a full browser restart were not
confirmed in this check.

At the user's request, show Keep fullscreen as an icon-only button that stays
pressed when enabled and looks ordinary when disabled. Use a native prominent
glass button surface on modern tvOS, with the existing panel palette on older
tvOS. The per-site setting, focus navigation and episode/Back behavior are
unchanged. This appearance change has not been observed on tvOS.

The user closes the 2.22.0 change set with this adjustment. Leave both
marketing settings at 2.22.0 for this stage and put subsequent changes in
2.22.1. This version boundary does not establish that a release was published.

## 2026-11-23 — Dark first-page canvas without a loading overlay

The user reports a white screen for a few seconds while the first website
opens. Do not restore the 2.21.2 preparation backdrop: it sat above the site and
obscured live content. Instead, make the inner WebKit canvas transparent over a
neutral dark backing until its first visually nonempty website layout. A
background drawn by the site is always visible immediately. Restore normal
WebKit backgrounds at that milestone, with load completion as a fallback for
runtimes without the callback. Keep filter preparation, media, and navigation
unchanged. No site-color cache, CSS injection or extra request is used.

The local WebKit reference `8a736192` shows that setting opacity on WKWebView
itself sets its base page background and that a client-set scroll-view color
would block WebKit's normal background management. Use that view rather than
just recoloring its wrapper. The rendering milestone is runtime-checked on
tvOS. This is the first 2.22.1 change; visual behavior has not been observed on
tvOS.

### Preserve playback focus after button activation

The user reports that activating a playback control jumps focus back to
Play/Pause. The panel kept advertising Play/Pause after its reveal request
completed, so ordinary UIKit focus reevaluation could select it again. Limit
that preference to the reveal, preserve a still-available focused button on
reevaluation, and avoid transient enablement changes during transport refresh
or global focus requests when track-button visibility changes. Do not change
remote actions or the auto-hide timer. The user confirms the focus fix in
the Build 40.1 check. This is user-observed acceptance, not a test of every
button or renderer, and does not verify Teleportal auto-advance.

### Opt in Teleportal to automatic Next at natural VLC EOF

The user explicitly requests Teleportal auto-advance after the earlier
website-only completion stopped on episode 92. Reuse the existing bound
Starlight SkipNext control once after natural VLC completion, scoped to the
top-level Teleportal site. Retain the old website EOF path if the control is
unavailable; do not also send it after a submission. Keep manual Next, Back
and other sites separate. Actual Teleportal 92 → 93 passed with decoded Linux
VLC output, the same top document and both Keep fullscreen settings. See the
[experiment evidence](plans/automatic-web-video-vlc.md#teleportal-automatic-next-episode-on-vlc-completion).
This is a site-specific addition to the consolidated 2.22.1 change set.
No native focus, dismissal, or Apple TV interaction was verified.

### Filter resting-finger cursor jitter

The user clarified that the cursor moves when their finger is nearly stationary,
not that continuous movement is uneven. Apply a small radial dead zone in
cursor coordinates and retain only the unconsumed movement within that radius:
oscillating samples cancel while slow travel in one direction still moves the
pointer. Bypass filtering during held Center and reset on touch lifecycle
boundaries. Use the filtered movement for the native pointer, hover, magnifier
and existing edge-scroll routing; do not add a timer or inertia.

Firefox TV's `CursorModel` and `CursorView` address a different problem
(directional-key motion synchronized to drawing). Do not port their frame loop
for resting-finger noise. This change is part of 2.22.1; the threshold has not
been tuned or verified on physical hardware.

## 2026-11-29 — Share the opt-in VLC feature between stable and beta (2.22.2)

The user reported that stable 2.22.1 looked unchanged after merging PR #20.
The downloaded stable IPA matched the published checksum and contained revision
`a2d0652`, the tagged media bridge, and the new native playback panel. The
existing Debug/test-name gate, not a stale IPA, hid the VLC toggle in stable.

Remove the gate and the stable-only Magnifier menu path. Both channels use
the same VLC tile and saved OFF-by-default preference; the remote magnifier
shortcut remains. Preserve the playback handoff and separate publication
channels. No build or Apple TV interaction was performed for this change.

Name the preference, bridge and handoff after their behavior rather than their
rollout status. Use the single `BrowserAutomaticWebVLC` preference without a
legacy key fallback, so users updating from an earlier beta must re-enable VLC
once. Playback rules and per-site settings are unchanged.

### Build the stable IPA after merges

At the user's request, build Apple TV Release automatically for each update to
`master`, including merges. The user clarified that the merge must also publish
the stable update: CI derives the tag and notes from the source version and
publishes the IPA, notices archive and checksums after draft asset verification.
Manual dispatch remains artifact-only and the beta workflow is unchanged. No
stable publication was attempted before merge.

### Stabilize VLC playback controls on first reveal and during seeking

Install the full native capsule configuration for Keep fullscreen before the
first panel reveal. Keep discovered track controls stable during a seek,
buffering, and briefly inconsistent track lists; clear them for a new input
and confirm sustained loss before hiding a visible selector. No packaging,
Simulator or physical-TV verification was requested for these changes.

### Select the next web VLC milestone

The user reports an interruption near the tenth second on Teleportal and on
episode 4 of UASerials. They prefer immediate fullscreen, visible startup
buffering while playback is held, and automatic smooth playback when ready.
The buffering explanation is not yet established. The
[milestone plan](plans/web-vlc-startup-buffering.md) records the baseline and
acceptance criteria; no new playback change or verification was performed.

### Suspend the bound website HLS.js loader during VLC (2.22.3)

Keep VLC caching unchanged. On accepted handoff, stop only the HLS.js
instance already bound to the captured Starlight or PlayerJS video. Restore
the still-current loader on return, completion, track action or rollback;
ordinary Back keeps the website video paused. Leave native HLS unchanged.
The shaped Teleportal stand run eliminated concurrent website segment
requests and passed through 10 seconds of media without the earlier
picture stall. The direct-input and controlled PlayerJS fixtures passed;
live Teleportal natural EOF still used one Next. See the
[HLS startup investigation](#hls-startup-and-track-turnover).
No native build or Apple TV verification was performed.

### Add an opt-in LAN diagnostics stream

The user selected a separate Live Diagnostics switch under Debug and
confirmed that the Linux receiver and Apple TV are on the same LAN.
Use outbound HTTPS with an explicitly paired certificate fingerprint and
receiver token, a bounded in-memory pre-roll, and owner-private JSONL files.
The first payload is the current diagnostic events plus numeric HLS
handoff and VLC startup measurements; no automatic website credentials
are collected. The [runbook](LIVE_DIAGNOSTICS.md) describes pairing and
capture. No native build or real paired capture was performed locally.

### HLS startup and track turnover

The original UASerials report mentioned a fourth episode; the user later
confirmed the symptom is not episode-specific. Keep fullscreen was also
reported square when ON on first reveal. The panel was changed to use the
shared native button style without a separate prominent glass configuration;
that visual change was not independently verified by the capture.

On the production-bridge Linux stand, the unshaped Teleportal control
showed no early stall. With synthetic shaping at 2000 kbit/s and +150 ms
RTT, the same site showed a ten-second gap in displayed pictures beginning
at roughly 2.56 s of media time. WebKit started four segment requests
during VLC ownership. With the source-bound HLS.js hold and the same
shaping, WebKit started none; first picture improved from 8.34 to 4.55 s,
and VLC displayed 867 versus 83 pictures in comparable 42-second windows.
A shorter gap remained near 29 s. Back returned paused and Teleportal
natural completion still submitted one Next. Controlled PlayerJS and
direct-input round trips passed. UASerials played through the observed
window and returned paused on the unshaped control. AniTube initially
timed out but passed VLC handoff and paused Back after explicit Play in
the embedded player; no dedicated adapter was needed.

A synthetic VOD HLS fixture with Linux libVLC showed continued segment
requests during pause, including with `:start-paused` before any frame was
displayed. This did not establish a readiness signal or verify the same
behavior in TVVLCKit. No startup pause or cache change was shipped in
this stage.

Paired Live Diagnostics recorded actual Apple TV beta 2.22.3 Builds 53.1,
54.1 and 55.1. Teleportal repeatedly lost 26 pictures near the track
turnover around 10–12 s of media time. Build 54.1 showed one audio/video
pair briefly becoming two, with unchanged output resolution and zero
reported demux discontinuities. Build 55.1 also showed the active audio
ID change from 3 to 5 on Teleportal. Two other captured inputs showed
comparable track turnover without a reported frame-loss increase. All
three exact sources were identified by bounded response reads as HLS
master playlists, and none used the software HLS hold on TV.

Linux VLC 3.0.20 opened the captured Starlight master with 2000 ms caching.
Auto started with the same rendition as `:adaptive-logic=lowest`, then
requested the second rendition after the first segment and logged a demux
restart. The fixed-lowest control did not switch or restart in the observed
window. That was a diagnostic control, not a quality recommendation. The
beta A/B control was then changed to compare Auto and a fixed highest
rendition. The Apple TV comparison remains pending; see the
[current plan](plans/web-vlc-startup-buffering.md).

In the next user-driven Apple TV capture, beta 2.22.3 Build 58.1
(`f5eadcb`), the user reported that the stutter appeared to be gone.
The capture contains two `fixedHLS=1 highest=1` runs: Teleportal played
at 720p through 17 s of media time; UASerials played at 1080p from a
resumed position through 29 s. Both had zero counted lost pictures and
no `ESAdded` after pictures began. There are no Auto runs in this
capture, so this is positive device evidence for fixed-highest, not a
matched A/B or proof that switching alone explains the stutter.

Move the three HLS quality modes from Debug into the automatic web VLC
player, default to Best Quality, and save Auto/Data Saver per top-level
site. Changing mode opens the original input with the new choice and
current position, volume, mute and paused state, without releasing website
ownership. Clearing site preferences restores Best Quality. Retain the
original master and associated audio/subtitle groups; exact resolution
enumeration is a separate follow-up. No native interaction was verified
for the new player menu.

Switch the default to Auto. Best Quality and Data Saver are now the explicit
per-site overrides. Earlier beta choices of Best Quality were not stored
separately from the previous default, so those sites fall back to Auto.

### Keep Play/Pause as the initial playback focus (2.22.4)

The user confirmed the button appearance fix in stable 2.22.3 but reported
that the selected Keep fullscreen button took focus when playback controls
appeared. Keep its native selected appearance. Do not discard the pending
Play/Pause focus request merely because UIKit attempted an update; retry
after presentation and consume the request once Play/Pause is focused or
the user navigates within the panel. The first and subsequent reveals with
Keep fullscreen ON still need verification on Apple TV.

The user preferred fixing the separation between state, style and focus
instead of retrying focus after presentation. Replace the first approach
with a reusable playback toggle whose own `on` value controls only the
circular indicator, glyph color and accessibility value. It does not set
`UIButton.selected` or change the native focus surface. Leave initial
Play/Pause focus with the existing panel logic.

### Expose VLC Night Mode

Reuse the checked compressor factory with the existing fixed preset for a
session-scoped Night Mode toggle, OFF by default. Keep Debug argument
diagnostics and make ON available independently of build channel. Reopening
at the current position shares the quality-change path and does not release
website ownership or replace the torrent range server. If configuring the
filter fails, leave the active player unchanged. Native compilation and
listening checks were not requested; audible behavior remains unverified.


### Add Night Mode presets and repeatable compressor diagnostics

Create `feature/night-mode-diagnostics-presets` on user request. Keep these
changes in the existing unreleased 2.22.4 entry. Replace the binary Night Mode
toggle with the shared native playback-menu pattern: Off, Soft and Hard,
default Off per session. Soft preserves the previous -11 dB threshold, 4:1
ratio and +7 dB makeup; Hard uses -18 dB, 8:1 and +10 dB. Both retain 25 ms
attack, 100 ms release, 5 dB knee and 0.2 RMS/peak. These are implementation
presets, not listening-validated loudness targets. Restore the previous menu
selection when replacement-player configuration fails.

Inspect the pinned local VLC `src/modules/modules.c` and
`modules/audio_filter/compressor.c`. Recognize exact module-selected,
module-removed and initialized messages independently of the context module
name, with whitespace normalization. Retain only allowlisted numerical facts.
Repeat accumulated initialization, selection, removal, skip and pipeline-error
counts plus observed PCM status every 15 seconds and before changing modes.
This preserves evidence in a later snapshot if an individual outgoing record
is dropped. A missing callback still cannot prove filter absence, and module
selection/initialization does not measure samples or audible compression.

The preceding capture of beta 2.22.4 Build 66.1 (`3aefa17`) accepted ON,
reported 48 kHz PCM and continued audio decoding for approximately 15 seconds.
Its sequence was continuous during the toggle; five dropped records belonged
to the earlier pre-roll. No compressor initialization marker appeared. Do not
attribute that missing marker to dropped records during this toggle.

No builds, tests, delivery or new runtime checks were requested or performed.
Next device observation: record Off → Soft → Hard on the same segment at fixed
volume, allow at least one 15-second summary per enabled mode, and compare
selection/initialization/removal/error counts with decoded-audio progress.
Native compilation and subjective listening remain pending.

### Remember Night Mode between episodes (2.22.4)

The user reported that Night Mode did not survive episode transitions. The
shared VLC controller initialized each new player session with the default
OFF state. Store successful explicit ON/OFF changes in BrowserPreferencesStore
and read the preference in the common web/torrent controller initializer.
Default remains OFF until selected. A failed compressor configuration leaves
the saved choice unchanged, so a temporary failure does not erase it.
The preference also survives app restarts and is independent of Debug
compressor launch arguments. Keep this fix in the existing unreleased 2.22.4
entry; both marketing-version settings already match.

Review the source diff only. No build, tests, delivery or runtime verification
were requested or performed. Confirm ON and OFF across website episode
transitions, newly opened torrent players and an app restart when runtime
verification is requested. The current branch is `feature/nignt-mode-fix`;
GitHub reports no open PR, so no agreed beta PR destination is available for
the standing automatic-push authorization.


### Return Night Mode to a single stronger toggle

The user requested removal of Soft/Hard and a single stronger Night Mode
preset, with internet research. Restore the shared playback toggle and retain
all cumulative diagnostic counters. Continue the existing unreleased 2.22.4
entry on `feature/night-mode-diagnostics-presets`.

Review [OBS's compressor documentation](https://obsproject.com/kb/compressor-filter/),
which specifies defaults of -18 dB threshold, 10:1 ratio, 6 ms attack and 60 ms
release; this is a general compressor reference, not a movie-night preset.
Review [Audacity's compressor manual](https://www.audacityteam.org/manual/effects/volume-and-compression/compressor/)
for threshold/ratio, smoothing and makeup behavior, and confirm supported
parameter bounds in the pinned local VLC compressor source. Do not copy
Audacity's lookahead or assume its compressor matches VLC's implementation.

Adapt the strong OBS baseline to -24 dB threshold, 10:1 ratio, 6 ms attack,
250 ms release, 4 dB knee, 0.2 RMS/peak and +12 dB makeup. The lower threshold
engages compression across more of the mix; the longer release is intended
to smooth recovery between effects. Makeup raises quiet content as well as
compressed output. This is a project-selected adaptation, not a published
or listening-validated movie preset, and is not a brickwall limiter.
Keep Debug makeup overrides, with the new 12 dB default. Restore the old
active selection if replacement configuration fails.

Review the source diff only; no build, automated tests, delivery or listening
checks were requested or performed. Next observation remains a same-segment
OFF/ON comparison at fixed playback volume, including compressor summaries.

### Retain the VLC session across temporary disappearance (2.22.4)

The user reports a position reset after Home on Apple TV and returning to
the app, rather than closing VLC with Back and reopening website playback.
Source inspection found unconditional teardown in viewWillDisappear: it
stopped VLC and the torrent HTTP server, invalidated playback controls and
prepared a website-close response, even without dismissal. The existing
playbackStarted guard then prevented starting the stopped input on reappearance.
Restrict teardown to actual dismissal of the player or its presenter. Retain
the input, controls session, timer and website ownership on temporary
disappearance; the existing app-deactivation handler still pauses playback.
This fixes that source-level lifecycle defect, but no runtime evidence yet
establishes that Home invokes this path on the user's device.

Review the diff only; no builds, tests or delivery were requested or run.
Linux WebKit cannot establish UIKit/Home lifecycle behavior, so no stand
scenario was run for this native-only change. Required native observation:
play past a recognizable position, press Home, return and press Play; confirm
the position remains and that Back still closes correctly. Repeat with
web VLC and a torrent, including an already paused input. Process termination
and restoration after a new launch are outside this retained-session fix.
Keep the existing unreleased 2.22.4 version. No remote push: there is no agreed
open beta PR destination. Do not claim the reported TV symptom is verified.


### Remove routine instrumentation, retain the paired logging transport (2.22.4)

The user requested retaining the mechanism for sending logs, removing existing
logging and its scaffolding, documenting how to add focused events, and cleaning
out stale documentation/backlog. This supersedes the old instruction to retain
torrent/VLC diagnostic scaffolding after feature completion.

Remove all installed BrowserLog/BrowserDebugLog call sites in app-owned source,
the exact-source URL sender, compressor verbose logging/message parsing/counters,
startup decoder sampling and periodic snapshots. Remove website storage hooks,
DOM polling, cache log writing, preferences-backed recent logs, media capability
and runtime-reflection reports, and the corresponding Debug report actions.
Remove background diagnostic timers, summaries, and no-torrent probe-only task
requests. Keep actual torrent refresh/processing tasks and their checkpoint,
expiration and permission behavior. Preserve SQLite writes/deletes/synchronization
that previously appeared inside a logging condition, and preserve silent-audio
playback. Decoder statistics used to reject a failed startup remain functional.

Retain the existing Debug options style, independent Live Diagnostics toggle,
pairing/reuse flow, certificate pinning and bounded asynchronous delivery.
BrowserDebugLog remains the single native entry point and now forwards only to
the enabled paired stream, with no category allowlist or disk/preferences log.
Remove the oversized-source-URL exception; all messages have a 2048-code-unit
limit. No existing logs are collected automatically. Old on-device artifacts
are not migrated or deleted. Keep user-facing adblock status/coverage counts;
disable upstream uBO debug observations without modifying vendor sources.
The media bridge authentication token remains functional and is renamed to
mediaBridgeToken to distinguish it from the deleted diagnostics bootstrap.

Update the Live Diagnostics guide with native examples, disabled-path collection
costs, payload limits, sensitive-data boundaries and removal conditions. Refresh
the user guide, torrent runbook and durable agent rules. Replace obsolete
compressor experiment and initial diagnostics plans with current references.
Reduce ROADMAP.md to current reports and explicit user decisions; remove the
long catalogue of speculative work from the active queue without claiming
those ideas were implemented. Questions about old startup/cookies/tabs/Keep
Alive issues and retaining optional ideas remain pending a user answer.

Source review only: inspect the diff, search app-owned source for remaining
producers/deleted symbols, and run git diff --check. No build, tests, WebKit run,
device access or delivery was requested or performed. Native transport, menu and
playback behavior remain unverified by this cleanup. Keep the existing unreleased
2.22.4 with both marketing versions unchanged. No agreed open beta PR destination
is available, so the stage remains local on feature/nignt-mode-fix.


### Resolve the first backlog cleanup questions

The user confirms that forcing high bitrate fixed startup stuttering. Close the
startup investigation without changing the existing quality preference/default
or claiming a new agent-run verification. uBlock works well for the user's needs;
remove further expansion from active planning. Keep Alive is currently unused,
so defer further investigation. Login persistence across restart has not been
tested and is not a confirmed defect. The generic tab-restoration question did
not identify a user-recognized issue; remove it from the active queue without
claiming validation of every tab lifecycle path.

The user requests that optional ideas be discussed individually and in more
detail. Preserve them as decisions pending, not implementation work, and start
with history search by title/domain. No code changes, builds or tests in this
documentation stage.


### Reject history text search

The user rejects history search because typing in the TV browser is inconvenient.
Remove it from pending ideas; do not implement it. Continue discussing the
remaining ideas one at a time, starting with history period filters that require
no keyboard. This is a documentation-only decision.


### Defer history period filters at low priority

The user retains Today / Last 7 Days / All history filters as a low-priority
future idea. This does not authorize implementation now or decide the separate
ideas of date grouping and returning to the top of a long history list.
Continue with date grouping as the next individual question.


### Combine date-based history navigation at low priority

The user also defers date grouping at low priority. Combine period filters and
date headings under one future history-navigation item rather than maintaining
two separate backlog decisions. No implementation requested. Next discuss the
separate shortcut to the top of a long history list.


### Defer the history top shortcut with other navigation ideas

The user places returning to the newest history records in the same low-priority
future item as period filters and date grouping. No implementation requested.
The next old backlog item concerns selection and bulk deletion, which already
exist; ask only whether there is a concrete usability problem.


### Keep history selection and bulk deletion as unclear

The user requests retaining this backlog item with an unclear status. Selection
and deletion already exist, but no specific defect or desired improvement is
defined; do not mark it completed, remove it or start implementation. Continue
with contextual hints as the next individual idea.


### Reject contextual hints

The user removes contextual hints from the backlog. This rejects the proposed
new reminders; it does not request removing the existing usage guide or existing
screen labels. Discuss icon explanations next, separately from action feedback.


### Reject additional icon explanations on focus

The user removes the proposed focus-triggered icon explanations from the backlog.
This is a planning decision, not a request to remove existing button labels or
accessibility names. Continue with nonmodal action feedback as the next idea.


### Defer nonmodal action feedback at low priority

The user retains brief action feedback, such as Added to Favorites without an
OK button or focus capture, as a low-priority future idea. No implementation is
requested. Continue with restoring focus after a dialog as the next question,
separately from Back behavior.


### Remove the speculative focus-restoration task

The user reports that focus after dialogs currently seems fine. Remove the
speculative focus-restoration backlog item; reopen only for a concrete problem.
This is a user observation, not an exhaustive focus test. Continue with Back
behavior as the next separate question. No implementation changes.


### Close the Back/Menu backlog question

The user confirms Back/Menu behavior is now correct. Remove the item from the
backlog without changing input behavior or claiming a new agent-run test.
Continue with an optional favorites grid as the next individual idea.


### Defer the favorites grid at medium priority

The user retains a favorites grid with site titles and images instead of a list
as a medium-priority future idea. No implementation is requested now. Discuss
fallback thumbnails separately as the next backlog question.


### Include fallback thumbnails in the favorites grid

The user combines fallback tile images with the medium-priority favorites grid.
When no screenshot is available, the proposed tile uses a site name/domain and
icon. This remains one deferred idea, with no implementation requested now.
Continue with cursor behavior as the next backlog question.


### Stop resetting cursor shape between asynchronous hover replies (2.22.4)

The user reports acceptable cursor movement smoothness but a blinking cursor
type and requests an immediate fix. handleTouchesMoved unconditionally assigned
the default arrow before requesting the asynchronous WebKit hover result, which
then restored the hand over interactive content. Remove that intermediate
assignment and keep the last resolved shape until the current hover reply.
Retain existing coalescing, point/generation checks and movement/edge-scrolling
behavior. The native tab overview sets its final arrow/hand shape directly.

Review the source diff and run git diff --check only; no build, automated tests,
delivery or native interaction verification requested or performed. The source
contains a concrete arrow/hand alternation, but the user's TV symptom remains
unverified until an authorized run. Keep the existing unreleased 2.22.4 version.
No agreed open beta PR destination; commit the fix locally.


### Defer local address suggestions at medium priority

The user retains suggestions from history and favorites based on a typed address
prefix, selectable with the remote, as a medium-priority future idea. No current
implementation is requested. Continue with listing torrent links on a page.


### Defer the page torrent-link list at medium priority

The user retains a list of magnet and .torrent links found on the current page,
selectable with the remote, as a medium-priority future idea. No implementation
is requested now. The remaining backlog question is internal WebKit adapter
reorganization.


### Close the generic WebKit reorganization backlog item

The user recalled that this work had already been done. Source and plan review
confirm separate DOM interaction/navigation services, remote input, tab/menu/page
action coordinators, an external fullscreen-media bridge, and shared playback
session/panel components. The older async-WebKit plan distinguishes implemented
core migration from possible further source splitting of coupled page-world
interaction/fullscreen code. Do not describe all adapter work as missing, or
claim every possible extraction has been completed.

Remove the generic reorganization item from active planning: it has no concrete
remaining user-requested scope. Mark old async-plan checkpoints as historical,
including now-removed logging probes. All optional ideas in this backlog review
now have a recorded decision. No code changes, build or tests in this stage.


## Documentation maintenance — 2026-11-29

The user requests shorter current documentation while preserving useful history.
Retain all existing history entries and historical-plan bodies; add navigation
and historical status labels. Shorten the index, handoff, backlog and current
cleanup/transport/compressor references. Correct the guide's stale version line.
Do not duplicate records in new archive/index files. The user requests concise,
formal wording and a Git push after completion. No app code, version, build,
test, device operation or release change is included in this documentation stage.

Review confirmed retention of the complete pre-cleanup history and unchanged
bodies of 25 historical plans. Six current references total 123 lines, previously
279. Local Markdown destinations and whitespace were reviewed. No app checks
were run; the documentation stage is committed separately before the requested
Git push of the current branch.


### Remove the failing graphify hook

The user requests removal of the failing PreToolUse hook. Delete the single-hook
.codex/hooks.json and its AGENTS.md description. The configured command was
graphify hook-check; graphify was absent from the observed PATH, but the hook's
own error output was unavailable. Optional graphify skills/data are retained.
