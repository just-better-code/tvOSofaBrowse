# tvOSofaBrowse

**A unified web browser and media player for Apple TV.**

Find a video, press Play and watch from your sofa. Move around websites with the Siri Remote like a mouse, navigate the native tvOS menus, and control fullscreen playback with the same remote. Controls adapt to the screen automatically. Skip backward or forward with Left/Right without opening a menu.

Enable **Menu → Settings → VLC** and start playing a supported web video. tvOSofaBrowse automatically captures the stream and opens it in the same fullscreen VLC player used by the torrent library. Supported embedded website players also have a unified fullscreen control panel.

![Fullscreen VLC player with seek bar and transport controls](assets/readme/fullscreen-player.png)

*Big Buck Bunny trailer — © 2008, Blender Foundation / [bigbuckbunny.org](https://peach.blender.org/about/), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).*

## Quick Install

You need an Apple TV (tvOS 17.4 or later for the atvloadly setup), a Siri Remote with a touch surface or touch-enabled clickpad, and a dedicated Apple Account with access to its two-factor authentication codes. A free account is sufficient. Connect your computer and Apple TV to the same local network.

### Prepare atvloadly

1. Install [atvloadly](https://github.com/bitxeno/atvloadly#installation) on macOS or Windows, or follow the [Linux setup guide](docs/DEPLOYMENT.md#1-start-atvloadly) to run it in Docker.
2. On Apple TV, open **Settings → Remotes and Devices → Remote App and Devices**.
3. In atvloadly, select the discovered TV, choose **Start Pairing**, enter the PIN shown on the TV and confirm.
4. Open **Accounts → Add Account**, sign in with your Apple Account and complete 2FA when prompted.

### Install directly from GitHub Releases

1. On atvloadly's home page, select your TV under **Paired Devices**.
2. Choose **Source → GitHub**, enter `just-better-code/tvOSofaBrowse` and click **Fetch**.
3. Leave **Include pre-releases** unchecked and select the Apple TV asset named `tvOSofaBrowse-…-unsigned.ipa` from the latest stable release.
4. Under **Apple ID or Certificate**, choose your Apple Account and click **Install**. Wait for installation to finish, then open tvOSofaBrowse from the Apple TV Home Screen.

### Install an IPA manually

1. Open the [Latest Release](https://github.com/just-better-code/tvOSofaBrowse/releases/latest) and download the `tvOSofaBrowse-…-unsigned.ipa` file from **Assets**.
2. In atvloadly, select your paired TV and choose **IPA file**. Under **Choose IPA**, select the downloaded file.
3. Select your Apple Account and click **Install**, then open the app on Apple TV.

atvloadly signs the unsigned package as part of installation. Keep the same signing account and effective bundle identifier for in-place updates. For source updates, atvloadly offers **Install updates automatically**. For signing renewal, keep atvloadly running and the TV reachable. Verify the installed version and signing expiry in the browser menu after installation and subsequent renewals.

[Latest Release](https://github.com/just-better-code/tvOSofaBrowse/releases/latest) · [Full installation and renewal guide](docs/DEPLOYMENT.md)

## What you can do

### Watch and seek with the remote

- **Seek without a menu.** Press Left/Right in supported fullscreen playback to jump ten seconds while the controls are hidden. Hold either direction for accelerating repeats. Press Center to show the progress bar, ten-second and 10% jumps, and transport controls.
- **Keep watching the next episode.** Previous and Next can invoke supported website series navigation, including automatic continuation when the site advances playback. The same controls move between playable torrent files.
- **Set up the picture and sound.** Choose video quality for supported adaptive web streams, change VLC playback speed, enable Night Mode for quieter effects and clearer dialogue, and choose available audio tracks and subtitles.

Episode navigation, quality choices, audio tracks and subtitles depend on the source. Format, codec and DRM compatibility also vary. Back/Menu returns to the website or torrent library. Web playback position across visits depends on the website.

### Browse comfortably on a TV

![Native browser menu over the NASA website](assets/readme/browser-menu.png)

Everything is within reach of the Siri Remote. Press Back/Menu to open the translucent browser menu over the current page. Navigate back or forward, reload, open tabs, change zoom, save a favorite, visit history, open the torrent library or adjust playback and ad blocking.

- **Point, click and scroll.** Move the pointer with the touchpad and click with Center. Use Up/Down to scroll with accelerating repeats, or hold Center for a magnifier.
- **Navigate naturally.** The native tvOS interface uses the same contextual remote controls throughout browsing, menus, tabs and video playback.

![In-app guide to Siri Remote gestures and shortcuts](assets/readme/user-guide.png)

### Read websites from the sofa

![Wikimedia Commons enlarged to 150% using the browser zoom controls](assets/readme/page-zoom.png)

Read small print from the sofa with page zoom from 50% to 200%. Increase or decrease the scale in 10% steps directly from the menu, with the current percentage visible at a glance. Zoom applies to the page layout and is remembered separately for each domain, so websites keep their preferred scale across visits.

### Switch between websites

![Tab overview showing NASA, Yosemite and Wikimedia Commons](assets/readme/tabs-overview.png)

*Wikimedia Commons chital photo by [Giles Laurent](https://commons.wikimedia.org/wiki/File:004_Chital_in_Keoladeo_National_Park_Photo_by_Giles_Laurent.jpg), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).*

Switch tabs using visual previews. Inactive pages are suspended after five minutes to free memory while retaining their addresses, previews and Back/Forward history. Reopening a suspended tab reloads the page and attempts to restore scrolling. Saved tabs return on launch.

### Find your favorites and history

Save a page from the main menu, then open it directly from the Favorites list on the native New Tab page, alongside recent visits.

![Save a public website as a named favorite](assets/readme/add-favorite.png)

The local history database retains visits across launches. Open the full history view to revisit a page, mark multiple entries and delete selected visits. Manage history, cookies and cached data for the current site or all websites.

![Full browsing history with public website visits and selection actions](assets/readme/history.png)

### Reduce advertising and interruptions

![Ad Block settings with per-site controls, enabled filter lists and update action](assets/readme/adblock-settings.png)

The built-in ad blocker combines uBlock Origin engines with AdGuard filter lists. It prepares filters in parallel, reuses compiled caches across launches, checks enabled online lists for updates automatically and supports individual site exceptions. Ads embedded directly into video streams may remain.

### Stream torrents and revisit your library

![Torrent library with completed video and Resume transfer button](assets/readme/torrent-library.png)

Open a magnet or `.torrent` link to add it to the torrent library. Select individual files or download an entire torrent. Pause and resume transfers from the library. Press Center or Play/Pause on a playable file to start watching as verified pieces arrive, then resume each torrent video from its saved playback position when you reopen it. The library keeps your selected downloads together, and transfers can continue while you browse. Background downloading outside the app is experimental and can be interrupted by tvOS.

See the [User Guide](docs/USER_GUIDE.md) or open **Menu → Tools → User Guide** on Apple TV for the full remote controls and settings.

## Alternative setup and development

For an always-on Linux host, the [Docker deployment guide](docs/DEPLOYMENT.md) covers pairing, account authentication, installation, update tracking and signing renewal.

<details>
<summary>Build and install with Xcode on a Mac</summary>

### 1. Prepare your Mac

Install Xcode with the tvOS SDK and open it once to finish setup. Sign in under **Xcode → Settings → Apple Accounts**; a personal Apple Account can be used for local development. The dependency scripts need `curl`, `unzip`, `tar`, `shasum` and `python3`; no Homebrew package is required by this repository.

Pair the Apple TV before building:

1. Connect the Mac and Apple TV to the same local network with IPv6 enabled.
2. On Apple TV, open **Settings → Remotes and Devices → Remote App and Devices**.
3. In Xcode, open **Device Hub** from **Xcode → Open Developer Tool → Device Hub** (or **Manage Devices** from the destination menu). Choose **+ → Pair Nearby Device → Apple TV**, select your TV and enter the PIN shown on it.
4. Wait until the TV appears as an available run destination. See [Apple's device-pairing instructions](https://developer.apple.com/documentation/xcode/pairing-your-devices-with-your-mac) if pairing does not complete.

Clone the source:

```sh
git clone https://github.com/just-better-code/tvOSofaBrowse.git
cd tvOSofaBrowse
```

### 2. Install media dependencies

From the repository root, run:

```sh
./scripts/bootstrap-torrent-deps.sh
./scripts/bootstrap-vlc-deps.sh
```

The scripts download pinned libtorrent, Boost and TVVLCKit versions, check archive SHA-256 hashes, and place the binaries in the ignored `.deps/` directory. Run them before building the Xcode project. They can be rerun if a dependency is missing; an existing complete installation is skipped.

### 3. Set up local signing

Create your ignored local signing file:

```sh
cp _Project/Browser/Config/Signing.local.xcconfig.example _Project/Browser/Config/Signing.local.xcconfig
```

Edit only that local file: replace `YOUR_TEAM_ID` with the team ID selected in Xcode, and replace `org.example.your.tvosbrowser` with your own unique bundle identifier. Do not put personal signing values in shared project files.

### 4. Build, install and launch

1. Open [`_Project/Browser.xcodeproj`](_Project/Browser.xcodeproj) in Xcode.
2. Select the shared **Browser** scheme and your paired Apple TV as the destination.
3. Press **Run** (`⌘R`). Xcode builds, signs, installs and launches the app. Use a touchpad-equipped remote to control it.

If Xcode reports a missing libtorrent or TVVLCKit binary, rerun both bootstrap scripts and confirm `.deps/` contains their `.xcframework` directories. If signing fails, check the team and bundle identifier in `Signing.local.xcconfig` and Xcode's automatic signing status. The app is intended for personal sideloading outside the App Store. [Unsigned release packages](https://github.com/just-better-code/tvOSofaBrowse/releases/latest) provide an alternative to building locally.

</details>

<details>
<summary>Build and publish a release (including from Linux)</summary>

The [build workflow](.github/workflows/build.yml) automatically publishes a stable GitHub Release with the verified Apple TV IPA when a new app version reaches the default branch. Manual Actions builds and [PR verification builds](docs/DEPLOYMENT.md#pr-verification-builds) produce artifacts without publishing a release.

Compilation runs on GitHub-hosted macOS 15 Intel with Xcode 26.2. The workflow builds **Apple TV Release** without an Apple Account or signing secrets, verifies the IPA, and attaches the unsigned IPA, dependency notices and SHA-256 checksums to the published release after the device build and package checks pass. While the build is running, the release does not yet have an installable package.

Apple TV packages are also available in the run's Actions artifacts; CI does not build the Simulator. App artifacts are retained for 14 days and diagnostics for 7 days; release assets persist. A successful run confirms compilation and package checks, not playback, TV installation or automatic renewal.

</details>

## Compatibility and credits

This personal-use project uses private tvOS and WebKit APIs and is distributed as-is for sideloading outside the App Store. Website player behavior varies. A touch-enabled Siri Remote is required to move the browser pointer. See the [third-party notices and source references](docs/THIRD_PARTY_NOTICES.md) for redistribution information.

Based on [jvanakker's tvOS Browser](https://github.com/jvanakker/tvOSBrowser), which grew out of [Steven Troughton-Smith's original tvOSBrowser sample](https://github.com/steventroughtonsmith/tvOSBrowser). Thank you to the maintainers and upstream contributors for sharing the browser this project started from.

Older changelog entries reconstruct development history; separately published releases are listed on GitHub.

[Changelog](CHANGELOG.md) · [Research and development notes](docs/agent/README.md) · [Research sources](docs/agent/RESEARCH_SOURCES.md) · [Build and delivery scripts](scripts/README.md)
