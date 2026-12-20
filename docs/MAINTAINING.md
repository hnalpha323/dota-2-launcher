# Maintaining Dota 2 Launcher

> Upstream reference at `facfe92`. See the [Intel README](../README.md) for this fork’s build and test instructions. Upstream timings refer to Apple Silicon. The Intel app omits the experimental options and self-updates.

What a maintainer needs to keep this working as Dota 2, macOS and MoltenVK change. Usage is in
`../README.md`; evidence is in `FINDINGS.md`. Open work is at the end of this file ("Open items"; what not to
re-propose is under "Settled, parked and rejected"). Ideas that need our own code in the game are kept privately and are
not part of this repository ("What counts as safe").

## How the pieces fit

```
Dota 2 Launcher.app                built by `make` as src/bin/Dota2Launcher.app (no spaces, for
                                         make); `make install` and `make dist` give it its real name
  Contents/MacOS/Dota2Launcher            src/launcher/main.swift    window, settings, --info etc.
                                         src/launcher/Core.swift    cache state, rebuild, install
                                         src/launcher/Invoker.swift the rebuild (Invoker): export, derivation,
                                                                    replay, spread passes, resumable steps
  Contents/Helpers/RebuildShaders.app          Fossilize's replay tool under Dota's bundle identifier (rebuild)
  Contents/Helpers/cachetool             src/cachetool.c      does a cache blob match this GPU / MoltenVK?
  Contents/Helpers/fozsynth              src/fozsynth.cpp + src/invoker.cpp  derives every pipeline (derive),
                                                              hash lists for the spread passes (whitelist);
                                                              `learn` (maintainers) makes the engine table
  Contents/Resources/invoker-engine.txt  src/invoker-engine.txt  the built-in engine table
  Contents/Resources/VcsExport.dll       src/VcsExport.cs     reads the game's shaders, materials, models
                                                              and particle effects (a startup hook for the VRF CLI)
  Contents/Helpers/vrf/                  vendor/vrf (fetched)  the ValveResourceFormat CLI 21.1 (MIT) with its
                                                              native libraries (licence and notices: Resources/licenses)
  (not in the app) src/capture-hook/fozcapture.cpp, src/fozmodules.cpp: answer-key captures and their
                                         shader lists, for the experiments and `fozsynth learn`
  Contents/Resources/AppIcon.icns, Assets.car   src/launcher/icon.swift + icon.json (drawn and
                                         compiled at build time; `make -C src readme-icons`
                                         refreshes the previews in docs/images/)
```

At start the launcher finds the game (`Core.swift`, `findGame`: Steam's `libraryfolders.vdf`, then
`appmanifest_570.acf` and its `installdir`), reads the state (`readState`) and rebuilds (the way called Invoker in `ways.md`) if a trigger fires
(the stamp: macOS build, MoltenVK hash, game build, the export's manifest, the engine table, shader quality
and the rules' version) and "Build the shader caches automatically" is on. That setting (the main window's checkbox above
"Start Dota 2 automatically", `autoBuild` in `main.swift`, tooltip `autoBuildTip`; UserDefaults key `autoRebuild`, the
key of the checkbox "Rebuild shader caches automatically when needed" it replaced in the same place) is off by default since 2026-11-29 (owner's decision: "disabling auto building and rebuilding
when app first open, add option for that, default is disabled"). Off, a first build, a rebuild, the rest of a
wanted full set and the update check never start by themselves (at the app's start, at the check after the game quits,
with `--quiet`); the window says what is due (the Shader Cache row, the small line's estimate) and Rebuild shaders
runs exactly that due work (`rebuildRequest`: an update check stays an update check; with nothing
due it rebuilds from scratch). The two put-backs (the kept cache file, the caches kept for the other shader quality
level; seconds) always run. The decision is `dueWorkStartsNow` in `Help.swift`, tested. With the setting off and work
due, the automatic start still starts the game (the work was not run, so it did not fail), `--quiet` asks Steam to
start the game with the caches as they are and quits, and the launch option starts the command Steam passed as before
(since 1.1.0 at once and without a window when nothing is due or another copy of the app is open, which is the copy
that asked Steam: `launchOptionStartsAtOnce`; the hand-over happens in `main.swift` before `NSApplication` exists (`becomeGame`; another copy is found with `pgrep`,
not AppKit), because a process that has registered as an app keeps that registration across `execv` and would sit in
the Dock under the launcher's name for the whole game; a copy that does need its window, and one started with
`--quiet`, starts without a Dock icon (activation policy accessory) until the window is built; with work due and no copy open its window is shown and waits for Play or
the automatic start). Then it starts the
game: opened on its own it asks Steam (`open steam://rungameid/570`) and stays open (since 2026-11-27; before, it
quit at once, or after watching the game's first start); while the game runs Play is off, and when the game quits the
app runs its check again (`startWork(autoStartAfter: false)`: due work as at the app's start, never a second automatic
start). With `--quiet` it still quits after asking Steam. Started as a Steam launch option it `execv`s the command
Steam passed, so Steam keeps tracking the game process (the window cannot stay there: the process becomes the game).
When Dota appears while work runs, the work stops at once, so that Dota does not compete with a replay for Apple's
cache (`gameStopsWork`, `stopWorkForGame`): an interruption, not a failure (no memory, no notification, no Dock badge);
finished steps are kept.
"Start Dota 2 automatically" (off by default) starts at once, with no countdown since 2026-11-27, at the check of the
app's start and at the end of work that succeeded or found nothing due (`autoStartNow` in `Help.swift`). "Close the app
after Dota starts" (off by default, key `quitAfterStart`, `quitAfterStartNow` and `quitAfterStartTip` in `Help.swift`,
since 2026-12-02) quits the app once the game it started is seen running, or at the end of a first-start watch; the
check after the game quits then waits for the next opening. The window's top has three status rows, "Game", "Shader
Cache" and "Metal Cache" (`statusRowLabels`, `gameStatusRow`, `shaderCacheStatusRow`, `metalStatusRow` in `Help.swift`):
the game's build (or "Dota 2 not found", "app incomplete: ..."), the caches of the driver the next start uses (with
KosmicKrisp on: its cache, `kosmicKrispStatusRow`) and Apple's Metal folder (with KosmicKrisp in the app: whose folder
is live and whether the other is kept). About is in the app menu only. The Dock icon's menu (`applicationDockMenu`,
`dockMenuItems`) has only Play ("Skip and play" while work runs, on under the button's conditions, `playItem`; since
2026-12-02, before it also had Rebuild shaders and the Advanced settings actions). The app menu has About, Check for
Updates..., Update Automatically and a greyed line with the last check (`AppUpdateMenu` in `AppUpdate.swift`; "The
app's own updates").

Data lives in `~/Library/Application Support/Dota2Launcher/` (for tests: `--data <dir>`):
`invoker/` (the export of the game files), `caches/original/` (the game's own pair from before the first rebuild),
`caches/previous/`, `caches/stamp.txt`, `caches/blob.sha` and
`caches/installed.blob` (the kept copy), `caches/tier-state.txt` (first tier only or the full set installed, the
tier table's digest, and `rest=wanted` when the full set was asked for), `caches/quality<n>/` (the caches kept for the
other shader quality level, with `metal/` and its tier state), `caches/resume/` (a stopped rebuild's finished steps), `launcher.log`
(the full list: `.claude/CLAUDE.md`, "App data").
Older versions also kept `captures/` and `vrf/` (the ValveResourceFormat CLI, bundled into the app since
2026-11-25); the app no longer reads them. The export and the caches derive from Valve's shaders: never publish them.

## The facts everything rests on

Each has an entry in `FINDINGS.md`. If one stops being true, the piece built on it breaks.

| Fact | What depends on it | How to re-check |
| --- | --- | --- |
| The game obtains its Vulkan functions by name, starting from `vk_icdGetInstanceProcAddr` (it loads MoltenVK directly, no Vulkan loader). | `src/capture-hook/fozcapture.cpp` (answer keys, experiments only) | A capture run's `fozcapture.log` shows "loaded" but no objects: see Troubleshooting. |
| The game reads `game/dota/shadercache/vulkan/shaders.cache.blob` at start and accepts a blob with the right header. | The rebuild | `Dota2Launcher --info`; a logged game run shows "Read MSL from pipeline cache". |
| A blob is valid for one MoltenVK revision + macOS major.minor + GPU family (the cache UUID; read from MoltenVK source). | The rebuild triggers | `cachetool info <blob>` prints the header, `cachetool check <blob>` compares it with this Mac. |
| The game sets LZ4 shader compression in MoltenVK. | `MVK_CONFIG_SHADER_COMPRESSION_ALGORITHM=3` in `runReplay`, `spreadPasses` and `primeGameLibraries` | The capture hook logs the game's `vkSetMoltenVKConfigurationMVK` call (`mvk_config_set`); decode the struct offsets against MoltenVK's `mvk_config.h` (the helper that did it is retired). |
| Apple's Metal cache folder is chosen by bundle identifier (`com.valvesoftware.dota2`). | `Contents/Helpers/RebuildShaders.app` | After a rebuild, files under `$(getconf DARWIN_USER_CACHE_DIR)com.valvesoftware.dota2/com.apple.metal` are fresh. |
| `steam://rungameid/570` makes Steam start Dota (seen working once, with Steam already running). | The standalone start | `launcher.log` shows "launch: open steam://..."; the game should appear. |
| Steam keeps its library folders in `steamapps/libraryfolders.vdf` and each install in `appmanifest_<id>.acf` (`installdir`). | Finding the game | `Dota2Launcher --info` prints the path it found. |
| Steam on macOS runs `<program> %command%` and passes `game/dota.sh ...`; it cannot run `NAME=value <program>`. | The optional launch-option mode | `launcher.log` shows the command received. |
| How the engine draws (render-target formats, blend and depth state per family and pass, engine vertex layouts) has no source in the game files. | `src/invoker-engine.txt` | `experiments/invoker/score.py` against a fresh answer key: misses that `fozsynth learn` would add rows for. |
| The game is x86_64 (Rosetta). | Every `-arch x86_64` in the build | `lipo -archs` on the game binary. If Valve ships arm64, build Fossilize and the helpers for arm64. |

## Building and packaging

- `make` downloads the ValveResourceFormat CLI once (`make vrf`: the macOS arm64 release zip of the version in the
  top-level `Makefile`, checked against the SHA-256 GitHub lists for it, unpacked into the git-ignored `vendor/vrf`)
  and copies it into the app (`Contents/Helpers/vrf/`, about 185 MB). To move to another VRF version: change
  `VRF_VERSION` and `VRF_SHA256`, delete `vendor/vrf`, rebuild the shader lister and compare a full export with the
  old one (byte for byte when the game files did not change).
- `make` needs no Dota install. The x86_64 helpers (and the capture hook, built by `make experiments`) link against
  `src/capture-hook/libMoltenVK.tbd`, a text stub that lists the MoltenVK functions they call and carries the
  install name `@rpath/libMoltenVK.dylib`; at run time the game's own library is found through
  `DYLD_LIBRARY_PATH`. If a helper starts calling another MoltenVK function, add it to the stub.
- `make dist` copies the app, adds the licence texts, signs it ad hoc (`codesign -s -`) and
  writes `dist/Dota2Launcher-<version>.zip`, which holds `Dota 2 Launcher.app`. Only
  the app is shipped; there is no installer
  or disk image. The version comes from `appVersion` in `src/launcher/Core.swift`.
- The app is not notarized. Notarizing needs an Apple Developer ID: sign with it instead of `-`,
  submit with `xcrun notarytool`, staple, and the "Open Anyway" step in the README goes away.
- `.github/workflows/build.yml` runs `make dist` on every push and pull request and uploads the
  zip as an artifact; on a tag `v<version>` it creates a GitHub release with it. It has
  not run yet (the repository was not pushed when it was written): expect to fix details on
  the first run, most likely around the icon step, which needs a recent Xcode (the workflow
  falls back to `ICON_STYLE=flat`), and the .NET step (required: the shader lister; `make dist` stops without it).

## Routine jobs

### After a Dota update
The launcher checks what the update changed by itself (docs/incremental-rebuild.md): about 2 s when nothing the
rebuild reads changed (the stamp is written again), 39 s at normal priority (2.3-3.3 min at background priority on a
loaded Mac) when files changed but no pipeline is new (the list and the stamp are written; 28 s on the first real update,
6988 -> 6997, 2026-11-27), a full rebuild (the first tier, about 12 minutes; resumable) when pipelines are new.
With only the first tier installed (the default) the check compares with the new derivation's first tier. `--info` and
`caches/updates.tsv` (one line per update: builds, level, counts, seconds, bytes; no paths) say what happened;
`Dota2Launcher --plan` says what it would do, and why, without doing it.
The window warns in text when the update brings shader families the engine table knows no rows for (3 or more, or
20 materials), and "System Info" says when the renderer libraries changed since the table was learned. Either is the
signal to check the table, offline and with Steam in Offline Mode:
- Make one or two answer keys with the capture hook (`make experiments`, then `source experiments/workloads.sh;
  workload <name>; INJECT=$PWD/src/capture-hook/bin/libfozcapture.dylib experiments/bench.sh --i-am-offline <label>`;
  the run's `capture.foz` is the key), derive the set (`Dota2Launcher --derive <dir>` or `fozsynth derive` with
  `--dump-text -`) and score it with `experiments/invoker/score.py`. Coverage was 99.3-99.8% on build 6988 (v4c,
  all five keys in the table; held out, two stretches no key had used: 99.6% on both, FINDINGS 2026-11-25). Also run the spread schedule check (FINDINGS 2026-11-25,
  "Spread schedule", has the recipe; its scripts were kept in the git-ignored `.local/results/`, not in the repository).
- The table serves two shader quality levels (`docs/shader-cache.md`, "Shader quality levels"), so check and learn at
  both. Quality 0 (the user's settings): the five keys above. Quality 1: seven keys with the higher settings
  **stored in the user's `video.txt` the way the game stores them** (passed as console variables they switch the
  feature on but keep `shaderquality 0`, FINDINGS 2026-11-25): all of them on at blast, timid and wallachia, and
  shadows, SSAO, deferred lights and specular, high-quality water each alone at blast. Put the user's `video.txt`
  back after the series and compare its hash. Export and derive each level with its own export: the app's export
  resolves materials at the level in `VCS_QUALITY` (the manifest's material versions end in `:q1` at level 1), and
  `fozsynth derive --quality <n>`. Coverage on build 6988: quality 0 99.3-99.8% (7 keys), quality 1 96.9-99.7% (25 keys; FINDINGS
  2026-11-25 "Shader quality 1 in the app").
- If it dropped: `fozsynth learn <invoker-export.bin> <out> <capture.foz>...` over all answer keys (the quality-1 keys
  with the level-1 export; rows that only those keys add go into the table with `q1:` in front, so that level 0 stays
  as it was, FINDINGS 2026-11-25 "Shader quality 1 in the app"), keep the
  `struct` and `set3` rows of the old table, write the result to `src/invoker-engine.txt`, bump
  `invokerVersion(quality:)` in `Invoker.swift` (for the levels whose derivation changed; the stamp takes the
  table's digest and the version per level) and ship a new app. Check the first in-game series (FINDINGS 2026-11-25).
  With a new table, write its baseline too: `fozsynth derive <export> src/invoker-engine.txt <dir> --families <f>`,
  then `src/invoker-engine-known.txt` from it (its header says the format: the learned build, the SHA-256 of
  `librendersystemvulkan.dylib` and `libscenesystem.dylib` of that build, one `known <family> <materials>` line per
  family). A new table or rules version forces a full rebuild for every user (the stamp's `env`); the baseline file
  does not.
- Re-run the baseline (below) and update the numbers in the README if they moved.

### Relearning the tier table
`src/invoker-tier.txt` decides which pipelines a rebuild builds and installs first (docs/shader-cache.md, "The first
tier"). It never decides what is built, so an old table is never wrong, only less useful: a configuration it does
not know is built in the second step. `--info` names the table's digest; the rebuild's log line `invoker: tier:` says
how many rows still resolve and how large the tier is. Relearn when Steam's list for Dota has a new manifest id after
a Dota update with new content, or when that log line shows many unresolved rows (above a fifth of a kind the app stops
tiering by itself and builds in one step). Nothing here starts the game; the list and everything made from it except
the table stay in the git-ignored `.local/results/` (never commit them: Valve's and other players' pipelines and shader code).
1. Get the list (anonymous, about 3.1 GB, on any machine with `steamcmd`):
   ```bash
   steamcmd +login anonymous +swarm_get_bucket_manifest 570 SteamSwarm G7:VulkanPipelinesV6 +quit   # prints <manifest id>
   steamcmd +login anonymous +download_depot 570 570 <manifest id> +quit
   ```
   and put its `steam_pipeline_cache.foz` into `.local/results/<date>/`.
2. Its shader pairs (`make experiments` builds `fozjoin`; about 20 s, 1 GB of memory):
   `experiments/bin/fozjoin dump .local/results/<date>/steam_pipeline_cache.foz 6 | experiments/invoker/tier-table.py pairs .local/results/<date>/list-pairs.txt`
3. The derived set of each shader quality level with its modules' configurations and Fossilize hashes (the list names
   modules by Fossilize's hash, the export by SHA-256). For the level `video.txt` names, in a scratch data folder so the
   app's own export stays as it is:
   `Dota2Launcher --data <scratch> --derive <dir>` writes
   `<dir>/tier-dump.modules`, `<dir>/tier-dump.pairs` and `<dir>/module-hashes.txt` (the SPIR-V extraction and the
   database, about 3 min at level 0); the same with the higher settings in `video.txt` (Steam in Offline Mode, the
   game closed; `--steam-dir` can point at a folder with such a `video.txt`, see "Testing without the game")
   for level 1. With an export at hand, `fozsynth derive <export> src/invoker-engine.txt <dir> --quality <n> --spv
   <spv dir> --tier-dump <dir>/tier-dump --module-hashes <dir>/module-hashes.txt` does the same.
4. Learn and write the table (under a second):
   `experiments/invoker/tier-table.py learn --list .local/results/<date>/list-pairs.txt --level <dir0>/tier-dump <dir0>/module-hashes.txt --level <dir1>/tier-dump <dir1>/module-hashes.txt --build <Dota build> --date <date> > src/invoker-tier.txt`
   then add back the rows marked as learned from our own answer keys (the comment lines say which), keep the header's
   `<manifest id>` placeholder (never the real id), run `make -C src test` (the table's format and header counts) and
   compare the tier size in the log line of a derivation with `--tier` against the last FINDINGS entry. A new table
   changes no stamp: installed caches stay valid, and the next rebuild uses it.

### After a macOS update
The launcher is expected to rebuild both caches by itself (the stamp holds the macOS build, and
the blob header is compared with the device). Only the emptied-cache case has been tested, not
a real update. If the game's GPU device id changed, the game also resets the user's `video.txt`
once; `experiments/bench.sh` puts that file back after its own runs.

### After a MoltenVK change in the game (`libMoltenVK.dylib` hash differs)
`make clean && make install` (the helpers link against the game's library), then start the
launcher. If the cache format changed: the blob layout is in MoltenVK's `MVKPipeline.mm`
(`MVKPipelineCache::writeData` / `readData`).

### Updating Fossilize
`vendor/Fossilize` is a submodule pinned to one commit. To move it: check out the new commit in
the submodule, delete `vendor/Fossilize/build-x86_64`, run `make` (it re-applies both patches,
`patches/fossilize-macos-prctl.patch` and `patches/fossilize-readonly-pipeline-cache.patch`, or stops if one
neither applies nor is already applied), then test a rebuild and an answer-key capture. Old capture files should stay readable;
verify with `src/bin/fozmodules`.

## Testing without the game

```bash
L=src/bin/Dota2Launcher.app/Contents/MacOS/Dota2Launcher
$L --info            # data folder, game build, shader and Metal cache state, whether the rebuild can run
$L --rebuild         # rebuild both caches now (the first tier, about 12 minutes; the full set is the window's button)
$L --repair          # put back the kept blob if the installed one changed
$L --clean           # remove the shader caches the app built (the window's "Remove the shader caches"; below;
                     # puts the game's own file from before back; --clean remove leaves none)
$L --metal           # Apple's Metal cache per driver: whose folder is live, which is kept (with mvk or kk: swap)
$L --derive <dir>    # the derived database and member lists, kept there (experiments)
$L --prepare         # the export and the rules only: no replay, nothing written to the game
$L --system          # read-only Mac facts and one sample (--system-json for JSON)
$L --fingerprint     # the stamp stored and of now, the fields that differ, the renderer against the table's baseline
$L --plan            # what the app would do now: nothing, stamp only, list only, delta of N pipelines or full rebuild
                     # (runs the export and, if needed, the derivation into a temporary folder; installs nothing)
$L --plan --no-export   # the same with the manifest on disk as it is (for a manifest changed by hand)
$L --update          # what the window would do now (update check or rebuild)
$L --diff <installed-set.txt> <derive dir> [<out>]   # new and gone pipelines, the delta's spread schedule (and lists)
$L --delta-run <replayer> <base blob> <derive dir> <installed-set.txt> <out blob>   # level 3 on scratch copies
                     # (test V1); <replayer>: a replay helper with a test bundle id
$L --tier-run <replayer> <derive dir> <out dir> [--first-only]   # the two steps of the first tier on scratch copies
                     # (the derive dir needs invoker.foz, groups.tsv, set.txt, tier.txt); the same kind of <replayer>
$L --quiet           # no window unless there is work; then starts the game
$L /usr/bin/true     # the window in launch-option mode, with a harmless command as "the game"
$L --preview         # the window with no side effect (below; --preview-work, --preview-idle and --preview-help show
                     # sample work, a stopped rebuild and the sheets, --preview-warn sample pre-flight warnings)
```

The app and its helpers read no environment variable as a switch (the environment variables the app sets for its own
child processes, Fossilize, the ValveResourceFormat CLI and .NET, are not switches). For tests there are four folder
flags, before or after a command: `--data <dir>` (another data folder), `--game-dir <dir>` (the install's `game` folder;
skips discovery), `--steam-dir <dir>` (another Steam folder: library records and `video.txt`) and `--metal-cache <dir>`
(another folder in place of Apple's Metal cache for Dota; the app's own helpers still write the real one, since Apple
picks it by bundle identifier, so use it only for `--clean`, `--info` and the window).
Removing the shader caches (`--clean`, or the window's button) with any folder flag needs all four, so that a test never
removes a real one. Against throw-away folders (a folder `S` with `game/bin/osx64/libMoltenVK.dylib`, an empty file, is
enough for the game to be "found"):

```bash
S=<scratch folder>; $L --data $S/data --game-dir $S/game --steam-dir $S/steam --metal-cache $S/metal --clean
```

Other tables, one-step builds and level 3 have no switch: change the file in the app bundle or the constant in the
source (`deltaEnabled` in `Update.swift`; without `invoker-tier.txt` the rebuild runs in one step). The logic of the
incremental rebuild and the shader quality levels has a test suite: `make -C src test`
(no game, no network, seconds; `src/tests/main.swift`, and `src/tests/rules.cpp` for Invoker's quality rules in
`src/invoker-rules.h`). To try another shader quality without touching the real settings, point `--steam-dir`
at a folder with `userdata/<any>/570/local/cfg/video.txt` holding the `setting.shaderquality` you want. Quitting the
app, Skip and play, Ctrl-C, SIGTERM and a start of Dota 2 while the window works stop the rebuild's helper processes;
its finished steps stay for the next rebuild.

## Adding a row to the window

The window's sections ("System Info", "Advanced settings") are built from groups of rows that features
add from their own files; the window code (`main.swift`, `Sections.swift`) does not list them, and a section
without rows is not shown. The release app's "Advanced settings" has one row of two buttons in its "Shaders" group,
each with its status line under it (`rowTwoNotes`; since 2026-12-02), built in `src/launcher/FullSet.swift`: "Build the
full set" (the rest of the first tier, on request) and "Remove the shader caches" (its work in
`src/launcher/CleanCache.swift`, below); with the experimental options built in, the groups "KosmicKrisp
(experimental)" (`KosmicKrisp.swift`) and "Text libraries (experimental)" (`TextLibs.swift`), each a note, a switch,
a status line with a dot (green: the next start uses it; orange: on but not in effect, or due; grey: off or
unavailable; `kosmicKrispStatusLight`, `textLibsStatusLight`) and a button. All follow the window's state through the
`launcherRefreshed` notification that `Launcher.refresh` posts; switches are off while work, a stop, a removal or a
Metal folder swap runs (`busy`, `stopping`). The app's own updates are in the app menu since 2026-12-02, not a row. A second row in a group is a group with the title `""` and a higher
`order` (a repeated title would be drawn twice); `rowFlushLeftButton` places a button flush with the note above it. The launch settings that used to fill
"Advanced settings" (frame limit, `r_low_latency`, Rosetta AVX, Metal HUD, four MoltenVK variables) were removed
on 2026-11-25 after measuring (FINDINGS 2026-11-24 and 2026-11-25); a smaller group came back on 2026-12-02 by the
owner's decision ("Launch settings", below), with no FPS claim beyond what FINDINGS measured. A release row in
"Advanced settings" must stay within what Valve ships (fine for matchmaking) and needs a measured gain (the KosmicKrisp
group is the owner's exception to both, below; the launch settings to the second). To add a row, put a
new file in `src/launcher/` and its name in `LAUNCHER_SOURCES` in `src/Makefile`:

```swift
import Cocoa

final class FrameTimesFeature: WindowFeature {
    override class func register() {
        WindowRows.add(.advanced, group: "Monitor", column: .left, order: 30) { context in
            let box = rowCheckbox("Record frame times", tip: "...", width: context.width)
            box.control.onAction { box in /* save the setting */ }
            return [box]
        }
    }
}
```

- `WindowRows.add(section, group:, column:, order:)`: the section (`.systemInfo`, `.advanced`),
  the group's bold title (`""` for none), `.left`, `.right` or
  `.full` (across both columns, under them), and the order among the groups of that column. The closure
  runs once when the window is built and returns the rows top to bottom; each row's frame height is its height.
- Building blocks in `Sections.swift`: `rowCheckbox`, `rowSwitch` (an `NSSwitch` with a label; clicking the label flips
  it; `rowAddTrailingButton` puts a push button at the right end of its line, since 2026-12-02 with the window 640 wide), `rowPopup`, `rowNote`, `rowTwoNotes`, `StatusNoteRow` (a dot and text, `setStatus`, colours from `statusColor`),
  `rowButtons` (buttons placed on the text column by `alignButton`, as the main row is), and
  `NSButton.onAction` for a closure instead of a target. `context.launcher` is the window (its text line,
  `stopCountdown()`, `refresh()`).
- Every `WindowFeature` subclass is found at start-up (the Objective-C class names of the app's own
  binary), so nothing else needs editing. A subclass must derive from `WindowFeature` directly.
- Instructions: a row never sends the user to the README or the docs. When a click cannot do its work, it shows the
  instruction in short steps as a sheet on the window: `showHelp(help, on: window)` (`Sections.swift`; OK, plus at
  most one link button to a web page). The text and its condition go into `src/launcher/Help.swift` as a pure
  function that returns the `HelpText` only while the condition holds (nil: the click does its work directly), with
  checks in `src/tests/main.swift`; take the steps from the README or "Troubleshooting" below. Today: `rebuildHelp`
  (Rebuild shaders in a copy without one of its helpers; the button stays enabled so the click can explain),
  `fullSetHelp` (Build the full set while Dota or other work runs) and `cleanCacheHelp` (Remove the shader caches
  while Dota or other work runs, or another copy holds the rebuild lock).
- A row's own confirmation (not the start-over warning below): `showConfirm(text, on: window) { ... }`
  (`Sections.swift`) with a `ConfirmText` from `Help.swift`; the cancel button is the default. A `ConfirmText` with an
  `alternative` has three answers (`showChoice`). Today: `cleanCacheConfirmation` ("Remove the shader caches?", Keep the
  caches / Restore the game's file / Remove when the game's own file from before is kept, else Keep the caches /
  Remove). (The KosmicKrisp row's `kosmicKrispBuildConfirmation` went with its button on 2026-12-02.)
- Pre-flight warnings (`preflightWarnings` in `Help.swift`, the facts from `preflightInputs` in `SystemInfo.swift`): one
  line each under the small line of the main window, with a warning symbol, in a fixed order and at most three: Low
  Power Mode on, memory pressure warning or critical, thermal state serious or critical, the main display below its
  maximum refresh rate (not a variable-refresh mode whose top is the maximum). An unknown fact gives none; with none the
  window is as before. Read on every refresh and every 5 s while the window is visible and Dota is not running (none
  while it runs). They never block or delay anything. No battery warning: every number in FINDINGS is on AC in High
  Power mode (2026-11-25, "Power mode"), so there is nothing to base one on; the other texts follow what macOS
  documents, not a measurement in the game.
- "Remove the shader caches" (`CleanCache.swift`; `--clean` without a window): the plan is `cleanPlan` (`Help.swift`)
  over what exists (`readCleanInputs`: existence and names only). Order, safe against a crash half-way: (1) the stamp,
  so the app reads its caches as missing from then on, never as valid; (2) the game's cache file: the game's own from
  before the app's first rebuild put back (`caches/original/`, through `placeBlob`, atomic) with the answer "Restore the
  game's file" (`CleanChoice.restoreGameFile`; `--clean`), else, and with "Remove" (`.removeAll`; `--clean remove`), the
  app's removed;
  the index `shaders.cache` stays (the game's own; the install never writes it); (3) Apple's Metal cache folder for
  Dota (`metalCache`); (4) every entry of `caches/` but `rebuild.lock` (the other driver's kept Metal folder in
  `caches/kosmickrisp/` too), `blob.sha` among them, so the evidence that the
  game's file is the app's goes last. Without any evidence of an install (no stamp, `blob.sha`, `original/` or
  `previous/`) the game's file and Apple's folder are the game's own and stay. It stops at the first failed step;
  pressing again finishes. It runs under the rebuild lock, with Dota closed (checked under the lock), as one file step
  (Quit waits for it); the window meanwhile shows "Removing the shader caches..." through `stopping`, then reads the
  state again (rebuild due, Dock bar and badge cleared) and logs one line. `invoker/`, `samelength-*` and
  `launcher.log` stay: the export is what the app read from the game files (an input that saves the next rebuild its
  first minutes, not a cache), the helper copies are replaced at every use, and the sheet says the game files the app
  read are kept.
- Confirmations: an action that would throw work away warns first with the same pattern, a pure function in
  `Help.swift` that returns a `ConfirmText` (title, one short sentence, the destructive button; "Keep working" is the
  default, Return) only while the loss is real, shown by `Launcher.confirmStartOver` (`main.swift`; it shows a closed,
  minimised or hidden window first, since a sheet needs one, and goes when the work ends while it is up). Today:
  `startOverConfirmation` for Quit (Cmd+Q, the menu, the Dock's Quit, which AppKit sends through
  `applicationShouldTerminate` like Cmd+Q) and Skip and play: "Quit while compiling?" or "Quit while making the
  pipeline list?", "This step starts over next time.", Keep working / Quit anyway (Skip: "Skip while ...", Skip
  anyway). It returns nil when nothing noticeable is lost: no work with known steps running, an export (it re-reads
  only what changed), spread passes, installs and put-backs (seconds, and a file step is never cut; finished passes
  are kept), or a step that has run less than `startOverThreshold` (15 s) in this run; so it warns only for a
  derivation of the pipeline list (the rebuild's, the update check's list, a delta's) and a replay (the rebuild's, the
  rest's, a delta's). Logout, restart and shutdown (the quit Apple event's reason) and signals do not ask; at logout
  the wait for a running file step is 20 s like a signal's (`quitWait`), and `applicationShouldTerminate` always
  replies.
- Progress: the work reports each step's start (`RebuildProgress.step`, sent from `Invoker.swift`, from `tierBuild`
  and `deltaBuild` through `onStep`, from `rebuildCaches` and `putBackLevel` for put-backs, and from `runUpdateCheck`,
  `findUpdate` and `runDelta` for the update check and the delta) with what an earlier run kept. `RebuildTracker`
  (`Incremental.swift`) turns that and the replay counts into the overall fraction: the window's bar, its percent on
  the small line under the step text (whole, rounded down, never 100 % while work runs) and the Dock bar
  (`DockProgress.swift`). The shown fraction never goes down (`MonotonicFraction`): when a step begins below it (the
  plan changed, or kept steps did not count), the rest of the new plan is mapped onto the rest of the bar;
  `knownPlanKind` decides the rebuild's shape before the derivation where that is cheap to know. The step weights
  (`stepWeight`) are the measured seconds of FINDINGS 2026-11-26 for the rebuild and the flips, estimates from test
  V1 (FINDINGS 2026-11-25) for the update check and the delta; they also give the estimates (`rebuildEstimate`,
  `tierEstimate`). Relearn them when measured step times change.
- A stopped rebuild before it goes on: `readResumePoint` (`Core.swift`) reads `caches/resume/steps.txt` as text
  (`KeptSteps`) with a few file checks, never through `RebuildSteps` (which removes a folder of another stamp), and
  `resumePoint` says where it goes on and the kept part when the kept steps will count (same stamp as now with list
  "-", Apple's cache not shrunk, the files there); otherwise nil and the idle line says how long a rebuild takes. The
  idle line (`idleLineText`, `stoppedText`): "Stopped at 53%; going on after pass 57." or "Stopped at 15%: the game
  files and the pipeline list are kept; compiling starts over."; the run's percent starts at that value. Kept passes
  are counted against the reference build's pass count plus 10 % (`assumedPasses`: the total is not in steps.txt).
  `--info` prints the line too.

To look at the window without side effects:

```bash
L=src/bin/Dota2Launcher.app/Contents/MacOS/Dota2Launcher
$L --preview                                  # the window as released
$L --preview --preview-open 1                 # every section open (0: every one closed)
$L --preview --preview-help rebuild           # a button's instruction sheet at once, as if needed (or fullset;
                                              # clean: the removal's confirmation as it would be now; cleanrestore:
                                              # with the game's own file kept (three buttons); cleanplain: without;
                                              # cleanbusy)
$L --preview --preview-job kk,0.4             # a row job's bar and percent (kk: the KosmicKrisp build; fonts)
$L --preview --preview-help quit              # the start-over sheet of Quit with sample values (or skip)
$L --preview --preview-work 0.4               # a rebuild at 40 %: bar, step text, percent, Dock bar, Skip and play
$L --preview --preview-work 0.5,replay        # the fraction put into that step (export, derive, replay, spreads,
                                              # install, rest-replay, rest-spreads, rest-install; the rest's: two steps)
$L --preview --preview-work 0.5,putback       # a kept level put back (blob: the kept cache file); check-derive,
                                              # delta-replay, delta-spreads: the update check with its delta
$L --preview --preview-idle spreads,57        # idle, a rebuild stopped after pass 57: "Stopped at 53%; ..."
                                              # (replay, spreads, rest-replay, rest-spreads; passes for the passes)
$L --preview --preview-option                 # the line when Option held at the app's opening skipped the automatic start
$L --preview --preview-firststart 0.42        # the first-start watcher's lines and bar at 42 % ("-": no growth
                                              # yet, no number); no timer, the window not floating
$L --preview --preview-notify done            # the text the notification at the end of work would have, on the
                                              # text line, nothing posted (fullset, putback, update, starting, failed)
$L --preview --preview-warn lowpower,refresh  # sample pre-flight warnings in place of the sampled ones (lowpower,
                                              # memory, thermal, refresh; the order and the cap of three apply)
```

`--preview` logs nothing (a signal neither) and starts no rebuild or game (no automatic start either; the Dock menu's
Play clicks the inert button); Rebuild and Play, the three checkboxes and the switches do nothing (an instruction sheet, when its condition holds, is still shown; with the sample work, Skip and
play and Quit show the start-over sheet, whose buttons stop nothing), and whether a section is open is not saved. The status rows still read the game's cache (a hash and
`cachetool check`); `--game-dir` and `--steam-dir` pointed at an empty folder skip that.

## KosmicKrisp (experimental)

An opt-in row in Advanced settings, off by default, that runs the game on Mesa's KosmicKrisp Vulkan driver (Vulkan on
Metal 4) instead of Valve's MoltenVK. Owner's decision of 2026-11-30: ship it as it is, labelled experimental, though it
did not beat MoltenVK (FINDINGS 2026-11-30: 3-4% lower average FPS, the same 1% low, worst frame 1-1.5 ms longer).
It is the one owner-accepted exception to "What counts as safe" below: its shim is our code in the game process.

**Pieces** (`src/kosmickrisp/`, `src/launcher/KosmicKrisp.swift`, texts and decisions in `Help.swift`, "KosmicKrisp"):
- `shim.c` → `Contents/Helpers/kosmickrisp/libMoltenVK.dylib` (x86_64). The game `dlopen`s `libMoltenVK.dylib` and
  takes only `vkGetInstanceProcAddr`; the shim sets the driver's variables (`VK_DRIVER_FILES`, `MESA_KK_WSI=direct`,
  `MESA_SHADER_CACHE_DIR`, `MESA_DISK_CACHE_SINGLE_FILE=1`, `MESA_SHADER_CACHE_MAX_SIZE=32G`, and
  `VK_LOADER_LAYERS_DISABLE=~implicit~` so no layer installed on the Mac enters the game; since 2026-12-03
  `MESA_KK_DEFER_RECORD=1`: primary command buffers are encoded at submit, lower worst frames, FINDINGS 2026-12-03,
  "Where KosmicKrisp's game threads wait..."; revert: remove that line from `shim.c`), loads the bundled Khronos
  loader and answers MoltenVK's private calls. It reports MoltenVK's device ID (else the game resets the user's video
  settings, FINDINGS 2026-11-29), Vulkan 1.2 and MoltenVK 1.2.5's device extension list (baked in; the driver's cache
  keys measured the same without the last two, FINDINGS 2026-11-30, "Steam's Linux pipeline list"; not tested in a
  timed run). No environment variable is read as a switch: it reads `kosmickrisp.conf` next
  to itself (paths, the device ID, its log, Valve's MoltenVK as the fallback when the loader cannot load, so the game
  then runs on MoltenVK). The experiment's tracing, counters, query clamp and pipeline-cache saver are not in it.
- The device ID holds the macOS major.minor version (FINDINGS 2026-11-25), so it is not a constant: the cache build
  reads it from Valve's MoltenVK with `cachetool` and keeps it in the cache's stamp; the macOS build is in the cache's key.
- `src/launch/game-launch.c` → `Contents/Helpers/game-launch` (arm64; shared with the text libraries option, usage `game-launch <game folder> <shim folder or -> <library folder or -> [game arguments...]`): starts the game as `game/dota.sh` does on macOS
  (`DYLD_INSERT_LIBRARIES` from `STEAM_DYLD_INSERT_LIBRARIES`, `ulimit -n 2048`, `ulimit -Ss 2048`, the two GL
  variables, `cd` into the game folder, again while the game exits with 42), with the run folder first in
  `DYLD_LIBRARY_PATH`. `dota.sh` cannot be used: `/bin/bash` drops `DYLD_*`, as Steam's hardened client and
  `launchctl setenv` do (FINDINGS 2026-11-28). Checked against a copy of `dota.sh` on a stand-in binary: the same
  environment, limits, folder, arguments and restart, plus the run folder first. One addition: on KosmicKrisp the game rejects
  MoltenVK's `shaders.cache.blob` ("UUID mismatch", starts fresh) and writes its own data into it when it quits; the
  app's next check would then put back its kept copy and, in launch-option mode with `--quiet`, open its window
  instead of starting the game. So `game-launch` clones the file into the run folder before the start and puts it back
  (copy next to it, then rename) after the game ends when the game changed it (FINDINGS 2026-11-30, "KosmicKrisp in
  the app"). The game's index file `shaders.cache` is its own and is left as the game writes it. Three more
  differences from `dota.sh`: the run folder is used only when the shim, the loader and the driver's manifest can be
  read (else the game starts on MoltenVK; the shim cannot fall back by itself, because with its folder first in
  `DYLD_LIBRARY_PATH` a `dlopen` of Valve's `libMoltenVK.dylib` finds the shim again); SIGTERM, SIGINT and SIGHUP are
  passed on to the game, so the put-back also runs when Steam stops the tracked process (one that arrives just before
  the game is spawned is held until it can be passed on, and one that arrives while no game runs ends the launch); and a second `game-launch`
  while one runs (`game-launch.lock`) keeps nothing and leaves the first one's copy alone. A run with `GAME_DEBUGGER`
  or `STEAM_RUNTIME_PREFIX` set is left to Steam's own command (`gameDebuggerHook`, checked in `kosmicKrispRunFolder`).
- The start (`main.swift`, `launchGame`, launch-option mode only): with the option on, the helpers in the app and a
  cache that serves this game, the app writes `caches/kosmickrisp/run/` (a copy of the shim, its configuration, the
  driver's manifest) and becomes `game-launch` (execv, so Steam keeps tracking the same process). Otherwise, or when
  Steam's `%command%` starts with neither `dota.sh` nor the game binary, it starts Steam's command as before; the log
  says why. Opened on its own (Play asks Steam), the option takes effect only if Steam then starts the game through the
  launch option; the row says so and shows the steps for the launch option. Nothing is written into the Dota install
  or Steam's settings.
- The cache (`buildKosmicKrispCache`; `Dota2Launcher --kosmickrisp build`): since 2026-12-02 (owner) the row has no
  button. The window's work builds it after the shader work, in the same work (`runKosmicKrispAfterWork` in `main.swift`,
  the decision `kosmicKrispBuildFollows` in `Help.swift`): the switch on, the MoltenVK caches installed with nothing due
  for them after the work, that work done or with nothing to do, and the cache not built or out of date, or Rebuild
  shaders with nothing due (a rebuild from scratch, which rebuilds a built KosmicKrisp cache from nothing). A due cache is
  due work (`DueWorkInputs.kosmicKrisp`): Rebuild shaders with only it due builds only it (`rebuildRequest`), and the
  automatic work builds it with "Build the shader caches automatically" on, but not again after a failure for the same
  key (`caches/kosmickrisp/failed.txt`, written by `buildKosmicKrispCache`, removed by a build that ends well; a stop is
  no failure) until a click. The window's text line says when it is due (`kosmicKrispDueLine`); the bar starts again
  at 0% for this part with its own text, the text line has both results (`kosmicKrispNotice(before:)`), the notification
  the whole work. `--rebuild` on the command line does not build it. Under the rebuild
  lock, as window work (one overall percent through `PhaseTicker`: the derivation by time, then the replay by the growth
  of Mesa's cache file or by time, whichever is further, never going down; the Dock bar; stopped by Dota appearing, Skip
  and Quit). It derives the database at the installed shader quality (kept in `caches/kosmickrisp/work/` until the end),
  writes the installed list's graphics pipelines as a whitelist (mask 0x40: every compute pipeline), and replays it
  from a same-length copy of the replay helper (`samelength-k`) through its own run folder and log
  (`caches/kosmickrisp/work/run/`, `work/shim.log`, removed before the replay and read for the check that the shim ran
  KosmicKrisp, so nothing outside the build can remove the evidence), 8 threads. A built cache can be rebuilt
  (Rebuild shaders with nothing due): that removes `mesa-<driver>/` first, since a replay into a
  full cache only hits it (`kosmicKrispBuildStartsFresh`); a stale or stopped build goes on from what Mesa wrote. Mesa's cache holds each shader text once (patch 0020: a shader entry names its texts by
  digest, a missing text is a cache miss and is written again at the next serialization): about 290 MB for the first tier at quality 0 (`kosmicKrispBytesPerPipeline`,
  829 bytes a pipeline, sizes the estimate, the progress and the check that the replay filled it). Never
  `--on-disk-pipeline-cache` with this driver (31 GB). A stopped replay keeps what Mesa wrote. Its key
  (`caches/kosmickrisp/stamp.txt`): driver hash, macOS build, installed list digest (not the game build: after a Dota update the game starts on
  MoltenVK until the app's update check has run, and the cache is due only when the list changed); any change makes it
  due, and until it is rebuilt the game starts on MoltenVK. The build removes the Mesa caches of other driver builds.
  "Remove the shader caches" removes `caches/kosmickrisp/` with the rest of `caches/`.
- Apple's Metal cache per driver (since 2026-12-02, `ensureMetalFolder` in `KosmicKrisp.swift`, decisions in
  `Help.swift`, "Apple's Metal cache per driver"): both drivers write the one Metal cache folder macOS keeps for Dota,
  whose cap drops the least recently used function entries (FINDINGS 2026-11-27), so a KosmicKrisp build or game would
  evict MoltenVK's entries and the reverse. The app keeps one folder per driver, as the shader-quality flip keeps one
  per level: the live one at `metalCache`, the other in `caches/kosmickrisp/metal-mvk/` or `metal-kk/`, and
  `caches/kosmickrisp/metal-live.txt` says `kk` while KosmicKrisp's is live (no file: MoltenVK's). A swap is two renames
  on one volume, under the rebuild lock, as a file step, never while Dota runs; `metal-swap.txt` is written before the
  first move and removed at the end, and a swap cut anywhere is finished at the next one (`metalSwapSteps`, tested for a
  cut after each step and for a folder macOS made meanwhile). Who swaps: the switch (the resting folder,
  `metalRestingDriver`: the folder a start by Steam would use, KosmicKrisp's only while it is on in an app that
  carries it, its cache is built and Steam's launch option starts this app; with the bar spinning and the switches off
  meanwhile), the shader work (`runDueWork`: MoltenVK's for the rebuild, the rest, the update check and the
  put-backs, the resting one after it unless it was stopped), the KosmicKrisp build (KosmicKrisp's, the resting one
  after it), Play opened on its own (MoltenVK's when the game is sure to start on it, `metalDriverForWindowStart`;
  with the launch option set the start through it decides) and the start through Steam's launch option (`becomeGame`:
  the folder of the driver the game starts on; when KosmicKrisp's cannot be put in place, the game starts on MoltenVK).
  The MoltenVK caches' checks read MoltenVK's folder wherever it is (`moltenVKMetalFolder`: `metalLibraryBytes`,
  `metalPresent`), so a KosmicKrisp folder in place never reads as "Apple's Metal cache was emptied". The Metal Cache
  row says whose folder is live and whether the other is kept. `Dota2Launcher --metal [mvk|kk]` shows the folders and,
  with a driver, puts its folder in place (with a folder flag only with all four). Checked against throw-away folders
  (both directions, three cut swaps, `--clean remove` takes the kept one); not yet with the game.

**Building the driver**: `make kosmickrisp` runs `src/kosmickrisp/build-driver.sh` (sources at pinned commits into
`vendor/kosmickrisp/`, git-ignored; about 3 minutes on the M4 Pro with all cores, fetches included), then `make`, which
bundles `vendor/kosmickrisp/out/` when it is there. It needs Homebrew's `llvm`, `spirv-llvm-translator` and
`spirv-tools` (for Mesa's arm64 build tools `mesa_clc`, `vtn_bindgen2`, `kk_clc`, built from the same patched tree as
the driver: a stale `kk_clc` crashes the driver on geometry shaders), `meson`, `ninja`, `cmake` and a Python of 3.10 or
later (a venv with pinned `mako`, `MarkupSafe`, `packaging`, `PyYAML`). The system tools come first in `PATH` (Homebrew's
GNU `ranlib` corrupts the archives). The script refuses a library that is not x86_64, links anything outside
`/usr/lib`, `/System/Library` and the bundle, or carries the checkout's path. Plain `make` never needs any of it; an
app without the helper folder has no row.

**Refreshing the patches** (a new Mesa commit or patch): work in a Mesa checkout at the new commit with the series on a
branch; export `git format-patch <commit>..<branch>` over `patches/kosmickrisp/0001-0017` and `git diff` of our four
changes into `0018`-`0021` (keep their header lines; each is the diff against the tree with the patches before it applied); change `MESA_COMMIT` in `build-driver.sh`; `make kosmickrisp`
(a changed patch set fetches Mesa again). A new driver build has a new cache identity: every user's KosmicKrisp cache is
due again. Then the checks below, and a FINDINGS entry with numbers before the release notes claim anything.

**Checks**: `make -C src test` (the key, the row's states, the start decision, Steam's command shapes, the texts);
`--preview --preview-kk notbuilt|stale|built|on|steam|nocaches`, `--preview-help kkguide`
and `--preview-job kk[,<fraction>]` (the build's bar and percent); `Dota2Launcher --metal` (the Metal folders);
`Dota2Launcher --kosmickrisp [build]` (the state; the build without a window); in the game (Steam in Offline Mode, the
launch option set by the owner): `caches/kosmickrisp/shim.log` names the driver and "reported 1b0203f0" (this Mac on
macOS 27.2), the game's console says "Loaded video settings config" and no "Graphics Device changed", `video.txt` and
the installed cache file byte for byte unchanged afterwards, and Shift+Tab opens the Steam overlay. A change to
`0019-metal-wsi-present.patch` must keep the present through a Metal 3 command buffer (`presentDrawable:`, the call
the overlay hooks) with no GPU wait in that command buffer (it is committed when the CPU sees the Metal 4 queue done;
with a wait in it Apple's Metal HUD is not drawn, FINDINGS 2026-12-02, "The Metal HUD on KosmicKrisp..."); both can be
checked without anyone at the keyboard: Steam's overlay library inserted with its log on, `MTL_HUD_ENABLED=1`, Shift+Tab
posted to the game's process, screenshots (FINDINGS 2026-11-30, "The Steam overlay on KosmicKrisp").

**Revert**: untick the option (the game starts as before at once), or remove `vendor/kosmickrisp` and run `make` (no
row, nothing of it in the bundle); "Remove the shader caches" removes its cache.

## Launch settings

Owner's decision of 2026-12-02 (partly reverses the removal of the app's launch settings on 2026-11-25): a group
"Launch settings" in Advanced settings (`src/launcher/LaunchSettings.swift`; decisions and texts in `Help.swift`,
"Launch settings"; tests in `make -C src test`). Every choice is off by default and has one line under it:

| Row | Adds | Key |
|---|---|---|
| Metal HUD | `MTL_HUD_ENABLED=1` in the game's environment | `launchMetalHUD` |
| Skip the intro video | `-novid` | `launchNovid` |
| Prewarm the interface | `-prewarm_panorama` | `launchPrewarmPanorama` |
| Developer console | `-console` | `launchConsole` |
| Game threads (popup, last: Unset, 1 ... `activeProcessorCount`; 8 marked "measured") | `-threads <n>` | `launchThreads` (0: unset) |

Only switches the game has: each was checked in the game's libraries on build 6999 (FINDINGS 2026-12-02, "Launch
switches ... checked again"; the method of 2026-11-25). The owner's "Still main menu" (`+map_enable_background_maps 0`)
and "Prewarm" (`-prewarm`) were removed the same day: neither is in any library. Recheck the list after a Dota update
that changes `libclient`, `libengine2` or `libtier0` (`.local/results/launch-switches/switches.py <game folder> <names>`).

- They take effect only when Steam starts the app through its launch option, as KosmicKrisp and the text libraries:
  `becomeGame` (`main.swift`) merges them into Steam's command (`launchCommandWithSettings`, `mergeLaunchArguments`)
  before it becomes Steam's command or `game-launch` (which keeps the environment), and sets the Metal HUD's variable
  in its own environment just before. The merge: Steam's own options first, as they came; a flag they already hold is
  not added twice (for the console variable: the variable, whatever its value); the app's `-threads` replaces one in
  Steam's options. A command that starts with neither `dota.sh` nor the game binary gets nothing. The log has one line
  (`launchSettingsLog`).
- The rows: a note, a status line with a dot (`launchSettingsStatus`: grey none on, green on with the launch option set,
  orange on without it) and the launch option's "?", the switches and the popup. The threads line says when Steam's
  own options hold a `-threads` (`steamOptionThreads`, read with the launch option's state, `SteamLaunchOption.steamThreads`).
  Turning one on in a window Steam did not start, with the launch option not known to be set, shows the steps.
- Facts: `-threads 8` (or 9) about +1.5% average FPS, the 1% low not resolved (FINDINGS 2026-11-30, 2026-12-01; stock
  11 pool threads on the M4 Pro). `-novid` works (the owner, 2026-12-02). `-prewarm_panorama` exists (`libclient`;
  `bench.sh` passes it in every run), its effect unmeasured. Not built (owner's questions 7 and 8
  unanswered): a warning about measured no-ops in Steam's options; `fps_max`, `-fullscreen`/`-windowed`, `-vulkan`.
- The launch option's steps (`launchOptionGuide`, one sheet for the three groups since 2026-12-02; `showLaunchOptionGuide`
  in `Sections.swift`): a title, one line on why, two steps, the line with Copy, and "Done, it's set" / "Later". Shown
  by each group's "?", when an option is turned on as above, and once by itself (`launchOptionGuideAutoShow`, key
  `launchOptionGuideShown`): at the first opening of a version with the launch settings, after Steam's files were read,
  only when they do not say the app is set. "Done, it's set" sets `launchOptionConfirmed`, which makes an unreadable
  launch option count as set (`launchOptionEffective`); a reading of not set, another command or another copy wins.
- Checks: `--preview --preview-open 1 --preview-launchsettings off|on|steamthreads` (with `--preview-launchoption ...`),
  `--preview-help guide`. Not run with the game: whether each argument reaches it (a start through the launch option,
  Steam in Offline Mode, `launcher.log`'s `launch settings:` line and `ps` of the game).
- Revert: every switch off and the popup on Unset (the command is Steam's as it came).

## Text libraries (experimental)

The second option that puts the app's own code into the game (owner's decision 2026-12-01), off by default, only in an
app built with `make textlibs`. Why it exists: Valve ships the UI's text libraries compiled without optimisation, and
the first use of a font is most of the text hitches (FINDINGS 2026-12-01, three entries).

- What is built (`src/textlibs/build.sh`, needs Xcode's command line tools and curl, no Dota install):
  HarfBuzz 0.9.35, Fontconfig 2.11.1, FreeType 2.5.3 with the Infinality patch of 2014-11-29, and since 2026-12-01
  Pango and PangoFT2 1.36.8, the versions the game ships, from upstream tarballs checked by SHA-256, with `patches/textlibs/` (README there: Valve's changes
  reproduced, two build fixes), x86_64 at `-O2`, into the git-ignored `vendor/textlibs/out/`. The build is
  reproducible (the same bytes from two clean builds). HarfBuzz compiles against GLib 2.42.0's headers and a `.tbd`
  stub; at run time it uses the game's GLib.
- The identity gate (`src/textlibs/verify.sh <Dota 2 install folder>`, read-only on the install, run by
  `make textlibs` when the install is at Steam's default location): exported names equal to Valve's, the game's
  Pango on its own fonts and font configuration rendering 16 (family, size) pairs byte-identically, the same font
  files taken and refused, and FreeType's bitmaps and metrics identical for every game font at 7 sizes in 4 modes
  (`experiments/textlibs/textbench.c`, `ftglyphs.c`). Only when all of it passes does it write `known.txt`: the
  SHA-256 of the game's ten text files the libraries were checked against or call (HarfBuzz, Fontconfig, FreeType,
  Pango, PangoFT2, GLib, GObject, GModule, GThread, `libpanorama_text_pango`); the gate also runs 117 Pango layouts
  (`pangocases.c`). `libraries.txt` in the out folder names what the build made; the bundle and the app follow it. Without `known.txt` the app has no row.
  The behaviour checks (2 to 5) are `src/textlibs/gate.sh`, run with the test programs `src/textlibs/gate-build.sh`
  builds; `verify.sh` adds the symbol checks (`nm`), the digests and `known.txt`. Since 2026-12-03 the symbol checks
  also cover `libpanorama_text_pango`: every name it imports from a rebuilt library is exported by it.
- In the app (`TextLibs.swift`; decisions and texts in `Help.swift`): `Contents/Helpers/textlibs/` (the five
  libraries), `Contents/Resources/textlibs/known.txt`, `build.txt` and `gate.sh`, `Contents/Helpers/textlibs-gate/`
  (the gate's four test programs, x86_64). The row "Text libraries (experimental)" has a checkbox (key `textLibs`)
  and the launch-option steps. At each start the app hashes the game's ten files; the option takes effect only when
  all match `known.txt` or the app's own check (next item) found the changed ones compatible, the app was started as
  Steam's launch option, and no debugger hook is set. Then the app becomes `game-launch <game> <shim run folder or -> <Helpers/textlibs>`, which puts the
  folder before the game's own in `DYLD_LIBRARY_PATH`. Anything else: the game starts with its own libraries and the
  log says why. Nothing is written into the install; in the data folder only the font pre-warm's list (next item). `--textlibs` prints the state;
  `--preview-textlibs off|on|steam|changed|nogame` (and the own check's states, below) and `--preview-help tlguide`
  show the row and the sheet.
- The font pre-warm (`patches/textlibs/pango-0007-font-prewarm.patch`, ours; FINDINGS 2026-12-01, "Fonts pre-warmed"):
  the rebuilt Pango, in the game's process only, keeps `textlibs/fonts-seen.txt` in the data folder (the fontsets and
  characters the game used; at most 1 MB) and repeats their first-use work at the next start, during loading (about
  67-82 ms). The text hitch frames then are ordinary frames. `--textlibs` prints what was learned and how long the last
  pre-warm took. The file is not a shader cache: "Remove the shader caches" leaves it; deleting it is always safe (it
  is learned again). The gate runs every text check cold and pre-warmed.
- "Prepare fonts" (`FontsDerive.swift`; the row's button and `--textlibs prepare [<file>]`; FINDINGS 2026-12-01, "Fonts
  derived from the game's style files"): with Dota closed, the app decompiles the UI's style and layout files from
  `dota/pak01_dir.vpk` with the bundled ValveResourceFormat CLI (work folder `textlibs-work` in the data folder, removed
  after each run; about 28 s), derives the font requests at the height in `video.txt` and the game's language, ranks
  them (HUD files first) and merges the best into `fonts-seen.txt`: learned entries are kept and come first, derived
  ones carry a `d` line, are replaced on every press, are pre-warmed after the learned ones and evicted first, and lose
  the mark once the game asks for that font; 512 in all. Without a learned file the app writes the number of font
  files it found (40) as the lower bound of the game's font count (43), which the pre-warm waits for. A first run then
  has its text frames at 13-14 ms instead of 18. Press it again after a Dota update or a change of resolution. The
  rules it relies on (the size is height / 1080 times the style's size, the weight names, `ui-scale`, shrink labels)
  were read from build 6998: if a Dota update changes them the derived entries are wasted work at start (about 0.3 s),
  never wrong text. `--preview-textlibs prepared` and `--preview-help tlprepare|tlprepbusy` show the texts.
- The app's own check (since 2026-12-03; `textLibsSelfCheckPlan` and the rest in `Help.swift`, the Mach-O reader
  `MachO.swift`, the runner in `TextLibs.swift`): when the game's files differ from `known.txt` after a Dota update,
  the app checks its libraries against them itself instead of turning the option off.
  - Only `libpanorama_text_pango` changed (Valve's UI text layer, which the app does not replace; 6999 -> 7004 was such
    an update): the nine libraries it runs with are the ones the gate compared, so only what the new file asks of them
    is new. The app reads the symbol tables (no Xcode tools needed): every name it imports from one of the app's
    libraries (by its two-level ordinal) must be exported by it, it may not load a text library under a name the check
    does not know, need a newer compatibility version, or be linked flat. Milliseconds, also at a start through Steam.
  - One of the other nine changed (a library the app replaces, or GLib): the gate itself, as `verify.sh` runs it but
    without a compiler. First the symbol checks (each of the app's libraries exports exactly the names of the game's
    new copy, every GLib name they import is in the game's GLib, and Panorama's imports as above), then the behaviour
    checks: `gate.sh` with the bundled programs, the game's libraries against the app's, every output identical.
    Read-only on the install, never starting the game; its output goes to `textlibs/gate/` in the data folder (removed
    after a pass, kept after a failure). It runs in the window only, with the option on, Dota 2 closed and no work
    running (`textLibsGateDue`); it is stopped when Dota 2 appears or after 300 s, and then runs again later. A start
    through Steam before it ran uses the game's own libraries (the log says so). Measured 2026-12-03 on the M4 Pro: 13-14 s,
    11.4 CPU-seconds, 26 MB (the same checks `verify.sh` runs, which takes 14 s with compiling).
  - The outcome is kept in `textlibs/checked.txt` in the data folder, one line per build of the game and of the app's
    libraries (key: the ten digests, the libraries' digests and `textLibsCheckVersion`; the last 16 kept), so each
    check runs once. Deleting it is safe (the checks run again).
  - The row: green as before when compatible; while due "the app checks its own against them when it is idle and
    Dota 2 is closed" (or "when the option is on"), while running "checking the app's against them...", and "changed
    (<file>) and the app's do not match them; off until the app is updated" when a check fails. The log names the
    files, what was checked and the counts, or every problem. `--textlibs` prints the state without keeping anything;
    `--textlibs check` runs the check now (the gate too when due, also with the option off) and keeps its outcome;
    `--preview-textlibs accepted|due|dueoff|checking|incompatible` shows the row's texts.
  - Not checked by it: what the gate does not check either (fonts and `fonts.conf` are not among the ten files; the
    first start after an update that changes fonts), and, for a Panorama-only change, the way the new file calls the
    libraries: same names, same library versions, so the same behaviour is assumed (Panorama itself is never run).
    A copy of the app without the gate (built before 2026-12-03, or with `TEXTLIBS_OUT` lacking `gate/`) checks only
    the Panorama-only case and is off otherwise.
- When the app's own check fails, or for a release after a Dota update: run `make textlibs` (the gate again). If it
  passes, the new `known.txt` is in the next build of the app. If it fails, Valve changed a library: compare versions
  and exported names first (`patches/textlibs/README.md`, "How they were checked"), and do not ship until the gate
  passes.
- Steam's launch option, read only (`SteamLaunchOption` in `Core.swift`; parsing and texts in `Help.swift`): both
  experimental rows say whether it is set when their option is on and Steam did not start the window ("set", "starts
  another copy of the app", "not set", "holds another command", or the general sentence when it cannot be read). It is
  `UserLocalConfigStore/Software/Valve/Steam/apps/570/LaunchOptions` in the account's `config/localconfig.vdf`; the
  account is the one `config/loginusers.vdf` marks most recent, else the first with an entry for Dota 2. Steam writes
  the file when it changes or exits, so the row reads it again on each refresh. The account id and another command's
  text are never shown or logged. `--kosmickrisp` and `--textlibs` print the state; `--preview-launchoption
  set|othercopy|notset|othercommand|unknown` shows each text.
- The text libraries row's last status line, while the option is on, is the pre-warm's state ("Fonts learned: 197; the
  last start prepared them in 82 ms.").
- Both options at once work (`game-launch` with both folders; one run in the game with the three-library build,
  2026-12-01).
- Not checked: online play (never tested: offline rule), a start by Steam itself (the tests used a wrapper in its
  place), cold starts, replays other than the two benchmark windows, the first start after a Dota update that changes
  fonts, subpixel rendering and synthetic bold (the game uses neither).
- GLib, GObject, GModule and GThread are also unoptimised in the game and are not rebuilt: Valve's GLib cannot be
  matched with reasonable effort (FINDINGS 2026-12-01, "Pango and PangoFT2 rebuilt"). Do not retry without a new way
  to compare.
- The release carries both experimental options (owner's decision 2026-12-01): the workflow runs
  `src/kosmickrisp/build-driver.sh` and `src/textlibs/build.sh` before `make dist`. The text libraries' gate needs a
  Dota 2 install, which the build machine does not have, so two tracked files stand in for it: `src/textlibs/known.txt`
  (the digests of the game's ten text files the libraries were checked against) and `src/textlibs/verified.txt` (the
  sets of library bytes that passed the gate, one line per compiler). `build.sh` gives a build its `known.txt` only when
  the bytes it made are a listed set; a tagged build without one fails. Every run keeps its built folder as the
  artifact `textlibs-out`. To accept a new set (another Xcode on the runner, a changed patch): download that artifact,
  run `src/textlibs/verify.sh <Dota 2 install folder> <the artifact's folder>` on a Mac with the game, and when it
  passes add the set it prints to `verified.txt` (and copy its `known.txt` to `src/textlibs/known.txt` when the game's
  files changed). After a Dota update that changes one of the ten files, `known.txt` must be made again the same way
  before the next release (copies already installed check the changed files themselves meanwhile, above).
- Pango is LGPL, so a download that carries the rebuilt Pango must offer its source from the same place: `make dist`
  puts `pango-1.36.8.tar.xz` (the upstream tarball) next to the zip, and the workflow attaches it to the release; the
  changes are `patches/textlibs/` in the release's source archive.
- Revert: untick the row; or build the app without `make textlibs` (`rm -rf vendor/textlibs`, `make`). The own check
  alone: build without `vendor/textlibs/out/gate/` (the app then checks symbols only); its file `textlibs/checked.txt`
  can be deleted at any time.

- The window on a small screen (since 1.0.1): `layoutWindow` caps the window to its screen's usable height and the
  sections scroll (`sectionsShownHeight` in `Help.swift`); `--preview --preview-open 1 --preview-screen-height 900`
  shows it at a 14-inch display's height.

## The build workflow's triggers

Since 1.1.0 (owner, 2026-12-02) `.github/workflows/build.yml` runs on a `v*` tag, on a pull request and when started
by hand (Actions > build > Run workflow), not on a push to `main`: a tag follows every push here, and both built the
same commit. GitHub shares a cache between refs only when the default branch saved it, so the caches a tag run saves
(Mesa's build, the text libraries' downloads) serve a re-run of that tag but not the next tag; a run started by hand
on `main` before tagging saves them for every later tag. `src/textlibs/build.sh` tries each download for a few
minutes and FreeType from a second address, since the projects' servers are sometimes down.

## The app's own updates (since 1.1.0)

`AppUpdate.swift` (the check, the install, the app menu's items); decisions and texts in `Help.swift`. Since 2026-12-02
the app menu has "Check for Updates..." (a sheet says "up to date" or that the check failed; with a newer version the
install's confirmation), a checkable "Update Automatically" and a greyed line with the last check's result
(`updateMenuState`, `updateCheckResultHelp`); the "Updates" row of Advanced settings is gone. The main window's line
says "Version X is available." with Install and What's new links.

- The check: `GET https://api.github.com/repos/vprodan/dota-2-launcher/releases/latest`, at most once a day with
  "Update Automatically" on (key `updateCheck`, on by default; a failed check is tried again after an
  hour), or on **Check for Updates...**. The request carries the User-Agent `Dota2Launcher/<version>` and `Accept-Language: en`
  and nothing else of the user's. Never in launch-option mode, with `--quiet` or in the preview. The answer is kept in
  the data folder (`update/latest.json`).
- The install, only on the user's click and a confirmation, and not while Dota 2 or other work runs: the zip named
  `Dota2Launcher-<version>.zip` from exactly `https://github.com/vprodan/dota-2-launcher/releases/download/<tag>/`
  (redirects only to GitHub's own hosts), its size and SHA-256 against the API's `digest` (no digest: refused), the
  zip's entries (nothing outside the app's folder, no `..`, nothing under a symbolic link), then unpacked with `ditto`
  and checked again: one `Dota 2 Launcher.app`, `codesign --verify --deep --strict`, the same bundle identifier, the
  release's version and newer than the running one. The swap is two renames in the app's own folder; a failure puts
  the old app back. The version before is kept as `.Dota 2 Launcher.previous.app` until the next update. The new
  version is opened with `--after-update`, which skips the automatic start once: every later version must keep
  accepting that flag.
- What a release must keep true for older versions to update to it: the tag `v<version>`, the asset name
  `Dota2Launcher-<version>.zip` with "Dota 2 Launcher.app" at its top, the same bundle identifier, and
  `CFBundleShortVersionString` equal to the version (the workflow does all of it).
- The trust: the app is not notarized, so it rests on HTTPS to GitHub, the repository's ownership, the API's digest
  and the checks above. Files the app downloads itself are not quarantined; the app adds or removes no quarantine
  attribute.
- Checks without the network: `--preview-update latest|available|failed|never|installing`, `--preview-help
  update|updatemove`; `--update-check` prints the state; `--update-from <release.json> <zip>` (test only, needs
  `--data`, refuses a bundle in /Applications) runs the install against local files.
- Not run yet: the window's install against a real newer release on GitHub (the first one will be the release after
  1.1.0); macOS's App Management protection refusing the swap in /Applications (the error names the setting).
- The window on a small screen: when the sections do not fit, the scroll area gets a line at its top and bottom edge
  and an always-visible scroll bar (`sectionsOverflow` in `Help.swift`).

## Running experiments

Rules (full text in `offline-testing.md`): Steam in Offline Mode, one variable per experiment,
at least 3 runs per variant with control runs before and after, cold and warm reported
separately, a screenshot for anything that changes rendering (the prefill setting looked like
+9 FPS with a black screen), and an entry in `FINDINGS.md` for every experiment, including
negative ones.

Instruments (`xctrace`, experiments only; a profiler on the game is unsafe by "What counts as safe"): Time Profiler
attached to the game does not move its frames (2026-11-27), but xctrace keeps each raw recording
(`instruments*.ktrace`, 0.2-0.9 GB) in the temporary folder: remove it afterwards. System Trace wrote 38 GB in 60 s and
filled the disk: never longer than a few seconds, with a free-space guard. An all-process Time Profiler run hung after
recording.

```bash
# one benchmark run of the default fight window (needs .local/replays/9036234584.dem in the repo)
experiments/bench.sh --i-am-offline <label>

# other windows
. experiments/workloads.sh && workload timid && experiments/bench.sh --i-am-offline <label>

# where do the hitches come from: MoltenVK activity log matched to frames
MVK_CONFIG_PERFORMANCE_TRACKING=1 MVK_CONFIG_ACTIVITY_PERFORMANCE_LOGGING_STYLE=1 \
    experiments/bench.sh --i-am-offline diag && experiments/mvk-hitches.py "$(ls -dt .local/results/bench-diag-* | head -1)"

# measure through the launcher exactly as Steam starts it
LAUNCHER=$PWD/src/bin/Dota2Launcher.app/Contents/MacOS/Dota2Launcher experiments/bench.sh --i-am-offline <label>
```

`.local/results/bench-summary.tsv` collects one line per run (the experiment scripts write into
`.local/results/` in the repo, git-ignored). Stock baseline spread on the reference machine: average
FPS within 0.8, 1% low within 1.2 (4 runs). With complete caches the control runs spread more
on the lows (1% low 44.0-46.0, 0.1% low 27.6-38.2). Both are from build 6986, the blast window at 1512x982
(FINDINGS 2026-11-20, "BASELINE" and "MoltenVK settings A/B"), so judge a change against controls from the
same session.

## Troubleshooting

- **Launcher did nothing visible:** read `launcher.log` in the data folder. Started with `--quiet`, it shows a
  window only when there is work.
- **"Failed to start process: OS Error 260" in Steam:** something other than a path is in front
  of the launch option (for example `NAME=value`). A wrong path is the other thing to check
  (not tested which error Steam shows for it).
- **An answer-key capture records nothing** (the run's `fozcapture.log` says "loaded" but lists no
  objects): the game changed how it obtains Vulkan functions. Check which lookup it uses (`strings` on
  `librendersystemvulkan.dylib` and `libSDL3.dylib` for `vk_icdGetInstanceProcAddr` /
  `vkGetInstanceProcAddr`) and add the missing interpose in `src/capture-hook/fozcapture.cpp` (loaded with
  `INJECT=$PWD/src/capture-hook/bin/libfozcapture.dylib` in `experiments/bench.sh`).
- **"Game files: cannot be read"** in the window: the app was built without one of its pieces; the status says
  which (`make vcsexport` for the shader lister, `make vrf` for the ValveResourceFormat CLI). Rebuild shaders then
  shows the steps to get a complete copy (`rebuildHelp` in `src/launcher/Help.swift`).
- **A downloaded app does nothing or its rebuild fails at once** (a helper exits with status 137; the system log
  has `AppleSystemPolicy) ASP: Security policy would not allow process: ..., <path in the app>`): Gatekeeper kills
  quarantined code that is only ad hoc signed. Measured on 2026-11-25 with the 1.0.0 zip marked as a Safari download
  and unpacked by Archive Utility: all 24 files of the app carry `com.apple.quarantine`, `spctl -a -t exec`
  rejects the app and every helper (`cachetool`, `fozsynth`, `rebuildshaders`, `Source2Viewer-CLI`), and each one,
  started from the command line, is killed (status 137) before it runs. The app copies `cachetool` and
  `rebuildshaders` to same-length paths outside the bundle (`samelength-*` in the data folder,
  `/private/tmp/dota-2-launcher-<uid>`) with `FileManager.copyItem`, which keeps the quarantine attribute, so those copies
  are quarantined too. What "Open Anyway" changes for the nested helpers was not tested (it needs a person). The
  person at the Mac can clear the attribute from the whole app once:
  `xattr -dr com.apple.quarantine "/Applications/Dota 2 Launcher.app"` (revert: nothing to revert; a new
  download is quarantined again). A notarized build would not need this.
- **Rebuild fails:** `Dota2Launcher --rebuild` prints the reason. A crash in one pipeline
  loses the whole run (Fossilize's crash-isolating replayer is not built on macOS); bisect by
  running `Contents/Helpers/RebuildShaders.app/Contents/MacOS/rebuildshaders` by hand with
  `--graphics-pipeline-range`.
- **The game rejects the cache** (`Device ID mismatch in pipeline cache blob` in
  `game/dota/console.log` when started with `-condebug`): macOS or MoltenVK changed; the
  launcher's next start rebuilds.
- **Go back to stock:** "Remove the shader caches" in Advanced settings (or `--clean`), and clear the launch option.
  By hand: `caches/original/shaders.cache.blob` in the data folder is the game's own file from before the app's first
  rebuild (copy it to `game/dota/shadercache/vulkan/`), and Apple's Metal cache for Dota is
  `$(getconf DARWIN_USER_CACHE_DIR)com.valvesoftware.dota2/com.apple.metal`. `caches/previous/` holds the pair from
  before the last rebuild, to go back one rebuild.

## Release checklist

1. `make install` from a fresh clone (below, "Fresh-clone build check"; done for 1.0.0 on 2026-11-25 with the
   Command Line Tools only, into a scratch `PREFIX`).
2. A rebuild from the app window with the release build; then, Steam offline, a start with the app's Play button
   (through Steam) and, with the optional launch option, through Steam's Play button (below, "At the Mac"); three
   baseline runs on each replay window; compare with the README table (per window; more in `docs/results.md`).
3. `git status` shows nothing from `.local/results/`, `caches/`, `.local/replays/`, `vendor/vrf/`;
   `.claude/hooks/publish-scan.sh --all` passes (personal paths, Steam ids, data files in tracked files). The
   packaged binaries are checked by `make dist` itself (it stops if the checkout's path or the home folder is in any
   file of the app outside `Helpers/vrf`).
   The README badges and the Releases link assume the repository is
   `github.com/vprodan/dota-2-launcher`; change them if it lives elsewhere.
4. Update `CHANGELOG.md` (the version's heading gets the date instead of "unreleased") and the version
   (`appVersion` in `src/launcher/Core.swift`; the bundle's `CFBundleShortVersionString` is made from it by
   `src/Makefile`).
5. Done for 1.0.0 (2026-11-28, user decision 2026-11-26): the history was squashed into one commit before the
   first push (`git checkout --orphan`, one commit, `git branch -M` to `main`); the public history starts there.
   Later releases are ordinary commits on top.
6. `make dist` locally and open the app from the unpacked zip once; then push a tag `v<version>`
   and check that the workflow publishes the release with the zip (and Pango's source), with the version's CHANGELOG
   section as its notes. GitHub shows each asset's SHA-256; no checksum file is attached.

### Fresh-clone build check (no game needed)

```bash
git clone <repo> <scratch>/fresh && cd <scratch>/fresh
make install PREFIX=<scratch>/apps
"<scratch>/apps/Dota 2 Launcher.app/Contents/MacOS/Dota2Launcher" --data <scratch>/data --info
```

The `rebuild:` line of `--info` must name Invoker and have no `cannot run:` part. To check the Command Line Tools path as well, run
the `make` with `DEVELOPER_DIR=/Library/Developer/CommandLineTools` (the icon comes out flat).

### At the Mac: the window, Play and the launch option (needs the game)

Steam in Offline Mode (`docs/offline-testing.md`). Each step names the `launcher.log` lines that confirm it; the
log is in the data folder. Step 1 uses a data folder of its own, so the real one (and its `caches/original/`) is
not touched; the rebuild still writes the game's caches, as every rebuild does.

1. **Rebuild from the window, on a fresh install.** Unpack the release zip as downloaded (Safari, or the zip from
   the workflow artifact opened in Finder) into `~/Applications/test/`, keep the installed app as it is, quit
   Dota 2, and start the new copy with an empty data folder:

   ```bash
   open -n "$HOME/Applications/test/Dota 2 Launcher.app" --args --data "$HOME/Library/Application Support/Dota2Launcher-test"
   ```

   - First open: macOS blocks it ("could not verify ... is free of malware"). Click Done, then System Settings >
     Privacy & Security > "Open Anyway", confirm with the password, and run the `open` line again. Note every
     further prompt and which file it names (the helpers inside the app, or the `x.app` copies in the data folder
     and `/private/tmp/dota-2-launcher-<uid>`). Before "Open Anyway" every executable in the downloaded app is killed
     at start (measured 2026-11-25, below); whether "Open Anyway" for the app also lets its helpers run is what this
     step finds out. Check afterwards with
     `/usr/bin/log show --last 1h --style compact | grep "Security policy would not allow"`: no line naming a file
     of the app or an `x.app` copy means none was blocked.
   - The window says a rebuild is due and starts it by itself; progress moves through the export, the replay and
     the spread passes for the first tier ("first part", about 12 minutes measured (12.1 and 11.6)), then it is
     installed and the rebuild is done (the rest is optional: Advanced settings, "Build the full set", about 40 minutes
     more). Leave it alone until it says the caches are ready.
   - Log: `---- launcher 1.0.0 start, 0 command arguments`, `rebuild: new macOS, MoltenVK, game build or game files`,
     `invoker export: exit 0, ...`, `invoker set: ...`, `replay ...: exit 0, <n> pipelines compiled, 0 failed, ...`,
     `spread (first part): 189 passes (<n> v passes skipped after 8 that added nothing), ...`, `prime: exit 0 in <n> s ...`, `rebuild: library cache grew by ...`,
     `rebuild done in <n> s; installed <n> bytes`. A line `replay: no same-length copy` or a `prime:` line with
     another exit means a helper copy did not run (likely Gatekeeper; see the prompts noted above).
2. **Play with Steam not running.** Quit Steam completely (Steam > Quit Steam; `pgrep -x steam_osx` prints
   nothing), open the test copy again with the same `open` line and press Play.
   - Steam starts (still offline), then Dota 2 starts by itself without a second click. If Steam only opens its
     window and the game does not follow, that is the finding.
   - Log: `launch: open steam://rungameid/570`; after a rebuild also `first start: watching, about <n> bytes expected`
     and `first start: compiled after <n> s, ...` (or `cache stopped growing`). `first start: game did not start`
     after 180 s means Steam did not pass the start on.
   - The window stays open while the game runs (Play off, "Dota 2 is already running."). Quit the game: within a few
     seconds the log has `the game quit: checking the caches again`, and the game does not start again even with
     "Start Dota 2 automatically" ticked. Right-click the Dock icon: Play only, on and off as the button is. With "Close
     the app after Dota starts" ticked, the app quits once the game runs (log: `quit after start`).
   - Delete the test data folder afterwards if you like; the real one was not used.
3. **Through the launch option** (once, with the installed app). Steam > Dota 2 > Properties > Launch Options:

   ```
   "/Applications/Dota 2 Launcher.app/Contents/MacOS/Dota2Launcher" %command%
   ```

   Press Play in Steam.
   - The launcher window shows, or with valid caches only briefly, and the game starts; an error "OS Error 260" or
     another message from Steam means it did not accept the quoted path with spaces.
   - Log: `---- launcher 1.0.0 start, <n> command arguments` with n above 0, then `launch: <the game's command>`.
   - Clear the launch option afterwards (or keep it, if you want Steam's Play to go through the app).

## What counts as safe

The release app may only do what keeps the game process as Valve shipped it (fine for matchmaking): launch options
and stock cvars; environment variables read by Valve's own MoltenVK or by Apple's frameworks; macOS settings and
features (Game Mode, display modes); separate processes (the launcher, its helpers, monitors); cache files in the
stock format that the unmodified game accepts. Unsafe (offline, local lobbies and arcade only; never in the release
app, which never hooks, injects or replaces libraries): our code in the game process or a changed game file, that is a
replaced or patched `libMoltenVK` / `libVulkan`, an injected dylib, interposer or Vulkan layer, hooks of any kind, a
profiler or debugger attached to the game. Grey cases (a Vulkan layer: overlays use the same mechanism elsewhere, but
Valve publishes no allowlist) count as unsafe. One owner-accepted exception (2026-11-30): the experimental KosmicKrisp
option ("KosmicKrisp (experimental)" above) loads our shim into the game in place of Valve's MoltenVK; it is opt-in,
off by default, labelled experimental in the window and the README, and only in an app built with `make kosmickrisp`. Experiments may hook (test-only code under `experiments/` and
`src/capture-hook/`, offline). The split is reasoning about the
mechanism, not a test result or a statement from Valve; all testing stays offline either way (`offline-testing.md`).
Rosetta 2 makes no in-process change safer, but a native arm64 helper cannot be loaded into the x86_64 game, so it
is out of process by construction; Rosetta's own switches are OS features (`ROSETTA_ADVERTISE_AVX=1`: no measurable
difference, FINDINGS 2026-11-24). References: MoltenVK's configuration parameters
(https://github.com/KhronosGroup/MoltenVK/blob/main/Docs/MoltenVK_Configuration_Parameters.md) and Apple's Metal
Performance HUD (https://developer.apple.com/documentation/xcode/monitoring-your-metal-apps-graphics-performance).

## Open items

What is still open of the safe roadmap, closed on 2026-11-26 (FINDINGS 2026-11-26, "The safe roadmap closed"). Each
item is a check or a hypothesis until it has a FINDINGS entry with numbers. Dates point at FINDINGS entries.

### Before 1.0.0 is tagged

Release matters, handled by the user right before the release ("Release checklist" and "At the Mac" above).
- A rebuild from the app window, end to end, on a fresh install from the release zip (the timed rebuilds ran from
  `--rebuild` or scripts). "At the Mac", step 1.
- Whether the bundled helpers of a downloaded (quarantined) zip run after "Open Anyway": before it Gatekeeper kills
  every one (2026-11-25, "Troubleshooting" above); step 1 finds out.
- Play with Steam not running; step 2. The optional launch option worked twice, both with the KosmicKrisp option on (Steam accepts the quoted path with the
  spaces in the app's name; FINDINGS 2026-11-30, "KosmicKrisp started by Steam through the app's launch option"). Play with Steam running worked once, with an earlier version (2026-11-22).
- The first run of the GitHub workflow (never run; written before the repository was pushed).
- Decided 2026-11-26: 1.0.0 ships without notarization (an ad hoc signed zip; the README's "Install" explains the
  one-time Privacy & Security > Open Anyway step). It can be notarized in a later release (needs an Apple Developer
  ID). Whether the helpers run after "Open Anyway" is the item above.
- Done 2026-11-28 (decided 2026-11-26): the history is squashed into one commit ("Release checklist", step 5), so
  the published history carries one commit identity.

### With the next change that bumps the stamp

- `set.txt` (`fozsynth derive --set`) lists the compute pipelines with push constants that `invoker.foz` leaves out
  (`src/invoker.cpp`), and it feeds the stamp's set digest and the installed list. Filtering them changes every
  stamp's set digest, so every install would rebuild once: do it together with a change that bumps the stamp anyway
  (decided 2026-11-28).

### Small checks left

- The behaviour decided on 2026-11-28 (Dota started during work stops it; a rest that fails on shader libraries leaves
  a finished first tier; finished steps kept after a refused install; transient failures on a nearly full disk; the
  shader-code extraction's exit 3 as a failure) was checked with `make -C src test` and with a scratch copy of the app
  whose helpers were stubs, in throw-away folders (a dummy process named `dota2` for the first); not with a real
  rebuild or the game. The 8 GB disk need at level 1 is an estimate (`rebuildDiskNeed`), not measured.
- The window's "Build the full set" button (Advanced settings) from a first-tier install to the installed full set
  (about 40 min at level 0); the same path ran up to the start of the rest, then asked for by an environment variable
  that is gone (2026-11-26, "The first tier as the default build").
- The game after a put-back with the kept Metal folder: one short pair (`wallachia`, `timid`, 3 runs) against a fresh
  set; the folder's entries are identical (2026-11-26), the game run is not made.
- Warm (second-sight) runs, one small check: level 0, the tier against the full set, `wallachia` and `timid`, 3 runs
  per variant. Not measured; cold first sight is the case the caches are for.
- The early stop of the v spread passes (2026-11-27, "The early stop of the tier's spread passes in the app") is in the
  code for the first tier only (the app's `--tier-run`: the same function entries, 183 s of passes instead of 434 s).
  Not run: the rest or the one-step full set with it (about 40 min) before `earlyStop` is used there, one level-1 tier
  run (about 30 min), the app's own path (same-length helper into Dota's folder), and `tierEstimate`'s texts (about 4
  min less at level 0). The tier replay's library keys differed from an earlier replay (same libraries by size):
  unexplained, not from the rule.
- What still hitches with the caches in place (2026-11-27, "The hitch series"): no frame of 20 ms or more in `fresh`
  or `blast` is shader work (3 D runs each). `fresh` 68094 (about 42 ms warm at 2560x1440) is main-thread work with
  the window's largest burst of new images, mostly render targets, and command buffers;
  `fresh`'s random 30-42 ms frames are main-thread stalls in three stretches of the replay with no signature in
  MoltenVK's log or the miss logger. `blast`'s random frames of 2026-11-25 did not appear (stay unexplained). The UI's
  render-target cache on (`+panorama_disable_render_target_cache 0`) made 87% fewer new render targets, 68094 about 1 ms
  lower and the 1% low unchanged (2026-11-27, `fresh` warm, rejected), so 68094 has no known safe lever. The profiler
  (2026-11-27, "Profiling the game's main thread") named 68094 (the UI's style and layout pass with the scoreboard's
  update) and 61934 (a label's text layout through pango); in the random frames (3 frames of one run) the whole game is
  off the CPU for 11-21 ms. Named 2026-12-01 for traced instances: a `sched_yield` (`swtch_pri`) of the engine's spin-wait taking a full 10 ms slice with idle cores (6.5 million yields per 20 s). The yield is the C++ library's wait back-off in `libtier0.dylib`, no setting; replaced by a spin (test-only hook) no difference in 4 pairs (FINDINGS 2026-12-01). Not shown: that it removes the rare stalls; a fix would be our code in the game, so this is an observation, not open work.
- After the next level-1 rebuild: the stored bytes of Apple's function cache (`fsreplay.py` of 2026-11-27, a private script that is not in the repository, on
  `functions.list`): the level-1 set alone is at the 1 GiB cap (2026-11-27), so a larger set would push out its own
  entries.
- "Remove the shader caches" (2026-11-27): `--clean` was run against throw-away folders only (all four test
  variables): the original put back with the index kept, no original, a stock install (nothing removed), a second run,
  a crash after the stamp (`--info` reads "rebuild due", a second run finishes), another copy holding the lock, and a
  process named `dota2` (refused; also the real game once). The window's row, sheet and refusal were seen in
  `--preview` screenshots; the window's own removal (the "Removing..." state, the state read again, Quit during it) was
  not clicked through.
- The immediate automatic start, the window staying open after a start, the check after the game quits and the Dock
  menu (2026-11-27): the conditions are tested as pure functions (`make -C src test`); none of it was run with the game
  or Steam (the "At the Mac" steps cover it), and the Dock menu was not opened by a person.
- Looks a person has not checked yet: the opened sections in light and dark were seen in `--preview` screenshots on
  2026-11-27 ("Build the full set" flush left under its note, disabled state), not by a person.
- Skip and play, Quit and Ctrl-C while a file step runs (a put-back, a park, an install): the wait (`Work.fileStep` /
  `Work.endFileSteps`, the "stopping" state) is tested by code review and the inert preview only, never with a real
  file step running. A note for later changes: after the end, `endFileSteps` keeps its recursive lock on a pool
  thread; nothing starts a file step after that today, but a new one on that same thread would pass through.
- "Build the full set" flush left with its note: measured in `--preview` on macOS 27 only; the frame comes from the
  button's alignment insets, which were not looked at on an older macOS. The same holds for the main row (Rebuild and
  Play placed the same way since 2026-11-28; seen in `--preview` on macOS 27).
- "Build the shader caches automatically" (2026-11-29): the decision (`dueWorkStartsNow`, `rebuildRequest`) is tested
  as pure functions against a first build, a rebuild, a wanted rest, an update check and both put-backs, with the
  setting on and off; the checkbox seen in a `--preview` screenshot (above "Start Dota 2 automatically", `--preview-idle replay`). Not
  run with the game or Steam, and not clicked by a person: opening the app with work due and the setting off, `--quiet`
  and the launch option with work due, Rebuild shaders running a due update check.
- Option at launch skips the automatic start once (2026-11-27): the condition and the line are pure functions
  (`autoStartNow` with `optionHeld`, `autoStartSkippedNotice`, tested); the line seen in `--preview` only
  (`--preview-option`). Not checked by a person: opening the app with Option held and the setting on
  (from Finder, the Dock, Spotlight; the flag is read in `applicationDidFinishLaunching`, so Option must still be down
  when the app has finished launching), the tooltip.
- The first-start watcher in percent (2026-11-27): its fraction (the growth of Apple's library cache over the growth
  the rebuild recorded in `first-start.txt`, within 6 % of the compile count when measured) was already the bar; the
  line now shows it as a whole percent through `MonotonicFraction` instead of "about ... left" (an estimate from the
  growth rate so far, before the first growth from one rate measured on 2026-11-21). Seen in `--preview` only
  (`--preview-firststart`); not seen with a real first start (the rebuild's `cachetool prime` leaves
  little or nothing pending since 2026-11-24).
- The notification when work ends (`WorkAlert.swift`, 2026-11-27): the decision and texts are pure functions
  (`workEndNotification`, `askNotifyPermissionNow`, tested); the texts seen in `--preview` only. What an ad hoc signed
  app can do was checked with a throw-away probe app signed as `make dist` signs (`codesign --sign -`): run from an
  ordinary folder macOS accepted it and showed its permission alert; run from `/private/tmp` it refused it
  ("Notifications are not allowed for this application"; usernoted: "Failed to find or validate client"), which a
  translocated copy (opened from Downloads with the quarantine flag) likely gets too: then the Dock icon bounces. Not
  checked: a notification shown after "Allow" (the probe's alert was answered No), its click bringing the window back,
  the bounce, the alert appearing 15 s into a real rebuild.
- The two instruction sheets (`Help.swift`): seen only through `--preview-help rebuild|fullset`; their
  buttons (OK, the link) were never pressed, and the "Build the full set" sheet was not seen with Dota running.
- The overall progress in percent, the Dock bar, closing and reopening the window, the idle line of a stopped rebuild
  and the start-over warnings (2026-11-27): built and tested as pure functions (`make -C src test`: the percent never
  goes down through plan changes, a start from kept steps and kept steps that did not count; the kept steps read from
  steps.txt; the warnings' conditions) and started in `--preview` only. Not checked by a person: the Dock bar (drawn,
  cleared at each end, the "!" badge); closing the window during work and reopening it from the Dock and Window >
  Show Window; the sheets' buttons (Keep working, Quit anyway, Skip anyway; Cmd+Q a second time while a sheet is up;
  Quit from the Dock's menu; the sheet going when the work ends under it); a sheet on a hidden app (the window cannot
  be minimised: no minimise button); logout or restart during work (no sheet, at most 20 s for a file step); a real
  stopped and resumed rebuild (the idle "Stopped at N%" line against the percent the run then shows, the "Going on"
  note); a real put-back, update check and delta with the new bar (their weights are estimates: the flips measured
  once per level, the update check and the delta from test V1 only); how evenly the percent moves in a real run (one
  run per kind behind the weights; level 1 in one step is an estimate). When a plan changes on the way below the
  shown value (rare: a tier table without a usable first tier for the derived set, no same-length copy, an installed
  first tier no longer valid for the rest, kept steps dropped after the export), the rest of the bar stands for the
  rest of the new plan, so from then on the percent moves slower than the weights alone would.

### Waits for an event

- The next Dota update with new pipelines: test V5 of the incremental rebuild (`incremental-rebuild.md`: keep the old export and
  installed list, let the update check run, compare with a full rebuild into a test cache, score against a fresh
  answer key, record the true change fractions). Level 3 passed V1 (the same 82,141 entries, 185 s instead of
  2,387 s; 2026-11-25, "Incremental rebuild, test V1") and stays off (`deltaEnabled` in `Update.swift`) until then;
  turning it on is the decision after V5. The first real update (6988 -> 6997, 2026-11-27) changed 49 models (trees and plants), removed 3 particles and no shader
  or pipeline: level 2, list unchanged, 28 s; it could not test V5. With the next update that does: the 199-pass spread schedule against the full one (2026-11-25,
  "Spread schedule"), coverage of the engine table at both quality levels and the tier table's log line, relearning
  either if they dropped ("After a Dota update", "Relearning the tier table").
- With V5, since they matter only once the delta path is on: the incremental rebuild's tests V2 (times), V3 (failure
  path), V4 (in the game) and V6 (level 1 soundness) (`incremental-rebuild.md`, "Before it becomes the default"); only
  V1 has run.
- The next macOS major or minor update: do the stamp and the header check rebuild as expected (only an emptied Metal
  cache was tested), and does the game reset `video.txt` once as expected (the device id holds macOS major.minor,
  2026-11-25, "Why the GPU device id the game sees changed once").
- A native arm64 Dota: re-baseline at once (every number here is under Rosetta) and build the helpers for arm64 (the
  facts table above). Watch Apple's Rosetta timeline before upgrading macOS.

### Known oddities (not work; listed so nobody chases them twice)

- A series run just after the user unlocked the Mac was about 20% faster for both variants alike (2026-11-25,
  "Invoker v4b alone"). The reason A/B series interleave run by run.
- The game rewrote its cache pair itself in one normal online session (2026-11-20, again on 2026-11-27 after the
  first session with the installed tier); not reproduced offline (2026-11-25). Harmless: the kept copy goes back.
- A frame 6.6 s after playback starts in every measured window (2026-11-25, "The warm hitch frames with no shader
  work"): the timedemo's own start event. The random frames there (`blast`, 33-38 ms, up to 45 ms in 2026-11-27's
  count) stay unexplained: they did not appear in the hitch series of 2026-11-27 (other build, resolution and set).
  `fresh`'s random frames are stalls of the whole game, 11-21 ms with almost no thread on the CPU (3 frames, 2026-11-27,
  "Profiling the game's main thread"); named for traced instances on 2026-12-01 (a `sched_yield` of the game's wait
  back-off that takes a full 10 ms slice; no setting, FINDINGS 2026-12-01). The start event is the replay unloading spawn groups.
- Cache files with the same Metal entries differ slightly in size (2026-11-26, 2026-11-25); no effect on any check.
- The game does not exit after `timid2` with every quality setting on: it hangs in its own shutdown (2026-11-26).
- Folders named in older FINDINGS entries may be gone: `.local/results/` was pruned on 2026-11-27 (the pipeline-cache
  copies `bench.sh` made, scratch and intermediate folders, leftovers of removed ways). Kept: every answer key, Steam's
  Linux pipeline list, the level-1 full snapshot of 2026-11-26, `bench-summary.tsv`, the rest of every run folder and
  everything a doc cites.

## Settled, parked and rejected (do not re-propose without a new hypothesis)

Kept as they are (decided 2026-11-28):
- Skip and play during "Build the full set" leaves the rest wanted: it goes on at the next launches until done (the
  window says so).
- The check when the game quits may start due work by itself, as opening the app does.
- Maintainer modes stay in the release binaries (`cachetool merge`, the shader lister's research modes,
  `fozsynth learn`), and so do `experiments/misslog/` (the one tool that times pipeline creation in the game) and
  `tier-table.py convert`.
- Letting `fozsynth derive` skip pipelines whose module could not be extracted (instead of failing) changes the set:
  only with a measurement.

Settled (measured):
- `fps_max` 144 and 120 never bind in fights, 72 binds but is not steadier; `r_low_latency 1` and
  `ROSETTA_ADVERTISE_AVX=1` no measurable difference (2026-11-24, "Stock pacing knobs"). The game carries
  `VK_NV_low_latency2` / `VK_AMD_anti_lag` integrations; the bundled MoltenVK offers neither (2026-11-24, "Static
  look").
- Stock video settings and variables in a fight (FINDINGS 2026-12-01, "The fight frame by the engine's own budget
  groups"): FXAA and the size cull threshold change nothing (3 runs each); depth of field, texture mip bias, normal
  maps, parallax, compute bloom and health bars showed nothing in a one-run screen; portrait animation off is 0.19 ms
  in the profile and mixed in FPS. Only the pool's size gains (`-threads 8` or 9, +1.5% average; the 1% low within the
  spread). Over the whole playback the frame is rendering 53% (UI 15%), simulation 31%, networking 9%.
- Frame Boundary (FINDINGS 2026-12-01, "Frame Boundary read"): 2.8 ms of a fight frame is the main thread waiting
  for the previous frame's rendering; `r_late_particle_job_sync`, `r_frame_sync_enable`, `r_limit_particle_job_duration`
  and `r_ui_update_parallel_with_server` showed nothing (one run each). A test-only replacement of the C++ library's
  `shared_mutex` (the renderer's sampler cache contends on it) gave +2.2% average in the clone: code in the game, not
  in the app.
- Panorama's layout variables (FINDINGS 2026-12-01, "Panorama read"): the second layout pass off, transitions off and
  label wrap-before-shrink off change nothing; no stock variable reaches the cost of styling and layout. The UI is
  1.2 ms of a frame in the quiet window and 1.7-1.95 ms in the fight, and the ~42 ms frame is the scoreboard built in one frame.
- The UI's text libraries (FINDINGS 2026-12-01, "Valve's text libraries"): shipped unoptimised; HarfBuzz and
  Fontconfig rebuilt at `-O2` take about 7 ms off the text hitch in the clone, average FPS unchanged. With FreeType
  too (Valve's Infinality settings and line metrics reproduced, byte-identical text; "FreeType rebuilt optimised"):
  the `blast` fight's 1% low 42.2 -> 45.3 FPS in 3 of 3 pairs, text hitches 8-11 ms shorter. Shipped as an opt-in
  experimental row by the owner's decision of 2026-12-01 ("Text libraries (experimental)" above).
- The UI's render-target cache on (`+panorama_disable_render_target_cache 0`; off in the stock game): 87% fewer new
  render targets, the same UI, `fresh` 68094 about 1 ms lower, the 1% low and the random frames unchanged (2026-11-27;
  `fresh` only, warm, 3 runs each, 2560x1440). Steam's `+@panorama_min_comp_layer_dimension 0` names no variable in
  build 6997; `panorama_temp_comp_layer_min_dimension` only enlarges temporary layers (not tried). Not tried either:
  the layer cache and atlas variables.
- MoltenVK, warm: argument buffers much worse (1% low ~47 -> ~15 FPS, 4 libraries fail to rebuild), command pooling
  off 2-3% slower, 16 / 256 command buffers and MTLEvent semaphores no difference (2026-11-25);
  `MVK_CONFIG_USE_MTLHEAP` no effect (2026-11-20); prefill 1 black screen (2026-11-20), 2 and 3 no difference, nor
  `VK_GOOGLE_display_timing` in a timedemo (2026-11-25).
- The job pool's size: `-threads` 5 / 7 / 8 against the stock 11 (physical cores - 1; the game cannot tell
  performance from efficiency cores under Rosetta): with 8 the average about 1% and the 1% low about 1.5 FPS higher,
  worst frames the same (4 clean pairs, one window; 2026-11-30); a second series on 2026-12-01 confirmed the average
  (+1.5%) and did not resolve the 1% low. Not an app setting.
- The UI's JavaScript engine runs interpreter-only in the stock game (`v8_jitless` 1); `+v8_jitless 0` no
  difference, its effect unverified (2026-11-30).
- Variable refresh (Adaptive Sync) costs no FPS in the benchmark; in exclusive fullscreen the game sets the display
  mode itself, so macOS's Displays setting does not reach it (2026-11-30).
- Closed by reading, no run (FINDINGS 2026-12-01): Rosetta has no tuning switch besides `ROSETTA_ADVERTISE_AVX`
  (twelve variables, the rest debugging); none of steamac's 81 unported KosmicKrisp patches touches the present path
  or the main thread; Dota's shaders write no motion vectors, so frame interpolation and a temporal upscaler cannot be
  added from a driver; a spatial MetalFX upscale in place of FSR 1 would change image quality only.
- Scheduling from outside: no public thread-to-core pinning, `taskpolicy -t 0 -l 0` no difference, `-high` refused by
  macOS; `-prewarm` and `+map_enable_background_maps 0` do not exist in build 6988 (2026-11-25).
- The fight windows are CPU-bound: render scale 0.5 / 0.8 / 1.0 changes nothing (2026-11-25, "CPU or GPU").
- KosmicKrisp's remaining 0.4-0.5 ms per frame is the game's main thread doing about 5% more of its own work (client
  systems, UI), not driver code, Rosetta's runtime, the clock or scheduling. No difference from: keeping a command
  pool's upload buffers (1,024 spares instead of 32), MoltenVK's heap and budget, `maxUniformBufferRange` 4 GB or
  MoltenVK's `maxMemoryAllocationCount` reported by the shim, or the shim answering the game with MoltenVK's
  features, limits and format properties (median frame 12.81 against 12.82 ms). The loader is not on the game's call path; the driver's
  own code on the main thread is 0.06-0.07 ms per frame, so compiler flags cannot close it (2026-11-30, "The rest of
  KosmicKrisp's gap").
- Exclusive fullscreen stays, a borderless window is no steadier; Game Mode has no switch apart from fullscreen
  (2026-11-25).
- Long session (~38 min): no drift, swap or thermal change; sampler overhead not measurable (2026-11-25).
- The rebuild fills Apple's per-app library cache: first start 16 s instead of ~470 s (2026-11-24). Spread passes are
  needed (2026-11-24, "Union with and without the spread passes") and cannot run in parallel (2026-11-24).
- Start time: the cache file costs about 13 ms per MB at every start, 4.5 s for 355 MB (2026-11-25).
- `vulkan_pipeline_cache_max_size_mb`: the limit is 4096 MB (2026-11-25).
- Apple's Metal function cache: at most 1 GiB of stored entries (the library cache likely has its own limit; inferred), least recently used removed first; an
  environment variable can only lower it (2026-11-27). The level-1 set alone fills it: a folder per level stays.
- Shader system audit: descriptor coverage, specialization constants and pipeline variants complete up to the named
  leftovers (2026-11-25); held-out coverage 99.6% on two stretches (2026-11-25); creation feedback: 0-1 miss per key
  (2026-11-25).
- Cache invalidation: every version the roadmap named is caught when the app runs (2026-11-25, "Cache invalidation");
  of its four gaps the path length, a partly emptied Metal cache and same-build file changes (the stamp's `dirs` hint)
  are built (`incremental-rebuild.md`, "Implementation"); for a helper changed without a rules bump the rule stands:
  bump `invokerVersion` when the derived set changes.
- The GPU device id holds macOS major.minor, MoltenVK revision and GPU family (2026-11-25).
- Other video settings: covered unless they raise shader quality (2026-11-25); shader quality 1 support since (open
  items above).
- Steam's client (~45% of a core while the game plays) is Steam's IPC thread answering the game; not avoidable from
  outside (2026-11-25, "`sample steam_osx`"). Spotlight and Time Machine were no factor (2026-11-25, "Background load").
- Cover-list rebuild (one pipeline per model key): REJECTED as modelled, 12,772 function entries missing (2026-11-26).

Parked (not worth doing with what is known):
- More MoltenVK variables and persisting per-hardware configurations: every knob tried is equal or worse and the
  fights are CPU-bound (2026-11-25). `MVK_CONFIG_SYNCHRONOUS_QUEUE_SUBMITS` and the shader compression algorithm: the
  game sets both itself through MoltenVK's API (2026-11-25; facts table).
- Low-latency sleep and input-to-display latency: latency, not pacing; `r_low_latency` did nothing (2026-11-24); no
  measuring rig.
- Dynamic resolution, MetalFX, Metal 4, frame interpolation, ProMotion detection beyond System Info: render scale
  changes nothing in the fights (2026-11-25), and any use needs a modified runtime.
- Automatic performance profiles: no safe knob beat stock; portrait animation off was mixed (2026-11-25, "Video
  settings that can change CPU work per frame").
- Valve's MoltenVK against upstream, and the Rosetta share of a CPU-bound frame: only useful for replacing the
  library (did not help, FINDINGS "Carried over") or with a profiler on the game (unsafe).
- Memory-pressure-aware caching, compile concurrency by free memory, leak tests: no pressure or swap in ~38 min
  (2026-11-25); the rebuild runs before the game.
- Display changes and crash detection on the launcher side: the launcher is gone while the game runs.
- The remaining misses (eight pipelines, each under 20 ms once per install; 2026-11-25), the 94 shader families with
  no output rows (not drawn in any capture; 2026-11-25), texture streaming keys in `gameinfo.gi` (no measured cost;
  test with console variables first; 2026-11-25).
- Steam's Linux pre-cache as a pipeline source: no Mac state in it; used only as a private answer key and to learn the
  tier table (2026-11-26).

Rejected by the user (2026-11-25):
- `MVK_CONFIG_FAST_MATH_ENABLED` off: on by default, a fair test needs two rebuilds (2026-11-25, "MoltenVK fast math").
- The full per-setting video cost table: the whole CPU-side bundle costs 8% average, 7-11% in the lows (2026-11-25).
- Shader names from the game's compile log: only if the hook-based miss logger becomes unavailable (2026-11-25).
