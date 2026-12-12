# Apple TV safeguards

Use the [public delivery-script guide](../../scripts/README.md) for Mac builds and [atvloadly deployment guide](../DEPLOYMENT.md) for Linux signing and renewal. This runbook records safety requirements; it is not evidence that a device has been inspected or backed up.

## Authorization and identity

- Physical-TV discovery, inspection, backups, installation and launch require current user authorization. Historical records are not authorization.
- Keep the paired device UUID and expected app identity in ignored `scripts/Deployment.local.env`; signing overrides belong in ignored `Signing.local.xcconfig`.
- Preserve the development team and bundle identifier when updating an existing installation. Do not uninstall an app to work around an installation or identity error when its data matters.

## Beta launch failure

Use the local `apple-tv-syslog` skill and the existing native RemotePairing record. A user report of a launch failure on the delivered beta authorizes read-only diagnostics on that paired target. Do not look up another TV or pair again because a service does not respond.

1. Look up the installed beta by its exact bundle identifier and record its version and build. Compare it with the delivered artifact and develop feed only as needed: a direct install can differ from the feed. Stable and beta both use the `Browser` executable name.
2. List recent crash reports first. Pull only the report around the user's launch time, without erasing it. Confirm the bundle identifier, version and build in the report before attributing a `Browser` crash to beta. Check the exception, termination reason and first frames of the triggered thread. A report with a foreground process and a crashing thread establishes that the process started.
3. If there is no matching report, start a bounded system log capture before requesting one Home Screen launch. Correlate the request with process creation or denial, signing/AMFI, `dyld`, or a later crash. For a pairing transport failure, try another route only if conditions have changed or a known, authorized host can replace the failed Bonjour discovery. Do not reinstall, re-sign, restart, or ask the user to repeat attempts based on an empty capture.
4. Keep raw evidence under ignored `.data/` with owner-only permissions. Record only the build, relevant findings and verification limits in development history. A signed local artifact, successful install, or DVT PID alone does not demonstrate a successful Home Screen launch.

For a UIKit trap in `UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption`, compare `DTSDKName`, the Mach-O `LC_BUILD_VERSION` SDK, and the scene manifest. On tvOS 27, binaries built with the tvOS 27 SDK require the scene lifecycle; the same app version built with the 26.2 SDK can still launch. An unversioned `-sdk appletvos` selects the local toolchain's installed SDK. See [Apple TN3187](https://developer.apple.com/documentation/technotes/tn3187-migrating-to-the-uikit-scene-based-life-cycle).

## Before storage paths, migrations or retention change

1. Obtain authorization for device work and identify the intended app and device through the authorized delivery workflow.
2. Export a complete copy of the existing app's data container using the installed Xcode tooling or another explicitly authorized container-backup method. Store it under ignored `.data/` or another private location.
3. Confirm that the export completed and includes the relevant history/session databases, their SQLite WAL/SHM companions where present, and preferences. A copy of one database without its live sidecars is not proof of a complete backup.
4. Retain an untouched original backup. Inspect only a private working copy and record sanitized evidence that it is readable and covers the state being changed. Do not publish the database, browsing records or account state.
5. Perform the change only after these prerequisites are met. Without device permission or a usable backup workflow, leave dependent migration work pending; do not infer the live container's state from source code or a Simulator.

Ordinary launches must preserve browsing history and tabs. History is cleared only by an explicit user action, not by automatic age-based retention.

## Xcode service visibility

If a paired TV is visible to Xcode but a sandboxed authorized build cannot see it, treat that as a tool/service-access problem before changing signing, team, bundle identifier or device settings. An authorized build may need the normal shell escalation to use Xcode services outside the sandbox. Inspect the failure once; if access remains unavailable, stop and report the constraint rather than repeatedly resetting services or re-pairing.

## Verification and private evidence

Report build, install and launch separately. They do not establish that a player, remote control or automatic profile renewal works. Keep device IDs, full logs, copied containers, signed stream URLs and personal screenshots private. Publish only sanitized observations and safe numeric torrent events.
