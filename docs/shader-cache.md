# How the shader cache works

> Upstream reference at `facfe92`. See the [Intel README](../README.md) for this fork’s build and test instructions. Upstream timings refer to Apple Silicon. The Intel app omits the experimental options and self-updates.

The launcher's one job is to keep Dota 2's two shader caches complete, so the game does not stop to
translate or compile shaders in the middle of a fight. This page explains what those caches are, why the
stock game leaves them incomplete, and how the app rebuilds them from the installed game files with the
game closed (the way called Invoker in `ways.md`). The numbers are from `FINDINGS.md`, which has every
experiment behind them, including the ones that failed. One machine was measured: a MacBook Pro with an M4 Pro
running macOS 27.2.1.

## The problem: two caches, both incomplete

Dota 2 for macOS draws through MoltenVK, which runs Vulkan on top of Metal. Before the GPU can draw with a
pipeline (one combination of shaders and render state), that pipeline has to pass through two steps, and each
step has its own cache:

```mermaid
flowchart LR
    need(["The game needs<br/>a pipeline"]) --> q1{"In MoltenVK's<br/>pipeline cache?"}
    q1 -->|yes| read["Read the<br/>Metal source"]
    q1 -->|no| conv["Translate<br/>SPIR-V to Metal source<br/>(CPU)"]
    read --> q2{"In Apple's<br/>Metal cache?"}
    conv --> q2
    q2 -->|yes| load["Load the<br/>compiled code"]
    q2 -->|no| comp["Compile for the GPU<br/>(tens of ms)"]
    load --> draw(["Draw"])
    comp --> draw
    classDef slow fill:#fde2e1,stroke:#c0392b,color:#000
    classDef fast fill:#e3f4e1,stroke:#2e7d32,color:#000
    class conv,comp slow
    class read,load fast
```

When either red step happens during a frame, that frame is late: a hitch.

| Layer | Where | What the stock game does |
| --- | --- | --- |
| MoltenVK pipeline cache | `game/dota/shadercache/vulkan/shaders.cache.blob` | The game compiles pipelines on worker threads, each with its own cache, and never merges them into the cache it saves. Almost nothing is saved (17 entries in a logged run on build 6986), so every new game process translates the shaders again. In that build's logged warm run, 15 of the 18 hitch frames contained such translations. |
| Apple's Metal cache | one folder per app, by bundle identifier (`com.valvesoftware.dota2`) | Fills as the game shows things. When it is empty (after a macOS update, say), everything compiles again as it appears: in one team-fight run on build 6986 with a trained pipeline cache and this cache emptied, the worst frame was 398 ms and 57 frames hitched. |

## What the app does

The app sits in front of the game. Open it instead of pressing Play in Steam:

```mermaid
flowchart TD
    open(["Open Dota 2 Launcher"]) --> check["Check both caches<br/>(takes a second)"]
    check --> ok{"Valid?"}
    ok -->|yes| play(["Ask Steam to start Dota"])
    ok -->|"shader cache file changed,<br/>kept copy intact"| back["Put the kept copy back<br/>(about a second)"] --> play
    ok -->|"video settings changed the<br/>shader quality, its caches kept"| putb["Put back the caches built<br/>for that quality (seconds)"] --> play
    ok -->|"Dota update"| upd["Update check: what did<br/>the update change?"]
    upd -->|"nothing the rebuild reads<br/>(about 2 s)"| play
    upd -->|"files, but no new pipeline<br/>(39 s to about 3 min)"| play
    upd -->|"new pipelines"| rebuild
    ok -->|"new macOS, MoltenVK, game location,<br/>engine table; caches missing;<br/>other shader quality, nothing kept"| rebuild["Rebuild both caches, game closed:<br/>the first tier, about 12 min<br/>(quality 1: about half an hour)"]
    rebuild --> play
    rebuild -.->|"only if asked for: Advanced settings,<br/>Build the full set"| rest["The rest of the set:<br/>about 40 min more<br/>(quality 1: about 1 h 45 min)"] --> play
    rebuild -.->|"Skip and play"| play
    rebuild -.->|"stopped or skipped:<br/>goes on from the last finished step"| rebuild
```

The check, in order (`readState` in `src/launcher/Core.swift`; the stamp and the decisions in
`src/launcher/Incremental.swift`, the update check in `src/launcher/Update.swift`; design and measurements in
[incremental-rebuild.md](incremental-rebuild.md)):

1. **Stamp** (`caches/stamp.txt`, three parts). `env`: the macOS build, the MoltenVK in the game, the length of the
   game executable's path and file name (Apple files its library entries under them), how the caches are built, the
   engine table and the rules version. If any of them differs, a full rebuild is due; the log names the field.
2. **Shader quality** (`set.quality`, from the game's `video.txt`; see "Shader quality levels" below). When the
   player's video settings now select the other level, the caches hold the wrong shader variants. If the caches built
   earlier for this level are kept (`caches/quality<n>/`) and nothing they depend on changed, they are put back in
   seconds; otherwise a full rebuild for this level is due, and the window says why in plain words and about how long
   it takes.
3. **Shader cache missing or nearly empty**: rebuild.
4. **Shader cache changed since the rebuild** (its hash differs). A damaged copy can make the game quit at start, so
   the app puts back the verified copy (`--repair` does the same by hand). On Intel 1.3.0 a watched game exit also
   captures the changed file before restoring. If the build fingerprint is unchanged, the launcher tries to merge
   the capture into the working cache using the bundled helper and the game's MoltenVK. An ordinary startup, a
   repair and a Steam launch option without a watcher skip learning. No code runs inside the game.
   The helper checks that both files deserialize completely, then a second process reloads the result and adds
   the original base again. Only growth followed by a stable size is accepted. This tests cache integrity and
   compatibility, without predicting frame times. In-memory worker caches that never reach disk remain inaccessible.
   The installed list and tier record still describe the build from the game files. The installed Vulkan copy
   and its hash track successful merges. One rotating backup in `caches/merge-backup` holds both inputs and
   a receipt. A pending marker triggers rollback after interruption. With Dota closed, `--undo-merge` restores
   the previous cache for the same build. For isolated tests `--merge-after-game` follows the exit path.
5. **Shader cache does not match this GPU or macOS** (`cachetool check`): rebuild.
6. **Apple's Metal cache for Dota is missing, or macOS emptied it** (its `libraries.data` total is under 90% of what
   the last install left; the game only ever adds to it): rebuild.
7. **`hint`** (the game build, the size and time of the package directories and map packages, of the renderer
   libraries) or **`set`** (the export of the game files, the shader quality, the installed list) differs: the
   **update check** is due. It never rebuilds by itself:
   - It runs the export (only changed entries are read; 0.5 s when none changed). If the export's manifest (every
     entry the rebuild reads, with the CRC32 the package directory stores for it) and the shader quality are those of
     the stamp, nothing the rebuild reads changed: the stamp is written again, done (level 1).
   - Otherwise it derives the pipeline list (no database) and compares it with `caches/installed-set.txt`, the list
     the installed caches were built from. No new pipeline: the list and the stamp are written, done (level 2).
   - New pipelines: a full rebuild. Replaying only the new ones into the installed cache (level 3) exists, switched off
     in the source (`deltaEnabled`); test V1 showed that it files the same Metal entries as a full rebuild, and it stays off
     until a real Dota update has been checked (test V5).

A failed rebuild is remembered (`caches/failures.txt`): a failure that would repeat with the same inputs (failed
shader libraries, a failed derivation, shader files that could not be read, a failed database write) is not tried
again automatically until Dota, macOS or the app changes; others (a failed write on a nearly full disk among them: less
than about 2 GB free, 8 GB assumed at quality 1) once more at the next start, then after a day, then after a week. The earlier caches stay in place and count as valid;
the window says so and its Rebuild button becomes **Try again**. Only one copy of the app rebuilds at a time
(`caches/rebuild.lock`, a lock the system drops when the process ends, so a crash leaves none).

Nothing is loaded into the game during normal play. The only game file that changes is the shader cache file,
which the game itself owns. The cache that a rebuild replaces is kept in the app's data folder
(`caches/previous`), and the game's own cache from before the first rebuild, if it had one, in `caches/original`.
"Remove the shader caches" in the window's Advanced settings (`--clean` without a window) goes back to that: it
removes the stamp first (from then on the app reads its caches as missing), puts the game's own file back (with
"Restore the game's file"; with "Remove", or without a kept file, it removes the app's), removes Apple's Metal cache folder for Dota and the app's `caches/` folder, with Dota closed and under the
rebuild lock; the index file `shaders.cache` is the game's and stays.

## Shader quality levels

Dota draws with one of two sets of shader variants. The game stores which in its `video.txt`
(`setting.shaderquality`): 0 with the default video settings, 1 as soon as shadows, ambient occlusion (SSAO),
deferred lights or specular, or high-quality water is on (FINDINGS 2026-11-25). The two levels use largely different
pixel shaders, so caches built for level 0 cover only 31 to 53% of what the game draws at level 1 (the other
direction was not measured). The app reads the
level with the game closed and builds the caches for that level only: one set per level. A set for both would hold
up to 9.5 million pipelines and make every level-0 player pay about twice the cache file and start time.

What is different at level 1 (`src/invoker-rules.h`, `src/VcsExport.cs`):
- The export resolves every material at the player's level (`VCS_QUALITY`); at level 0 the shaders' own rules strip
  what needs level 1 (hero's specular cube map and warps, `global_lit_simple`'s specular and normal-map variants).
- Shader files without a quality setting (panorama, UI, FSR, blur and the other engine-drawn ones) are used at every
  level; depth passes keep their level-0 variant (they have no level-1 one); the deferred path (`S_MODE_DEFERRED`, and
  hero combos with no pass key) is drawn.
- `multiblend` goes through the material path only (the same coverage with half the shader modules).
- 73 rows of the engine table, learned from seven answer keys at high settings, apply only at level 1 (`q1:` in front of
  them). At level 0 the derivation is exactly the one before (FINDINGS 2026-11-25, "Shader quality 1 in the app").

| | Level 0 (default settings) | Level 1 (shadows, SSAO, deferred lights, high-quality water) |
| --- | --- | --- |
| Pipelines (build 6988) | 1.74 million | 7.22 million |
| Shader modules | 12,904 | 23,880 |
| Offline coverage of the answer keys (exact state) | 99.3-99.8% (7 keys) | 96.9-99.7% (25 keys; all on 96.9-98.2%) |
| Coverage when the installed caches are for the other level | not measured | 31-53% (the level-0 caches) |
| Cache file | 355 MB (measured) | 997 MB (measured) |
| Rebuild on an M4 Pro | the default (the first tier): installed 12.1 and 11.6 min after the start (measured); the full set, when asked for: 37.5 min more in the app (measured), 43 min in one step (measured); first tier 9.2 + rest 36.0 min of replay and passes (measured, test Metal cache) | the default (the first tier): installed 32 and 29 min after the start (measured); the full set, when asked for: the app's own rebuild 2 h 17 min (measured twice: 2 h 17 and 2 h 19 min; no failed library), with `--tier-run` from an empty Metal cache 28.8 + 105 min; one step not measured |
| First tier (`src/invoker-tier.txt`) | 349,570 pipelines (20.1%) | 1,232,297 (17.1%) |
| Start to window | 6.2 s (measured; 5.7-6.0 s in the 2026-11-26 series) | 11.2-12.2 s, median 11.75 (measured, 15 starts with the 997 MB file) |
| In-game first sight | measured (above, "What it achieved"); the first tier alone: no measurable difference to the full set | measured with every setting on (cold, 3 cycles; 4 windows by the method, a fifth forced): 1% low 19-47 FPS against 3-11 with the level-0 caches; the first tier alone no worse than the full set |

When the player changes settings so that the level flips, the next launch check sees `set.quality` differ from the
installed caches'. The window says, in plain words, that the new settings need other shaders and that a rebuild for
them takes about 12 minutes (level 0; the first tier installed 12.1 and 11.6 min after the start, measured) or about
half an hour (level 1; 32 and 29 min, measured), with Dota closed; `--plan` prints the same. That is the first tier,
the default build since 2026-11-26 (see "The first tier"). The
caches of the level that is left are kept aside in `caches/quality<n>/` (the cache file, its hash, the installed list,
the module list, the stamp, the tier state when it is a first tier (restored at the put-back; until 2026-11-26 a first
tier was not kept), and since 2026-11-26 a copy of Apple's Metal cache folder in `metal/`), so flipping back costs
seconds: the export is brought to that level (the materials are re-read, 3.5 s measured), its manifest must be the one
those caches were built from, then the files are put back, the kept Metal folder replaces the live one (the live one
is kept with the level left), and `cachetool prime` compiles whatever is still missing. The Metal folder is kept
because building one level on top of the other makes Apple's cache drop entries of the first (measured 2026-11-26:
10,980 of 69,851 level-0 function entries; the game hitched again after a put-back, and priming brought none back).
It must be copied before the other level's replays write into it, so a rebuild for another level clones it into
`caches/quality-metal/` (with the installed stamp) before its first replay; the install moves it into
`caches/quality<n>/metal`. A resumed rebuild keeps that copy and never copies a folder its replays already wrote into
(the kept steps record `metal-staged`); a copy that no longer belongs to the installed caches is removed. A level kept by an
older version has no `metal/`: it is put back as before, and the log says Apple's entries may be incomplete. Kept
caches are used only while nothing they depend on changed (macOS, MoltenVK, game location, table, rules, game build
and package files, and, for a level without `metal/`, Apple's cache not emptied); otherwise they are removed after the
next successful install. That check compares a kept level with the
stamp it would have now at its own level, since the table digest and the rules version are per level (until
2026-11-26 it compared with the installed level's stamp, so every install removed the other level). Disk: the other level's cache file (355 MB or
997 MB; an APFS clone that shares its blocks with `caches/previous` until the next install) and its list (32 MB
or 131 MB, measured), and the Metal folder: an APFS clone that shares its blocks until one side changes. Measured logical sizes (FINDINGS
2026-11-26, "The first tier as the default build..."): a kept level 1 2.6 GB (1.6 GB of it Apple's folder), a kept
tier-only level 0 1.7 GB (Apple's two data files keep their size whatever is in them). Put-back with the folder,
checked in the app: 21 s to level 1, 8 s to level 0, 0 of Apple's entries missing. Without the folder (before 2026-11-26) the game hitched at first sight after
a flip back (1% low 13-22 FPS against 44-54, one run per window).
Not measured yet: the game after a put-back with the kept Metal folder.

The table's digest and the rules version in the stamp are per level: the `q1:` rows and rules version 6 count only at
level 1, so a level-0 install made before them keeps its caches. In the session in which a player switches one of those
settings on in the menu, the game draws the new features with level-0 shaders until it restarts and stores the new
level (the state measured at 64-75% coverage on 2026-11-25, "Other video settings"); the app can only see the new level
after that.

## The rebuild, step by step

```mermaid
flowchart LR
    files[("Installed<br/>game files")] --> export["1 Export<br/>shader lister +<br/>ValveResourceFormat CLI"]
    export --> derive["2 Derive<br/>fozsynth derive"]
    tbl[("Built-in<br/>engine table")] --> derive
    derive --> pset[("Pipeline set<br/>1.74 million")]
    pset --> replay["3 Replay<br/>Fossilize with the<br/>game's MoltenVK"]
    replay --> blob[("Shader cache<br/>355 MB")]
    replay --> metal[("Apple's Metal cache<br/>for Dota, 0.83 GB")]
    pset --> spread["4 Spread passes<br/>199 short replays<br/>(first tier: 189, early stop)"]
    spread --> metal
    blob --> install["5 Install + prime"]
    metal --> install
```

1. **Export.** The app's shader lister (`src/VcsExport.cs`, run with the ValveResourceFormat CLI bundled in the app) reads
   the game's shaders, materials, models and particle effects into one export. After the first time it re-reads only
   the entries whose CRC changed: 0.5 s when nothing changed (153,608 entries on build 6988).
2. **Derive.** `fozsynth derive` (`src/invoker.cpp`) works out every pipeline the game may draw, with its full Metal
   render state (see "Where the pipelines come from" below). On build 6988 that is 1,741,378 pipelines (graphics and
   compute) from 12,904 shader modules.
3. **Replay.** Fossilize builds every pipeline against the game's own `libMoltenVK.dylib`. That writes MoltenVK's
   shader cache and, because the helper runs as Dota (see "Why the helper's path matters"), it fills Apple's Metal
   cache for Dota too: 0 pipelines failed, 0 shader libraries failed.
4. **Spread passes.** Short replays of sibling pipelines, one process at a time, so that Apple's cache files an
   entry for each of them (see "Spread passes" below).
5. **Install and prime.** The new shader cache replaces the old one in one step (a rename), its hash and a copy (when
   the app's data is on the same volume as the game) are kept for the check above, and the stamp is written. `cachetool prime` then loads the cache once and compiles
   anything still missing (4 s).

A level is kept from the clone of the installed cache file, or from the game's own file when no clone exists (the game
on another volume than the app's data) and that file is still what was installed. A put-back that never ended (the app
was killed) is finished or taken back at the next check, under the app's lock. The no-window commands (`--rebuild`,
`--update`, `--kosmickrisp build`) watch for Dota 2 as the window does and stop when it appears.

Each finished step is kept in the app's data folder (`caches/resume`, about 2 GB while it exists). A rebuild that
is stopped, skipped with **Skip and play**, stopped because Dota 2 was started (at once), or whose install was refused
or failed, goes on from the last finished step.

At install the app also writes the list of the pipelines it built (`caches/installed-set.txt`, about 32 MB, one
hash per pipeline) and the shader modules they use, which the update check after the next Dota update compares with.

Time per step, in one rebuild from an empty Metal cache (build 6988, 2026-11-25; 2,591 s in all):

```mermaid
xychart-beta horizontal
    title "Rebuild time per step (minutes)"
    x-axis ["Export (unchanged)", "Derive", "Replay", "Spread passes", "Install + prime"]
    y-axis "minutes" 0 --> 30
    bar [0, 1.4, 14.5, 27.2, 0.1]
```

The first export after a Dota update reads every entry and takes longer; its time is not logged in this rebuild.

## The first tier

Most of the 1.74 million derived pipelines are combinations nobody draws: every static configuration of a material's
shaders with every combination of their optional dynamic flags. Steam's own pre-cache list of Vulkan pipelines for
Dota on Linux (other players' recorded pipelines; it cannot be used directly, its hashes and shader code differ from
the Mac's) shows which configurations and flag combinations are drawn. Two small tables of names learned from it once
(`src/invoker-tier.txt`: 1,812 `static` rows (1,811 from the list, 1 from the project's own keys, below), a vertex and a pixel shader as family and stage with their static values,
and 1,048 `flags` rows, a family with the dynamic flags of both stages) select a **first tier** of the derived set.
The list itself, its shader modules and pipelines are not in the app or the repository; the table holds only names.

A pipeline is in the first tier when any configuration of its vertex module and any of its pixel module give a
`static` row, and any give a `flags` row; vertex-only pipelines and modules without a description always are
(`src/invoker-rules.h`). At level 0 that is 349,570 of 1,740,977 pipelines (20.1%), at level 1 1,232,297 of 7,219,263
(17.1%). Offline, on the project's 32 answer keys, the tier hits every key pipeline the full set hits at both levels
(4,406 / 4,406 and 19,377 / 19,377); at level 1 that needs one row learned from our own keys (the `ssao` pixel shader
with the static `S_MOLTEN_VK`, which a Linux list cannot have; FINDINGS 2026-11-26, "The first tier in the app").

Since 2026-11-26 the first tier is the default build: in the game the tier alone showed no measurable difference to
the full set at first sight at level 0 and was no worse at level 1 (better in two windows; FINDINGS 2026-11-26), so a rebuild installs it and stops. The rest is an explicit choice: the
row "Build the full set" in the window's Advanced settings (`src/launcher/FullSet.swift`; it records `rest=wanted` in
`caches/tier-state.txt` and starts the work). A rebuild with the rest wanted runs in two steps, in one run:

```mermaid
flowchart LR
    derive["Derive the full set<br/>+ the first tier"] --> t["Step 1: first tier<br/>replay + spread passes"]
    t --> ti["Install the tier<br/>Dota can be played"]
    ti -->|"default"| done["Finished<br/>(kept steps removed)"]
    ti -->|"full set wanted"| r["Step 2: the rest<br/>as a delta on the tier's file"]
    r --> fi["Install the full set"]
    r -.->|"stopped or game started"| later["goes on with the rest<br/>at a later launch"]
```

Step 1 replays the tier and every compute pipeline, then spread passes over the tier's own sibling groups, and
installs it (the stamp and the installed list name the tier; `caches/tier-state.txt` says `stage=tier`). Without the
full set wanted that is the end: the install is valid (`--info`: "first part installed (n of m pipelines); the full
set is optional"), `--plan` says nothing is due, and the kept steps (`caches/resume`, about 2 GB) are removed, so
building the rest later derives again (and goes on from the installed tier's file). With it, step 2 replays the rest
into a copy of the tier's cache file and runs spread passes over the rest's own places, as the delta of the
incremental rebuild does (test V1 showed that this files the same Metal entries as a full rebuild), and installs the
full set: the same list as a one-step rebuild, hash for hash. The window and `--plan` say what is installed, what is
still to build and about how long. Both steps keep their finished parts; a later launch builds a wanted rest. A
forced rebuild (the Rebuild button) over a first tier builds the tier anew; a rest wanted at one shader quality level
is not carried into a rebuild for the other. If the rest fails because shader libraries do not compile (it would fail
the same way again), `rest=wanted` is taken back: the first tier is a finished install, and the failure stays in
`caches/failures.txt`.

Measured at level 0 (build 6988, one run against a test Metal cache, 2026-11-26): the tier's replay and 189 spread
passes took 550 s (9.2 min), the rest's replay and 199 passes 2,157 s (36 min); both steps 2,707 s against 2,387 s
in one step. The result holds every Metal cache entry of a one-step rebuild (82,141) plus 103 function entries, and
replaying the whole set against it compiles nothing. The tier alone, replayed again, compiles nothing either. In the
game (FINDINGS 2026-11-26) the tier alone showed no measurable difference to the full set at level 0 and was no worse
at level 1; that is why it is the default. Checked in the app (FINDINGS 2026-11-26, "The first tier as the default
build..."): a rebuild ends after the tier (12.3 min with one interruption and resume), and a tier-only level is put
back in 8 s. Not run to its end: "Build the full set" going on from an installed tier (the button itself was not
clicked), and an update check with changed entries (level 2) over a first tier.

The table decides the order only. It is not part of the stamp, so a new table never makes installed caches invalid,
and a configuration it does not know is simply built in step 2. A table whose rows mostly no longer resolve after a
Dota update (more than a fifth of a kind), or a tier that comes out empty or over half the set, is not used: the
rebuild then runs in one step as before.

## Where the pipelines come from

A Vulkan pipeline is fixed when it is created: the vertex and pixel shader variants, the vertex layout, the
render-target formats, blend and depth state and the topology. Metal compiles a separate GPU program for each
combination it can tell apart, so the cache needs exact matches. Most of this can be read from the game files.
The rest is decided by the engine at run time and is not stored in any file:

```mermaid
flowchart LR
    subgraph gf ["From the game files"]
        vcs["Shaders (.vcs)<br/>variants and inputs"]
        vmat["Materials (.vmat)<br/>shader + settings"]
        mdl["Models<br/>vertex layouts"]
        prt["Particle effects<br/>renderers"]
    end
    subgraph et ["From the built-in engine table"]
        out["Render-target formats,<br/>blend and depth state<br/>per shader family and pass"]
        eng["Vertex layouts the engine<br/>makes (particles, UI)"]
        set3["Descriptor set 3"]
    end
    gf --> rules["Rules<br/>pair vertex and pixel variants,<br/>compute, depth-only pipelines"]
    et --> rules
    rules --> foz[("Pipeline set")]
```

The engine table (`src/invoker-engine.txt`, 368 lines: 277 rows for every level, 73 `q1:` rows for
shader quality 1 and 18 comment lines) is built into the app. It was learned once, with
`fozsynth learn`, from the project's own offline test captures of the game's pipelines ("answer keys"). No
capture runs on a user's Mac. Against the five answer keys (all of them used to learn the table) the derived set holds 99.3-99.8% of the
pipelines by exact state (v4c, build 6988); held out, on two stretches no key or rule had used, 99.6% on both (FINDINGS 2026-11-25,
"Held-out coverage: Invoker v4c on two stretches it never saw"). The ones still missing take under 20 ms each.

The table can go stale when a Dota update changes how the engine draws. Every rebuild logs the shader families
that game materials use but the table has no rows for, so a gap is visible in `launcher.log`. On build 6988 that
is 94 families in 7,592 materials, mostly stickers (7,122); whether a match draws them is not known. The table
is refreshed with an app update (`MAINTAINING.md`), not on the user's Mac.

## Why the helper's path matters

Apple's Metal cache is per app: a folder chosen by bundle identifier. Inside it, compiled shader libraries are
filed under the lengths of the requesting program's executable path and file name (FINDINGS 2026-11-24). A
helper that only carried Dota's bundle identifier would write into Dota's folder, but the game would not find its
entries. So the app runs the replay from a copy of its helper whose path and file name are exactly as long as the
game's:

```mermaid
flowchart LR
    helper["Replay helper<br/>bundle id com.valvesoftware.dota2<br/>path and file name as long as the game's"] -->|writes| cache[("Apple's Metal cache<br/>com.valvesoftware.dota2")]
    game["Dota 2<br/>same bundle id,<br/>same lengths"] -->|finds every entry| cache
```

The result: the first game start after a rebuild took 15-16 s instead of 466-475 s of one-time compiling
(a start that quits once loaded, measured on earlier sets of the rebuild, FINDINGS 2026-11-24; not re-measured on the
current one).

## Spread passes

Metal appears to be clever within one process (inferred from offline entry counts, not from Apple's documentation).
When two pipelines differ only in state the shader code never sees (for example a render-target format, a blend
setting, or a vertex attribute the shader does not read), it reuses the GPU program it already compiled and files no
cache entry for the second one. The game, in a fresh process that never compiled the first one, then misses on the
second.

The rebuild therefore groups such siblings and replays the first member of every group in one process, the second
member of every group in the next process, and so on. Each pass reads the shader cache the main replay wrote,
without changing it, so a pass only adds Metal cache entries:

```mermaid
flowchart TB
    subgraph groups ["Sibling groups (same shaders, state the shader cannot see differs)"]
        direction LR
        g1["Group A: A1 A2 A3"]
        g2["Group B: B1 B2"]
        g3["Group C: C1 C2 C3 C4"]
    end
    groups --> p1["Pass 1: A1 B1 C1"]
    p1 --> p2["Pass 2: A2 B2 C2"]
    p2 --> p3["Pass 3: A3 C3"]
    p3 --> p4["Pass 4: C4"]
```

There are four groupings, by what the siblings share: v (the same shaders, topology and attachment count), b (also
the same vertex input), f (also the same blend and attachments present, so only formats differ) and m (the same
shaders and output state, so only the vertex input differs). The schedule runs the v passes first, then attachment count 1-9, formats 1-3 and one shaders-and-output pass: 199
passes on build 6988 for a one-step rebuild, the rest or the full set. The first tier schedules 189 passes over its own
groups and, since 2026-11-27, skips the remaining v passes after 8 in a row that filed no entry (the same entries in
168 s instead of 434 s offline; FINDINGS 2026-11-27). Checked entry for entry against the earlier 278-pass schedule, it files the same 82,141
entries, 8 minutes sooner. The passes cannot run in parallel: processes of one app contend for Apple's cache and
hang. Without spread passes one test window was clearly worse in the game (1% low 33-36 against 44-49 FPS; measured on
the capture-based rebuild with this one on top).

## What it achieved

Warm team fight, a fresh game process per run (build 6986, timedemo of the same 901 frames, 1512x982 fullscreen
with FSR off). This shows the pipeline cache alone: it was built from a capture of this very window by the earlier
capture-based way, and Apple's Metal cache was warm in both rows. Lower is better for the worst frame:

```mermaid
xychart-beta
    title "Worst frame in a team fight (ms, slowest run)"
    x-axis ["Stock game", "Pipeline cache rebuilt"]
    y-axis "ms" 0 --> 140
    bar [131, 29.7]
```

```mermaid
xychart-beta
    title "1% low in a team fight (FPS, slowest run)"
    x-axis ["Stock game", "Pipeline cache rebuilt"]
    y-axis "FPS" 0 --> 50
    bar [20.8, 43.7]
```

Ranges: stock 20.8-22.0 FPS 1% low and 112-131 ms worst frame (4 runs); rebuilt 43.7-45.3 FPS and 26.5-29.7 ms (3
runs).

The current rebuild, needing no capture (v4b), against the one it replaced: the capture-based rebuild with this one
on top. This is first sight: a window shown for the first time after a fresh start with freshly installed caches
(build 6988, 1920x1080 fullscreen with FSR at 80%, 3 interleaved cycles; not comparable with the team fight above).
The first four windows are among the answer keys the engine table was learned from; only `fresh` was held out:

| Window | 1% low, previous / current | Worst frame, previous / current |
| --- | --- | --- |
| wallachia | 37.3-45.2 / 46.4-47.7 | 28-41 / 28-30 ms |
| timid | 44.3-45.2 / 43.9-45.8 | 27-31 / 27-30 ms |
| timid2 | 53.3-55.7 / 52.4-54.4 | 28 / 28-29 ms |
| blast | 38.2-44.6 / 35.9-43.7 | 27-42 / 28-56 ms |
| fresh | 55.0-56.6 / 54.7-59.1 | 95-110 / 90-144 ms |

No measurable difference in any window. The next version (v4c) then covered the one pipeline behind `fresh`'s long
frame (one cold run, with a logging hook that costs a little itself):

```mermaid
xychart-beta
    title "fresh, worst first-sight frame (ms, slowest run)"
    x-axis ["Previous", "Current, v4b", "Current, v4c (1 run)"]
    y-axis "ms" 0 --> 150
    bar [110, 144, 45.5]
```

## What it does not fix

- **A few pipelines are still missing**: 0.2-0.7% of the answer keys' pipelines, each under 20 ms.
- **Texture-upload copy programs**: Apple's GPU driver compiles small copy programs the first time each kind of
  texture upload happens. No pipeline replay can make them; compiling them ahead brought no measurable gain.
- **Not every long frame is shader work**: `fresh`'s 45 ms frame at tick 68094 is in every run, second runs too.
- **After a Dota update** the engine table can go stale (see above), and the shorter spread schedule was checked
  entry for entry only on build 6988.
- **Higher video settings are measured less.** With shadows, SSAO, deferred lights or high-quality water on
  the app builds the level-1 set ("Shader quality levels" above). Its build and its first sight in the game are measured
  (2026-11-26), and so are the app's own rebuild at that level and the flips between the levels. Not measured: settings
between the user's and every such setting on, warm runs, and the game after a flip back with the kept Metal folder.
- **One machine, timedemos.** A timedemo measures a replay, not a live match.
- **Anti-cheat**: it is not known how Valve's anti-cheat treats cache files made this way (README, "Risks and
  unknowns").

## Files

| File | Role |
| --- | --- |
| `src/launcher/Core.swift` | Finding the game, the check before every start, install, the kept copy |
| `src/launcher/Invoker.swift` | The rebuild: export, derive, replay, spread passes, resumable steps, the two steps of the first tier |
| `src/launcher/Incremental.swift` | The stamp, the installed list and its diff, thresholds, failure memory, lock, the shader quality levels (tested by `make -C src test`) |
| `src/launcher/Update.swift` | The update check after a Dota update (levels 1-3), staleness signal, the work's entry point |
| `src/launcher/FullSet.swift` | The window's "Build the full set" (Advanced settings): the rest of the first tier, on request |
| `src/launcher/CleanCache.swift` | The window's "Remove the shader caches" (Advanced settings) and `--clean`: back to the stock game (the plan in `Help.swift`) |
| `src/invoker-engine-known.txt` | The engine table's baseline for the staleness signal (not part of the stamp) |
| `src/invoker.cpp` | `fozsynth derive` (the rules) and `fozsynth learn` (the engine table) |
| `src/invoker-rules.h` | The shader-quality rules, the tier table's reader, matching rule and stale check (tested by `src/tests/rules.cpp`) |
| `src/invoker-engine.txt` | The built-in engine table |
| `src/invoker-tier.txt` | The tier table: which pipelines are built and installed (the first tier, the default build; not part of the stamp) |
| `experiments/invoker/tier-table.py` | Converts and relearns the tier table (maintainers; MAINTAINING "Relearning the tier table") |
| `src/VcsExport.cs` | The shader lister (runs with the ValveResourceFormat CLI) |
| `src/cachetool.c` | `check` and `prime` |
| `patches/` | Fossilize build fix; read-only pipeline cache for the spread passes |
