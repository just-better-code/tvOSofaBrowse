# Top Shelf signing countdown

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
