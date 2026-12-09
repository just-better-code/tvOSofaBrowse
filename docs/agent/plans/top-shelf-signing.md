# Top Shelf signing countdown

The original acceptance criteria and evidence below describe the 2.22.6
implementation. As of 2.22.7, signing status is in the browser menu footer and
Top Shelf selects eight random banners per system content request, independent
of signing expiry. See the development history for the replacement behavior.

## Acceptance criteria

- Focusing the app in the Apple TV Home Screen's top row displays one wide banner with the supplied tvOSofaBrowse artwork.
- The upper-right capsule displays the time remaining on the installed app's provisioning profile, in days, or `<1 DAY` during the final day. Missing/unreadable profile data produces the static logo banner without a fabricated value.
- Refreshing/re-signing the app uses the new embedded profile without a hardcoded seven-day countdown. No account, network, or App Group access is required.
- Both app identities embed a separately identified, automatically signed Top Shelf extension. Unsigned packages remain compatible with the existing CI flow.

## Implementation

1. Use the user-supplied 1940 × 692 artwork for both app identities and add a BETA capsule at the upper left of the test artwork. Adapt it to the static fallback sizes.
2. Add a TVServices inset provider that reads `ExpirationDate` from the containing app's embedded profile, draws a capsule, returns a local image, and requests updated content when the app returns to Home. Use the item's expiry to bound stale countdown display; tvOS controls reload timing.
3. Embed the extension; share signing/version defaults and preserve the separate test bundle identifier. Validate the extension identity in the existing IPA verifier.

## Evidence and remaining work

Apple documents `TVTopShelfContentProvider`, `TVTopShelfInsetContent`, static fallback on nil, and the system-owned refresh API. Its HIG describes 1940 × 692 inset artwork and a 1740 × 560 unfocused area. Personal Team profiles expire seven days after issuance; the actual date is read rather than inferred. atvloadly documents retaining extensions unless removal is requested; actual Apple ID pairing/signing and Top Shelf refresh behavior remain device observations.

- https://developer.apple.com/documentation/tvservices/tvtopshelfcontentprovider
- https://developer.apple.com/documentation/tvservices/tvtopshelfinsetcontent
- https://developer.apple.com/design/human-interface-guidelines/top-shelf
- https://github.com/bitxeno/atvloadly/blob/master/docs/external-certificate.md

After CI package creation, install/re-sign through the user's existing method with extensions retained. Focus the app in the top row; compare the badge with the signing tool's expiry, repeat after a day and after renewal. Check that a missing profile or stripped extension still displays the logo. Linux cannot confirm SpringBoard rendering, extension file access or refresh cadence; no device access is authorized by this task.

Implementation checkpoint (2026-12-06): provider, assets, embedded target,
project-level signing/version defaults, develop identity override and package
verification are present on `feature/top-shelf-signing`. The static artwork was
visually inspected. No build or tests were requested; Xcode is unavailable in
this Linux workspace. Next step: check CI on the user-created PR, then verify
actual signing and Home Screen presentation on the user's installed copy.

Publication checkpoint: PR #26 builds 74.1 and 75.1 successfully verified the
embedded extension. 74.1 was superseded; 75.1 failed the workflow-change guard.
Restore the existing develop workflow and derive the extension plist identity
and artwork from its existing overrides. Confirm the next build's package
verification, release publication and `develop-channel/source.json` revision.

Device observation on 76.1: three dots reported in the Top Shelf background.
Avoid runtime rendering for the Personal Team range; use the bundled Countdown
folder, populated via `python3 scripts/generate-top-shelf-countdown.py` after
artwork changes. Choose by actual remaining days. Return base art when expiry
cannot be determined. Add a display action using the containing app's registered
URL scheme. CI verifies the embedded variant files; actual Home Screen and
expiry rendering require a fresh device observation.

## Apple reference and published-package evidence

After the user reported no background on 77.1, stop speculative changes. Apple's
[official sample](https://developer.apple.com/documentation/tvservices/building-a-full-screen-top-shelf-extension)
uses `com.apple.tv-top-shelf`, a `TVTopShelfContentProvider` subclass, app-embedded
JPEG URLs (even the same image for both scale traits), actions and a content
object. The [inset HIG](https://developer.apple.com/design/human-interface-guidelines/top-shelf)
specifies 1940 × 692 source artwork at 1x and a 1740 × 560 unfocused region;
three to eight images are recommended, not stated as mandatory. Static fallback
wide artwork is 2320 × 720 at 1x. The [brand asset format](https://developer.apple.com/library/archive/documentation/Xcode/Reference/xcode_ref-Asset_Catalog_Format/BrandAssetsType.html)
uses `top-shelf-image` and `top-shelf-image-wide` roles.

Downloaded and inspected the actual unsigned 77.1 release asset. Host Info.plist
contains `TVTopShelfImage` with `TVTopShelfPrimaryImage = Top Shelf Image` and
`TVTopShelfPrimaryImageWide = Top Shelf Image Wide-1`; Assets.car contains those
names and the banner filenames. The nested extension contains the expected
identifier `org.example.tvosofabrowse.test.topshelf`, executable and
`TopShelfProvider` class/method symbols, extension point, beta artwork name,
all sixteen countdown JPEGs, and the two base banners. The unsigned package
therefore contains the expected resources and metadata. This does not establish
registration or execution of the extension after re-signing. Apple's sample has
additional recommended InfoDictionaryVersion metadata; no evidence that its
absence explains the symptom. The user must confirm the app is in the top row,
other apps' Top Shelf works, and whether atvloadly retained and signed the
extension; inspect a sanitized install log and actual device extension/system
log before changing code. No further implementation or push in this stage.

User supplied the atvloadly installation log for the test app. It shows the
extension and its own provisioning profile retained, signing of its executable
and image files, a second nested signing pass preserving existing entitlements,
and successful installation. The extension's effective identifier has the
installed app's effective identifier as its prefix, followed by `.topshelf`.
No extension-signing error was logged. These facts exclude stripping and the
identifier-prefix mismatch but do not establish runtime extension launch.
Next: authorized Apple TV system-log observation while focusing the app icon;
no personal signing values or raw logs belong in the repository.

Authorized physical-TV observation on 77.1 (tvOS 27.2) confirmed the cause:
HeadBoard called the registered Top Shelf extension, but PlugInKit (`pkd`)
reported `failed to init PKBundle ... No such file or directory`, then Code 4
`cannot obtain executable path for plug-in`. A targeted InstallationProxy
lookup confirmed the installed app is 2.23.0 build 77.1, and the failed extension
path points outside the current installed app bundle. The stale registered path,
not JPEG size, rendering memory, or the countdown provider, prevented its launch.
The user authorized read-only diagnostics. No app uninstall, reinstall, restart,
code change or push was performed. Next try a user-authorized system restart,
then repeat focused log observation if needed; preserve app data.

Reusable local skill: `.codex/skills/apple-tv-syslog/SKILL.md` and
`scripts/capture.py` inside that skill directory. Validated the capture route
with the existing atvloadly RemotePairing record (in memory, never exported),
`pymobiledevice3` 11.59.0 userspace RSD, OsTraceService and InstallationProxy.
Ordinary network idevicesyslog returned zero devices. No raw log or personal
identifier is committed.

## Rotation artwork — 2026-12-06

User reports restart restored the background on 77.1. They supply 33 images in
seven theme folders (77.0 MiB). Use Apple-recommended inset rotation of seven
items (one per theme); cycle the selected artwork across countdown days 7–1 so
all 33 appear over the full seven-day cycle, without rendering or loading all
images inside the extension. The no-profile slot has seven unnumbered banners;
longer profiles retain the existing single-image dynamic countdown. The source
PNG files remain in the user's local directory. Regenerate the compressed
1940 × 692 JPEG sets with `python3 scripts/generate-top-shelf-countdown.py
--source-dir PATH_TO_THEMED_IMAGE_FOLDERS`. The manifest records the daily
selection; the build phase packs only the selected identity's files and CI
checks completeness. Local copy check: 57 images / 12.23 MiB stable and
57 / 12.28 MiB beta, no opposite-identity copies. Verify CI publication, then
observe automatic rotation and consistent day/BETA labels on the TV. Restart
if the same stale PlugInKit path recurs; no uninstall required.

User selected 2.22.6 for the completed Top Shelf feature; earlier 2.23.0 beta
labels in the evidence remain unchanged. The next publication uses 2.22.6.

## Random artwork rotation — 2026-12-09

The catalog contains one compressed variant per original and app identity,
under `_Project/TopShelf/Artwork/`. Regenerate it with
`python3 scripts/generate-top-shelf-rotation.py --source-dir PATH_TO_THEMED_IMAGE_FOLDERS`.
The manifest, Xcode input/output lists and IPA verifier follow the catalog.
The extension samples eight distinct image URLs on each public content callback;
tvOS owns caching and automatic scrolling. No focus-trigger workaround or
forced refresh loop. Observe on-device rotation and the relocated signing label
when a build is requested.
