# tvOSofaBrowse

**Your web browser and VLC-powered media player, together on Apple TV.**

Found something you want to watch? Hit Play, lean back and enjoy. Use your Siri Remote as a mouse to browse, then as a video remote to pause, skip ahead or jump to the next episode. It all happens in one app.

Supported web videos automatically open in a fullscreen VLC player. It’s the same player you get when watching movies from your torrent library. You can turn automatic VLC playback off in the browser menu.

![Fullscreen VLC player with seek bar and transport controls](assets/readme/fullscreen-player.png)

*Big Buck Bunny trailer — © 2008, Blender Foundation / [bigbuckbunny.org](https://peach.blender.org/about/), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).*

[Download the latest release](https://github.com/just-better-code/tvOSofaBrowse/releases/latest) · [Installation guide](#installation)

## Made for watching

Skip a recap, go back to a line you missed or jump ahead. Tap Left/Right in fullscreen for a ten-second seek with the controls hidden. Hold either direction to move through the video faster. Want more control? Press Center for the timeline, transport controls and 10% jumps.

- **Keep the episodes coming.** Use Previous and Next on supported web players, with automatic continuation when the website advances to the next episode.
- **Watch at your own pace.** Adjust playback speed and choose the quality of supported adaptive streams.
- **Make it sound right.** Turn on Night Mode to tame loud effects and hear dialogue more clearly. Pick the audio track or subtitles you want, when the source offers them.

Web and torrent video share the fullscreen controls. Press Back/Menu to return to the website or library. Episode switching, tracks, quality and media compatibility depend on the source. Web playback position across visits depends on the website.

## The web feels at home on your TV

![Browser menu with zoom, video and language settings over a Teleportal page](assets/readme/browser-menu.png)

Press Back/Menu and everything you need slides into view over the page — the address, tabs, zoom, favorites, history, torrents and settings. Browse with the touchpad, click with Center and scroll with Up/Down. Hold a direction to scroll faster or hold Center for a closer look with the magnifier.

![In-app guide to Siri Remote gestures and shortcuts](assets/readme/user-guide.png)

Enter a web address or search for something to watch. Google suggestions appear as you type, using your preferred website language.

![Native search keyboard with vertical Ukrainian Google suggestions](assets/readme/address-search.png)

### Read from the other side of the room

![Wikimedia Commons enlarged to 150% using the browser zoom controls](assets/readme/page-zoom.png)

Tiny text on a big screen? Zoom in. Scale the whole page from 50% to 200% in 10% steps. Every site remembers its own zoom level, so once you find a comfortable size, you can get straight back to reading when you visit again.

### Keep your tabs handy

![Tab overview showing NASA, Yosemite and Wikimedia Commons](assets/readme/tabs-overview.png)

*Wikimedia Commons chital photo by [Giles Laurent](https://commons.wikimedia.org/wiki/File:004_Chital_in_Keoladeo_National_Park_Photo_by_Giles_Laurent.jpg), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).*

Find an open page at a glance with visual tab cards. Leave a few sites open for the next time you sit down. After five minutes away from a tab, the browser releases its webpage from memory while keeping its preview and navigation history. Reopen it to reload the page and return to your browsing session.

### Get back to the things you love

Save a favorite straight from the menu. Open a new tab and your favorite sites and recent visits are right there, ready to go.

![Save a public website as a named favorite](assets/readme/add-favorite.png)

Can't remember where you found that video yesterday? Dig through your saved history, open a page or mark and remove several visits at once. History stays in a local database across launches.

![Full browsing history with public website visits and selection actions](assets/readme/history.png)

### Less clutter, more watching

![Ad Block settings with per-site controls, enabled filter lists and update action](assets/readme/adblock-settings.png)

tvOSofaBrowse brings uBlock Origin engines and AdGuard filter lists together right on your Apple TV. Filter preparation runs in parallel, compiled rules are cached, and online lists check for updates automatically. You can turn blocking off for an individual website whenever you need to. Ads baked into a video stream may still appear.

### Your own torrent cinema

![Torrent library with completed video and Resume transfer button](assets/readme/torrent-library.png)

Open a magnet or `.torrent` link, pick the files you want and press Play. VLC can start watching as verified pieces arrive. Come back later and the player remembers where you left off.

Downloads can continue while you explore the web, and you can pause or resume transfers whenever you like. With experimental Keep Alive, torrents can also continue downloading when the app is in the background, subject to tvOS limits.

Want to explore every gesture and shortcut? Open **Menu → Tools → User Guide** on the TV or read the [full User Guide](docs/USER_GUIDE.md).

## Installation

You’ll need a touch-enabled Siri Remote and an Apple Account (a free account works). Use a dedicated account for signing, and keep your computer and Apple TV on the same network for wireless installation.

<details>
<summary>Install with atvloadly (Mac, Windows or Linux)</summary>

1. Install [atvloadly](https://github.com/bitxeno/atvloadly#installation), select your TV and choose **Start Pairing**. On the TV, open **Settings → Remotes and Devices → Remote App and Devices** to make it discoverable. Enter the PIN, then sign in under **Accounts → Add Account**.
2. Select your TV, choose **Source → GitHub**, enter `just-better-code/tvOSofaBrowse` and click **Fetch**. Select the latest stable unsigned IPA.
3. Choose your account under **Apple ID or Certificate** and click **Install**. Open tvOSofaBrowse from the Apple TV Home Screen.

You can also download the IPA from the [Latest Release](https://github.com/just-better-code/tvOSofaBrowse/releases/latest) and select it manually using **IPA file** in atvloadly.

Using Linux or a home server? The [Docker setup and renewal guide](docs/DEPLOYMENT.md) covers the full atvloadly setup for tvOS 17.4+.

</details>

<details>
<summary>Install with Sideloadly</summary>

1. Install [Sideloadly](https://sideloadly.io/) and download the unsigned IPA from the [Latest Release](https://github.com/just-better-code/tvOSofaBrowse/releases/latest).
2. Drop the IPA into Sideloadly, select your Apple TV and enter your Apple Account.
3. Start the installation and follow the sign-in prompts. Once installed, open the app on your TV.

Use a Mac for wireless Apple TV pairing. Windows requires a USB-equipped Apple TV. See the [Sideloadly FAQ](https://sideloadly.io/faq) for pairing and setup. Sideloadly documents tvOS support; installation of tvOSofaBrowse with it is still unverified.

</details>

<details>
<summary>Updating and renewing your signature</summary>

Keep the same account and bundle identifier for updates. Check signing expiry in the browser menu and renew your signature before it expires. See the [full installation and renewal guide](docs/DEPLOYMENT.md).

</details>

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

These scripts fetch and verify the pinned libtorrent, Boost and TVVLCKit binaries in `.deps/`. Run them before building, or again if a dependency is missing.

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

If Xcode reports a missing libtorrent or TVVLCKit binary, rerun both bootstrap scripts and confirm `.deps/` contains their `.xcframework` directories. If signing fails, check the team and bundle identifier in `Signing.local.xcconfig` and Xcode's automatic signing status.

</details>

## Development and compatibility

<details>
<summary>Build and publish a release (including from Linux)</summary>

The [build workflow](.github/workflows/build.yml) builds the Apple TV IPA and publishes a stable GitHub Release when a new app version reaches the default branch. You can also build a branch with a manual Actions run or use [PR verification builds](docs/DEPLOYMENT.md#pr-verification-builds) to get artifacts.

GitHub Actions uses macOS 15 Intel and Xcode 26.2 to build and verify the unsigned Apple TV Release package. Published releases include the IPA, dependency notices and SHA-256 checksums. You can sign the IPA locally with your own Apple Account.

Apple TV packages are also available in the run's Actions artifacts; CI does not build the Simulator. App artifacts are retained for 14 days and diagnostics for 7 days; release assets persist. A successful run confirms compilation and package checks, not playback, TV installation or automatic renewal.

</details>

<details>
<summary>Compatibility and technical notes</summary>

This personal-use project uses private tvOS and WebKit APIs and is distributed as-is for sideloading outside the App Store. Website player behavior varies. A touch-enabled Siri Remote is required to move the browser pointer. See the [third-party notices and source references](docs/THIRD_PARTY_NOTICES.md) for redistribution information.

Older changelog entries reconstruct development history; separately published releases are listed on GitHub.

[Changelog](CHANGELOG.md) · [Research and development notes](docs/agent/README.md) · [Research sources](docs/agent/RESEARCH_SOURCES.md) · [Build and delivery scripts](scripts/README.md)

</details>

## Credits

Based on [jvanakker's tvOS Browser](https://github.com/jvanakker/tvOSBrowser), which grew out of [Steven Troughton-Smith's original tvOSBrowser sample](https://github.com/steventroughtonsmith/tvOSBrowser). Thank you to the maintainers and upstream contributors for sharing the browser this project started from.

Special thanks to the [VideoLAN team](https://github.com/videolan/vlckit) for VLC and TVVLCKit, and to [Arvid Norberg and the libtorrent contributors](https://github.com/arvidn/libtorrent) for the torrent engine. Thanks also to the [libtorrent-Apple maintainers](https://github.com/danylokos/libtorrent-Apple) for making the library available on Apple platforms.

Thank you to [Raymond Hill (gorhill) and the uBlock Origin contributors](https://github.com/gorhill/uBlock) for the ad-blocking engine, and to the [AdGuard team](https://github.com/AdguardTeam) and filter list maintainers for their work keeping the web cleaner.

> The idea and vision are mine, and AI helped bring them to life through the technical implementation. If AI-assisted software isn’t for you, that’s perfectly fine.
