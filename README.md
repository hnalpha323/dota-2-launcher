<p align="center">
  <img src="docs/images/launcher-icon-Default.png" width="88" height="88" alt="">
</p>
<h1 align="center">Dota 2 Launcher Intel</h1>
<p align="center">
  Prepare shaders before you play to reduce team-fight stutter on the <strong>Radeon Pro 5500M</strong>.
</p>
<p align="center">
  <strong>Intel Mac port by <a href="https://github.com/hnalpha323">Muhammad Hamza Noor</a></strong><br>
  Original <a href="https://github.com/vprodan/dota-2-launcher">Dota 2 Launcher</a> by <a href="https://github.com/vprodan">Vadym Prodan (vprodan)</a> and contributors
</p>
<p align="center">
  <a href="https://github.com/hnalpha323/dota-2-launcher/releases/download/intel-v1.4.0/Dota2LauncherIntel-1.4.0.zip"><img src="docs/images/download-intel.svg" width="326" height="50" alt="Download Dota 2 Launcher 1.4.0 for Intel Mac (ZIP)"></a><br>
  <a href="https://github.com/hnalpha323/dota-2-launcher/releases/tag/intel-v1.4.0">Version 1.4.0</a> · 71.5 MiB · <a href="https://github.com/hnalpha323/dota-2-launcher/releases/download/intel-v1.4.0/Dota2LauncherIntel-1.4.0.zip.sha256">SHA-256</a>
</p>
<p align="center">
  <a href="#install">Install</a> ·
  <a href="#first-launch">First launch</a> ·
  <a href="#everyday-use">Everyday use</a> ·
  <a href="#temperature-reports">Temperature reports</a> ·
  <a href="#performance">Performance</a> ·
  <a href="#uninstall">Uninstall</a>
</p>

<p align="center">
  <img src="docs/images/intel-ready.png" width="640" alt="Intel launcher showing Ready, a valid 79.9 MB shader cache and a present Metal cache">
</p>

**Requirements** · Intel Mac with an AMD Radeon Pro 5500M (`1002:7340`), macOS 15 or later, and Dota 2 installed through Steam. The launcher checks for this specific GPU. On Apple Silicon, use [the original project](https://github.com/vprodan/dota-2-launcher).

With Dota closed, the launcher builds the MoltenVK and Metal caches from your game files. **Play** starts Dota through Steam with your existing options. The app never injects code into Dota or replaces its graphics driver.

> [!WARNING]
> **VAC risk is unknown.** Valve has not confirmed how it treats externally generated pipeline caches. Launching directly from Steam still uses the installed caches. Offline tests cannot establish online safety.

## Install

1. [Download Dota2LauncherIntel-1.4.0.zip](https://github.com/hnalpha323/dota-2-launcher/releases/download/intel-v1.4.0/Dota2LauncherIntel-1.4.0.zip). No GitHub account is required.
2. Quit the launcher and Dota. Unzip the download and drag **Dota 2 Launcher Intel.app** into Applications. If upgrading, replace the old app and keep your existing cache.
3. Control-click the app and choose **Open**. The app is signed ad hoc and has no Apple notarization. If blocked, dismiss the warning and use **System Settings → Privacy & Security → Open Anyway** only if you trust the build. [Apple’s instructions](https://support.apple.com/en-us/102445)

<details>
<summary><strong>Verify the download</strong></summary>

Download the [checksum file](https://github.com/hnalpha323/dota-2-launcher/releases/download/intel-v1.4.0/Dota2LauncherIntel-1.4.0.zip.sha256) to the same folder as the ZIP. In Terminal, run the following commands if both files are in Downloads.

```sh
cd ~/Downloads
shasum -a 256 -c Dota2LauncherIntel-1.4.0.zip.sha256
```

Look for `Dota2LauncherIntel-1.4.0.zip: OK`. If the checksum fails, discard the ZIP and download it again from the [release page](https://github.com/hnalpha323/dota-2-launcher/releases/tag/intel-v1.4.0).

</details>

## First launch

1. **Quit Dota**, connect power and keep your usual display connected. Back up both cache folders before rebuilding.
2. **Leave automatic start off for testing.** Click **Rebuild shaders** if a build is due. The first build took about 28 minutes on the tested Intel Mac at shader quality 0.
3. **Wait for Ready.** If the shader cache is valid and the Metal cache is present, you’re done. The full set is optional. **Skip and play** interrupts a build.

Follow the [offline test instructions](docs/offline-testing.md). **Play** does not switch Steam offline or add `-insecure`.

<details>
<summary><strong>Where are the two cache folders?</strong></summary>

For the default Steam library, use Finder’s **Go → Go to Folder** to open the first path. For other libraries, use Steam’s **Browse local files** and locate `game/dota/shadercache`.

```text
~/Library/Application Support/Steam/steamapps/common/dota 2 beta/game/dota/shadercache
```

To open Dota’s Metal cache location, run this in Terminal and copy the `com.apple.metal` folder if present.

```sh
open "$(getconf DARWIN_USER_CACHE_DIR)com.valvesoftware.dota2"
```

Save both folders outside the game and launcher directories.

</details>

<p align="center">
  <img src="docs/images/intel-progress.png" width="640" alt="Preview of shader compilation at 68 percent, with the Skip and play button visible"><br>
  <em>The Intel app in preview mode. Wait for the build to finish before playing.</em>
</p>

## Everyday use

Open Spotlight with <kbd>⌘</kbd> + <kbd>Space</kbd>, type **Dota 2 Launcher Intel** and press <kbd>Return</kbd>. Each fresh launch checks the caches. A read-only check took about half a second on the test Mac, excluding Steam and game startup.

| Setting | What it does |
| --- | --- |
| **Build the shader caches automatically** | Reuses valid caches and starts any work due after updates. |
| **Start Dota 2 automatically** | Opens Dota after the check or a successful build. Enable the first setting too so required builds run before play. |
| **Close the app after Dota starts** | Leave this off for automatic Vulkan merges after play. Closing the launcher skips the merge for that session. |
| **Record temperatures while Dota runs** | On by default under **Advanced settings**. Changes apply to the next session. |

Hold <kbd>Option</kbd> while opening the launcher to skip automatic start once.

### Temperature reports

**Launch Dota as usual through the launcher.** Recording starts when the launcher detects Dota. Quit the game completely to finish the report. Playing several matches without quitting produces one report. Starting from Steam with the launcher closed skips recording unless you configured the launcher as a Steam launch option.

1. **While playing**, the menu bar shows the hottest CPU core and the macOS CPU speed limit. At 100%, macOS reports no speed cap. Click the reading for Radeon, Thunderbolt, battery and fan readings, where available. Choose **Start New Segment** to compare two parts of a session.
2. **After quitting**, open **Dota 2 Launcher Intel → Show Temperature Reports** or **Advanced settings → Temperature reports → Show Reports**. Open the newest **HTML** file for charts or the matching **CSV** for readings taken about every three seconds.
3. **Check the CPU speed limit graph** around the time of a slowdown. The report marks the first of three consecutive readings below 100% and shows the temperatures then. A drop alone cannot identify its cause.

<details>
<summary><strong>See a sample report</strong></summary>

<img src="docs/images/intel-temperature-report.png" width="790" alt="Simulated report showing a first sustained speed limit at 8 minutes 33 seconds, temperature trends and a comparison of two segments">

This example uses simulated readings.

</details>

Reports stay on your Mac in `~/Library/Application Support/Dota2LauncherIntel/Temperature Reports/`. The monitor writes the CSV as you play. If you want to stop early, choose **Finish Report Now** in the temperature menu. The monitor needs no administrator password or separate app and never changes fan speeds. Once recording starts, it can finish even if you close the launcher. Keep the launcher open for shader merges.

### Keep shaders after a match

**Leave the launcher open while you play.** When Dota exits, the launcher saves a copy of the Vulkan file if it changed, puts the known working cache back, then merges compatible entries in a separate process. The first merge can take several minutes. Subsequent checks can be much faster. Dota stays closed when the check finishes.

Only entries Dota wrote to disk can be recovered. A changed file can also contain duplicates or damage. The launcher checks the GPU, game, shader quality and cache format, reloads the result and keeps the working copy if verification fails. The game's index and Apple’s Metal cache are left alone. A normal startup check still repairs changed files using the last verified copy. A rebuild can replace learned entries.

To roll back with Dota closed, choose **Dota 2 Launcher Intel → Undo Last Vulkan Merge…** from the menu bar. Each successful merge that adds data keeps one previous working cache and the game save under `~/Library/Application Support/Dota2LauncherIntel/caches/merge-backup/`. The original pre-launcher backup is separate. Check `launcher.log` for lines beginning with the date and `merge:`.

<details>
<summary><strong>Do I need the full set? What happens after an update?</strong></summary>

**Use the default first part** for normal play. It covers the combinations Dota draws most. **Advanced settings → Build the full set** adds more combinations to a compatible cache at the cost of time and disk space. [Upstream tests on an M4 Pro](docs/shader-cache.md#the-first-tier) found no measurable benefit at first sight with shader quality 0. Only the default set was tested on Intel.

A Dota patch that adds no new pipelines can reuse the cache. New pipelines trigger a rebuild because incremental patching is disabled. A macOS update or shader quality change can also require a rebuild. Clicking **Rebuild shaders** when the app is ready forces a fresh build.

<img src="docs/images/intel-settings.png" width="640" alt="Launcher preview with Advanced settings open, including the temperature switch and Show Reports button">

</details>

<details>
<summary><strong>How do I check the GPU and cache status?</strong></summary>

Look for `AMD Radeon Pro 5500M` in `~/Library/Application Support/Dota2LauncherIntel/launcher.log`. The following Terminal command reports the game build, both caches and any pending work without launching Dota.

```sh
"/Applications/Dota 2 Launcher Intel.app/Contents/MacOS/Dota2Launcher" --info
```

</details>

## Performance

In one replayed team fight on a MacBook Pro with a Radeon Pro 5500M, **median hitches fell from 17 to 2** with the default cache. Each row summarizes three warm runs.

| Test | Cache | Hitches | Worst frame | 1% low | Average FPS |
| --- | --- | ---: | ---: | ---: | ---: |
| Foreground | Original | 17 | 213.19 ms | 11.67 FPS | 52.14 |
| Foreground | Rebuilt | **2** | **44.78 ms** | **25.83 FPS** | 50.18 |
| Alternating | Original | 12 | 200.26 ms | 12.69 FPS | 45.92 |
| Alternating | Rebuilt | **4** | **56.67 ms** | **21.56 FPS** | 47.09 |

Compare rows within each test. macOS limited CPU speed during the foreground rebuilt runs. The alternating runs used four-minute cooldowns and a locked screen. Average FPS varied, and some hitches remained.

<details>
<summary><strong>Test settings and replay instructions</strong></summary>

macOS 15.7.1, Dota build 7045, 1920 × 1200 fullscreen at 60 Hz, 50% render scale, FSR off and shader quality 0. Each run used a fresh game process. A hitch exceeds twice the run’s median frame time. The 1% low uses the nine slowest frames in the 901-frame window.

Follow [offline testing](docs/offline-testing.md) and put replay `9036234584.dem` in `.local/replays/`. The [benchmark](experiments/bench.sh) uses your video settings and the fixed options `-vulkan -high -novid +map_enable_background_maps 0` with temporary offline controls.

```sh
experiments/bench.sh --i-am-offline stock
# Rebuild with Dota closed, then repeat the same replay.
experiments/bench.sh --i-am-offline rebuilt
```

The benchmark scores ticks 97250–98150. Exclude the first run per cache from warm comparisons. See the [upstream measurements](docs/results.md) for the original Apple Silicon tests.

</details>

## Uninstall

Quit Dota. Disable automatic building and automatic start. Choose **Advanced settings → Remove the shader caches → Restore the game's file** when offered. This restores Dota’s saved pipeline cache and removes its Metal cache. For an exact rollback, quit the launcher and restore both folders from your backup.

Save any temperature reports you want to keep. Move **Dota 2 Launcher Intel.app** and `~/Library/Application Support/Dota2LauncherIntel` to the Trash.

## Build from source

Install the macOS Command Line Tools, CMake, Ninja and .NET SDK 11.0.101. Run these commands to create a signed ZIP in `dist/`.

```sh
git clone https://github.com/hnalpha323/dota-2-launcher.git
cd dota-2-launcher
make -C src test
make dist ICON_STYLE=flat
```

The launcher and helpers run natively on Intel. Updates are manual. The build publishes ValveResourceFormat 21.1 for `osx-x64` with .NET startup hooks enabled for shader export. It verifies the source archive and the [CLI and native library hashes](src/vrf-osx-x64.sha256). Cache installation checks the GPU IDs and pipeline UUID.

[Intel port notes](docs/intel.md) · [How the caches work](docs/shader-cache.md) · [Build workflow](.github/workflows/build.yml)

## Credits and license

**Muhammad Hamza Noor** ([@hnalpha323](https://github.com/hnalpha323)) authored the Intel Mac port, including the native launcher, Radeon selection and Intel build workflow.

**Vadym Prodan** ([@vprodan](https://github.com/vprodan)) and the original Dota 2 Launcher contributors created the [upstream launcher](https://github.com/vprodan/dota-2-launcher/tree/facfe92319fd4cfe2e1a022c8d5fcb6f08380031), Invoker rules, engine tables, experiments and documentation.

This is an unofficial community project with no affiliation to Valve. [MIT license](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md)
