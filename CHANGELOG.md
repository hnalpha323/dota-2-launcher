# Changelog

> Upstream reference at `facfe92`. See the [Intel README](README.md) for this fork’s build and test instructions. Upstream timings refer to Apple Silicon. The Intel app omits the experimental options and self-updates.

## Intel 1.4.0

- Start a read-only temperature monitor automatically when the launcher detects Dota. It stays separate from shader work and closes when that game process exits.
- Show the hottest CPU core and the macOS CPU speed limit in the menu bar. Save one local HTML report and CSV per game session, with comparison segments and fan, battery, Radeon and Thunderbolt readings.
- Open **Show Temperature Reports** in the app menu. **Advanced settings → Temperature reports** controls recording for future sessions. No administrator access or separate installation is needed.

## Intel 1.3.0

- Merge compatible Vulkan shader libraries saved by Dota after an observed game exit. Keep the working cache available while the helper checks the result.
- Keep a verified backup of the previous cache and Dota's input. The app menu offers **Undo Last Vulkan Merge…** and the next check recovers an interrupted install.
- Leave **Close the app after Dota starts** off to enable the post-game check. The game stays closed after a merge.

## 1.2.0 - 2026-12-03

- The build has a second download address for HarfBuzz and Fontconfig (Linux From Scratch's archive, checked by the
  same SHA-256), so freedesktop.org being down no longer stops a release build.
- **Launch settings** in Advanced settings (all off by default): Apple's Metal HUD, skip the intro video, `-prewarm_panorama`,
  the developer console and game threads (Unset or 1 to the Mac's CPU count; 8 measured about 1.5% more average FPS). Only switches the game's libraries have are offered. They are added to the game's command when Steam starts it through the app's
  launch option; a flag already in Steam's own options is not added twice.
- The steps for Steam's launch option are one shorter sheet for KosmicKrisp, the text libraries and the launch
  settings, with **Done, it's set** and **Later**. It is shown once by itself when the app cannot see the launch option
  set.
- The window is wider (640 points), and the Prepare fonts button sits next to its switch.
- KosmicKrisp (experimental): heroes that were partly not drawn (Drow Ranger's arcana set, Broodmother in the main
  menu) are drawn whole: the game passes an invalid alpha swizzle for its BC1 textures, now read as identity. Apple's
  Metal HUD no longer blinks: the driver presents a frame once it sees the frame done instead of waiting for it on the
  GPU; the Steam overlay still opens. Both at the same speed. The KosmicKrisp cache is built again for the new driver.
- KosmicKrisp (experimental): fewer and shorter stutters. The driver now encodes the game's commands when they are
  submitted instead of while the game records them; in the fight replay the worst frame was lower and the 1% and 0.1%
  lows higher in 6 of 6 runs against the driver before (for example worst frame 54 -> 28 ms), the average FPS the same.
  Its cache stays valid; nothing is built again.
- `make install` signs the installed app ad hoc as a whole, as `make dist` does, so `codesign --verify` passes.
- The line above System Info no longer blinks: it is drawn by the window above the sections' scroll area, not as the
  area's clipped top edge.
- The window's top has three status rows, **Game** (the game's build, which used to be a line of its own), **Shader
  Cache** and **Metal Cache**; About is in the app menu only. With KosmicKrisp on, the Shader Cache row shows the
  KosmicKrisp cache and whether the next start uses it.
- A new checkbox, **Close the app after Dota starts** (off by default): the app quits once the game it started is
  running. The check after the game quits then runs at the next opening.
- The app menu has **Check for Updates...** and **Update Automatically** in place of the Updates row of Advanced
  settings; the main window's line about a newer version has Install and What's new links.
- The Dock icon's menu has only Play (Skip and play while work runs).
- Advanced settings: **Remove the shader caches** sits next to **Build the full set**. When the app kept the game's
  own cache file from before its first rebuild, the confirmation offers **Restore the game's file** or **Remove**
  (no file left there; `--clean remove`).
- KosmicKrisp and Text libraries have switches and a status line with a coloured dot (green: the next start uses it;
  orange: on but not in effect; grey: off). The switches are off while work runs.
- KosmicKrisp: **Rebuild shaders** builds its cache too while the switch is on, after the shader work and in the same
  work; the row has no button of its own any more. With nothing due it rebuilds both, the KosmicKrisp cache from
  nothing; with only the KosmicKrisp cache due it builds just that. With "Build the shader caches automatically" on, a
  due KosmicKrisp cache is built by itself too (not again after its own failure until you press Rebuild shaders). The
  window's line says when it is due. The build keeps its own
  run folder and log, so its check no longer fails when the shared log is removed meanwhile. Its bar, and Prepare
  fonts', show one percent that never goes down.
- KosmicKrisp: both drivers fill the same Metal cache macOS keeps for Dota, which drops its oldest entries when full,
  so a KosmicKrisp build or game pushed out MoltenVK's entries. The app now keeps one Metal cache folder per driver and
  puts the right one in place (two renames, under the rebuild lock, safe against a crash) when the switch changes,
  before the shader work and the KosmicKrisp build, and before a start of the game from the app. The Metal Cache row
  says whose folder is in place. `--metal [mvk|kk]` shows or swaps them. Not yet checked with the game.

## 1.1.0 - 2026-12-02

- With the app set as Steam's launch option, a start of the game opened a window of the app that waited for another
  Play (a second window when the app was already open). A copy that Steam starts now starts the game at once; only
  Steam's own Play with shader work due still shows the window, to run or skip that work. That copy also no longer
  puts a second launcher icon in the Dock for as long as the game runs.
- The build tries every address of a source download once before it waits on a server that is down (a dead server
  cost a release build six minutes).
- The sheet with the steps for Steam's launch option now shows the exact text on a line of its own with a **Copy**
  button, so it can be pasted into Steam instead of typed.
- CI keeps the text libraries' source downloads and the ValveResourceFormat CLI between runs, so a download server
  that is down no longer fails a build.
- The app can update itself. **Advanced settings > Updates** shows whether a newer version exists, with **Check now**,
  **Install** (with the new version's number) and **What's new** (the release page). "Check for updates
  automatically" (on by default) asks github.com once a day; nothing about you or the Mac is sent, and with it off the
  app contacts the network only when you press Check now. While a newer version is known, one line in the main window
  says so.
- **Install** asks first, then downloads the release's zip from GitHub, checks its size and SHA-256 against GitHub's
  digest, its contents, signature, bundle identifier and version, puts the new version in place of this one (same
  path, so Steam's launch option keeps working) and opens it. The version before is kept next to the app as a hidden
  `.Dota 2 Launcher.previous.app` until the next update. Never while Dota 2 or other work runs, and never when Steam
  starts the app through its launch option.
- `--update-check` prints this version, the latest release and whether the window could install it.
- On a small display, when the open sections scroll, a thin line now marks the top and bottom edge of the scrolling
  area and the scroll bar stays visible, so it is clear there is more below. With room enough the window is unchanged.

## 1.0.1 - 2026-12-02

- Fixed: on a small display (a 14-inch MacBook) the window grew past the bottom of the screen when Advanced settings
  was opened. The window is now never taller than its screen has room for; the sections scroll inside it, and the
  status rows and the Rebuild and Play buttons stay in view.

## 1.0.0 - 2026-12-01

First public version. Dota 2 Launcher builds complete shader caches for Dota 2 on Apple Silicon from your own game
files, with the game closed, so team fights hitch far less; open it instead of pressing Play in Steam and it checks the
caches, does any work that is due, then asks Steam to start the game.

**What it does**
- Builds both shader caches (MoltenVK's pipeline cache and Apple's Metal cache for Dota) from the installed game files
  alone: no capture or warm-up run, no cache files from anyone else, no game program modified, nothing loaded into the
  game. Everything it needs is inside the app.
- The default build is the first part of the set, the pipelines Steam's Linux pre-cache list says are drawn (about a
  fifth): about 12 minutes on an
  M4 Pro at the default shader quality, about half an hour at the higher one (measured before the build's last
  passes were made to stop early; expected to be shorter now, not measured end to end). The rest is optional: "Build the full set"
  under Advanced settings (about 40 minutes more at the default level).
- Notices a macOS or MoltenVK change and rebuilds (by itself with automatic building on, otherwise on **Rebuild
  shaders**). After a Dota update it first checks what changed and rebuilds only when the update brings new pipelines. **Skip and play** stops a rebuild; it goes on from its last finished step
  next time. Starting Dota 2 while a rebuild runs stops the work at once, with its finished steps kept.
- A failed or refused install keeps the finished steps too, so the next try installs without compiling again. A failure
  on a nearly full disk is retried; if building the rest of the full set fails on shader libraries, the first part
  stays as the finished install.
- A separate set for each of Dota's two shader quality levels (shadows, ambient occlusion, deferred lights or
  high-quality water switch to the higher one). The level you leave is kept and switched back in seconds.
- Repairs a damaged cache file before every start by putting back its kept copy, in about a second.
- **Remove the shader caches** (Advanced settings) puts Dota back to stock.
- **Builds only when you ask, by default.** When the shader caches need building, the window says so and how long it
  takes; **Rebuild shaders** starts it. **Build the shader caches automatically** (a checkbox in the window, off by default)
  starts that work by itself when the app opens or the game quits. Putting back caches the app kept (seconds) always
  runs. It replaces the checkbox "Rebuild shader caches automatically when needed" in the same place, which was on by
  default; a choice made there is kept.
- Shows the work's progress in percent in the window and on the Dock icon, and a notification when long work ends while
  the window is not in front. Optional automatic start; hold Option while opening the app to skip it once.
- Says under the status, before you press Play, when Low Power Mode is on, memory is short, the Mac is hot or the main
  display runs below its top refresh rate, and where to change it; nothing is shown when all is well, and nothing waits on it.

- **Experimental, off by default (in the release zip; from source with `make textlibs`):** Advanced settings > "Text libraries
  (experimental)" loads optimised builds of five of the game's text libraries (HarfBuzz 0.9.35, Fontconfig 2.11.1,
  FreeType 2.5.3, Pango and PangoFT2 1.36.8; the versions the game ships, which Valve compiles without optimisation),
  with byte-identical text. The rebuilt Pango also learns which fonts the game uses and prepares them while the game
  loads, so the two known text hitch frames become ordinary frames (27 -> 13 ms and 29 -> 11 ms). "Prepare fonts"
  fills that list from the game's style files with Dota closed, for the first match.
  With three of the libraries a fight window's 1% low was 42 -> 45 FPS on an M4 Pro (two clean series), average FPS the same
  (FINDINGS 2026-12-01). It is the app's own libraries in the game, untested online, through Steam's launch option
  only, and off by itself when a Dota update changes the game's text libraries.
- The About window links to the third-party software and licences the app carries.
- The two experimental rows say whether Steam's launch option is set (read from Steam's settings, never written), and
  the steps for it are behind a "?" button next to each checkbox.
- **Experimental, off by default (in the release zip; from source with `make kosmickrisp`):** Advanced settings > "KosmicKrisp
  (experimental)" runs Dota 2 on Mesa's KosmicKrisp driver (Vulkan on Metal 4; 17 patches ported from steamac and three of
  the project's own, `patches/kosmickrisp/`) instead of Valve's MoltenVK. It is not faster: 3-4% lower average FPS
  than MoltenVK with the app's caches, the same 1% low, worst frames about 1-1.5 ms longer (one M4 Pro, 2560x1440 with FSR, one fight window; FINDINGS 2026-11-30). Its cache
  (about 290 MB: each shader text is stored once, FINDINGS 2026-11-30, "KosmicKrisp's shader cache with each text
  stored once") is built with Dota closed from the button in that row, and it takes effect only when Steam starts the
  game through the app's launch option. It loads the app's own library into the game in place of Valve's MoltenVK,
  the one exception to "nothing loaded into the game". The Steam overlay (Shift+Tab) opens with it: the driver presents
  through the Metal call the overlay hooks (no measurable cost; FINDINGS 2026-11-30, "The Steam overlay on KosmicKrisp").

**Measured** (one MacBook Pro, M4 Pro, macOS 27.2; Dota build 6988, 1920x1080 fullscreen with FSR at 80% render
scale; timedemos of three team fights, warm, 3 runs each, stock game against the full set)
- Worst frame 93-128 ms -> 26.9-39.4 ms; 1% low 15.8-22.6 -> 38.0-49.1 FPS; hitches per fight 14-24 -> 3-4.
- The default first part was compared with the full set only cold, at first sight: no measurable difference at the
  default shader quality (not compared in warm runs).
- With every higher-quality setting on, cold first sight: 1% low 19-47 FPS with the higher level's set against 3-11
  with the default level's caches (3 cycles, four windows; a fifth window's runs hung at exit).

**Requirements**: an Apple Silicon Mac and Dota 2 installed through Steam. The zip is signed ad hoc, not notarized:
allow it once under System Settings > Privacy & Security > Open Anyway.

**Known limitations / not yet verified**
- Tested on one M4 Pro on macOS 27.2 only; other Macs and a real macOS update are untested.
- Whether the app's helper tools run in a downloaded zip after "Open Anyway" (a self-built app is not affected).
- The first real Dota update (6988 -> 6997) went through the app: nothing shader-related changed, and the check finished
  in 28 s without a rebuild. An update that brings new pipelines has not happened yet; rebuilding only the difference
  stays off until one has been checked.
- "Build the full set" has not been run to its end from the window, and Play with Steam not running has not been
  checked. The optional Steam launch option was checked twice, both with the experimental KosmicKrisp option on (Steam accepts the quoted path with the spaces in the
  app's name; FINDINGS 2026-11-30).
- How Valve's anti-cheat treats a pipeline cache built outside the game is not known. Use at your own risk.
