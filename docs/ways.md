# Ways of building the shader cache

> Upstream reference at `facfe92`. See the [Intel README](../README.md) for this fork’s build and test instructions. Upstream timings refer to Apple Silicon. The Intel app omits the experimental options and self-updates.

This project tried several ways of getting the game's two shader caches (MoltenVK's pipeline
cache and Apple's Metal cache) filled before the game needs them. Each way has a Dota 2 hero name
so the docs and `FINDINGS.md` can refer to it in one word. The names are labels only: they do not
appear in code, file names or settings, and older log entries use the old names listed below.
Settings experiments (for example `MVK_CONFIG_PREFILL_METAL_COMMAND_BUFFERS`, or replacing
MoltenVK) are not ways of building the cache and have no name.

| Name | Way | Status |
| --- | --- | --- |
| Alchemist | The game saves what it compiles while you play (merge hook) | Retired |
| Rubick | Offline rebuild from one capture run plus predicted shaders | Retired: removed from the app on 2026-11-25 after Invoker v4b matched the union (docs only) |
| Tinker | The game's built-in Fossilize pre-warm, fed a capture | Retired (works; not the app's way) |
| Oracle | Route 2: MoltenVK conversions predicted from the install alone, no capture | Rejected as built |
| Invoker | Way D: full Metal render state derived from the install, engine facts from a built-in table learned once from the project's answer keys | In use: the app's only rebuild, no capture (v4c, 2026-11-25) |

Oldest first.

## Alchemist

Gets richer with every game played. A small hook loaded into the game merges the per-thread
pipeline caches of its compile threads into the main cache before the game saves it, so the
shaders converted during a game (SPIR-V to MSL) are kept and later starts skip that work. The cache
only holds what was played with the hook loaded, so it has to be retrained after every Dota or
macOS update.

- Old names: merge hook, cache-merge training, training hook, `cachemerge`, "trained cache".
- Status: retired. It was KEEP when measured (1% low about 21 -> 45 FPS, worst frame about
  120 -> 28 ms in the timedemo fight window), then replaced by Rubick, which needs no hook during
  play.
- Code: retired, kept outside the repository in the git-ignored `.local/retired/`.
- FINDINGS: 2026-11-20 "Self-trained pipeline cache via merge hook (A/B, 4 warm runs each)";
  the training follow-ups of the same day ("Holdout test: cache trained on one replay, measured
  on two others", "Training at low resolution", "Wider training and holdout re-test").

## Rubick

Spell Steal: copies what it saw once. One offline capture run records every pipeline the game
creates; with Dota closed, the app replays that capture against the game's own MoltenVK from a
helper that carries Dota's bundle identifier, which fills MoltenVK's cache and the pipeline-state
part of Apple's; since 2026-11-24 a second helper at a path as long as the game's also fills the
library part, so the game's first start after a rebuild takes seconds (FINDINGS 2026-11-24). On top of the capture it
predicts the shaders the installed game is likely to draw and builds pipelines for them from the
captured ones, so content the capture never saw is covered too.

- Old names: offline precompilation, the standalone build, the app's rebuild, predicted set,
  set version 1 / 2 / 3 (version 3 is the current default).
- Status: retired. Set version 3 was the app default from 2026-11-22 until the union (2026-11-24), the union
  until Invoker v4b alone matched it (2026-11-25); then the capture code was removed from the app (before 1.0.0;
  not in the published history). The capture hook stays for answer keys in the experiments.
- Code (until 2026-11-25): `src/launcher/Core.swift` (rebuild and its triggers), `src/launcher/Capture.swift`
  (capture runs), `src/launcher/Predict.swift` and `src/launcher/PredictedSet.swift` (predicted
  shaders), `src/fozsynth.cpp` (synthesized pipelines), `src/capture-hook/fozcapture.cpp`
  (capture interposer). `Capture.swift`, `Predict.swift`, `PredictedSet.swift` and the plan
  (`plan-full-predicted-set.md`) were removed before 1.0.0 and are not in the published history;
  the other files are still in the repository.
- FINDINGS: 2026-11-20 "Offline precompilation: decision gate PASSED"; 2026-11-20 "Full offline
  rebuild from wide captures, both caches emptied first"; 2026-11-22 "Predicted set from the app's
  rebuild, measured in the game" (set version 1); 2026-11-22 "Clones only into templates that pass
  the failure check" (fix 1, set version 2); 2026-11-22 "Fix 2 measured: hero pixel shaders in
  every layout, one per MoltenVK key" (set version 3).

## Tinker

Rearm: replays stored work. The renderer ships Valve's Fossilize reader and a pre-warm path. With
one line in `game/dota/gameinfo.gi` and two environment variables pointing at a capture, the stock
game compiles every captured pipeline while it loads and then saves its own cache, covering both
cache layers with no hook.

- Old names: the game's built-in Fossilize pre-warm, `prewarm.sh`.
- Status: retired. It works (KEEP, not the default, 2026-11-20), but it edits a game file that
  Steam restores on updates and makes the first load longer; fed the large synthesized database
  it gave no first-sight gain (REJECT, 2026-11-21), because it pre-warms only shaders registered
  at load.
- Code: the script is retired to the git-ignored `.local/retired/`.
- FINDINGS: 2026-11-20 "The game's built-in Fossilize pre-warm works on macOS"; 2026-11-21 "The
  game's pre-warm fed the large synthesized database: no first-sight gain".

## Oracle

Foresight, but only half the picture. Route 2 drops the capture: every pipeline is derived from
the installed game's files alone (layouts, vertex inputs, shader pairs), aimed at the conversions
MoltenVK would otherwise do in the game. It covered those conversions, but blend, depth and the
other parts of the Metal pipeline state were set to fixed defaults, so the Metal side still
compiled in the game.

- Old names: route 2, the capture-free set, "no capture".
- Status: rejected as built (2026-11-22): worse than the capture alone on first sight. The
  follow-up with the full render state was STOPPED the same day (reopened question since
  2026-11-24: the startup budget behind "acceptable size" may not hold; too many shader pairs at any
  acceptable size); Invoker continues from there.
- Code: `src/launcher/Route2.swift` (never built into the app; removed 2026-11-25, before 1.0.0, so not in the published history);
  `shadercache_index.py` (reads the layout table from the game's own cache index; retired on 2026-11-27 to the
  git-ignored `.local/retired/experiments/`).
- FINDINGS: 2026-11-22 "Route 2 (no capture): what follows from the install alone"; "Route 2 set
  built and measured: conversions covered, Metal pipeline states not"; "Route 2, full render
  state: the vertex slot question"; "Route 2 with the full render state: what Metal needs, and why
  it does not fit".

## Invoker

Enumerates every combination. Way D derives the full Metal render state (both shaders, vertex
layout, colour formats, blend and mask) from the installed game files only: draw calls, skins,
maps and particle renderers, with rules for what the engine fixes per draw. No warm-up runs and no
per-user tables: the engine facts the files lack are a small table built into the app (since 2026-11-24; before
that, two tables learned from the user's capture and kept private).

- Old names: way D, way D v2, v3 (spread rebuild).
- Status: in use, the app's only rebuild (v4c since 2026-11-25, "Invoker v4c ... KEEP"; v4b, 2026-11-25: Invoker alone
  matched the union at first sight in five windows, 3 interleaved cycles, build 6988 at the user's 2026-11-24
  settings; no capture). The engine conventions
  come from `src/invoker-engine.txt`, built into the app and learned once with `fozsynth learn` from the project's
  offline answer keys (the user's choice, 2026-11-24). v4: spritecard fog pairing; v4b adds compute pipelines,
  depth state per output and vertex-only depth pipelines.
- Earlier: v1 NOT YET (2026-11-23: better than Oracle, worse than set version 3);
  v2 REJECTED as built (2026-11-23: below set version 3 in every first-sight window); v3 (spread
  rebuild) NOT YET (2026-11-23: close on blast, behind elsewhere; gap = 7-8 uncovered conversions).
- App build (2026-11-24): export, rules, replay and the spread passes in about 38 min (v2, 218 passes; v3 65-72 min, 254) from an
  empty cache; first start after it about 15 s. Offline replay check at the user's settings
  (2026-11-24): first-sight stall time 26-58% below Rubick's in all four fights; rules v3 (pass and
  normal-map keys free, 16-bit texcoord swap) at least as good as v2. Made the default; the in-game
  series (3 cycles) then had Rubick equal or better at first sight (one ~100 ms frame in timid and
  wallachia), so the default went back to Rubick. Cause: the libraries of a few shaders the game
  still converts at runtime, which Rubick's Metal cache holds and Invoker's does not.
- Union (2026-11-24): Rubick's replay, then Invoker's replay and spread passes into the same blob
  (in that order, so Invoker's states match the libraries MoltenVK picks from the combined blob). In
  the game (3 cycles) first sight in timid and wallachia about as good as a second run, timid2 and
  blast equal; about 63 min from an empty cache. The app's default from 2026-11-24 until Invoker v4b alone matched it
  (2026-11-25); removed with Rubick the same day.
- Code: in the app, its only rebuild: `src/VcsExport.cs` (`VCS_MODE=invoker`, one
  export file, re-read by CRC), `src/invoker.cpp` (`fozsynth derive`), `src/launcher/Invoker.swift`.
  The Python prototypes are in the git-ignored `.local/results/invoker-proto/`.
- FINDINGS: 2026-11-23 "Invoker (way D): full-state set from draw calls, skins, maps and particle
  renderers"; 2026-11-23 "Invoker (way D) v2: more rules from two fresh answer keys, 1.24M
  pipelines"; 2026-11-23 "Invoker (way D) v3: spread rebuild in the game"; 2026-11-24 "Invoker in
  C++"; 2026-11-24 "Apple's Metal library cache is keyed by the length of the executable's path".
