# User Guide — tvOSofaBrowse

Controls for the current development version. Installed packages may differ; check the version and build in the menu.

## Quick start

Use a Siri Remote with a touch surface or touch-enabled clickpad. A button-only remote cannot move the browser pointer.

1. Open the browser. On New Tab, Center opens the selected search row. You can also choose a Favorite or history entry, or press Back/Menu to open the main menu.
2. On New Tab or from the main menu, enter an address or search query and select a result.
3. Slide on the touchpad to move the pointer and press Center to click a page control.
4. Press Up/Down to scroll. Hold a direction for continuous, smoothly accelerating scrolling.
5. Find a video and press Play. With VLC enabled (the default), supported streams open in the shared fullscreen player. Press Left/Right to seek while the controls are hidden, or Center to show them.

On tvOS 14 and later, the search screen shows a vertical list below the keyboard. Enter an address or a search query and select the first row to open it, or choose a Google suggestion. A complete HTTP(S) address, domain, IP address or localhost opens directly; ordinary text searches Google. Google suggestions use the current website language preference and appear as you type search terms. The list still offers the typed input when suggestions are unavailable. On older tvOS versions, use Done in the system keyboard or Go in the address dialog.

Open the visual quick guide through **Menu → Tools → User Guide**. **Show this guide at launch** uses the same ON/OFF badge as the browser menu and controls whether it appears at startup.

## Apple TV Home Screen

Move the browser icon into the top row of the Home Screen. The browser displays a single wide static Top Shelf banner. The stable and test apps use separate artwork; the test banner has a BETA badge. The system controls refresh timing, independently of signing expiry.

The browser menu shows the installed version and build on the left of its bottom row and the remaining signing days on the right. It reads the installed provisioning profile whenever the menu opens; **Signing: <1 day** indicates the last day, **Signing: expired** indicates an expired profile and **Signing: —** indicates that the profile is unavailable.

The app no longer embeds a dynamic Top Shelf extension. If an update from an older version stalls while that extension is in use, return to the Home Screen and move focus away from the browser icon before retrying. Re-signing the app updates the provisioning profile used by the menu’s signing indicator.

## Siri Remote controls

| Action | Control |
| --- | --- |
| Move the pointer | Slide on the touchpad |
| Click a link or button | Center |
| Drag a website control | Hold Center and move the pointer |
| Open item options in app menus | Hold Center where options are available |
| Scroll a page | Up/Down; hold to accelerate; move the pointer beyond the top/bottom edge outside fullscreen |
| Navigate tab history | Left/Right outside fullscreen, or Back/Forward in the six-button row below the address |
| Open the tab overview | Menu → Tabs |
| Close the focused overview tab | Double Up or Play/Pause |
| Magnify the area around the pointer for precise clicks | Hold Center on a website |
| Open the menu or return from an overlay | Back/Menu, depending on context |
| Play/pause supported video | Play/Pause |
| Seek with the playback panel hidden | Left/Right for 10 seconds; hold to repeat faster |
| Show the playback panel | Center |

On app-owned pages, arrows move selection and Center activates the focused item. Hold Center for its context actions; Play/Pause performs the page's shortcut. On websites, Up/Down keep the pointer visible while scrolling a frame or nested scrollable control. When Up/Down scroll the main page, the pointer hides and subsequent presses continue scrolling that page. The pointer also hides on inactivity; a new touchpad movement brings it back.

When the pointer reaches the top or bottom of the visible page, continued outward touchpad movement scrolls vertically while the pointer stays at that edge. Move away from the edge to move the pointer again. Scrolling stops when movement stops; there is no touchpad inertia. Edge scrolling is disabled in fullscreen, native dialogs and New Tab.

While the pointer is visible, embedded frames receive synthetic mouse and pointer events. This can activate JavaScript hover behavior; it does not set native CSS `:hover`.

Page clicks and text-field reads run asynchronously. Rapid Center clicks run in order; queued clicks from a previous document or inactive tab are discarded. A field dialog opens after its current value is available; results from an old page or inactive tab are ignored. Navigating away while a dialog is open prevents its Done/Submit actions from writing into another document.

### Back/Menu behavior

- On an ordinary page, open the main menu.
- In a menu, dialog, guide or tab overview, close that screen.
- In a torrent's file list, return to the overall torrent list; from the overall list, return to the browser.
- On New Tab, return to the previously active tab when available.
- With the magnifier enabled, turn it off before opening the menu.
- In a supported fullscreen player, leave fullscreen and return to the page.

Use Back/Forward below the address or Left/Right on an ordinary page to navigate the active tab's history. Fullscreen playback uses Left/Right for seeking or navigating the visible playback panel.

## Main menu

The domain button is focused when the menu opens, so Center immediately opens address editing.

The bottom of the menu identifies the installed app, for example **Beta 2.22.0 · Build 9.1 · a1b2c3d**. Develop builds use **Beta** and an Actions run/attempt number; CI packages show the first seven characters of their checkout revision (the PR merge revision for beta or the tagged commit for stable releases). Compare the build number with atvloadly's source version or the Actions run summary. Local builds without CI metadata omit the revision. This identifies the installed package; it does not perform an online update check.

The address spans the top of the menu. Below it, the six-button row contains **Back**, **Forward**, **Home**, **Reload Page**, **New Tab** and **Tabs**. Back/Forward use the active tab's history.

| Section | Actions |
| --- | --- |
| Quick Actions | Zoom Out, Reset Zoom, Zoom In, Add Favorite, History, Torrents |
| Settings | Ad Block, VLC, Keep Alive, Switch User Agent, Strict Language |
| Tools | Clear Cache, Clear Cookies, Clear History, Debug, User Guide |

Quick Actions, Settings and the three Clear commands use three columns. In the last row, Debug takes one column and User Guide spans two. Clear commands are highlighted pink only when focused.

Zoom ranges from **50% to 200%**, in **10%** steps. It scales the text and page together, starts at the left edge after a change, and remembers the chosen percentage separately for each top-level domain across tabs and launches. Domains without a saved setting start at 100%; different subdomains have separate settings. Reset Zoom shows the current percentage, updates after each zoom action, and restores **100%** for the current domain when pressed.

Use **Settings → Switch User Agent** to choose Safari on iPad or Safari (the default), Firefox or Chrome on macOS. The tile shows the current website's profile, and a checkmark identifies it in the selection list. Choose a profile while visiting a website to remember it for that site's domain, including its subdomains, across tabs and launches. A change reloads the current page. New sites use macOS Safari. All profiles use the same underlying WebKit engine.

**Settings → Strict Language** is on by default. Press Center to toggle Google's preferred-language results restriction and the filtering of confidently detected suggestions in other languages. Hold Center to choose the primary website language, following Apple TV by default, selecting one of the 20 most common website languages (excluding Russian), or entering a custom language tag such as `uk-UA`. English is always included as the fallback, and Russian is excluded from the available preferences. The selected language order is sent with browser-owned HTTP requests and exposed through `navigator.language` and `navigator.languages`. The browser also requests that language from Google. WebKit may reduce its own subresource headers and worker languages to the primary language and its base tag for privacy. Changing the preference reloads saved tabs as they are opened, preserving their navigation history and scroll positions. Individual sites decide how to use the preference, and Google may still return results whose language cannot be identified. The native interface and system locale settings remain independent.

Press Center on **Ad Block** to switch protection on or off. Hold Center to open its settings popup. The compact **This Site** toggle sits immediately left of **Ad Block** beside the **Settings** heading when a website is open; the list below switches the [AdGuard DNS filter](https://github.com/AdguardTeam/AdGuardSDNSFilter) and [AdGuard Base, Ukrainian, Social Media, Mobile Ads, and Annoyances filters](https://adguard.com/kb/general/ad-filtering/adguard-filters/) separately. Every toggle uses the browser menu's green ON or gray OFF badge. A filter badge sits at the right edge of its row, with its version just before it, or an update date if the list has no version. Downloading and errors appear in the same row; a failed update keeps its cached copy. **Update Filters Now** sits to the left of **Done** below the filter controls. While Ad Block is on, enabled filters download directly on the Apple TV, check for updates weekly, and remain cached for later launches. Before an HTTP(S) main page starts, the browser prepares available local protection from a compatible successful cache or the bundled uBlock source, together with its network and page runtime. Full preparation of all enabled native rules continues in the background. If preparation fails, the browser keeps available protection and reports Not ready. Full native rules replace early protection as they become ready. A native-only upgrade does not reload the current document; a changed page runtime can request one guarded reload. Background reloads are skipped during playback, editing, native dialogs or when an iframe cannot be inspected safely; prepared scripts then apply on the next navigation or manual reload. Exiting fullscreen checks again whether a deferred reload is safe; ongoing inline playback or edited input keeps it deferred. Explicit Ad Block changes still reload the page. Early protection can cover fewer requests than the full enabled set, so some resources may load before full preparation completes. Failed replacements retain previously installed native rules. Native conversion, the full network core and extended rules prepare concurrently; native compilation also overlaps conversion of later sources. Ready WebKit rules apply before the full uBlock runtime finishes preparing. Unchanged bundled filters retain their compiled-cache identity across app deliveries. On later launches, unchanged filters reuse their compiled WebKit rules without converting the lists again; updating one source reuses unchanged native artifacts. Missing compiled rules are rebuilt from cached filters, and unchanged downloads can be confirmed without downloading the full list again. Unchanged full network rules also reuse a ready engine cache. Prepared scriptlets and cosmetic rules reuse a disk cache across launches and an immutable script cache across navigation; changed filters or relevant bundled runtime assets invalidate their cached results. Updating filters prepares a replacement in the background while the current engine keeps protecting requests; a failed or obsolete replacement does not discard it. Browser filter rules are converted with [SafariConverterLib](https://github.com/AdguardTeam/SafariConverterLib) to support network and native cosmetic rules; extended rules additionally pass through a pinned full-uBlock Origin parser and browser-owned scriptlet/cosmetic runtime. The bundled uBlock Origin list is available offline; its pinned snapshot updates with the app. MAIN scriptlets wrap page APIs, while isolated scriptlets and procedural cosmetics use a separate WebKit content world when available. General cosmetic rules for simple classes and IDs activate as matching page elements appear. Downloaded lists select bundled implementations and cannot supply arbitrary JavaScript. Only the pinned official uBlock list can select trusted scriptlets. Generic network redirects and destination/type-specific dynamic rule controls are not yet implemented. If one filter's rules fail to compile, other successfully compiled filters remain active. Ad Block also suppresses script-opened external windows. If the first download is unavailable, protection from online lists starts when a download succeeds. Ads inserted directly into a video stream may remain. If Ad Block interferes with a page or player, open its settings and switch **This Site** off. This remembered exception includes subdomains and disables native rules, scriptlets, cosmetics and popup suppression for the top page and its embedded frames; other sites remain protected. Re-enabling a site covered by a parent exception removes that parent exception. The master toggle remains independent. Changing site/global/filter policy reloads the page because installed wrappers cannot be universally undone. **My Filters** appears only when custom rules were saved in an earlier version and lets you enable or disable them. Manual filter entry is unavailable in the TV interface. Previously saved custom filters remain untrusted. **Coverage and Diagnostics** presents a scrollable native table with two metric/value pairs per row, grouped by preparation, filtering engines, page/worker adapters, native observations and rejected advanced rules. It shows the last bake date/time and two durations: **Preparation time** until all rule backends are ready, and **Applied to page · total** from preparation start until the prepared policy is confirmed in a visible page. The second value remains **Reload pending** until that confirmation; compilation alone does not establish application to an already loaded document. Restoring unchanged caches leaves that record unchanged; older caches can show **Not recorded yet**. **Rebuild Filters** forces a fresh preparation from the currently enabled cached lists without changing the lists, preferences, history, tabs or website data. Existing protection stays in place during replacement. As an explicit user action, Rebuild Filters reloads the page once the replacement is ready, including pages with opaque iframes. Debug logs record capped source/line events without URLs, scriptlet arguments, cookies or page text. These observations cover scriptlet installation and DOM actions; they are not a full network log. Advanced rejection reasons separate invalid syntax, pending HTML response/header delivery, unknown scriptlets and trusted-source restrictions. Broader AdGuard argument compatibility remains under audit. Very large DOMs defer procedural work; unsupported filters do not disable the working WebKit rules.

While Ad Block is preparing and the website has not painted yet, the graphite loading screen shows a centered shield, **Preparing filters…**, and a spinner. The corner badge is reserved for **Not ready** and **Reload pending** when Ad Block is enabled for the site.

Ad Block combines the pinned uBlock Origin engines and page adapters with native WebKit filtering.

Ad Block also compiles the full upstream static and dynamic network matching engines on a background worker and retains their compiled cache. The core uses upstream strict-document precedence and hostname validation for main-page navigation, and shows a native Page Blocked by Ad Block dialog with the matching static filter or dynamic rule when it stops that navigation. Long rules are shortened for TV readability; this explanation does not identify the original filter-list source or line. Generic path-only rules do not strict-block an entire website. The dialog does not grant a temporary bypass; change Ad Block in the menu when needed. Main-page decisions use the destination site exception. The core also decides iframe navigation and page fetch/asynchronous XHR requests, including requests from frames. Allowed requests use native WebKit networking; blocked fetch requests reject with a network error, and blocked XHR requests finish with error/loadend and no successful response. Abort, timeout and reopening XHR cancel pending decisions. A bounded asynchronous reply bridge avoids waiting on the page thread. Other resource paths retain the WebKit backend. Coverage and Diagnostics reports core availability and filter count. Synchronous XHR retains the native backend without waiting for the reply bridge. Classic and module dedicated workers created from JavaScript Blob URLs in the same realm can relay fetch and asynchronous XHR decisions through private MessageChannels, including nested Blob workers when the runtime supports them. Classic workers install the adapter before importScripts; module workers evaluate a synchronous setup dependency before the original module graph. Original strict-mode directives, module scope and ordinary messages are preserved. The site policy must permit the additional Blob script loads. Worker location and module import.meta.url use generated Blob URLs. A page entering history caching suspends pending decisions and resumes them on return; leaving without caching or closing a worker releases its bridges. HTTP entry workers, SharedWorker, service workers and Blob URLs created in another realm retain native behavior. Module imports themselves retain native resource filtering. Pinned legacy `+js` resources and aliases include anti-adblock stubs such as `nofab` and advertisement API surrogates such as `google-ima`. Trusted resources remain restricted to the official bundled list. Entity scopes such as `example.*` use the pinned Public Suffix List, including private suffixes and exceptions. Extended rules can also match hostname regexes and URL paths; scriptlets can target descendant frames through ancestor scopes (`>>`). Matching exclusions retain priority. Upstream `$removeparam` rules also prune GET/HEAD fetch query parameters in pages and supported workers, honoring rule exceptions and preserving the resource origin/path/fragment and Request options. POST, XHR and other native paths do not receive query changes through this adapter. Third-party Requests offers Block (Strict), Allow (Soft), Use Filters (Default, uBlock noop) and Inherit for the current site and its subdomains. Inherit removes its explicit override; the closest parent override applies, otherwise static filtering applies. Use Filters skips dynamic third-party blocking and uses static filters. Allow appends an exception to every native filter chunk; Block appends blocking after static exceptions. First-party filtering remains active. Use Filters is the normal filtering mode; Block stops all third-party requests, while Allow permits them. Inherit may inherit any parent mode, including Block. When no parent override exists, the menu marks the effective Use Filters (Default) mode. The saved mode appears in the settings row and the selected action is marked. Preparing appears until the native rules are ready; the prior rules remain active during preparation. Policy changes reuse converted source lists and rebuild or reuse the corresponding cached native variant, then reload the page when ready. Destination/type-specific dynamic controls, broader worker delivery, general redirects and response-filter adapters remain pending. Coverage also reports bridge and page-adapter availability, decisions, applied blocks, fail-open fallbacks, and ready/bypassed/unready worker counts. A matcher result does not prove that every WebKit resource used that decision. The Third-party Requests controls use corresponding native variants. Arbitrary dynamic URL/destination rules outside these controls can still disagree with native rules; their broader backend reconciliation remains pending.

After a new **Rebuild Filters**, Coverage shows **List conversion**, **WebKit compilation**, **Network engine**, and **Page rules and scripts** under **Parallel preparation stages**. These elapsed times overlap, so they should not be added together to reproduce **Preparation time**. An older bake record shows **—** for the new stage values.

Remaining pointer alignment and website layout issues are tracked in the local roadmap.

**Settings → VLC** turns automatic web capture on or off in both stable and beta. Hold Center on a website to toggle the **magnifier**, which enlarges the area around the pointer and halves cursor sensitivity for precise targeting of small controls. Hold Center again to close it. The lens also closes after **30 seconds without cursor activity**.

## Tabs and New Tab

- Open the overview with **Menu → Tabs**.
- Select a tab card and press Center to open it.
- The round **+** button opens New Tab; an empty New Tab does not occupy a saved tab slot.
- Play/Pause closes the focused ordinary tab in the overview.
- Hold Center on a tab card for Open and Close actions.
- Double Up also closes the focused overview tab; repeated Up presses on a page scroll it.

The native New Tab page shows **Favorites** and recent history across the available screen width. Center opens an entry. **Play/Pause or Hold Center opens the selected entry's options**: Favorite actions or recent-visit actions.

After switching to another tab, the previous tab keeps its webpage in memory for five minutes. Returning before that time keeps the live page; leaving again starts a new five-minute interval. After expiry, the browser releases the page while retaining the tab, navigation list, scroll position and preview. Selecting it reloads the saved page and attempts to restore its scroll position; unsaved page-only state may be lost. The active tab stays loaded. If tvOS suspends the app, overdue inactive pages are released when the app becomes active again.

The overview uses cached previews without loading inactive websites. A tab without a cached preview shows its domain and title; select it to load the page. Previews may be cleared by tvOS without removing saved tabs or history.

The session saves ordinary tabs, the active tab and each tab's Back/Forward list. An empty New Tab is temporary and is not restored as an ordinary page.

If the active webpage's WebKit process terminates while the app is in the foreground, the browser automatically reloads it. It allows two automatic attempts during a burst of crashes, then stops to avoid a reload loop. After 60 seconds without another termination, automatic attempts are available again. You can still use Reload manually. Background tabs are not automatically reloaded.

## Favorites

1. Open the page to save.
2. Choose **Menu → Quick Actions → Add Favorite**.
3. Review the title and address, then save.

On New Tab, select a Favorite and press Play/Pause for editing and deletion options. Favorites are stored locally.

## History

**Menu → Quick Actions → History** lists up to 20 recent addresses. Choose **All History** for the complete list.

### All History

| Action | Control |
| --- | --- |
| Open an entry | Select its row and press Center |
| Select/deselect a row | Play/Pause on the row |
| Open row actions | Hold Center on the row |
| Select every entry | Select All |
| Open one selected entry | Open; exactly one row must be selected |
| Delete selected entries | Delete |
| Clear all visits | Clear All, then confirm |
| Close the list | Done or Back/Menu |

**Clear History** in the main menu offers This Site, All and Cancel. This Site removes visits for the current host and its subdomains; All removes every visit. Favorites stay saved. History is not automatically deleted by age.

## Video

- Use Center on the player's own controls under the pointer.
- Use Play/Pause to pause or resume supported video.
- Use Left/Right in fullscreen to seek supported video by **10 seconds** while the playback panel is hidden.
- A website’s fullscreen button can expand its player. Supported embedded videos use the native fullscreen controls; other website fullscreen content keeps its own controls.
- Use Back/Menu to leave a supported fullscreen mode.

The browser forwards clicks into supported iframe players, including cross-origin frames inside web components. Point at the player's Play, episode selector or fullscreen button and press Center. Whenever the app's own playback panel appears, focus starts on Play/Pause once it is available.

When an accessible video in the main page document exposes a direct HTTP(S) media URL, fullscreen opens it in the same embedded VLC player used for torrents. Pointing at a standard `<video controls>` video in the main document and pressing Center also opens this player. The player starts at the website video's current position, restores the containing page's saved volume and retains mute. Back/Menu returns the final position, volume and mute to the same website video; playback on the page stays paused. After playback finishes, Play/Pause starts again from the beginning; Go to Beginning and seek controls reopen the media at the requested position, including held seeks. Audio and Subtitles use the shared VLC controls at the right edge of the panel, after the transport and volume groups. Previous and Next are unavailable for a single web URL. With **Settings → VLC** off, iframe players keep website playback and its episode lifecycle, with the existing unified fullscreen controls. VLC receives matching cookies from the browser's native cookie store, including HttpOnly cookies, plus the configured User-Agent and the video document's Referer according to its referrer policy. Cookie selection respects host/domain, path, expiry and Secure; anonymous cross-origin videos omit cookies. The context stays with the media during replay. Arbitrary Authorization/Bearer headers set by website JavaScript are not captured. Return to the page if playback fails.

**Automatic web capture:** **Settings → VLC** defaults to ON in both stable and beta. Turn it OFF to keep supported embedded videos in their website players. An existing saved choice is retained. Start the website video in the visible active tab. After at least **0.1 seconds of actual playback**, the app pauses that exact video and opens shared VLC immediately. VLC buffers visibly and starts at the website position. Website fullscreen is not required. Media events arm brief checks; the app stops checking the site while VLC owns playback. Native fullscreen controls, audio and subtitles remain in the shared player.


In the automatic web VLC player, **Video Quality** lists **Best Quality**, **Auto** (default), and **Data Saver**, in that order. For adaptive inputs, Best Quality chooses the highest available advertised bitrate, Auto lets VLC adapt, and Data Saver chooses the lowest bitrate. Changing the mode briefly reopens the input at the current position. The browser remembers the mode for the containing website, including its embedded players, and restores it across launches. This does not change torrent playback or increase the resolution of a single-rendition input.

**Playback Speed** sits next to Video Quality in the web VLC player and is also available for torrents. Choose **0.75×**, **1×**, **1.25×**, **1.5×**, or **2×**. Each new player session starts at 1×; a change applies to the current VLC session without seeking. Some streams may not honor the requested speed.

Use the **Night Mode** moon button in VLC to toggle stronger dynamic range compression, reducing the difference between loud effects and quiet dialogue. Night Mode is off by default; your choice is remembered across episodes and app restarts and applies to both web video and torrents. Changing the setting reopens the input at the current position. Night Mode requests PCM instead of audio passthrough; if VLC cannot configure the compressor, the player reports it as unavailable.

Leaving the app pauses VLC. A temporary disappearance of the player retains its input and position; Back/Menu closes the player and returns control to the website or torrent library.

If the app temporarily cannot open VLC, the website can keep playing and capture retries automatically. If the app already paused the video for the transfer but did not open VLC, it resumes that same source once the page is visible and active again. Neither case requires reloading the page or pressing Play again if the website allows playback to continue. For supported Starlight and PlayerJS HLS.js sources, the browser suspends that video's website downloads while VLC plays. Returning restores the same loader without starting website playback on an ordinary Back. Native WebKit HLS loading is unchanged.

For a recognized Starlight episode, the header follows the episode title in both website and VLC playback. Known Teleportal episodes also update the containing page's title and address without reloading or adding a Back-history entry. Unknown episode addresses are not guessed; other players retain the containing page title.

Direct HTTP(S) video and recognized Starlight/PlayerJS HTTP(S) HLS behind Blob/MSE are supported, bound to the actual video and loader. Recognized PlayerJS instances serve ordinary website controls and optional VLC capture through the same adapter. An already-loaded recognized PlayerJS video can be captured after switching VLC on and pressing Play, without reloading the page. Enabled adblock continues filtering the website; unrelated loaders, unsupported Blob sources and detected DRM are not extracted. The app does not guess a source from the most recent network URL or extract JavaScript authorization headers. Background tabs cannot open VLC or resume hidden website audio.

**Back/Menu** closes VLC and returns its playback position and audio settings to the same live website source. Ordinarily the website stays **paused**. Pressing Play on that source starts the same 0.1-second capture path again. If VLC closes within the **last two seconds**, or reaches its natural end, the app normally places the website video **0.1 seconds before its own end** and plays it. Its real ended event can select the next episode; that new playing source is captured normally. On **Teleportal**, natural VLC completion instead uses the site's own Starlight Next button when available. It does not also play the old episode to its end.

**Next** and **Previous** in the first five seconds close VLC and use the recognized website player's own track action. PlayerJS provides `next` and `prev`; Starlight (used by Teleportal) provides a Next adapter only. Without an adapter for that direction, the app tries a system media command. Only if that command is explicitly unavailable does **Next** try the website video's real end as a last resort. **Previous** after five seconds restarts the current video in VLC. The website owns its playlist and can decline a transition. An ambiguous reply does not trigger a second action, and a changed or detached source is not sought or resumed. Disable **Settings → VLC** to restore ordinary website playback.

At the right edge of the shared VLC panel, **Audio** uses a waveform icon and appears only when there are at least two actual audio tracks. **Subtitles** uses a captions icon and appears when at least one subtitle track is available, including when subtitles are Off. Press Center to open the named track choices. Unavailable choices are hidden and take no space. Video opened through automatic web capture shows an outward-arrows **Keep fullscreen** button that stays visually pressed while enabled. Center toggles it for the current website, including its embedded players. When pressed, it keeps the website's fullscreen state after Next or completion; when unpressed, it exits fullscreen. The default is unpressed for each site. The website can still exit fullscreen itself. An ordinary mid-video Back/Menu restores the page layout regardless. Existing site choices retain their behavior when updating from the former exit-fullscreen toggle.

Known limitation: UAKino can advance and play the next episode, but navigating its player iframe currently resets fullscreen even with **Keep fullscreen ON**.

Expanded fullscreen iframe players also show a native bottom panel styled like the built-in VLC controls, without Audio or Subtitles selectors. It shows elapsed time, duration and progress when the embedded video exposes them. Center activates a focused control; Play/Pause toggles playback, and Back/Menu leaves fullscreen. The cursor is hidden while this fullscreen panel is active. The panel stays visible while playback is paused, including when pausing a video whose panel was hidden. During playback, native button interaction reveals it for five seconds. Press Center to reveal it, and use directions or the touchpad to navigate native focus. Leaving fullscreen restores browser cursor handling.

Outside automatic web capture, the endpoint buttons combine track and position actions. At the left end, Previous opens the previous media when the current position is within the first five seconds (inclusive); later it returns to the beginning. At the right end, Next first seeks two seconds before the known duration and immediately requests the next media. An unavailable seek or track action is skipped independently. For a single direct web video in VLC, the right endpoint only seeks near the end.

The transport row contains Previous/Beginning, Back 10%, Back 10 seconds, Play/Pause, Forward 10 seconds, Forward 10%, and End/Next. Both players share classic vector transport icons with consistent triangle heights and bar thickness. Play/Pause uses a leading bar and right-facing triangle in both playback states. There is no Close button; use Back/Menu to exit. One filled triangle seeks ten seconds; two filled triangles seek 10% of the full video duration, pointing in the seek direction. Percentage buttons are dimmed when duration is unknown. Short Center presses seek by the indicated interval. Holding Center starts repeated jumps after 0.6 seconds. The step stays ten seconds or 10%; over the next five seconds the repeat interval decreases linearly from 0.8 to 0.3 seconds. Release stops repetition and resets acceleration.

Commands use the site's Media Session handlers when registered, or the embedded HTML video for playback and seeking. Previous and Next remain active and attempt the system Now Playing Previous Track or Next Track command, allowing WebKit to route it to the active media session. If the system command API is unavailable, the browser tries registered Media Session handlers on the embedding page and in the fullscreen iframe chain. It does not send synthetic media keyboard events. A successful command submission alone does not confirm that the website switched episodes. Unsupported playback or seek actions are dimmed.

A speaker button toggles mute in both players and shows a crossed-out speaker when muted. In iframe controls it changes the embedded video’s muted state and is disabled when no HTML video is available; in VLC it toggles audio mute. Muting preserves the volume level and playback position. Volume down, Mute and Volume up form a separate group in that order to the right of the main controls, separated by half a button width. The main controls are centered without the audio group. The volume buttons adjust the player’s volume by 10 percentage points, clamped to 0–100%. The panel shows the current volume. Volume changes leave mute unchanged; use Mute to restore sound when muted. In iframe playback these buttons require an accessible HTML video. They control the player’s audio level, independently of the TV or speaker’s hardware volume. The browser remembers the level for the page’s domain and restores it when entering another fullscreen iframe session or opening a new video or episode. Embedded player domains use the containing page’s preference; different page hosts keep separate levels. The preference persists across launches and does not change mute.


Web media can start without a fresh website gesture, including automatic episode transitions after near-end seeking. A website can still choose its own mute and volume behavior. Availability depends on the player, stream format and website. A pure canvas player without accessible video does not have guaranteed seeking support. DRM and unsupported formats may prevent playback.


Web playback headers prefer the active episode title from a recognized player, then the title reported by Media Session or the video element in its own frame. The containing page title is the fallback. Torrent headers show the file name. The shared VLC player shows a monochrome cone icon beside the title. If a captured stream ends before decoding any audio or video, VLC keeps a startup failure visible; press Back and try Play again on the website. It does not treat that failure as a completed episode. The header follows control visibility. Two quick Center clicks on website content deliver a double click to supported players, including nested frames. Native playback buttons retain their usual Center actions and Back/Menu exit. Player track commands use registered Media Session handlers, a recognized player-control fallback, or the system route when JavaScript routing is unavailable. Near-end plus Next can interact with a site's own auto-advance; actual episode behavior depends on the site.

While the native playback panel is hidden, Left/Right seek backward/forward ten seconds per completed press in VLC and fullscreen iframe playback. Hold Left/Right for the same accelerating repeats as a focused seek button. These shortcuts keep the panel hidden so successive presses keep seeking. Show the panel with Center to navigate its buttons using directions. Hold Center on a focused seek button for accelerating repeated seeks.

For recognized Starlight playback, the header follows the active video's own title after internal episode changes. Previous can resolve the preceding video from a supported host's published season catalog (currently Teleportal) rather than the unavailable previous-source endpoint. For Teleportal episodes found by hash in the published season catalog, internal Starlight episode changes update the current tab address without reloading the player or adding a Back-history entry. Normal reload and tab restoration can therefore reopen that episode’s page. This does not save playback position or automatically reopen fullscreen. If the active source has no published page in the catalog, the address stays unchanged. Other embedded players retain their existing navigation behavior.

## Torrents

Select a magnet or `.torrent` link on a website to open **Torrents** immediately. The library focuses the imported torrent in the overall list; press Center to open its files. Its row shows selected and total size, transfer rates, peer counts, and focusable Download All, Priority Up, and Priority Down icons beside the focused row. Play/Pause on a torrent row also starts all its files. Hold Center for Pause/Resume, Reset Torrent, and Remove Torrent. Priority order is saved across launches.

New torrents start with files skipped. Center opens a folder, and Back returns to its parent; Play/Pause on a folder selects every file inside it for download. The download icon to the right of a focused file or folder selects it without starting playback. Hold Center on a folder for **Download Folder** or **Skip Folder**. Center or Play/Pause on a focused playable file starts **Play Now (Priority)**. Hold Center on a file for Play Now and Download/Skip actions, or on a torrent for Open Files and Pause/Resume. The player offers MP4, M4V, MOV, MP3, M4A, MKV and AVI files. If libtorrent is checking an existing file, playback waits for that check; otherwise it starts as verified pieces arrive. The status header shows **Buffering · Complete: XX%** or **Streaming · Complete: XX%** while visible, and the header hides with the controls after inactivity during playback. The format and codec still need to be supported by the embedded player and Apple TV hardware. The bottom panel has progress and one row of round playback controls with compact Audio and Subtitles icons. Previous and Next are at the ends of the transport group; volume controls follow, with Audio and Subtitles at the right edge of the panel. Play/Pause uses the combined filled triangle-and-bars transport icon; exit with Back/Menu instead of a Close button. Focus the Audio or Subtitles icon and press Center to choose an available track or Off; Audio appears after VLC discovers multiple actual audio tracks, and Subtitles appears when a subtitle track is available. Press Center to show the controls again; touchpad direction gestures do not seek while the controls are hidden. A short Center press on a seek button jumps ten seconds for one filled triangle or 10% of the full duration for two, in the indicated direction. Percentage buttons are dimmed when duration is unknown. Holding Center starts repeated jumps after 0.6 seconds; the repeat interval decreases linearly from 0.8 to 0.3 seconds over the next five seconds, with the step unchanged. Release stops repetition and resets acceleration. This hold action does not open the player's context menu. Restarting through the left endpoint clears the saved resume position. Within the first five seconds Previous opens the previous playable file; later it restarts the current file. Play/Pause toggles playback, Back/Menu returns to the library, and playback pauses when the app becomes inactive. VLC saves a position for each torrent file and resumes there on the next opening; a finished file starts from the beginning next time.

All new torrents wait for manual file selection or Download All. Playing a file enables that file; use its right-hand download icon or Hold Center → **Download File** to transfer one file without opening the player.

From a torrent's file list, choose **Skip Download** to stop requesting that file, or use **Pause/Resume** to control the torrent. Skipping a completed file does not erase its downloaded bytes; libtorrent 1.2 has no safe individual-file removal action in this app. In the overall list, Hold Center and choose **Reset Torrent** to delete its downloaded files, retain its `.torrent` or magnet source, and restore the entry with all files skipped. **Remove Torrent** deletes its entry and cached files. Both actions also clear that torrent's playback positions. The hint beside the action shortcuts shows the total torrent cache size, which includes listed torrents. **Reset All** applies Reset Torrent to every listed torrent: it removes downloaded files and playback positions, retains sources, and re-adds entries with all files skipped. **Delete All**, beside Reset All, removes every listed torrent and its cached files and playback positions. Both actions require confirmation. This action does not touch browser history or website data. Torrent payloads and metadata are in tvOS's purgeable cache, so the system may remove them when space is needed. **Settings → Keep Alive** is experimental and does not guarantee background downloading.

### Background downloads

Torrent transfers continue while the app is active, including when Torrents is closed and you browse websites. Experimental **Settings → Keep Alive** can let a manually started torrent continue downloading after you leave the browser. tvOS may still suspend or interrupt the browser, so this does not guarantee every transfer will finish. The app can also request system-managed Background App Refresh and Background Processing time for manually started, incomplete torrents; tvOS decides whether and when to grant it. Keep the app open for a download that must continue without interruption.

**Menu → Tools → Debug** controls temporary diagnostic events. Hold Center to
open its options and the independent **Live Diagnostics** switch. There are no
built-in background probes or saved-log reports. See [Diagnostic logging](#diagnostic-logging).

### Episode, season and playback position

The website saves this state, for example through cookies or localStorage. Tabs share a persistent WebKit data store so the website can read its data after another launch.

There is no separate backup of player state. If the website does not save the episode selection or its data is deleted, the browser cannot reconstruct it. Page scroll restoration also depends on content loading; a reported case of failed scroll restoration remains unresolved.

## Local storage and recovery

The browser automatically saves history, Favorites and tab sessions in a local database and refreshes its compressed backup. At startup, it attempts recovery from a valid copy if the main database is missing, empty or damaged. No backup toggle is required.

- The backup includes visits, Favorites and tab navigation.
- Cookies, localStorage and player data are not included.
- Explicit history deletion updates the backup so deleted entries should not return during recovery.
- The copy is stored in application preferences on the Apple TV.
- Removing the application also removes the local copy.
- The main database and website data store use Caches. The system can clear these files; the database backup protects history, not website data.
- If a compressed snapshot exceeds the available preferences budget, a new backup is not written. History is not automatically trimmed to make it fit.

## Clearing data

| Command | Result |
| --- | --- |
| Clear Cache | Choose This Site, All or Cancel; clear resource caches, reset saved player volume, zoom, fullscreen and User Agent preferences, remove tab previews, and reload the current page |
| Clear Cookies | Choose This Site, All or Cancel; remove cookies in the selected scope and reload; this may sign you out |
| Clear History | Choose This Site, All or Cancel; delete visits in the selected scope while keeping Favorites |

This Site uses the current page host and its subdomains for history, browser preferences and previews. Cookies include matching parent-domain cookies shared with the current host. WebKit groups resource caches by its website domain, so cache removal can also include sibling subdomains. Unrelated embedded-player domains are not included. All applies to every site. This Site is disabled on New Tab or pages without an HTTP(S) host. Cancel changes nothing.

Clear Cache resets the saved page zoom and player volume to 100%, Keep fullscreen to OFF and the User Agent to macOS Safari; tab previews can be generated again as pages are used. It preserves cookies, history, Favorites, open tabs and global browser settings. Clear Cookies preserves localStorage, IndexedDB and the browser’s per-site preferences. Clear History preserves website data and browser preferences. None of these actions removes torrent downloads.

## Diagnostic logging

Press Center on **Menu → Tools → Debug** to toggle Debug using its green ON /
gray OFF badge. The choice survives relaunch and defaults ON. Hold Center to
open the existing options panel with **Debug** and **Live Diagnostics** toggles.
Live Diagnostics defaults OFF. Both must be ON to send temporary diagnostic
events to a paired computer on the local network. Pairing and recording steps
are in the [Live Diagnostics guide](agent/LIVE_DIAGNOSTICS.md).

The app does not routinely log website storage, playback, torrents or remote
input. It has no background diagnostic probe, saved-log report or website log
file writer. Enabling diagnostics alone does not produce events; instrumentation
can be added for a specific investigation and removed afterward. Turning either
switch OFF disconnects the stream and clears queued events. Old diagnostic files
from earlier versions are not automatically deleted.

In a Debug build with Debug ON, Safari on a connected Mac can inspect the
browser's pages through **Develop → Apple TV → page**. Turning Debug off disables
inspection of open web views. Release builds do not enable this inspector. The
app has no diagnostic command server; its loopback server serves torrent media.

## Troubleshooting

- **A website does not open:** check the address, reload, and try a different User Agent profile or disabling Ad Block.
- **Video does not play:** try page playback and fullscreen; format or DRM limitations may apply.
- **Episode selection resets:** record the website, episode and restart method. Avoid clearing data before diagnosis; enable a diagnostic capture when instrumentation for that issue is available.
- **History is missing:** recovery runs when the database opens; success depends on a valid local copy being available.

See the [README](../README.md) for an overview. Project plans and development history live in `docs/agent/`.

### Playback diagnostic privacy

Temporary diagnostic events use sanitized facts and are sent only to the paired
receiver when both switches are ON. Review private captures before sharing any
excerpt publicly.
