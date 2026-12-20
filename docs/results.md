# Results in detail

> Upstream reference at `facfe92`. See the [Intel README](../README.md) for this fork’s build and test instructions. Upstream timings refer to Apple Silicon. The Intel app omits the experimental options and self-updates.

This file holds the detailed and historical measurements behind the [README](../README.md)'s results: the current
rebuild in the game, the capture-based rebuild the app used before 2026-11-25, the predicted-shaders work, and other
findings. Each section states its date, game build and video settings first; results at 1512x982, 1920x1080 and
2560x1440 are never comparable with each other. The full log, with every experiment and every negative result, is
[`FINDINGS.md`](FINDINGS.md).

Method for every section unless it says otherwise: a MacBook Pro (M4 Pro, macOS 27.2), timedemos of replay windows, a
fresh game process per run, Steam in Offline Mode. "Hitch" is a frame longer than twice the run's median. "First
sight" is a window shown for the first time after a fresh start with freshly installed caches.

Names used below: the project calls its ways of building the cache after heroes ([`ways.md`](ways.md)). **Invoker** is
the rebuild from the game files that the app runs today; v4b and v4c are its versions. **Rubick** is the capture-based
rebuild, from a one-time capture of the game's pipelines, removed from the app on 2026-11-25. **Tinker** is the game's
own Fossilize pre-warm. **Answer keys** are the project's offline test captures of the pipelines the game draws, used
to learn and score the rebuild.

## Stock game against complete caches (2026-11-25)

Build 6988, 1920x1080 fullscreen, FSR, render scale 0.80, `fps_max` 240, `r_low_latency` 0. The stock cache pair (the one the game
wrote on build 6986, 23,707 bytes) against the app's full set (Invoker v4c, 355 MB), 3 warm runs per window and variant, interleaved. Apple's Metal cache
was warm for both, so "stock" is the stock game on its second and later starts.

| Window | Avg FPS, stock / rebuilt | 1% low | 0.1% low | Worst frame | Hitches |
| --- | --- | --- | --- | --- | --- |
| blast | 79.1-79.3 / 83.2-83.8 | 19.8-19.9 / 38.0-45.6 | 8.1-10.7 / 25.4-36.3 | 94-124 / 27.6-39.4 ms | 14-17 / 3-4 |
| timid | 87.4-87.7 / 92.8-93.6 | 15.8-16.6 / 48.8-49.1 | 7.8-8.9 / 35.7-37.2 | 112-128 / 26.9-28.0 ms | 20-24 / 3 |
| wallachia | 87.7-88.0 / 92.1-92.6 | 21.5-22.6 / 46.1-47.0 | 9.9-10.7 / 32.6-35.5 | 93-101 / 28.2-30.7 ms | 17-18 / 4 |

One rebuilt run of blast had a 39 ms frame (1% low 38.0); the other two 27.6-27.8 ms. The worst frame of a warm run
with complete caches is usually the timedemo's own start event about 6.6 s into playback, not the fight; the longest
fixed frame that belongs to the fight was 24-27 ms in blast (FINDINGS 2026-11-25); random 30.7-45.1 ms frames, cause
unknown, appeared in 6 of 9 warm full-set blast runs on 2026-11-27 ("What still hitches"). The app now installs a first tier (about a
fifth of the set) by default; it was compared with the full set only cold at first sight (no measurable difference in
five windows, FINDINGS 2026-11-26), not with the full set in warm runs like these.

## The rebuild from the game files at first sight (v4b, 2026-11-25; the app now runs v4c)

Build 6988, 1920x1080 fullscreen, FSR, render scale 0.80, cold, 3 interleaved cycles. "Previous" is the default that
v4b replaced: the capture-based rebuild with Invoker v3 on top. The first four windows are among the answer keys the
engine table was learned from; only `fresh` was held out.

| Window | 1% low, previous / v4b | Worst frame, previous / v4b |
| --- | --- | --- |
| wallachia | 37.3-45.2 / 46.4-47.7 | 28-41 / 28-30 ms |
| timid | 44.3-45.2 / 43.9-45.8 | 27-31 / 27-30 ms |
| timid2 | 53.3-55.7 / 52.4-54.4 | 28 / 28-29 ms |
| blast | 38.2-44.6 / 35.9-43.7 | 27-42 / 28-56 ms |
| fresh | 55.0-56.6 / 54.7-59.1 | 95-110 / 90-144 ms |

No measurable difference in any window. The next version (v4c) covered the pipeline behind `fresh`'s long frame: its
worst first-sight frame is 45 ms now (one cold run with a logging hook; v4c's table was also learned from `fresh`), a
frame that second runs show too.

Offline coverage (build 6988, the same settings): v4c's derived set holds 99.3-99.8% of the pipelines of the five answer
keys it was learned from, and 99.6% on two stretches of replays it never saw (FINDINGS 2026-11-25, "Held-out
coverage").

## The capture-based rebuild against the stock game (2026-11-20)

Build 6986, 1512x982 fullscreen, FSR off, `fps_max` 120, the shell scripts this project started with and the
capture-based rebuild (Rubick). Kept as history; not comparable with the sections above.

Warm runs of a replay's team fight (replay 9036234584, 901 frames around game clock 38:16):

| Shader caches | Runs | Avg FPS | 1% low | Worst frame | Hitches |
| --- | --- | --- | --- | --- | --- |
| Stock game | 4 | 82.6-83.4 | 20.8-22.0 | 112-131 ms | 15-19 |
| Rebuilt with the game closed, from a capture of this fight | 3 | 84.7-85.1 | 43.7-45.3 | 26.5-29.7 ms | 2-3 |
| Rebuilt with the game closed, from the 15-run capture (second and third start) | 2 | 86.1-86.9 | 45.0-45.2 | 26.7-27.3 ms | 3 |

The 15-run capture behind the third row included one run over the measured fight itself. Rows come from different
sessions; the same cache averaged about 2 FPS apart between two of them, so read differences in average FPS of that
size as noise.

First start after Apple's Metal cache for Dota was emptied (one run each; the cache folder was moved aside to imitate
a macOS update, no real update was tested):

| | 1% low | Worst frame | Hitches |
| --- | --- | --- | --- |
| No rebuild (pipeline cache complete, Apple's cache empty) | 6.6 | 398 ms | 57 |
| Caches rebuilt first (18 s, game closed) | 40.9 | 30 ms | 6 |

The first row is not the stock game: its pipeline cache was complete; only Apple's cache was empty. This test was not
repeated on build 6988.

Nothing was benchmarked on build 6987; the capture check and a rebuild ran there, no timed run.

## Predicted shaders on top of a capture (2026-11-22; the capture-based way, retired)

Build 6988, the video settings in use before 2026-11-24 (taken to be 1512x982; the log names no resolution
here), the app's rebuild of the time from one capture, Dota's Metal cache emptied before each rebuild, 3
rebuilds per variant. "Predicted shaders" were pipelines added for content the capture never saw; both windows lie
outside every captured part of the replays. After each rebuild one game start with `+quit` paid the one-time compile;
then each window was shown once (first sight: one run per rebuild) and twice more (warm: mean of 6 runs). Wallachia
always ran right after timid, so its first sight is partly warmed by timid in both variants:

| Window | Rebuild | First sight: 1% low | Worst frame | Warm: 1% low |
| --- | --- | --- | --- | --- |
| timid (replay never captured) | capture only | 10.9 (10.6-11.6) | 302 ms (249-331) | 43.0 |
| | capture + predicted shaders | **22.8** (22.4-23.1) | **75 ms** (75-76) | 45.7 |
| wallachia (shown right after timid) | capture only | 20.5 (20.4-20.6) | 112 ms (110-113) | 44.3 |
| | capture + predicted shaders | 20.5 (20.1-20.7) | 135 ms (130-140) | 43.7 |

The predicted set doubled timid's first-sight 1% low and cut its worst frame to a quarter to a third (75 ms against
249-331 ms) in all three rebuilds; timid's warm runs were also a little better (1% low 43.0 -> 45.7, hitches 7 -> 5).
On wallachia it gave no first-sight gain and its worst frame was about 23 ms longer, warm runs unchanged. Shown first,
without timid before it (3 rebuilds per variant), wallachia was neutral to slightly worse (1% low 18.3 capture only,
18.7 with predicted shaders; worst frame 116 against 129 ms; hitches 10.0 against 12.7). In one logged run per
variant, its two worst frames came from 7 shaders that neither set holds, and with predicted shaders building
pipeline states took longer (the extra frames of about 40 ms; why is not known, [`FINDINGS.md`](FINDINGS.md)).

The set then had two changes, each measured against the version before it (3 rebuilds each, wallachia shown first,
then timid; no capture-only runs in these series; same build and settings):

| Change | Wallachia first sight: 1% low | Worst frame | Timid first sight: 1% low |
| --- | --- | --- | --- |
| Pipelines only from capture pipelines a shader fits (8,281 shaders covered instead of 5,688) | 18.4 -> 21.6 | 134 -> 126 ms | 24.6 -> 28.1 |
| Hero pixel shaders also in the other layouts, one pipeline per MoltenVK conversion (62,515 pipelines in all) | 21.2 -> **29.2** | 131 -> **43 ms** | 28.1 -> 28.5 (worst frame 73 -> 77 ms) |

Each row compares with the version before it in its own series (so row 2 starts from 21.2, not 21.6). Warm runs did
not change with either. The second change was found on wallachia and measured on it, so part of its gain may be
specific to that window. That version's rebuild took about 11 minutes (game closed) instead of 20 seconds.

## Other findings

- **The game ships a Fossilize pre-warm that works on macOS** (Tinker; 2026-11-20, build 6986, the settings of that
  day, 1512x982). With one line in `game/dota/gameinfo.gi` and two environment variables (one of them pointing at a
  capture), the stock game compiles the captured pipelines while loading and then saves its own cache. It covers both
  cache layers, but it edits a game file that Steam restores on updates, and in the one cold run measured loading took
  about 50 s instead of 19 s. Not the default.
- **`MVK_CONFIG_PREFILL_METAL_COMMAND_BUFFERS=1` gives a black screen** (2026-11-20, build 6986, 1512x982, `blast`). It
  looked like +9 FPS until a screenshot showed that nothing was drawn. Check pictures, not only frame times.
- **Stock pacing knobs do nothing measurable in fights** (2026-11-24, build 6988, 1920x1080 fullscreen with FSR at 80%
  render scale, warm, blast and timid, 3 runs per variant): `fps_max` 144 and 120 never bind (fights run at 83-94 FPS),
  72 binds but is not steadier, and `ROSETTA_ADVERTISE_AVX=1` and `r_low_latency 1` made no measurable difference.
  `+fps_max` on the command line is saved into `machine_convars.vcfg` and stays after the run.
- **The fights are CPU-bound** (2026-11-25, build 6988, 1920x1080 fullscreen with FSR, three fight windows): render
  scale 0.5, 0.8 and 1.0 give the same frame times, so GPU-side settings cannot help. Exclusive fullscreen stays: a
  borderless window at 1920x1080 is no steadier (worse in one window).
- **MoltenVK settings, warm** (2026-11-25, build 6988, 1920x1080 fullscreen with FSR at 80% render scale, 3 runs per
  variant): argument buffers are much worse even with caches rebuilt for them (1% low about 47 -> 15 FPS); command
  pooling off is 2-3% slower; 16 or 256 command buffers per queue and Metal-event semaphores make no measurable
  difference.
- **No measurable effect** (2026-11-20, build 6986, 1512x982, `fps_max` 120, the `blast` window only, 3 runs each):
  `MVK_CONFIG_SHOULD_MAXIMIZE_CONCURRENT_COMPILATION=1`, `MVK_CONFIG_USE_MTLHEAP=1`,
  `MVK_CONFIG_PRESENT_WITH_COMMAND_BUFFER=0`. The launch option `-disable_async_shaders` changed nothing in one run
  (same day and build).
- **The game sets three MoltenVK options itself** (2026-11-20, build 6986, read with the capture hook): asynchronous
  queue submits, the Metal compile timeout at its maximum, and LZ4 compression of cached shaders.
- **A MoltenVK cache file is tied to the MoltenVK revision, the macOS major.minor version and the GPU family**
  (2026-11-25, from MoltenVK's source and the game's logs). This was seen across a real update: when the Mac went from
  macOS 27.0 to 27.2, the GPU device id in the cache header changed (`1b0003f0` -> `1b0203f0`), and the game discarded
  the old file and started fresh. A patch update (27.2 -> 27.2.1) keeps the id. After such a minor update the game
  also resets its video settings once.
- **Compiling the game's shaders to Metal libraries offline** (2026-11-20, build 6971) worked for vertex, fragment and
  compute shaders in the one variant per shader file that was tried (geometry and ray-tracing shaders do not
  translate), but the stock game does not load such libraries.
- **Portrait animation off** (2026-11-25, build 6988, 1920x1080 fullscreen with FSR, timid only, 3 runs): 2% more
  average FPS, but the 0.1% low and the worst frame about 1.5 ms worse in all three runs. Not a pacing gain.
