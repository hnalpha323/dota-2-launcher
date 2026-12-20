# experiments/

> Upstream reference at `facfe92`. See the [Intel README](../README.md) for this fork’s build and test instructions. Upstream timings refer to Apple Silicon. The Intel app omits the experimental options and self-updates.

The measurement harness and the tools from the investigation. None of this is needed to use the
app. It is kept because the results in `../docs/FINDINGS.md` were produced with it and a
maintainer may need to repeat one. Everything here that starts the game goes through `bench.sh`
and therefore only runs with Steam in Offline Mode (`../docs/offline-testing.md`). Run the
scripts from the repo root; they write into `.local/results/` there. Build what needs building with
`make experiments`. The retired tools of the investigation (cache-merge training (Alchemist), the pre-warm
scripts (Tinker; names in `../docs/ways.md`), the Python predictor and synthesizer, `metal/`, the copy-kernel warmer `blitwarm/`, `arcanademo.lua`,
`shadercache_index.py` (Oracle) and `invoker/pairkeys.py`, ...) are kept outside the repository (the git-ignored
`.local/retired/`); the
`../docs/FINDINGS.md` entries that used them describe what they did and found.

| File | What it is | Status |
| --- | --- | --- |
| `bench.sh`, `frames-summary.py` | One guarded offline game run (timedemo of a replay window) and its frame-time summary. | The harness behind every number. |
| `profile-summary.py` | The engine's own per-frame profile of a run (`timedemo_profile.csv`, VProf lite budget groups, written by the stock game at every timedemo's end; `bench.sh` keeps it only when that run wrote it, `profile=` in `run.txt`): the groups by ms per frame with their share of the frame, for one run or the mean of several (folders, globs or a variant name), and `-a <baseline> -b <variant>` for a per-group delta with whether the runs' ranges overlap. Its window is the whole timedemo playback, not the fight window (the output says so). Read-only. | Diagnostic, 2026-12-01. |
| `workloads.sh` | Benchmark windows for the replays used in the log (put them into `.local/replays/`). | Used with `bench.sh`. |
| `mvk-hitches.py` | Matches MoltenVK's activity log to the hitch frames of one run. | Diagnostic. |
| `worst-frames.py` | Lists the frames of 20 ms or more in the fight window across the runs of one window, merged by counter, and says which recur (fixed), which are the timedemo's start event and which are random. Read-only on run folders. | Diagnostic, 2026-11-27. |
| `hitch-series.sh` | The short warm series that attributes those frames: plain against MoltenVK's activity log, interleaved, 3 cycles, `fresh` and `blast`, then one miss-logger run per window (about 40 min; through `bench.sh`, Steam in Offline Mode). | Planned 2026-11-27, not run yet. |
| `misslog/` | Test-only hook (a copy of the capture hook that also times every pipeline the game creates) and `misses.py`, which names the pipelines that were slow to create in one run (the hook also writes `imagelog.tsv`, the images and copies of the run). Load with `INJECT=experiments/misslog/bin/libmisslog.dylib`; build with `make -C experiments/misslog`. Never part of the app. | Diagnostic. |
| `invoker/` | `score.py` (coverage of a derived Invoker set against capture answer keys by the exact Metal-state key; inputs: `fozsynth derive` with `--dump-text -` and the shader lister's `bindings.tsv` / `statics.tsv`) and `tier-table.py` (converts and relearns the tier table `src/invoker-tier.txt` from Steam's Linux pipeline list; `../docs/MAINTAINING.md`, "Relearning the tier table"). | Maintenance (MAINTAINING), 2026-11-26. |
| `herodemo.lua` | Script for `bench.sh SCENARIO=herodemo` (another one with `DEMO_SCRIPT=`): shows every hero and its abilities in Demo Hero mode (no frame data). | For coverage checks. |
| `fozjoin.cpp` | Splits a capture into pipeline state and shader code (`strip`), builds shader-module records from SPIR-V files (`modules`, or `modules <out> @list` with one path per line), lists the modules a state file still needs (`needed`), copies a database without listed graphics pipelines (`drop`), compares two databases record by record (`compare`), writes a replay whitelist (`whitelist`), writes a tag's records as JSON lines (`dump`) and builds a database from such lines (`load`). Join with `fossilize-merge-db`. | Works: state file + the install's SPIR-V replays to a byte-identical cache (2026-11-21). |

## Structured results and A/B comparison

Two read-only tools on top of the run folders `bench.sh` writes; neither starts the game.

- `bench-json.py <run folder>...` prints one JSON document per run (schema `bench-run/1`, described
  at the top of the script): identity (label, variant, date, workload, cache state, game build,
  macOS, MoltenVK hash, video settings fingerprint and `fps_max`, recorded `MVK_`/`MTL_` variables,
  extra game arguments, inject, launcher, power, installed pipeline cache) and the fight-window
  metrics. The metrics come from `frames-summary.py` itself (imported), so they equal the run's
  line in `.local/results/bench-summary.tsv`; P95 and frame counts over 33 / 50 / 100 ms are added.
  `null` means the run folder does not record that field.
- `ab-compare.py -a <runs or variant> -b <runs or variant> [--cache warm|cold] [--json FILE|-]`
  compares a control (`-a`) with a variant (`-b`). It first checks the method and refuses (exit 2)
  with fewer than 3 runs a side, a failed run, cold and warm mixed or unknown, a different
  workload, game build or video settings, or more than one recorded variable that differs;
  `--force` shows the numbers anyway, marked FORCED. Per metric it gives every run's value, each
  side's range and the difference of the means, and says "better" or "worse" only when the ranges
  do not overlap and the gap between them is larger than the run-to-run spread; otherwise "no
  measurable difference". The lows, worst frame, P99 and hitches rank above average FPS.
  It warns when one side's median frames differ by more than 10% between its own runs (the machine
  state changed; interleave the variants run by run). The installed cache's fingerprint covers the
  blob only, not the game's own `shaders.cache` index, which the game rewrites at every start; a
  `video.txt` the game changed only to store the run's own setting (for example `+r_low_latency 1`)
  is a warning, not a reset.

```bash
experiments/ab-compare.py -a ab-control -b ab-prefill1 --cache warm
experiments/ab-compare.py -a '.local/results/bench-<control label>-*' -b '.local/results/bench-<variant label>-*' --cache warm --json .local/results/<name>.json
```

A variant name is a label without its trailing `-<n>` (labels `x-1`, `x-2`, `x-3` are variant
`x`). State what `bench.sh` cannot see for itself, so the comparison can check it:

```bash
CACHE_STATE=warm GAME_MODE=auto experiments/bench.sh --i-am-offline <label>-1
```

`run.txt` then holds `cache_state=`, `game_mode=` and `other_env=` (`ROSETTA_*`, `OBJC_*`, `SDL_*`),
next to `diagnostic_env=` (`MVK_*`, `MTL_*`). Runs made before these lines existed (before
2026-11-24) take cold or warm from label words (`cold`, `firststart`, `first`, `warm`) or from
`--cache`, and do not record Game Mode or `ROSETTA_*`; compare them with each other, not with newer
runs. Apple's Metal cache is not recorded.
