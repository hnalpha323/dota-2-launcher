# Findings log

> Upstream reference at `facfe92`. See the [Intel README](../README.md) for this fork’s build and test instructions. Upstream timings refer to Apple Silicon. The Intel app omits the experimental options and self-updates.

The experiment log behind the numbers in `../README.md`. One entry per experiment, newest on
top; negative results stay. Entries are historical: file paths in them are the ones in use on
the day. Since then the layout changed: the production scripts (`scripts/dota-launch.sh`,
`capture.sh`, `capture-check.sh`, `precompile.sh`, `cache.sh`, the shell wrapper) were replaced by
the app in `tools/launcher/`; the benchmark harness (`bench.sh`, `frames-summary.py`), the training
hook (`cachemerge`), `prewarm.sh`, `workloads.sh`, `mvk-hitches.py` and `metal/` moved to
`experiments/`; `VcsExport.cs` moved to `tools/`; the notes moved to `docs/`; and the app keeps
its data in `~/Library/Application Support/DotaLauncher/` instead of the repo. The app was called DotaLauncher and the project dota2-framekit until both
were renamed to Dota 2 Launcher (`Dota2Launcher.app`, shipped as "Dota 2 Launcher.app"), and the `hook/` folder became
`capture-hook/`; later `tools/` became `src/`, `capture-hook/` moved to `src/capture-hook/`, and the window flags `--rebuild` and `--recheck` were dropped. Entries keep the old names.
Retired tools (cache-merge training, the pre-warm and A/B scripts, the Python predictor and
synthesizer, `mvkprime`, `metal/`, the feasibility report and the ranked-budget proposal) were later
moved out of the repository. On 2026-11-27 all git-ignored data moved into one folder, `.local/`: `results/` is now
`.local/results/`, `replays/` is `.local/replays/`, `.claude/research/` is `.local/research/` and the retired tools are in
`.local/retired/`; entries keep the old paths. "The earlier project" is a private predecessor whose claims were re-checked here before being relied on. All
game runs were offline (`offline-testing.md`).

The ways of building the cache have hero names (Alchemist, Rubick, Tinker, Oracle, Invoker), used
in the entry headings; `ways.md` says which is which and lists their old names.

`ROADMAP.md`, the first roadmap that older entries cite, was closed and deleted on 2026-11-25: its open items moved
to `NEXT-SAFE-ROADMAP.md` (two unsafe ones to `NEXT-UNSAFE-ROADMAP.md`), with the three rejected ones listed there
under "Rejected, not carried over". `NEXT-SAFE-ROADMAP.md` itself was closed and deleted on 2026-11-26 (entry below);
entries that cite it ("safe roadmap") are historical.

Template:

    ## YYYY-MM-DD - <short name>
    Hypothesis:
    Change (and how to revert):
    Scenario / settings / build:
    Result (avg, 1% low, 0.1% low, hitch count; N runs; cold vs warm):
    Verdict: keep / reject / inconclusive

---

<!-- contents: begin (generated; do not edit by hand) -->
## Contents

One line per entry, in the log's order (newest first); the date heads each group.

- **2026-12-03**
  - [KosmicKrisp's shaders and its pass overlap on Dota 7004…](#2026-12-03---kosmickrisps-shaders-and-its-pass-overlap-on-dota-7004-the-mesa-caches-msl-texts-two-shader-switches-gpu-traces-experiment-driver-steam-in-offline-mode--insecure-3-rotated-rounds---no-gain-the-shaders-are-not-slower-the-render-pass-barriers-serialize-the-passes-but-without-them-the-frame-does-not-get-faster)
  - [KosmicKrisp's GPU side on Dota 7004: render scale, GPU state, per-pass GPU time and barriers…](#2026-12-03---kosmickrisps-gpu-side-on-dota-7004-render-scale-gpu-state-per-pass-gpu-time-and-barriers-experiment-driver-steam-in-offline-mode--insecure-interleaved-rounds---no-gain-kosmickrisp-is-gpu-bound-at-these-settings-barriers-and-memory-placement-are-not-why)
  - [Where KosmicKrisp's game threads wait on Dota 7004, and the commands encoded on the driver's own thread…](#2026-12-03---where-kosmickrisps-game-threads-wait-on-dota-7004-and-the-commands-encoded-on-the-drivers-own-thread-a-timing-shim-a-wait-probe-and-an-experiment-driver-steam-in-offline-mode--insecure-3-interleaved-pairs-per-comparison---no-gain-on-the-average-recording-is-not-the-gap-deferred-recording-steadies-the-worst-frames)
  - [Where KosmicKrisp's 0.76 ms goes on Dota 7004, and r_low_latency 0 against it…](#2026-12-03---where-kosmickrisps-076-ms-goes-on-dota-7004-and-r_low_latency-0-against-it-the-engines-profile-of-the-series-before-steam-in-offline-mode--insecure-3-rotated-rounds-of-4---no-difference-r_low_latency-changes-neither-driver-nor-the-present-wait)
  - [KosmicKrisp's gap on Dota 7004 with and without the app's text libraries…](#2026-12-03---kosmickrisps-gap-on-dota-7004-with-and-without-the-apps-text-libraries-steam-in-offline-mode--insecure-1-warm-up-and-4-rotated-rounds-of-4---not-the-cause-the-gap-is-the-same-without-them-they-raise-both-drivers-1-low-by-about-2-fps)
  - [KosmicKrisp's drop on Dota 7004: yesterday's driver, the swizzle fix and today's driver side by side…](#2026-12-03---kosmickrisps-drop-on-dota-7004-yesterdays-driver-the-swizzle-fix-and-todays-driver-side-by-side-steam-in-offline-mode--insecure-1-warm-up-and-4-rotated-rounds-of-3---no-difference-the-drop-does-not-come-from-the-driver-changes-of-2026-12-02)
  - [KosmicKrisp against MoltenVK on Dota build 7004 through the app's start path…](#2026-12-03---kosmickrisp-against-moltenvk-on-dota-build-7004-through-the-apps-start-path-steam-in-offline-mode--insecure-1-warm-up-and-4-interleaved-pairs---worse-about-7-slower-1-low-33-38-against-41-45-fps)
  - [KosmicKrisp's present path and the Metal HUD timed frame by frame…](#2026-12-03---kosmickrisps-present-path-and-the-metal-hud-timed-frame-by-frame-experiment-driver-steam-in-offline-mode--insecure-1-warm-up-and-18-interleaved-timedemo-runs---rejected-the-present-path-is-not-the-cause-of-the-stutters-the-hud-costs-about-1-fps)
  - [Third real Dota update (6999 -> 7004): the app's checks after it…](#2026-12-03---third-real-dota-update-6999---7004-the-apps-checks-after-it-launcherlog-the-text-libraries-gate-no-game-run---works-full-shader-rebuild-6-min-kosmickrisp-cache-6-min-the-text-libraries-pass-the-gate-again)
- **2026-12-02**
  - [The Metal HUD on KosmicKrisp: the present waited on the GPU in an otherwise empty command buffer…](#2026-12-02---the-metal-hud-on-kosmickrisp-the-present-waited-on-the-gpu-in-an-otherwise-empty-command-buffer-steam-in-offline-mode--insecure-4-menu-starts-with-screenshots-4-interleaved-timedemo-pairs---fixed-in-patch-0019-no-speed-loss-the-steam-overlay-kept)
  - [The missing heroes on KosmicKrisp traced: an out-of-range alpha swizzle on the game's BC1 views…](#2026-12-02---the-missing-heroes-on-kosmickrisp-traced-an-out-of-range-alpha-swizzle-on-the-games-bc1-views-debug-driver-build-steam-in-offline-mode--insecure-10-menu-starts-3-interleaved-timedemo-pairs---fixed-in-the-driver-patch-0021-no-speed-loss)
  - [Heroes partly not drawn on KosmicKrisp in the main menu background…](#2026-12-02---heroes-partly-not-drawn-on-kosmickrisp-in-the-main-menu-background-steam-in-offline-mode--insecure-6-menu-starts-with-screenshots---found-a-kosmickrisp-fault-not-ours-cause-open)
  - [Launch switches of the app's Launch settings checked again on build 6999…](#2026-12-02---launch-switches-of-the-apps-launch-settings-checked-again-on-build-6999-library-read-no-game-run---found--novid--threads--prewarm_panorama--console-not-found--prewarm-map_enable_background_maps)
- **2026-12-01**
  - [Fonts derived from the game's style files for the pre-warm, "Prepare fonts"…](#2026-12-01---fonts-derived-from-the-games-style-files-for-the-pre-warm-prepare-fonts-real-install-through-the-app-steam-offline-blast-and-fresh-3-cycles-of-3-states---better-on-a-first-run-the-text-frames-18-to-13-14-ms-without-a-learned-list)
  - [Frame Boundary read: the main thread waiting for the render side, and a contended sampler cache lock…](#2026-12-01---frame-boundary-read-the-main-thread-waiting-for-the-render-side-and-a-contended-sampler-cache-lock-clone-through-steam-offline-blast---explained-no-stock-lever-a-test-only-lock-replacement-gains-22-average)
  - [Fonts pre-warmed at the game's start by the rebuilt Pango…](#2026-12-01---fonts-pre-warmed-at-the-games-start-by-the-rebuilt-pango-real-install-through-the-app-steam-offline-blast-and-fresh-3-cycles-of-3-variants---better-the-text-hitch-frames-become-ordinary-frames)
  - [The fight frame by the engine's own budget groups, and a sweep of stock settings against it…](#2026-12-01---the-fight-frame-by-the-engines-own-budget-groups-and-a-sweep-of-stock-settings-against-it-real-install-through-steam-offline-blast-62-runs---no-new-lever-only-the-job-pools-size-gains-about-15-average)
  - [Pango and PangoFT2 rebuilt optimised with Valve's five changes reproduced; GLib stopped…](#2026-12-01---pango-and-pangoft2-rebuilt-optimised-with-valves-five-changes-reproduced-glib-stopped-real-install-through-the-app-steam-offline-blast-3-cycles-of-3-variants---small-two-text-frames-under-1-ms-shorter-the-lows-the-same)
  - [The text libraries as an option of the app: reproducible build, a fourth Valve change, the app's start path in the game…](#2026-12-01---the-text-libraries-as-an-option-of-the-app-reproducible-build-a-fourth-valve-change-the-apps-start-path-in-the-game-real-install-through-steam-offline-blast-3-pairs---promising-1-low-421-to-449-fps-opt-in)
  - [FreeType rebuilt optimised with Valve's changes reproduced, all three text libraries in the game…](#2026-12-01---freetype-rebuilt-optimised-with-valves-changes-reproduced-all-three-text-libraries-in-the-game-clone-through-steam-offline-fresh-3-cycles-and-blast-3-pairs---promising-blast-1-low-42-to-45-fps-not-a-product-path)
  - [Valve's text libraries are built without optimisation; HarfBuzz and Fontconfig rebuilt optimised…](#2026-12-01---valves-text-libraries-are-built-without-optimisation-harfbuzz-and-fontconfig-rebuilt-optimised-clone-through-steam-offline-3-interleaved-pairs---promising-the-text-hitch-7-ms-shorter-not-a-product-path)
  - [Panorama read: what the scoreboard frame is, the UI's cost per frame, three layout variables…](#2026-12-01---panorama-read-what-the-scoreboard-frame-is-the-uis-cost-per-frame-three-layout-variables-real-install-through-steam-offline-3-interleaved-runs-each---no-difference)
  - [Where the game yields, and the yield replaced by a spin…](#2026-12-01---where-the-game-yields-and-the-yield-replaced-by-a-spin-the-kept-traces-call-stacks-libtier0dylib-disassembled-steam-in-offline-mode-8-runs-in-4-interleaved-pairs-with-a-test-only-hook---no-difference-the-yield-is-the-c-librarys-wait-back-off-with-no-setting-and-taking-it-out-changes-no-number)
  - [Four candidates closed by reading: Rosetta's switches, the unported driver patches, frame interpolation, MetalFX upscaling…](#2026-12-01---four-candidates-closed-by-reading-rosettas-switches-the-unported-driver-patches-frame-interpolation-metalfx-upscaling-no-game-run-rosettas-runtime-steamacs-98-commits-the-games-537-vulkan-shader-files-and-its-libraries---closed-nothing-to-measure-in-any-of-the-four)
  - [The whole-game stalls traced: a `sched_yield` that takes a full 10 ms time slice…](#2026-12-01---the-whole-game-stalls-traced-a-sched_yield-that-takes-a-full-10-ms-time-slice-system-trace-on-the-game-steam-in-offline-mode-1-pilot-and-6-traced-runs-4-kept-the-system-log-of-39-earlier-runs---cause-named-for-the-traced-instances-the-games-own-spin-yield-not-outside-load)
- **2026-11-30**
  - [KosmicKrisp's shader cache with each text stored once, patch 0020…](#2026-11-30---kosmickrisps-shader-cache-with-each-text-stored-once-patch-0020-steam-in-offline-mode-the-apps-launch-path-2-cache-builds-3-first-starts-4-pairs-against-moltenvk-4-pairs-against-the-old-driver-4-replays-on-a-full-cache-2-screenshot-runs---keep-290-mb-instead-of-669-gb-the-same-frames)
  - [The UI's JavaScript engine: interpreter-only by default, `+v8_jitless 0` against stock…](#2026-11-30---the-uis-javascript-engine-interpreter-only-by-default-v8_jitless-0-against-stock-steam-in-offline-mode-8-runs-in-4-interleaved-pairs---no-difference-whether-the-variable-took-effect-is-not-verified)
  - [Fixed 144 Hz against variable refresh, switched in macOS between runs…](#2026-11-30---fixed-144-hz-against-variable-refresh-switched-in-macos-between-runs-steam-in-offline-mode-8-runs-4-of-them-disturbed---not-valid-in-exclusive-fullscreen-the-game-picks-the-display-mode-itself-the-evenings-lower-level-was-a-runaway-script-not-the-display)
  - [The job pool's size, `-threads` 5 / 7 / 8 against the stock 11…](#2026-11-30---the-job-pools-size--threads-5--7--8-against-the-stock-11-steam-in-offline-mode-1-check-run-24-timed-runs-in-2-disturbed-series-then-8-clean-runs-in-4-interleaved-pairs---small-gain-with-8-average-about-1-higher-1-low-about-15-fps-higher-worst-frames-the-same)
  - [The Steam overlay on KosmicKrisp: presenting through a Metal 3 command buffer…](#2026-11-30---the-steam-overlay-on-kosmickrisp-presenting-through-a-metal-3-command-buffer-steam-in-offline-mode-11-overlay-check-runs-44-timed-runs-in-5-interleaved-series-1-driver-build-with-its-cache---works-shifttab-opens-the-overlay-avg-762-765-against-moltenvks-792-797-fps-as-before)
  - [KosmicKrisp started by Steam through the app's launch option, and Dota 6997 -> 6998…](#2026-11-30---kosmickrisp-started-by-steam-through-the-apps-launch-option-and-dota-6997---6998-1-start-steam-in-offline-mode---works-the-steam-overlay-does-not-open)
  - [KosmicKrisp answering the game with MoltenVK's features, limits and formats…](#2026-11-30---kosmickrisp-answering-the-game-with-moltenvks-features-limits-and-formats-steam-in-offline-mode-the-apps-launch-path-1-checked-run--3-interleaved-cycles---no-gain-the-median-frame-moves-001-ms)
  - [The rest of KosmicKrisp's gap: where the main thread's extra half millisecond goes…](#2026-11-30---the-rest-of-kosmickrisps-gap-where-the-main-threads-extra-half-millisecond-goes-steam-in-offline-mode-the-apps-launch-path-13-profiled-runs-4-one-variable-series-of-3-interleaved-rounds-1-driver-build-with-its-cache---not-closed-the-main-thread-runs-the-games-own-code-about-5-longer-no-driver-shim-clock-or-scheduling-change-found-closes-it)
  - [KosmicKrisp in the app: the driver build, the shim, the start and the cache built with…](#2026-11-30---kosmickrisp-in-the-app-the-driver-build-the-shim-the-start-and-the-cache-built-with-dota-closed-steam-in-offline-mode-the-apps-launch-path-without-steam-as-its-parent-1-first-start-3-interleaved-pairs---works-as-measured-in-the-experiment-avg-764-against-797-fps-1-low-428-against-423-worst-frame-about-14-ms-longer)
  - [Steam's Linux pipeline list as the source of KosmicKrisp's shader cache…](#2026-11-30---steams-linux-pipeline-list-as-the-source-of-kosmickrisps-shader-cache-steam-in-offline-mode-the-clone-2-untimed-game-runs-1-replay-of-a-list-sample---partly-a-list-record-for-555-of-616-game-pipelines-901-555-of-623-driver-keys-in-the-replay-the-apps-derived-tier-has-613)
  - [Where KosmicKrisp's extra frame time went: the game blocked in vkAcquireNextImageKHR, and a swapchain without that wait…](#2026-11-30---where-kosmickrisps-extra-frame-time-went-the-game-blocked-in-vkacquirenextimagekhr-and-a-swapchain-without-that-wait-steam-in-offline-mode-3-interleaved-rounds-per-present-mode-4-pairs-against-moltenvk---gap-mostly-closed-avg-768-against-793-fps-1-low-425-against-418-worst-frame-about-1-ms-longer)
- **2026-11-29**
  - [Where KosmicKrisp loses to MoltenVK at the owner's settings: one setting changed at a time…](#2026-11-29---where-kosmickrisp-loses-to-moltenvk-at-the-owners-settings-one-setting-changed-at-a-time-steam-in-offline-mode-6-variants-2-warm-runs-per-driver-each-1-run-each-with-metals-hud-log---attributed-the-gap-grows-with-the-pixel-count-no-setting-or-driver-option-closes-it)
  - [KosmicKrisp against MoltenVK with the app's caches, through Steam at the owner's settings…](#2026-11-29---kosmickrisp-against-moltenvk-with-the-apps-caches-through-steam-at-the-owners-settings-steam-in-offline-mode-8-runs-3-interleaved-pairs---worse-avg-62-against-80-fps-1-low-355-against-42)
  - [KosmicKrisp cache built with Dota closed: why the first start missed, and the fix…](#2026-11-29---kosmickrisp-cache-built-with-dota-closed-why-the-first-start-missed-and-the-fix-cloned-install-no-steam-3-game-runs-after-one-tier-replay---works-in-the-experiment-first-start-758-fps-8-hitches)
- **2026-11-28**
  - [KosmicKrisp under Rosetta in place of MoltenVK…](#2026-11-28---kosmickrisp-under-rosetta-in-place-of-moltenvk-cloned-install-no-steam-8-warm-runs-interleaved---promising-experiment-only)
- **2026-11-27**
  - [The early stop of the tier's spread passes in the app: the app's `--tier-run` with it…](#2026-11-27---the-early-stop-of-the-tiers-spread-passes-in-the-app-the-apps---tier-run-with-it-files-the-same-function-entries-in-183-s-of-passes-instead-of-434-s-1-offline-run-against-a-test-metal-cache-no-game-run---keep-for-the-first-tier-only-the-rest-the-full-set-and-the-delta-run-every-pass)
  - [Profiling the game's main thread: what 68094, 61934 and the random frames are…](#2026-11-27---profiling-the-games-main-thread-what-68094-61934-and-the-random-frames-are-instruments-time-profiler-attached-offline-1-blast-test-run-2-fresh-runs-1-system-trace-run-and-1-all-process-run-that-saved-nothing---named-68094-is-the-uis-style-and-layout-pass-with-the-scoreboards-update-61934-a-labels-text-layout-in-the-random-frames-the-whole-game-is-off-the-cpu-for-11-21-ms-cause-not-determined)
  - [The UI's render-target cache on (`+panorama_disable_render_target_cache 0`) against…](#2026-11-27---the-uis-render-target-cache-on-panorama_disable_render_target_cache-0-against-stock-fresh-8-runs-in-the-game-steam-in-offline-mode-warm-2-miss-logger-probe-runs-1-short-probe-of-the-variables---rejected-87-fewer-new-render-targets-frame-68094-about-1-ms-2-lower-the-1-low-and-the-random-frames-unchanged-the-ui-looks-the-same)
  - [The hitch series: what the worst frames left are (16 runs in the game, Steam in Offline…](#2026-11-27---the-hitch-series-what-the-worst-frames-left-are-16-runs-in-the-game-steam-in-offline-mode-warm-2-windows-plain-against-moltenvks-activity-log-interleaved-3-cycles-1-miss-logger-run-per-window---attributed-by-kind-no-frame-of-20-ms-or-more-in-the-d-runs-is-shader-work-fresh-68094-comes-with-a-burst-of-new-images-and-command-buffers-on-the-main-thread-a-ui-panel-inferred-freshs-random-frames-are-main-thread-stalls-with-no-shader-or-image-signature-in-three-stretches-of-the-replay)
  - [What still hitches with the caches in place: the worst frames left per window, from…](#2026-11-27---what-still-hitches-with-the-caches-in-place-the-worst-frames-left-per-window-from-existing-run-data-and-the-plan-for-one-attributing-series-run-data-of-57-runs-re-read-no-game-run---prepared-one-frame-of-45-ms-in-fresh-and-random-30-45-ms-frames-are-the-unexplained-ones-the-series-waits-for-steam-in-offline-mode)
  - [The first tier's spread passes: 169 of 189 file nothing; the v series stopped after 8…](#2026-11-27---the-first-tiers-spread-passes-169-of-189-file-nothing-the-v-series-stopped-after-8-empty-passes-gives-the-same-metal-entries-in-168-s-instead-of-434-s-offline-test-metal-cache-1-tier-replay--4-pass-schedules-no-game-run---promising-offline-entry-for-entry-2-runs-each-not-the-default)
  - [Apple's Metal function cache has a size limit: 1 GiB of stored entries, least recently…](#2026-11-27---apples-metal-function-cache-has-a-size-limit-1-gib-of-stored-entries-least-recently-used-go-first-system-binaries-read-the-level-1-snapshots-list-replayed-1-offline-replay-into-a-full-test-cache-no-game-run---confirmed-the-cap-is-1073741824-bytes-the-level-1-set-alone-fills-it)
  - [The first real Dota update (6988 -> 6997) through the installed app: level 2, the list…](#2026-11-27---the-first-real-dota-update-6988---6997-through-the-installed-app-level-2-the-list-unchanged-the-apps-log-and-data-read-only-one-6997-derivation-in-a-scratch-data-folder-no-game-run---keep-levels-1-2-did-the-right-thing-on-a-real-update-level-3-test-v5-still-not-run-nothing-in-the-tables-due)
- **2026-11-26**
  - [The first tier as the default build and Apple's cache folder kept per level, checked in…](#2026-11-26---the-first-tier-as-the-default-build-and-apples-cache-folder-kept-per-level-checked-in-the-app-offline-scratch-data-folder-1-run-per-step-no-game-run---keep-a-rebuild-ends-after-the-tier-123-min-with-one-interruption-a-flip-puts-back-cache-file-and-apples-cache-with-0-entries-missing-21-s-to-level-1-8-s-to-level-0)
  - [Why the game does not exit after `timid2` with every quality setting on: one sample of…](#2026-11-26---why-the-game-does-not-exit-after-timid2-with-every-quality-setting-on-one-sample-of-the-hanging-process-offline-1-run-level-0-caches-all-on-videotxt---fact-the-hang-is-in-the-games-own-shutdown-after-its-main-loop-returned-not-the-caches-not-the-harness)
  - [After a flip to shader quality 1 and back: the level-0 caches with Apple's cache as the…](#2026-11-26---after-a-flip-to-shader-quality-1-and-back-the-level-0-caches-with-apples-cache-as-the-level-1-build-left-it-against-the-fresh-level-0-set-at-first-sight-offline-cold-4-windows-1-run-each-stopped-after-cycle-1---worse-clearly-but-below-the-methods-3-runs-1-low-13-22-fps-against-44-54-decision-keep-apples-cache-folder-with-each-kept-level)
  - [The app's own rebuild at shader quality 1, end to end from a level-0 install, and the…](#2026-11-26---the-apps-own-rebuild-at-shader-quality-1-end-to-end-from-a-level-0-install-and-the-flips-between-the-levels-offline-scratch-data-folder-2-level-1-rebuilds-1-level-0-rebuild-4-put-backs-no-game-run-in-this-entry---keep-after-one-fix-the-rebuild-works-2-h-17-min-first-part-after-32-min-997-mb-no-failed-shader-library-the-kept-level-was-removed-by-every-install-bug-fixed-in-263629b-with-the-fix-a-flip-is-11-17-s)
  - [In the game with every quality setting on: the quality-1 set, the level-0 set and the…](#2026-11-26---in-the-game-with-every-quality-setting-on-the-quality-1-set-the-level-0-set-and-the-quality-1-tier-alone-at-first-sight-offline-cold-5-windows-of-which-4-by-the-method-3-interleaved-cycles---keep-the-quality-1-set-removes-the-about-330-840-ms-first-sight-frames-the-level-0-set-leaves-1-low-3-11---19-47-fps-the-tier-alone-is-at-least-as-good-as-the-full-set)
  - [In the game at level 0: the first tier alone against the full set at first sight…](#2026-11-26---in-the-game-at-level-0-the-first-tier-alone-against-the-full-set-at-first-sight-offline-cold-5-windows-3-interleaved-cycles-the-users-usual-settings---keep-no-measurable-difference-in-any-window)
  - [A shader quality 1 set built for the first time: the first tier, then the rest, with the…](#2026-11-26---a-shader-quality-1-set-built-for-the-first-time-the-first-tier-then-the-rest-with-the-apps---tier-run-offline-1-run-the-tier-twice-no-game-run-in-this-entry---measured-tier-288-min-the-rest-105-min-2-h-14-min-in-all-cache-file-997-mb-no-failed-shader-library)
  - [The app's own two-step rebuild at level 0, start to end, with a scratch data folder…](#2026-11-26---the-apps-own-two-step-rebuild-at-level-0-start-to-end-with-a-scratch-data-folder-offline-1-run-no-game-run-in-this-entry---keep-tier-installed-121-min-after-a-cold-start-the-full-set-375-min-later-the-same-entry-counts-as-the-script-built-reference-the-states-as-designed)
  - [The safe roadmap closed: `NEXT-SAFE-ROADMAP.md` deleted, its items placed (docs only; no…](#2026-11-26---the-safe-roadmap-closed-next-safe-roadmapmd-deleted-its-items-placed-docs-only-no-run)
  - [The first tier in the app: the tier table shipped, the rebuild in two steps, one tier…](#2026-11-26---the-first-tier-in-the-app-the-tier-table-shipped-the-rebuild-in-two-steps-one-tier-build-measured-at-level-0-offline-test-metal-cache-1-run-no-game-run---keep-the-first-tier-in-92-min-of-replay-and-passes-the-full-set-after-36-min-more-45-min-in-all-against-40-in-one-step-no-metal-entry-of-the-full-rebuild-missing)
  - [The first tier applied: two tables in a scratch derive, scored with the exact-state…](#2026-11-26---the-first-tier-applied-two-tables-in-a-scratch-derive-scored-with-the-exact-state-scorer-on-all-32-keys-offline-no-replay-no-game-run---keep-offline-20--17-of-the-set-level-0-identical-to-the-full-set-level-1-one-pipeline-short-in-11-keys-build-time-only-estimated)
  - [A first tier from two tables of what is drawn: static shader configurations and dynamic…](#2026-11-26---a-first-tier-from-two-tables-of-what-is-drawn-static-shader-configurations-and-dynamic-flag-combinations-offline-shader-pair-comparison-with-the-linux-list-no-replay-no-game-run---promising-16-of-the-set-at-both-levels-no-hit-lost-on-the-32-mac-keys-not-derivable-from-material-facts)
  - [Which Invoker rules make the pipelines nobody draws, with the Linux list as answer key…](#2026-11-26---which-invoker-rules-make-the-pipelines-nobody-draws-with-the-linux-list-as-answer-key-offline-shader-pair-comparison-no-replay-no-game-run---facts-the-surplus-is-the-product-of-optional-dynamic-shader-flags-per-material-no-simple-rule-gives-a-small-tier-without-losing-hits)
  - [Steam's Linux pipeline list for Dota against the Mac's pipelines: why nothing matches by…](#2026-11-26---steams-linux-pipeline-list-for-dota-against-the-macs-pipelines-why-nothing-matches-by-hash-and-what-the-list-is-good-for-offline-hash-and-record-comparison-no-game-run-on-either-machine---promising-as-a-private-answer-key-997-100-of-the-macs-shader-pairs-are-in-it-and-only-47-of-the-derived-set-uses-such-a-pair)
  - [Cover-list rebuild at level 0: one pipeline per model key, per-function passes, against…](#2026-11-26---cover-list-rebuild-at-level-0-one-pipeline-per-model-key-per-function-passes-against-the-full-rebuilds-entry-list-offline-test-metal-cache-1-run-no-game-run---rejected-as-modelled-12772-of-69265-function-entries-missing)
- **2026-11-25**
  - [Where a shader quality 1 rebuild would spend its time, and whether it can be shorter…](#2026-11-25---where-a-shader-quality-1-rebuild-would-spend-its-time-and-whether-it-can-be-shorter-list-arithmetic-on-the-derived-sets-and-the-logs-of-earlier-rebuilds-no-replay-no-game-run---facts-and-one-promising-reduction-not-validated)
  - [Incremental rebuild, test V1: delta replay and spread passes over the new pipelines only…](#2026-11-25---incremental-rebuild-test-v1-delta-replay-and-spread-passes-over-the-new-pipelines-only-against-a-full-rebuild-entry-for-entry-offline-test-metal-cache-2-full-rebuilds--the-delta-no-game-run---passed-the-same-82141-entries-185-s-instead-of-2387-s)
  - [Shader quality 1 in the app: narrowing the quality-1 pass rule, quality 0 kept identical…](#2026-11-25---shader-quality-1-in-the-app-narrowing-the-quality-1-pass-rule-quality-0-kept-identical-one-set-per-level-offline-scoring-with-the-shipped-code-path-no-rebuild-nothing-in-the-game---keep-offline-the-quality-1-rebuild-and-its-in-game-effect-not-measured)
  - [Shader quality 1: the engine table learned from high-settings keys, how many keys it…](#2026-11-25---shader-quality-1-the-engine-table-learned-from-high-settings-keys-how-many-keys-it-needs-held-out-and-the-cost-24-capture-runs-offline-scoring-no-rebuild-run---promising-offline-969-997-at-quality-1-quality-0-unchanged-rebuild-time-and-blob-size-only-estimated)
  - [Why `fozsynth derive --quality 1` loses coverage: one filter bug, two pass rules, and the…](#2026-11-25---why-fozsynth-derive---quality-1-loses-coverage-one-filter-bug-two-pass-rules-and-the-export-resolves-materials-at-quality-0-code-read-scratch-builds-offline-scoring---explained-four-changes-specified-none-made-in-the-tracked-code)
  - [Incremental rebuild, levels 1-2 built; level 3 built and off (offline, scratch copies)](#2026-11-25---incremental-rebuild-levels-1-2-built-level-3-built-and-off-offline-scratch-copies)
  - [Other video settings than the user's: does the rebuilt set cover them? (11 capture runs…](#2026-11-25---other-video-settings-than-the-users-does-the-rebuilt-set-cover-them-11-capture-runs-offline-scoring-no-frame-numbers---not-covered-once-a-setting-raises-the-games-shader-quality-64-75-instead-of-997-the-quality-1-derivation-does-not-fix-it)
  - [Held-out coverage: Invoker v4c on two stretches it never saw (2 capture runs, offline…](#2026-11-25---held-out-coverage-invoker-v4c-on-two-stretches-it-never-saw-2-capture-runs-offline-scoring---keep-996-on-both)
  - [Shader system audit: descriptor coverage, specialization constants and pipeline variants…](#2026-11-25---shader-system-audit-descriptor-coverage-specialization-constants-and-pipeline-variants-as-numbers-offline-7-answer-keys-no-game-run---facts-nothing-outside-the-scorers-key-varies-in-a-way-metal-compiles)
  - [The remaining misses named: eight pipelines in four groups (offline, 7 answer keys; no…](#2026-11-25---the-remaining-misses-named-eight-pipelines-in-four-groups-offline-7-answer-keys-no-game-run---parked-derivable-in-principle-no-measurable-cost)
  - [Offline scoring with creation feedback: cache hits as MoltenVK sees them (offline replay…](#2026-11-25---offline-scoring-with-creation-feedback-cache-hits-as-moltenvk-sees-them-offline-replay-of-the-five-answer-keys-test-metal-cache-no-game-run---facts-0-1-miss-per-key-with-the-rebuilt-blob)
  - [The 94 shader families without output rows: does a match draw them? (file list, 18…](#2026-11-25---the-94-shader-families-without-output-rows-does-a-match-draw-them-file-list-18-captures-scored-today-no-dedicated-run---not-seen-in-any-capture-stickers-are-standalone-ui-art-parked)
  - [BASELINE on build 6988 at the user's settings: stock pair against the rebuilt caches…](#2026-11-25---baseline-on-build-6988-at-the-users-settings-stock-pair-against-the-rebuilt-caches-three-replays-1-series-18-measured-runs--2-warm-ups---keep-the-readmes-stock-comparison-holds-on-the-current-build)
  - [Game start time with the stock and the rebuilt blob, and blob size (18 measured starts +…](#2026-11-25---game-start-time-with-the-stock-and-the-rebuilt-blob-and-blob-size-18-measured-starts--30-starts-of-2026-11-24---facts-the-blob-costs-about-13-ms-per-mb-at-every-start-45-s-for-355-mb)
  - [The warm hitch frames with no shader work: one is the harness, the rest are replay…](#2026-11-25---the-warm-hitch-frames-with-no-shader-work-one-is-the-harness-the-rest-are-replay-content-1-series-6-measured-runs--run-data-of-36-earlier-runs---explained-in-part-the-published-worst-frame-includes-a-start-artifact)
  - [`sample steam_osx` while the game plays (1 diagnostic run) - FACTS: one thread, Steam's…](#2026-11-25---sample-steam_osx-while-the-game-plays-1-diagnostic-run---facts-one-thread-steams-ipc-server-answering-the-game-nothing-a-safe-switch-removes-the-ab-not-run)
  - [Does the game rewrite its cache pair at quit? (2 diagnostic runs, run data) - STAYS…](#2026-11-25---does-the-game-rewrite-its-cache-pair-at-quit-2-diagnostic-runs-run-data---stays-unexplained-not-reproduced-offline)
  - [Why the GPU device id the game sees changed once (file and log read, MoltenVK source; no…](#2026-11-25---why-the-gpu-device-id-the-game-sees-changed-once-file-and-log-read-moltenvk-source-no-game-run---explained-the-id-contains-the-macos-majorminor-version)
  - [Cache invalidation: what each change triggers and what nothing catches (code read, no…](#2026-11-25---cache-invalidation-what-each-change-triggers-and-what-nothing-catches-code-read-no-game-run---facts-four-gaps-none-fixed-here)
  - [Texture streaming keys in `gameinfo.gi` (library and file read, no game run) - FACTS; no…](#2026-11-25---texture-streaming-keys-in-gameinfogi-library-and-file-read-no-game-run---facts-no-edit-made-parked)
  - [Power mode: what can be read and switched without root (no game run) - FACTS; the A/B NOT…](#2026-11-25---power-mode-what-can-be-read-and-switched-without-root-no-game-run---facts-the-ab-not-run-needs-the-user-or-root)
  - [A real-time run at the frame cap, `VK_GOOGLE_display_timing` and vsync in it - NOT RUN…](#2026-11-25---a-real-time-run-at-the-frame-cap-vk_google_display_timing-and-vsync-in-it---not-run-no-frame-time-source-without-new-harness-code-about-2-h)
  - [How much a Dota update changes of what the rebuild reads (Steam's depot records, 3…](#2026-11-25---how-much-a-dota-update-changes-of-what-the-rebuild-reads-steams-depot-records-3-offline-derivations-code-read-no-game-run-no-replay---facts-in-the-one-update-on-disk-no-shader-file-changed-and-at-most-052-of-the-pipelines-are-new-design-in-incremental-rebuildmd-not-built)
  - [Background load during the series: what the run records show (444 run records, no new…](#2026-11-25---background-load-during-the-series-what-the-run-records-show-444-run-records-no-new-game-run---facts-spotlight-and-time-machine-absent-steams-client-uses-45-of-a-core-while-the-game-plays-ab-not-run-no-clean-control-inside-the-budget)
  - [Video settings that can change CPU work per frame: portrait animation off, and every…](#2026-11-25---video-settings-that-can-change-cpu-work-per-frame-portrait-animation-off-and-every-cpu-side-quality-setting-on-together-1-series-timid-9-measured-runs--2-screenshot-runs---portrait-off-mixed-average-2-01-low-and-worst-frame-slightly-worse-the-bundle-costs-8-average-and-7-11-in-the-lows-the-full-per-setting-table-not-run-over-budget)
  - [MoltenVK fast math (`MVK_CONFIG_FAST_MATH_ENABLED`) - NOT RUN: over budget (needs its own…](#2026-11-25---moltenvk-fast-math-mvk_config_fast_math_enabled---not-run-over-budget-needs-its-own-rebuilt-caches-2-x-43-min-already-on-by-default)
  - [Launch options `-high`, `-prewarm`, `+map_enable_background_maps 0` (library read + 1…](#2026-11-25---launch-options--high--prewarm-map_enable_background_maps-0-library-read--1-diagnostic-run---no-effect--high-is-refused-by-macos-the-other-two-do-not-exist-in-build-6988)
  - [`VK_GOOGLE_display_timing`, prefill values 2 and 3, and scheduling tiers set from outside…](#2026-11-25---vk_google_display_timing-prefill-values-2-and-3-and-scheduling-tiers-set-from-outside-1-series-timid-15-measured-runs--3-screenshot-runs---no-effect-all-four)
  - [`vulkan_pipeline_cache_max_size_mb`: the limit is 4096 MB (library read, no game run)…](#2026-11-25---vulkan_pipeline_cache_max_size_mb-the-limit-is-4096-mb-library-read-no-game-run---facts-the-355-mb-cache-is-not-at-risk)
  - [The game's own compile logging as a hook-free miss list (library read + 1 diagnostic run)…](#2026-11-25---the-games-own-compile-logging-as-a-hook-free-miss-list-library-read--1-diagnostic-run---facts-all-three-exist-vulkan_pipeline_compile_spew-1-logs-every-frame-that-created-pipelines-with-count-and-time-no-names)
  - [Long session: memory, thermal and pacing drift over ~38 min of back-to-back load, sampled…](#2026-11-25---long-session-memory-thermal-and-pacing-drift-over-38-min-of-back-to-back-load-sampled-by-the-launcher-1-series-12-sampler-runs-6-drift-runs-2-whole-replay-runs---no-drift-footprint-grows-11-gb-per-process-no-pressure-no-swap-thermal-nominal)
  - [Game Mode, and exclusive fullscreen vs a borderless window at 1920x1080 (1 series, 18…](#2026-11-25---game-mode-and-exclusive-fullscreen-vs-a-borderless-window-at-1920x1080-1-series-18-measured-runs--2-hud-runs---keep-fullscreen-borderless-no-better-wallachia-worse-game-mode-cannot-be-toggled-apart-from-it)
  - [MoltenVK argument buffers (`MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS=1`) with their own…](#2026-11-25---moltenvk-argument-buffers-mvk_config_use_metal_argument_buffers1-with-their-own-rebuilt-caches-warm-1-series-18-measured-runs--2-diagnostic-runs-2-rebuilds---rejected-much-worse-1-low-47---15-fps)
  - [MoltenVK settings, warm: command pooling, active command buffers 16 / 256, MTLEvent…](#2026-11-25---moltenvk-settings-warm-command-pooling-active-command-buffers-16--256-mtlevent-semaphores-1-series-45-measured-runs--1-diagnostic-run---rejected-pooling-off-worse-the-others-no-measurable-difference)
  - [CPU or GPU: render scale 0.5 / 0.8 / 1.0 in the three fight windows (1 series, 27…](#2026-11-25---cpu-or-gpu-render-scale-05--08--10-in-the-three-fight-windows-1-series-27-measured-runs--6-hud-runs---cpu-bound-in-every-window)
  - [Spread schedule: v passes first, then b, f and m2 only (2 offline tests, test Metal…](#2026-11-25---spread-schedule-v-passes-first-then-b-f-and-m2-only-2-offline-tests-test-metal-cache-1-app-rebuild---keep-199-passes-instead-of-278)
  - [Invoker v4c: ice_surface_dota, ui_twotexture and grasstile_preview covered (offline…](#2026-11-25---invoker-v4c-ice_surface_dota-ui_twotexture-and-grasstile_preview-covered-offline-scoring--1-confirmation-run---keep-the-apps-rebuild)
  - [Invoker v4b alone (built-in table, no capture) vs the union, first sight, interleaved (3…](#2026-11-25---invoker-v4b-alone-built-in-table-no-capture-vs-the-union-first-sight-interleaved-3-cycles-30-measured-runs--30-first-starts---keep-the-apps-default-no-capture)
- **2026-11-24**
  - [Invoker v4 alone (built-in table, no capture) vs the union, first sight in the game (3…](#2026-11-24---invoker-v4-alone-built-in-table-no-capture-vs-the-union-first-sight-in-the-game-3-cycles-36-game-starts--3-diagnostic-runs---rejected-as-built-three-gaps-found-and-fixed-v4b-entry-above-when-measured)
  - [Invoker v4: spritecard fog pairing rule and the built-in engine table (offline: 2…](#2026-11-24---invoker-v4-spritecard-fog-pairing-rule-and-the-built-in-engine-table-offline-2-diagnostic-game-runs-captures-30-answer-keys-coverage-scoring---keep-offline-in-the-game-not-yet-as-good-as-the-union-entry-above)
  - [Stock pacing knobs, warm: fps_max 144 / 120 / 72, ROSETTA_ADVERTISE_AVX=1, r_low_latency…](#2026-11-24---stock-pacing-knobs-warm-fps_max-144--120--72-rosetta_advertise_avx1-r_low_latency-1-2-series-56-game-runs---rejected-144-and-120-never-bind-72-binds-but-is-not-steadier-avx-and-r_low_latency-no-measurable-difference)
  - [Union with and without the spread passes, first sight in the game (3 cycles, 36 game…](#2026-11-24---union-with-and-without-the-spread-passes-first-sight-in-the-game-3-cycles-36-game-starts---keep-the-spread-passes-wallachia-needs-them)
  - [Spread passes in parallel (2 offline tests, test Metal cache) - REJECTED (processes of…](#2026-11-24---spread-passes-in-parallel-2-offline-tests-test-metal-cache---rejected-processes-of-one-app-contend-for-apples-cache)
  - [Cache robustness and coverage audit (offline tests, code read; no game runs) - KEEP…](#2026-11-24---cache-robustness-and-coverage-audit-offline-tests-code-read-no-game-runs---keep-atomic-install-blob-hash-check-repair-rubick-stamp-gains-the-game-build)
  - [Static look at the game's libraries: low-latency hooks and AVX code paths (no game runs)…](#2026-11-24---static-look-at-the-games-libraries-low-latency-hooks-and-avx-code-paths-no-game-runs---facts)
  - [Invoker rules v4 attempt: outputs for shader families no capture drew (6 offline…](#2026-11-24---invoker-rules-v4-attempt-outputs-for-shader-families-no-capture-drew-6-offline-derivations---rejected-4x-the-set-or-misses-the-case)
  - [blitwarm: the GPU driver's copy kernels compiled ahead (1 series, 3 cycles, 36 game…](#2026-11-24---blitwarm-the-gpu-drivers-copy-kernels-compiled-ahead-1-series-3-cycles-36-game-starts---rejected-for-the-app-no-measurable-gain-the-frame-left-is-a-set-miss-ice_surface_dota)
  - [First-sight frames left after the union: the GPU driver's copy kernels (held-out series +…](#2026-11-24---first-sight-frames-left-after-the-union-the-gpu-drivers-copy-kernels-held-out-series--5-diagnostic-runs--offline-tests---explained-as-cache-entries-not-the-cost-entry-above)
  - [The app's ordered union: Rubick's rebuild, then Invoker's set and spread passes into the…](#2026-11-24---the-apps-ordered-union-rubicks-rebuild-then-invokers-set-and-spread-passes-into-the-same-blob-1-app-rebuild--3-cycles-54-game-starts---keep-the-apps-default-when-invokers-inputs-are-present)
  - [Union: Invoker v3 and Rubick caches merged (1 merge + 3 cycles, 54 game starts + 4…](#2026-11-24---union-invoker-v3-and-rubick-caches-merged-1-merge--3-cycles-54-game-starts--4-diagnostic-runs---promising-timid-and-wallachia-better-blast-a-little-worse)
  - [Why Invoker loses in the game: MoltenVK's activity log at first sight (4 game runs…](#2026-11-24---why-invoker-loses-in-the-game-moltenvks-activity-log-at-first-sight-4-game-runs-diagnostic---explained)
  - [Invoker v3 vs Rubick in the game at the user's settings (3 cycles, 54 game starts)…](#2026-11-24---invoker-v3-vs-rubick-in-the-game-at-the-users-settings-3-cycles-54-game-starts---rejected-as-the-default-rubick-equal-or-better-at-first-sight)
  - [Invoker rules v3: two relaxed pairing rules (2 app rebuilds + offline replay check)…](#2026-11-24---invoker-rules-v3-two-relaxed-pairing-rules-2-app-rebuilds--offline-replay-check---keep-for-stalls-rebuild-17-19x-longer)
  - [Invoker vs Rubick at the user's new settings, both built by the app (offline replay check…](#2026-11-24---invoker-vs-rubick-at-the-users-new-settings-both-built-by-the-app-offline-replay-check--1-game-cycle---invoker-ahead-offline-in-the-game-it-was-not-entry-above)
  - [Invoker in the app: spread passes without blob or database copies (1 rebuild, no game…](#2026-11-24---invoker-in-the-app-spread-passes-without-blob-or-database-copies-1-rebuild-no-game-run---keep)
  - [Invoker: answer keys at the user's new video settings, conventions learned again (4…](#2026-11-24---invoker-answer-keys-at-the-users-new-video-settings-conventions-learned-again-4-capture-runs---keep-conventions-v2)
  - [Rubick: the rebuild fills the game's library cache (2 rebuilds + 2 game starts) - KEEP](#2026-11-24---rubick-the-rebuild-fills-the-games-library-cache-2-rebuilds--2-game-starts---keep)
  - [Invoker in C++: one export file, incremental by CRC, derivation in fozsynth (no game run)…](#2026-11-24---invoker-in-c-one-export-file-incremental-by-crc-derivation-in-fozsynth-no-game-run---keep-same-set-as-the-prototype-not-the-app-default)
  - [Apple's Metal library cache is keyed by the length of the executable's path (1 game…](#2026-11-24---apples-metal-library-cache-is-keyed-by-the-length-of-the-executables-path-1-game-start---confirmed-the-file-names-length-counts-too-next-entry-above)
- **2026-11-23**
  - [Invoker (way D) v3: spread rebuild in the game (48 measured runs + 6 first starts) - NOT…](#2026-11-23---invoker-way-d-v3-spread-rebuild-in-the-game-48-measured-runs--6-first-starts---not-yet-close-to-set-version-3-on-blast-behind-elsewhere)
  - [Invoker (way D) v2: more rules from two fresh answer keys, 1.24M pipelines (48 measured…](#2026-11-23---invoker-way-d-v2-more-rules-from-two-fresh-answer-keys-124m-pipelines-48-measured-runs--6-first-starts---rejected-as-built-worse-than-v1-on-wallachia-worse-than-set-version-3-everywhere)
  - [Invoker (way D): full-state set from draw calls, skins, maps and particle renderers (44…](#2026-11-23---invoker-way-d-full-state-set-from-draw-calls-skins-maps-and-particle-renderers-44-game-starts---not-yet-better-than-route-2-worse-than-set-version-3)
- **2026-11-22**
  - [Oracle (route 2) with the full render state: what Metal needs, and why it does not fit…](#2026-11-22---oracle-route-2-with-the-full-render-state-what-metal-needs-and-why-it-does-not-fit-no-game-run---stopped)
  - [Oracle (route 2), full render state: the vertex slot question (no game run) - GO for mesh…](#2026-11-22---oracle-route-2-full-render-state-the-vertex-slot-question-no-game-run---go-for-mesh-shaders)
  - [Oracle (route 2) set built and measured: conversions covered, Metal pipeline states not…](#2026-11-22---oracle-route-2-set-built-and-measured-conversions-covered-metal-pipeline-states-not-8-game-runs---rejected-as-built)
  - [Oracle (route 2, no capture): what follows from the install alone (no game run) - IN…](#2026-11-22---oracle-route-2-no-capture-what-follows-from-the-install-alone-no-game-run---in-progress)
  - [Rubick (set version 3): Fix 2 measured: hero pixel shaders in every layout, one per…](#2026-11-22---rubick-set-version-3-fix-2-measured-hero-pixel-shaders-in-every-layout-one-per-moltenvk-key-30-game-runs---keep)
  - [Fix 2 counted: wider pixel-shader swaps (no game run) - verdict superseded: the…](#2026-11-22---fix-2-counted-wider-pixel-shader-swaps-no-game-run---verdict-superseded-the-deduplicated-hero-subset-was-built-and-measured-entry-above-measured-cost-2--15-min-not-the-7-min-estimated-here)
  - [Rubick (set version 2): Clones only into templates that pass the failure check (fix 1, 30…](#2026-11-22---rubick-set-version-2-clones-only-into-templates-that-pass-the-failure-check-fix-1-30-game-runs---keep)
  - [Wallachia's missing pipelines named (one capture-hook run) - predictor gap is pairing…](#2026-11-22---wallachias-missing-pipelines-named-one-capture-hook-run---predictor-gap-is-pairing-not-shaders)
  - [Wallachia diagnosis: first sight without timid, logged and unlogged (16 game runs)…](#2026-11-22---wallachia-diagnosis-first-sight-without-timid-logged-and-unlogged-16-game-runs---predicted-set-neutral-there-cause-found-in-part)
  - [Rubick (set version 1): Predicted set from the app's rebuild, measured in the game (43…](#2026-11-22---rubick-set-version-1-predicted-set-from-the-apps-rebuild-measured-in-the-game-43-game-runs---keep-for-timid-inconclusive-for-wallachia)
  - [Predicted shaders in the app's rebuild, end to end (no game run) - KEEP](#2026-11-22---predicted-shaders-in-the-apps-rebuild-end-to-end-no-game-run---keep)
  - [Dropping failing pipelines before the replay: one replay, no failures (no game run) - KEEP](#2026-11-22---dropping-failing-pipelines-before-the-replay-one-replay-no-failures-no-game-run---keep)
  - [Pipeline synthesis helper in the app (C++ port, no game run) - KEEP](#2026-11-22---pipeline-synthesis-helper-in-the-app-c-port-no-game-run---keep)
  - [Shader predictor in the app (Swift port of predictor v2, no game run) - KEEP](#2026-11-22---shader-predictor-in-the-app-swift-port-of-predictor-v2-no-game-run---keep)
  - [Reading the predictor's inputs inside the app's shader lister (no game run) - KEEP](#2026-11-22---reading-the-predictors-inputs-inside-the-apps-shader-lister-no-game-run---keep)
  - [First-start progress window with the whole predicted set (1 game run) - KEEP](#2026-11-22---first-start-progress-window-with-the-whole-predicted-set-1-game-run---keep)
  - [First-start progress window in a real start through Steam (3 game runs) - KEEP](#2026-11-22---first-start-progress-window-in-a-real-start-through-steam-3-game-runs---keep)
- **2026-11-21**
  - [Warm-up start: the stock game pays the one-time compile itself (6 game runs) - KEEP](#2026-11-21---warm-up-start-the-stock-game-pays-the-one-time-compile-itself-6-game-runs---keep)
  - [Tinker: The game's pre-warm fed the large synthesized database: no first-sight gain (2…](#2026-11-21---tinker-the-games-pre-warm-fed-the-large-synthesized-database-no-first-sight-gain-2-game-runs---reject)
  - [Larger ranked budget: top 2,000 predicted shaders (variant I, 3 game runs)](#2026-11-21---larger-ranked-budget-top-2000-predicted-shaders-variant-i-3-game-runs)
  - [Ranked blob on top of the whole synthesized Apple cache (variant H, 3 game runs)](#2026-11-21---ranked-blob-on-top-of-the-whole-synthesized-apple-cache-variant-h-3-game-runs)
  - [Ranking predicted shaders by likelihood: same budget, more of the gain (3 game runs)](#2026-11-21---ranking-predicted-shaders-by-likelihood-same-budget-more-of-the-gain-3-game-runs)
  - [Budgeting synthesized cache entries: which part pays off (9 game runs) - INCONCLUSIVE](#2026-11-21---budgeting-synthesized-cache-entries-which-part-pays-off-9-game-runs---inconclusive)
  - [First start after a rebuild: why it compiles every cache entry again (7 game runs)…](#2026-11-21---first-start-after-a-rebuild-why-it-compiles-every-cache-entry-again-7-game-runs---reject-priming)
  - [Synthesized cache without its failed pipelines: loads, and helps on first sight (3 runs)](#2026-11-21---synthesized-cache-without-its-failed-pipelines-loads-and-helps-on-first-sight-3-runs)
  - [Cosmetics by hand in Demo Hero mode: how much the template and the predictor cover (1…](#2026-11-21---cosmetics-by-hand-in-demo-hero-mode-how-much-the-template-and-the-predictor-cover-1-capture-run)
  - [Scripted arcana effects in Demo Hero mode: console Lua is not available (2 short runs)](#2026-11-21---scripted-arcana-effects-in-demo-hero-mode-console-lua-is-not-available-2-short-runs)
  - [Building the caches from predicted shaders and synthesized pipelines - REJECT as built (3…](#2026-11-21---building-the-caches-from-predicted-shaders-and-synthesized-pipelines---reject-as-built-3-runs-a-2-runs-b)
  - [Predicting the captured shaders from materials (no game run)](#2026-11-21---predicting-the-captured-shaders-from-materials-no-game-run)
  - [What the remaining warm hitches are, with both caches filled (6 runs)](#2026-11-21---what-the-remaining-warm-hitches-are-with-both-caches-filled-6-runs)
  - [State-only capture joined with the install's SPIR-V (no game run)](#2026-11-21---state-only-capture-joined-with-the-installs-spir-v-no-game-run)
  - [Research: can a capture be produced without opening the game? (no game run)](#2026-11-21---research-can-a-capture-be-produced-without-opening-the-game-no-game-run)
  - [Window rework after user feedback (no game run)](#2026-11-21---window-rework-after-user-feedback-no-game-run)
  - [First real start from the standalone app (user's own start, Steam online)](#2026-11-21---first-real-start-from-the-standalone-app-users-own-start-steam-online)
  - [Standalone start and install discovery (no game run)](#2026-11-21---standalone-start-and-install-discovery-no-game-run)
  - [Everything moved into the app (no game run)](#2026-11-21---everything-moved-into-the-app-no-game-run)
  - [Launcher app (Swift) and repo restructure checks](#2026-11-21---launcher-app-swift-and-repo-restructure-checks)
  - [Facts read from binaries and source (no experiment)](#2026-11-21---facts-read-from-binaries-and-source-no-experiment)
- **2026-11-20**
  - [Does a capture survive a Dota update? Checked with the game closed (6986 -> 6987)](#2026-11-20---does-a-capture-survive-a-dota-update-checked-with-the-game-closed-6986---6987)
  - [Wrapper started from Steam's Play button (user test)](#2026-11-20---wrapper-started-from-steams-play-button-user-test)
  - [Prefill visual check: BLACK SCREEN - REJECT `MVK_CONFIG_PREFILL_METAL_COMMAND_BUFFERS=1`](#2026-11-20---prefill-visual-check-black-screen---reject-mvk_config_prefill_metal_command_buffers1)
  - [Steam launch wrapper `scripts/dota-launch.sh` (2 runs through the wrapper)](#2026-11-20---steam-launch-wrapper-scriptsdota-launchsh-2-runs-through-the-wrapper)
  - [Tinker: The game's built-in Fossilize pre-warm works on macOS - KEEP (not the default)](#2026-11-20---tinker-the-games-built-in-fossilize-pre-warm-works-on-macos---keep-not-the-default)
  - [MoltenVK settings A/B on the wide-cache baseline (3 runs each)](#2026-11-20---moltenvk-settings-ab-on-the-wide-cache-baseline-3-runs-each)
  - [Small facts found on the way](#2026-11-20---small-facts-found-on-the-way)
  - [Rubick: Full offline rebuild from wide captures, both caches emptied first](#2026-11-20---rubick-full-offline-rebuild-from-wide-captures-both-caches-emptied-first)
  - [Rubick: Offline precompilation: decision gate PASSED (standalone process, Dota closed)](#2026-11-20---rubick-offline-precompilation-decision-gate-passed-standalone-process-dota-closed)
  - [Alchemist: Wider training and holdout re-test (3 runs per replay)](#2026-11-20---alchemist-wider-training-and-holdout-re-test-3-runs-per-replay)
  - [Alchemist: Training at low resolution (1 training run + 1 check run)](#2026-11-20---alchemist-training-at-low-resolution-1-training-run--1-check-run)
  - [Alchemist: Holdout test: cache trained on one replay, measured on two others](#2026-11-20---alchemist-holdout-test-cache-trained-on-one-replay-measured-on-two-others)
  - [Alchemist (merge hook): Self-trained pipeline cache via merge hook (A/B, 4 warm runs…](#2026-11-20---alchemist-merge-hook-self-trained-pipeline-cache-via-merge-hook-ab-4-warm-runs-each---keep)
  - [Filled pipeline cache vs stock cache (A/B, 3 warm runs each)](#2026-11-20---filled-pipeline-cache-vs-stock-cache-ab-3-warm-runs-each)
  - [Hitch attribution with MoltenVK activity logging (diagnostic, 1 run)](#2026-11-20---hitch-attribution-with-moltenvk-activity-logging-diagnostic-1-run)
  - [BASELINE: timedemo fight window, stock game, user settings (4 runs)](#2026-11-20---baseline-timedemo-fight-window-stock-game-user-settings-4-runs)
  - [Benchmark with Steam in Offline Mode: first run (not a baseline)](#2026-11-20---benchmark-with-steam-in-offline-mode-first-run-not-a-baseline)
  - [Benchmark harness smoke run without Steam (not a baseline)](#2026-11-20---benchmark-harness-smoke-run-without-steam-not-a-baseline)
  - [Metal batch: largest module of every shader file (331 modules)](#2026-11-20---metal-batch-largest-module-of-every-shader-file-331-modules)
  - [Metal pilot: extract -> translate -> compile -> load (4 shaders)](#2026-11-20---metal-pilot-extract---translate---compile---load-4-shaders)
- **Carried over and baseline**
  - [Carried over - shader warmup](#carried-over---shader-warmup)
  - [Carried over - alternative libVulkan / MoltenVK build](#carried-over---alternative-libvulkan--moltenvk-build)
  - [Baseline facts (read 2026-11-20)](#baseline-facts-read-2026-11-20)

<!-- contents: end -->

## 2026-12-03 - KosmicKrisp's shaders and its pass overlap on Dota 7004 (the Mesa cache's MSL texts, two shader switches, GPU traces; experiment driver, Steam in Offline Mode, -insecure, 3 rotated rounds) - NO GAIN: the shaders are not slower; the render-pass barriers serialize the passes, but without them the frame does not get faster

Hypothesis: KosmicKrisp's generated Metal shaders cost more GPU time than MoltenVK's (FINDINGS 2026-12-03, "KosmicKrisp's
GPU side...": open), or something the driver adds to them does.

Scenario / settings / build: as the entry below (Dota 7004, the owner's settings, the app's start path, warm caches,
launcher closed); experiment driver `build-bar-x86` with one more switch: `MESA_KK_DISABLE_WORKAROUNDS=21` leaves out
`msl_disable_triangle_merge` (test only, keyed into the Mesa cache like the driver's own workaround bits).

Results:
- The shaders (11,808 MSL texts read out of the app's Mesa cache, `shaders/fozdump.py`): fast math is the default;
  8% of the ALU lines are in `safe` or `relaxed` pragma blocks (comparisons, KK_WORKAROUND_14, and min/max/saturate
  that keep signed zeros). 5,996 of 6,042 fragment shaders read `[[barycentric_coord]]`: the driver's
  `msl_disable_triangle_merge` (Vulkan-Portability issue 54, every fragment shader that needs quad helpers) makes
  the colour output depend on it so that Metal does not merge triangles. Buffers and textures are read through the
  descriptor buffer (two dependent loads per descriptor). Of the active workarounds on this Mac (macOS 27, M4 Pro),
  13 only applies to robust, over-reading indexed draws.
- Two switches, one fill run each, then 3 rotated rounds (avg FPS / 1% low): shipped 71.96, 73.44 / 41.7, 41.2 (its
  first round recompiled after the fill runs, 62.7 with 47 hitches, not counted); triangle merging left on 73.68,
  73.70, 74.01 / 41.3, 42.1, 42.3; KK_WORKAROUND_14 off 73.29, 73.20, 72.76 / 40.2, 40.9, 40.7. Within the shipped
  driver's 73.5-74.1 of the entry below: no difference.
- GPU limiter counters cannot be read from the command line: Instruments' Metal GPU Counters instrument records only
  "RT Unit Active" without a template made in its window, Metal Performance Overview has none, and Xcode has no
  command-line replayer for a frame capture.
- The pass overlap (the GPU traces of the entry below and one more, `gpu/vtxlone.py`): a vertex interval that starts
  while the GPU is idle waits for everything before it. KosmicKrisp 60,196 of 68,947 per run (about 220 per frame),
  1.45 ms of vertex work per frame under no fragment work; MoltenVK 34,790 of 77,913, 0.50 ms. With no queue barrier
  in render encoders (`MESA_KK_BARRIER_NOVTX=3`, a bound, not correct) 32,486 of 82,615, 0.79 ms, and the GPU busy on
  any channel 12.17 ms per frame against 13.28 shipped and 12.36 on MoltenVK; fragment 11.20 ms. The traced frame
  stays as long (19.9 against 20.1 ms shipped; MoltenVK 17.8) and the GPU idles 7.7 ms per frame instead of 6.8. In
  the untraced series of the entry below the same switch gave +1% with the GPU still active 93.7-94.2%.

Meaning: the shaders are not where the gap is. Their fragment work takes the same GPU time as MoltenVK's, and neither
switch on them moves the frame rate. The render-pass barriers do serialize the passes (this corrects "not the barriers
this driver emits" in the entry below), but Metal 4's barriers name stages only, not resources, so a correct driver
cannot drop them the way MoltenVK's resource tracking on Metal 3 does. Even the incorrect bound that drops them all
brings the GPU's busy time to MoltenVK's and the frame rate up by only 1%. The rest of the gap is then outside the GPU
work: the main thread's extra game work and the present wait of the entries below.
Verdict: NO GAIN; nothing changed in the app or the driver. KosmicKrisp stays off by default. Closing the gap needs
both less serial GPU work (narrower barriers, which Metal 4 cannot express per resource) and the main thread's extra
time on KosmicKrisp, which is still unexplained.
Limits: one trace per variant, and the trace slows both drivers; 3 rounds per switch; GPU busy time and IOReport
activity measure different things (94% active against 12.17 of 19.9 ms busy in the trace).
Data: `.local/results/kosmickrisp/shaders/` (texts, `fozdump.py`), `bar/shader-series.sh`, `bar/shader-series.out`,
`gpu/bz.trace`, `gpu/vtxlone.py`, `gpu/bmst.sh`, `gpu/ck1.trace`, `gpu/ck2.trace`; runs `bench-bar-fill-*`, `bench-bar-sh-*`,
`bench-ab7004-mst-ck*`, `bench-bar-mst-bz-*`.

## 2026-12-03 - KosmicKrisp's GPU side on Dota 7004: render scale, GPU state, per-pass GPU time and barriers (experiment driver, Steam in Offline Mode, -insecure, interleaved rounds) - NO GAIN: KosmicKrisp is GPU-bound at these settings; barriers and memory placement are not why

Hypothesis: KosmicKrisp's remaining ~7% (FINDINGS 2026-12-03, entries below) is GPU time, and the driver's Metal 4
barriers or its memory placement make the GPU do the same work less in parallel than MoltenVK.

Scenario / settings / build: Dota 7004, the owner's settings (2560x1440, FSR, render scale 1.0, `r_low_latency` 1),
the app's start path (`game-launch`, text libraries, `-threads 8`, deferred recording on), warm caches, each driver
with its own Apple Metal folder; launcher closed. Experiment driver `build-bar-x86` = the app's driver tree plus
switches, one build and one Mesa cache per comparison (`.local/results/kosmickrisp/mesa-bar`, `bar/series.sh`).

Results (avg FPS / 1% low):
- Render scale (2 interleaved rounds, the installed driver): at 1.0 KosmicKrisp 71.0, 73.8 / 35.2, 40.4 against
  MoltenVK 78.5, 79.0 / 40.6, 45.0; at 0.5 KosmicKrisp 78.6, 78.7 / 47.5, 47.2 against 81.2, 81.1 / 46.3, 45.1. At
  half the 3D pixels the gap is 3% and KosmicKrisp's 1% low is the higher one.
- GPU performance state (IOReport residency, a test tool `gpufreq`, 10 s of the fight window, 2 runs each):
  KosmicKrisp active 95.0-96.6% (top state 94-96%), MoltenVK 89.3-89.6% (top state 77-82%, the rest idle or lower).
  KosmicKrisp keeps the GPU busy; MoltenVK leaves it slack.
- Per-pass GPU time (Instruments, GPU instrument only, one run each; the full Metal System Trace template asserts in
  Instruments' residency-set modeler on KosmicKrisp): per frame, fragment 11.67 against 11.66 ms, vertex 1.87
  against 1.75, compute 0.16 against 0.37; busy on any channel 13.28 against 12.36 ms: the same work, less of it
  overlapping (MoltenVK also runs fragment work of two passes at once, 3.9 ms per frame nested; KosmicKrisp 0.04).
  The window server's GPU work is under 0.1 ms per frame on both. Traced runs ran at 50-62 FPS.
- Barrier census (counts per run): the game's barriers are image barriers from colour output to all shader stages
  (76,498) and back (57,761), and transfer to and from shaders (27,553 and 26,195); none uses TOP_OF_PIPE or
  BOTTOM_OF_PIPE. The driver merges pending barriers into one stage cross product, and only compute dispatches clear
  its execution-chain state, so most barriers at render pass starts wait on all stages.
- Barrier switches, 3 rotated rounds each against the shipped behaviour (73.5-74.1): pending barriers kept as their
  pairs 73.6-74.1; plus the vertex stage freed for colour-output barriers 73.7-74.0; chain state cleared by draws
  73.6-74.3, with the pairs 73.4-73.8; the vertex stage never waits at a render pass start (not correct, a bound)
  73.8-74.0 against 73.5-74.2; no queue barrier in render encoders at all (a bound) 74.4, 74.8 against 73.6, 73.8;
  no barrier at all: VK_ERROR_DEVICE_LOST in the warm-up (the game stopped on its error box).
- Memory placement: a texture probe shows KosmicKrisp makes every texture in shared storage in placement heaps
  (16 KB sparse page size), MoltenVK in private storage. A Metal test (200 full-screen passes 2560x1440, noisy
  content) gives the same GPU time for private, shared, heap, shared heap with sparse pages and private heap:
  0.21 ms per pass RGBA16F, 0.11 RGBA8. A device-local-only memory type in the driver made the game's allocator
  fail (crash, then a fatal "out of video and system memory"); not pursued.

Meaning: at the owner's settings KosmicKrisp is limited by the GPU and MoltenVK almost is, so every extra GPU
millisecond shows; lower render scale removes the gap. The driver's barriers cost at most about 1% (all render-pass
queue barriers removed), storage mode and heaps nothing measurable. Why the same per-pass work overlaps less on the
GPU stays open (not the barriers this driver emits; corrected by the entry above: the render-pass barriers do serialize the passes; candidates: Metal 4 command buffer and encoder boundaries, how
the GPU schedules passes from separate commits). Not reached: the generated shaders at full load (Instruments'
shader profiler gave no samples from the command line).
Verdict: NO GAIN; nothing changed in the app or the driver. The switches stay in the experiment tree only.
Limits: one trace per driver; 2-3 rounds per comparison; the trace slows both drivers.
Data: `.local/results/kosmickrisp/ab7004/scale.out`, `gpufreq/`, `gpu/` (traces, `gpuint.py`, `other.py`),
`bar/` (series outputs, censuses), `texprobe/` (probe, `bw/bw.swift`); runs `bench-ab7004-sc-*`, `bench-bar-*`.

## 2026-12-03 - Where KosmicKrisp's game threads wait on Dota 7004, and the commands encoded on the driver's own thread (a timing shim, a wait probe and an experiment driver; Steam in Offline Mode, -insecure, 3 interleaved pairs per comparison) - NO GAIN ON THE AVERAGE: recording is not the gap; deferred recording steadies the worst frames
Question: where do KosmicKrisp's game threads lose the 0.8 ms per frame against MoltenVK on 7004 (entries below), and
does moving the driver's command encoding off them close it (the lead "recording on the driver's own threads" of the
entry below)?

Method: the app's start path (game-launch, the app's text libraries, `-threads 8`), Metal HUD off, the owner's
settings, the fight window, each run with its driver's Apple Metal folder, the launcher app closed. Three test-only
pieces, none in the app (`.local/results/kosmickrisp/timing/`, `async/`):
- A timing shim (`shim-timing.c`, the app's shim plus a 32-byte record per call of 14 Vulkan functions: acquire,
  present, submit, fence and semaphore waits, fence status, begin/end of command buffers; `KKT_MVK=1` forwards to
  Valve's MoltenVK, copied under another file name, because a fallback of the same leaf name resolves to the shim
  itself). Per frame over the last 1,300 presents; recording spans = begin to end of each command buffer per thread.
- A wait probe (`waitprobe.c`, interposed through game-launch's `STEAM_DYLD_INSERT_LIBRARIES`, because bash strips
  `DYLD_*`): the main thread's `sched_yield`, `pthread_yield_np`, `__libcpp_atomic_wait`, condition waits, each timed,
  with the call stack of every wait over 1 ms. Neither changes the frame rate (K 73.2-73.8, M 78.6-79.0, as in the
  entries below).
- An experiment driver (`build-async-x86`, the shipped tree plus `MESA_KK_ASYNC_SUBMIT=1`, 3 files): submissions and
  presents go to one driver thread per queue, which replays the deferred command buffers (the driver's existing
  `MESA_KK_DEFER_RECORD` path), commits and presents in order. The submitting thread only queues them. Wait-idle and
  swapchain creation and destruction wait for the thread; acquire keeps at most one present queued. The present's
  semaphores are waited by a submission queued ahead of it, and its `pNext` (present IDs, present fences, present
  modes) is copied. A first version dropped `pNext`: the game's `CSwapChainBase::QueuePresentAndWait()` looped
  "without a present event" 651 times, a GPU wait failed with `VK_ERROR_DEVICE_LOST` after 3 min, and the game hung
  on a black screen with its error box (the owner saw it after Command-Tab). Fixed; checked by a screenshot of
  the replay.

Results (K KosmicKrisp, M MoltenVK, D K with `MESA_KK_DEFER_RECORD=1`, A/S the experiment driver with/without
async, all 3 runs each unless said):
- **Recording costs KosmicKrisp twice MoltenVK's time on the game's threads.** Spans per frame, summed over threads:
  K 10.25-10.54 ms, M 4.66-4.79. Render thread K 2.40-2.51 against M 1.00-1.03; each of the 5 job workers about 1.5
  against 0.75; the main thread's one command buffer 0.21-0.23 against 0.016. KosmicKrisp's render thread also
  spends about 0.4 ms per frame in submit, end and begin of command buffers, and fence status.
  Its fence wait (for the GPU) is 1.79-1.85 against 2.72-2.85 ms: it has about 1 ms less slack.
- **Deferral moves it, and the frame does not change.** D: spans 4.03-4.36 ms per frame (below MoltenVK), main
  thread 0.023 ms, the work moved into submit on the render thread (5.74-5.76 ms per frame), its fence wait 1.05-1.11
  ms. D 73.40, 73.38, 73.67 FPS against K 73.59, 73.15, 73.19 (interleaved pairs). The engine profile (D against K and
  M) shows the cost shifting between phases. Client Rendering is 0.68 ms lower, below MoltenVK's. ClientSimulateTick
  is 0.92 ms higher, Client Physics +47% against MoltenVK. WaitForPresent stays +0.37 against MoltenVK. FrameTotal
  is 12.26 against 12.30 ms.
- **Where the main thread waits** (wait probe, K/M/D runs `bench-kkp-*`): waits in all 0.78-0.84 ms per frame on K,
  0.37-0.48 on M, 0.75-0.81 on D. Waits over 1 ms: 0.25 per frame on K (one frame in four), 0.05 on M. By call stack
  (strings in Valve's stripped `librendersystemvulkan.dylib`):
  1. `WaitOnPresent` (renderdevicebase.cpp, a timed condition wait at +0x12872): K 0.41 ms per frame (0.11 waits over
     1 ms), M 0.12 (0.045).
  2. `CThreadRWLock_FastRead::HaveWriteLock_BlockReadsNow` (+0x3a989, +0x311a0): the main thread waits for readers to
     leave a lock. K 0.21 ms per frame, M about 0.
  The rest of the gap (about 0.4 ms) is the main thread's own CPU work.
- **The driver thread** (A/S, one build, one Mesa cache, 1 uncounted cold run first):
  | Variant | avg FPS | 1% low | 0.1% low | worst frame, ms |
  |---|---|---|---|---|
  | A (async) | 71.76 / 72.81 / 73.37 | 36.20 / 41.01 / 40.40 | 30.13 / 31.43 / 34.56 | 33.19 / 31.82 / 28.94 |
  | S (shipped) | 72.99 / 73.29 / 73.54 | 33.72 / 37.57 / 36.50 | 16.23 / 29.08 / 25.42 | 61.61 / 34.38 / 39.34 |

  With A the render thread has MoltenVK's slack: fence wait 2.46-2.84 ms per frame. The main thread's waits
  stay as they were: 0.70-0.83 ms, 0.22-0.24 over 1 ms per frame, the same two call sites. Fence-status calls are the
  same on both drivers, 17-19 per frame.
- **Deferral steadies the frames, with or without the thread.** D against K: 1% low 40.48, 40.51, 38.85 against
  35.26, 37.04, 38.35; 0.1% low 35.75, 33.58, 30.93 against 18.40, 24.16, 27.88; worst frame 27.97, 29.78, 32.34
  against 54.36, 41.40, 35.87 ms. A against S shows the same (table). MoltenVK has 1% low 44.3-45.5 and worst frames
  25.8-28.7 ms (`bench-kkt-m*`, `bench-kkp-pm*`).

Meaning: KosmicKrisp's slower recording is real, but it is not what sets the frame. Removing it from every game
thread leaves the average where it was, because the main thread's `WaitOnPresent` and its own longer work do not
depend on the render thread's load. What `WaitOnPresent` waits for is not identified. It is not the render thread's
work, and the fence-status polling is the same on both drivers; the GPU finishing the frame later is the open
candidate (22% more GPU time per frame was measured on 2026-11-29). Deferred recording is the one change here that
the frames feel: in all 6 pairs a lower worst frame (by 7-48%) and a higher 1% and 0.1% low. It is already in
the shipped driver behind `MESA_KK_DEFER_RECORD=1`.
Verdict: NO GAIN ON THE AVERAGE from the driver thread (not kept; the experiment driver stays in `.local/`).
Deferred recording: a CANDIDATE for KosmicKrisp's start path (lower worst frames and higher lows in 6 of 6 pairs, average
unchanged). Owner's decision the same day: KEPT, set by the app's shim (`shim.c`). Checked in the installed app: through
its launch-option start (`Dota2Launcher --quiet <game>/dota.sh`, Steam's overlay library in the game, `bench-dr-app-*`)
73.53 FPS, 1% low 39.50, 0.1% low 33.46, worst frame 29.89 ms (the owner's Metal HUD on); the overlay opens on
Shift+Tab over the replay (`bench-dr-app-key-*`; its frames of 170-280 ms at ticks 97609-97668 are the overlay opening
inside the window); a sample shows the draws encoded inside `vkQueueSubmit` (`vk_cmd_queue_execute`). Started by Steam
itself in Offline Mode to the main menu: KosmicKrisp, Direct present, Game Mode on, the picture correct, the deferred
replay in the sample; `video.txt` and MoltenVK's `shaders.cache.blob` unchanged after the quit. The KosmicKrisp cache's
key (driver, macOS, list) does not include the shim, so it stays valid.
Closing the average gap needs the GPU side (per-pass GPU times, generated shaders) or what the game's present wait
waits for.
Limits: one window, the owner's settings, 3 runs per cell; the async thread's lag is not measured; the wait probe
sees only the main thread; the engine's present wait is named from strings, not traced to the event it waits on.
Data: runs `bench-kkt-*`, `bench-kkp-*`, `bench-kka-*`; `.local/results/kosmickrisp/timing/` (shim-timing.c,
waitprobe.c, summary.py, spans.py, waits.py, stacks.py, series.sh, defer.sh, probe.sh) and `async/` (series.sh,
the build `build-async-x86` from `mesa-async`).

## 2026-12-03 - Where KosmicKrisp's 0.76 ms goes on Dota 7004, and r_low_latency 0 against it (the engine's profile of the series before; Steam in Offline Mode, -insecure, 3 rotated rounds of 4) - NO DIFFERENCE: r_low_latency changes neither driver nor the present wait
Question: why is KosmicKrisp slower on 7004, and does the owner's `r_low_latency` 1 make its main thread wait for the GPU?
The engine's own profile (`timedemo_profile.csv`, `experiments/profile-summary.py`, whole playback) of the series
"...with and without the app's text libraries" (4 + 4 runs with them): FrameTotal 12.30 against 11.55 ms (+0.76,
+6.6%). Present_RenderDevice 0.76 against 0.25 ms (+0.51), of it WaitForPresent 0.42 against 0.12 (+0.30); the game's own
work longer: Client Simulation +0.33 (ClientSimulateFrame +0.24, HUD +0.17), PanoramaUI +0.22; WaitForRendering -0.19.
The same driver binary (`build-hud-x86`, variant 0) on build 6999 (entry "The Metal HUD on KosmicKrisp...") against 7004:
FrameTotal 12.15 against 12.34 ms (+0.19, +1.5%), Present_RenderDevice 0.79 both: most of the gap was there on 6999.
The game's longer own work matches entry "The rest of KosmicKrisp's gap" (2026-11-30: UI work moves from the job workers
to the main thread; KosmicKrisp records its commands on the game's render threads, MoltenVK on its own).
Method (the test): `r_low_latency` 0 written into the owner's `video.txt` (a copy taken first, put back at the end,
byte-identical afterwards; each run's `usercfg-before/video.txt` shows its value), KosmicKrisp and MoltenVK through the
app's start path (text libraries, `-threads 8`, HUD off, each driver's Apple Metal folder), 3 rounds of the four, rotated
(`ab7004/lowlat.sh`). The owner's `video.txt` now has render scale 1.0 (`mat_viewportscale` 1; 0.80 in the earlier
entries), FSR mode 2, 2560x1440.

| Start | avg FPS | 1% low | worst frame (ms) |
|---|---|---|---|
| KosmicKrisp, `r_low_latency` 0 | 73.89, 73.64, 73.37 | 37.6, 36.7, 35.3 | 33.2, 44.8, 56.0 |
| KosmicKrisp, `r_low_latency` 1 | 73.32, 72.77, 73.78 | 34.9, 36.8, 41.0 | 48.2, 40.8, 28.0 |
| MoltenVK, `r_low_latency` 0 | 78.62, 78.34, 78.40 | 44.8, 45.1, 44.4 | 27.1, 27.5, 27.0 |
| MoltenVK, `r_low_latency` 1 | 78.48, 78.26, 78.57 | 44.9, 44.1, 45.1 | 26.5, 27.0, 27.3 |

- Overlapping everywhere. KosmicKrisp's profile: FrameTotal 12.30 against 12.32 ms, WaitForPresent 0.38 (0.32-0.43)
  against 0.42 (0.38-0.45): the present wait is not the low-latency throttle. Same as 2026-11-29 (before the direct present).
- Left (not measured): what the present step waits for on KosmicKrisp (a drawable at acquire while earlier frames are
  still on their way to the screen: the pace log of the entry "KosmicKrisp's present path..." shows 13-18 ms from the
  present call to the screen; MoltenVK's is not known), and the commands recorded on the game's own threads.
Verdict: NO DIFFERENCE. No setting closes the gap; what is left is driver work (where the present step waits; recording
the commands on the driver's own threads as MoltenVK does; faster generated shaders, 22% more GPU time per frame on
2026-11-29).
Revert: nothing changed (`video.txt` put back).
Data: `.local/results/bench-ll7004-*`, `.local/results/kosmickrisp/ab7004/lowlat.out`.

## 2026-12-03 - KosmicKrisp's gap on Dota 7004 with and without the app's text libraries (Steam in Offline Mode, -insecure, 1 warm-up and 4 rotated rounds of 4) - NOT THE CAUSE: the gap is the same without them; they raise both drivers' 1% low by about 2 FPS
Question: the start has had the app's text libraries since 2026-12-01, after the last series where KosmicKrisp was close
to MoltenVK (entry "KosmicKrisp's drop on Dota 7004..." below). Do they widen KosmicKrisp's gap?
Method: KosmicKrisp (k, installed driver, the app's run folder and cache) and MoltenVK (m, the app's caches), each with
the app's text libraries (t) and with the game's own (g), through `game-launch` (`ab7004/launcher.sh`: shim folder and
library folder or `-`), `-threads 8`, HUD off, each run with its driver's Apple Metal folder in place; one warm-up (kt),
then 4 rounds of the four, the order rotated (`ab7004/textlibs.sh`). Checks: the rebuilt Pango's session count in
`fonts-seen.txt` went 71 -> 80 (the 9 t runs), the shim loaded in the 9 k runs only.

| Start | avg FPS | 1% low | worst frame (ms) | hitches |
|---|---|---|---|---|
| KosmicKrisp, text libraries | 73.23, 73.24, 73.51, 73.67 (mean 73.41) | 36.0, 35.8, 38.6, 34.5 | 53.0, 52.8, 34.2, 50.7 | 3, 3, 2, 5 |
| KosmicKrisp, the game's own | 73.38, 73.25, 73.42, 73.63 (mean 73.42) | 33.3, 33.8, 36.5, 35.3 | 51.5, 46.5, 42.8, 37.4 | 8, 8, 4, 8 |
| MoltenVK, text libraries | 78.70, 78.85, 78.66, 78.87 (mean 78.77) | 44.8, 45.3, 44.5, 45.2 | 26.5, 25.8, 28.8, 27.0 | 2, 3, 3, 2 |
| MoltenVK, the game's own | 78.82, 78.90, 78.55, 78.09 (mean 78.59) | 42.7, 42.6, 42.8, 42.5 | 27.0, 27.2, 26.8, 28.7 | 4, 4, 3, 3 |

- KosmicKrisp is 5.2-5.4 FPS (6.8-7.0%) behind with and without the text libraries: they are not the cause.
- The text libraries leave both averages alone and raise the 1% low: MoltenVK 42.5-42.8 -> 44.5-45.3 (no overlap),
  KosmicKrisp 33.3-36.5 -> 34.5-38.6 (overlapping); KosmicKrisp without them has more hitches (4-8 against 2-5).
- With the driver changes ruled out (entry below) and this, what is left between 2026-11-30 (76.2-76.5 against 79.2-79.7,
  build 6998) and now is the game (6999, 7004), which cannot be run at an older build. MoltenVK lost little (now 78.6-78.9).
Verdict: NOT THE CAUSE. KosmicKrisp's gap on 7004 is the game's change; KosmicKrisp stays off by default. The text
libraries' lows gain holds on MoltenVK on this build.
Revert: nothing changed.
Data: `.local/results/bench-tl7004-*`, `.local/results/kosmickrisp/ab7004/textlibs.out`.

## 2026-12-03 - KosmicKrisp's drop on Dota 7004: yesterday's driver, the swizzle fix and today's driver side by side (Steam in Offline Mode, -insecure, 1 warm-up and 4 rotated rounds of 3) - NO DIFFERENCE: the drop does not come from the driver changes of 2026-12-02
Question: KosmicKrisp lost about 3 FPS of average and 5-8 FPS of 1% low against MoltenVK since 2026-11-30 (entry
"KosmicKrisp against MoltenVK on Dota build 7004..." below). Did the driver changes of 2026-12-02 (patch 0019's present
from a listener, patch 0021's swizzle fix) do it, or the game?
Method: three builds of the same Mesa commit and patches, all on build 7004 through `game-launch` with the app's text
libraries and `-threads 8`, HUD off, KosmicKrisp's Apple Metal folder in place: O `build-hud-x86` with
`MESA_KK_HUDTRY=0` (patches 0001-0020 with 0019's GPU-wait present: the source of the driver the app shipped until the
HUD fix, `3d777ca1` signed; that binary no longer exists), P `build-pace-x86` with `MESA_KK_PACETRY=G` (the same plus
0021), K the installed driver (listener present plus 0021) on the app's run folder and cache. O and P on their own Mesa
caches (O's refilled by one warm-up run). 4 rounds of the three, the order rotated (`ab7004/drivers.sh`); each run's
shim log shows its driver.

| Driver | avg FPS | 1% low | worst frame (ms) | hitches |
|---|---|---|---|---|
| O (2026-12-02 source) | 73.65, 73.46, 72.99, 73.30 (mean 73.35) | 35.8, 36.3, 35.1, 37.3 | 45.5, 47.4, 53.5, 44.0 | 5, 3, 3, 2 |
| P (O + 0021) | 73.34, 74.05, 73.70, 73.36 (mean 73.61) | 37.3, 38.9, 39.1, 38.2 | 37.6, 31.2, 27.7, 36.5 | 4, 3, 4, 3 |
| K (installed) | 73.50, 73.75, 73.76, 73.57 (mean 73.65) | 35.5, 37.3, 36.4, 38.4 | 51.1, 44.7, 29.3, 30.5 | 3, 2, 9, 3 |

- The averages are the same (73.0-74.1 for all three), all about 5 FPS under MoltenVK's 78.7-79.0 of the series before.
  Yesterday's driver is as slow on 7004 as today's: the drop is not from patch 0019's new present or patch 0021.
- P's 1% low was above O's in each of the 4 rounds (37.3-39.1 against 35.1-37.3) and its worst frames shorter; K overlaps
  both. Small, 4 runs; not a claim that 0021 helps.
- On build 6999 (entry "The Metal HUD on KosmicKrisp...", 2026-12-02) the same path gave 74.0-74.8 FPS. Between the
  2026-11-30 numbers (76.2-76.5, build 6998) and now, the game changed twice (6998 -> 6999 -> 7004) and the start gained
  the text libraries (2026-12-01; MoltenVK's runs here have them too). Which of these widened the gap is not measured.
Verdict: NO DIFFERENCE between the drivers. KosmicKrisp's drop on 7004 comes from outside the driver changes of
2026-12-02; it stays off by default.
Open: the text libraries (done: entry above, not the cause); older game builds cannot be run.
Revert: nothing changed.
Data: `.local/results/bench-drv7004-*`, `.local/results/kosmickrisp/ab7004/drivers.out`.

## 2026-12-03 - KosmicKrisp against MoltenVK on Dota build 7004 through the app's start path (Steam in Offline Mode, -insecure, 1 warm-up and 4 interleaved pairs) - WORSE: about 7% slower, 1% low 33-38 against 41-45 FPS
Question: after the owner's stutters on KosmicKrisp (entry "KosmicKrisp's present path..." above: not the present
path), how do the two drivers compare on build 7004 as the app starts the game?
Method: `experiments/bench.sh` through `game-launch` with the app's text libraries and `-threads 8`, HUD off, the
owner's settings; k: the installed driver (`aca6cb59...`, patches 0001-0021) with the app's run folder and its Mesa cache
(529 MB, built 2026-12-03 for this list); m: MoltenVK with the app's caches (first tier). Before each run that driver's
Apple Metal folder put in place (`--metal kk|mvk`), the launcher closed. One warm-up run each, then 4 pairs, the order
alternating (`.local/results/kosmickrisp/ab7004/series.sh`). The shim's log shows it loaded in the 5 k runs only.

| Run | KosmicKrisp avg / 1% low / worst | MoltenVK avg / 1% low / worst |
|---|---|---|
| warm-up | 73.65 / 38.5 / 35.2 ms | 78.61 / 33.7 / 78.6 ms |
| pair 1 | 73.43 / 36.0 / 46.5 ms | 79.00 / 41.4 / 37.8 ms |
| pair 2 | 73.40 / 34.7 / 48.2 ms | 78.71 / 44.7 / 26.8 ms |
| pair 3 | 73.49 / 38.0 / 31.8 ms | 78.82 / 45.0 / 26.0 ms |
| pair 4 | 73.68 / 33.3 / 62.8 ms | 78.85 / 42.8 / 29.6 ms |

- In the pairs: average 73.4-73.7 against 78.7-79.0 FPS (KosmicKrisp 6.7% lower), 1% low 33.3-38.0 against 41.4-45.0 (no
  overlap, every pair), worst frame 31.8-62.8 against 26.0-37.8 ms, hitches 4-6 against 2-4.
- On 2026-11-30 (entry "The Steam overlay on KosmicKrisp", "In the product": the app's launch path, 3 pairs) it was
  76.15-76.53 against 79.24-79.66 FPS, 1% low 41.6-43.7 against 41.0-42.1, worst frame 27.5-28.2 against 27.8-29.6 ms.
  MoltenVK's average is where it was; KosmicKrisp lost about 3 FPS of average and 5-8 FPS of 1% low since. Which change did it (Dota 6998 -> 7004, or the driver's patches 0019's HUD fix and 0021) is not
  measured; the present path is ruled out (entry above).
Verdict: WORSE. KosmicKrisp stays an experimental opt-in, off by default; on this build MoltenVK is smoother and faster.
Open: the old driver on build 7004 would tell driver from game (done: entry above, no difference).
Revert: nothing changed.
Data: `.local/results/bench-ab7004-*`, `.local/results/kosmickrisp/ab7004/series.out`.

## 2026-12-03 - KosmicKrisp's present path and the Metal HUD timed frame by frame (experiment driver, Steam in Offline Mode, -insecure, 1 warm-up and 18 interleaved timedemo runs) - REJECTED: the present path is not the cause of the stutters; the HUD costs about 1 FPS
Question: the owner saw stutters on KosmicKrisp after the 7004 update and the new driver (patch 0019's HUD fix, 0021),
perhaps only with the Metal HUD on; the HUD now says "Metal" where it said "Metal 4". Hypothesis: patch 0019 presents
each frame from an `MTLSharedEventListener` on Metal's default dispatch queue, a thread that may wake late under the
game's load, so frames reach the screen late; the timedemo measures the game's frames, not when they are shown.
Method: one experiment driver (`.local/results/kosmickrisp/build-pace-x86`: an APFS clone of the shipped tree, Mesa
`674c54fd` + patches 0001-0021, plus `MESA_KK_PACETRY` and `MESA_KK_PACELOG` in `wsi_common_metal_layer.m`):
L the shipped listener, U the listener on a user-interactive serial queue, G the GPU wait in the present command
buffer (0019 before 2026-12-02); per frame the driver logs its present call, when the present command buffer was
committed, and the drawable's `presentedTime` (0: dropped). Started as the app starts the game (`game-launch`, the text
libraries, `-threads 8`), KosmicKrisp's Apple Metal folder in place, its own Mesa cache filled by one cold warm-up run,
then 3 rounds of the six (L/U/G, HUD on/off), the order rotated (`pace/series.sh`). The driver's log matched to the
fight window by frame order (frame-time correlation 0.99 in every warm run; by time the swap and the present call are up
to 25 ms apart: the render thread presents after the main thread's swap). Build 7004, the owner's settings.

| Variant | avg FPS (3 runs) | 1% low | hitches | dropped | shown interval p99 (ms) | shown intervals over 2x median |
|---|---|---|---|---|---|---|
| L, HUD off | 73.37 (73.0-73.7) | 37.3 | 5 3 5 | 1 0 0 | 22.8-23.6 | 4 5 4 |
| L, HUD on | 72.27 (71.9-72.6) | 36.0 | 3 3 4 | 1 1 1 | 23.2-23.5 | 3 3 3 |
| U, HUD off | 73.41 (73.1-73.6) | 37.6 | 2 2 7 | 2 1 0 | 20.9-23.1 | 8 3 9 |
| U, HUD on | 72.55 (72.4-72.8) | 36.0 | 5 3 3 | 0 1 1 | 25.5-27.8 | 9 11 10 |
| G, HUD off | 73.77 (73.8-73.8) | 38.8 | 4 3 4 | 1 1 0 | 20.9-25.8 | 8 7 9 |
| G, HUD on | 72.6-72.8 in runs 2-3 | 37.3 in runs 2-3 | 76 4 4 | 15 0 1 | 361.6 23.7 27.8 | 65 6 10 |

- The listener waits about 9.5-9.8 ms (median) after the present call, 36-41 ms at p99 (the GPU finishing the frame);
  the time from the call to the screen is the same in all variants (median 13.3-18.0 ms, p99 41.7-53.5 ms). No variant
  shows frames later or drops more; the shipped L has the fewest long intervals. The listener's queue is not the cause.
- The HUD costs about 1 FPS (1.2-1.5%) and 1-2 FPS of the 1% low in every variant.
- Run Gh1, the first run with the HUD on after the warm-up, stalled: 33.1 FPS, 76 hitches of up to 850 ms in the first
  two thirds of the window, 15 frames dropped; the engine's profile puts it on the render side (WaitForRendering up to
  1.4 s, Present_RenderDevice 853 ms). Not seen again in 8 more HUD runs; unexplained (a first-run effect, or another
  session reading code on the Mac at the time; not checked).
- The HUD's "Metal" label was not looked at in this series (no screenshots); the shim's log shows KosmicKrisp in the
  owner's own start of 12:20.
- Not comparable with earlier KosmicKrisp numbers (76 FPS on 6998): another Dota build; MoltenVK not run on 7004.
Verdict: REJECTED. The shipped present path stays. Open: the owner's stutters (a first start on a new driver and
Dota build, like Gh1, is the remaining suspect) and KosmicKrisp against MoltenVK on build 7004.
Revert: nothing to revert (experiment driver only; `pace/` removable).
Data: `.local/results/kosmickrisp/pace/` (`series.out`, `pace-all.tsv`, `logs/`), `bench-pace-*` in `.local/results/`.

## 2026-12-03 - Third real Dota update (6999 -> 7004): the app's checks after it (launcher.log, the text libraries' gate, no game run) - WORKS: full shader rebuild 6 min, KosmicKrisp cache 6 min, the text libraries pass the gate again
What changed: the build hint 6999 -> 7004, the content folders and the renderer's digest. The update check (automatic
building off; Rebuild shaders pressed) called it a full rebuild: 328,118 new pipelines of the new first tier's 351,929
(93.2%, over the 20% threshold). The rebuild: first tier replay 351,904 pipelines, 0 failed, 0 shader libraries failed;
189 spread passes (149 v passes cut after 8 empty ones) in 161 s; 367 s in all. Staleness: learned 6988, renderer
changed, 0 new families or materials.
- KosmicKrisp: the cache was out of date (its key has the installed list), built after the shader work: 343 s of replay,
  408 s with the derivation. Mesa's folder grew from 290 to 529 MB: an out-of-date cache is kept for its hits, so the old
  entries stay. The window showed "351,928 of about 351,929, 99%" for the whole replay: the count and percent read the
  folder's size against a whole cache, and the kept cache was already that size. Fixed: the build keeps the folder's size
  at its start (`work/mesa-base.txt`) and counts the growth since then (`kosmicKrispReplayOwn`, tested); the new bar is
  not yet seen in a build.
- Text libraries: the row said "Dota 2's text libraries changed (libpanorama_text_pango.dylib)". Only that file (Valve's
  UI text layer, which calls Pango; not one we replace) changed; the other nine are byte-identical. Its 102 Pango,
  FreeType and Fontconfig imports are all exported by our libraries. The gate (`src/textlibs/verify.sh`, read-only, 16 s)
  passed: 16 font pairs, 117 of 117 Pango cases, 1,148 of 1,148 glyph sets identical, pre-warm checks identical; the same
  library set (`c278d853be994838`, already in `verified.txt`). `src/textlibs/known.txt` takes the new digest.
Verdict: WORKS. Not checked: a game run on build 7004 with either experimental option.
Revert: `git checkout src/textlibs/known.txt` (the row is then off on build 7004).

## 2026-12-02 - The Metal HUD on KosmicKrisp: the present waited on the GPU in an otherwise empty command buffer (Steam in Offline Mode, -insecure, 4 menu starts with screenshots, 4 interleaved timedemo pairs) - FIXED in patch 0019, no speed loss, the Steam overlay kept
Question: why does Apple's Metal HUD (the owner's launch setting) blink on KosmicKrisp with the app's present path
(`direct`, patch 0019; entry "Heroes partly not drawn..." below), and can it be fixed without losing Steam's overlay?
Method: one experiment build of the app's driver tree (`.local/results/kosmickrisp/build-hud-x86/`) with the present
chosen by a test-only variable, started as the app starts the game (`game-launch`, the text libraries,
`-novid -threads 8 -prewarm_panorama -console -insecure`, `MTL_HUD_ENABLED=1`) with Steam's overlay library and its
log, Steam in Offline Mode; per start 10 full-screen screenshots at the main menu 0.7 s apart, then Shift+Tab posted to
the game and a screenshot with the overlay open (`hud/hud-run.sh`). The HUD counted by its bright text pixels in its
panel (0 or 556; 561 with the overlay open). Speed: `bench.sh` with the app's KosmicKrisp start, HUD off, one warm-up,
then 4 interleaved pairs (`hud/series.sh`).

| Present after the Metal 4 queue | HUD in 10 shots | Overlay opens | HUD with the overlay open |
|---|---|---|---|
| 0: one Metal 3 command buffer: wait on an event, `presentDrawable:` (patch 0019 until now) | 0 | yes | yes |
| 1: the wait in its own command buffer, the present in a second | 2 | yes | yes |
| 2: a shared event; when the CPU sees it, a command buffer with only `presentDrawable:` | 10 | yes | yes |

- The baseline's clue: the HUD was in no shot, but in every shot with the overlay open. The HUD seems to draw only into
  a presenting command buffer that already holds drawing; ours held only the GPU wait, and the overlay's drawing filled
  it. Variant 2 has no GPU wait: the Metal 4 queue signals a shared event, a listener on the CPU commits the present.
- Speed (timedemo, average / 1% low FPS): variant 2 73.68, 74.75, 74.36, 74.23 (mean 74.26) / 35.8, 40.9, 40.4, 40.5;
  variant 0 74.28, 74.00, 73.97, 74.14 (mean 74.10) / 39.8, 39.6, 39.9, 41.4. The same; variant 2's first run had 9
  hitches against 1-3 in the others (one run, not repeated in the fourth pair, which was taken to check it).
- The variant was not checked against Metal 4's own frame signal (`signalDrawable:`): about 3 FPS slower before
  (FINDINGS 2026-11-30, "The Steam overlay on KosmicKrisp").
- The shipped code (patch 0019 regenerated, no switch; a clean build of the patched tree with 0020 on top): HUD in 12 of
  12 shots, the overlay opens with the HUD over it (`hud/ship-*.png`), one start.
Verdict: FIXED. Patch 0019 presents through a listener on a shared event instead of a GPU wait. A new driver means the
KosmicKrisp cache is built again (its key has the driver's digest).
Revert: patch 0019 from git (`git checkout patches/kosmickrisp/0019-metal-wsi-present.patch`), `make kosmickrisp`.
Data: `.local/results/kosmickrisp/hud/` (shots, `series.out`, `bench-hud-*` in `.local/results/`).

## 2026-12-02 - The missing heroes on KosmicKrisp traced: an out-of-range alpha swizzle on the game's BC1 views (debug driver build, Steam in Offline Mode, -insecure, 10 menu starts, 3 interleaved timedemo pairs) - FIXED in the driver (patch 0021), no speed loss
Question: why does KosmicKrisp leave out Drow Ranger's face, body and legs and almost all of Broodmother in the main
menu background ("Trove of Terror"; entry below), and can the driver be fixed?
Method: a debug build of the app's driver tree (Mesa `674c54fd` + the 20 patches, `.local/results/kosmickrisp/arcana/
mesa-cap/`, every edit marked `ARCANA-*`) started as the app starts the game (`game-launch`, the text libraries,
`-novid -threads 8 -prewarm_panorama -console -insecure`), Steam in Offline Mode, the owner's settings; switches read
from files once per presented frame, so one start tries several variants at the main menu; full-screen screenshots
(`menu-dbg.sh`). The debug build can write a two-frame log of every draw with its shaders' MSL, skip draws by shader,
override state, rewrite a shader's MSL before compiling, and log every distinct image view.
Results:
- Not the state: culling off, depth test and write off, vertex fetch clamps off, occlusion results forced to pass:
  the heroes stay missing in each. The menu frame uses no occlusion query. No pipeline fails to compile.
- The fragment shaders of the missing parts alpha-test (`discard_fragment()` when albedo alpha x a ramp x the
  instance tint's alpha is under a threshold). With `discard_fragment()` taken out of every MSL text at compile
  (`KK_DBG_NODISCARD=1`), Drow and Broodmother are drawn whole (`nodisc-t0.png`). An MSL rewrite that paints the
  albedo's alpha shows 0 on exactly the missing parts (`vis1-t0.png`, `vis2-t0.png`); ramp and tint are 1.
- The image view log (`views.txt`, 30 distinct views in the menu): the game creates its BC1 views (formats 131
  `BC1_RGB_UNORM` and 132 `BC1_RGB_SRGB`, no alpha in the format) with the component mapping R, G, B, `0x7FFFFFFF`
  (`VK_COMPONENT_SWIZZLE_MAX_ENUM`, not a valid value; every other view has valid values). Mesa's runtime keeps it
  (it maps only `IDENTITY`), and KosmicKrisp's `vk_swizzle_to_pipe` reaches `UNREACHABLE` for it, which a release
  build does not check: the composed Metal swizzle came out R, G, B, R, so alpha was read from red instead of the
  format's constant 1 (Metal `BC1_RGBA` with an RGB1 swizzle). Dark texels became transparent and failed the alpha
  test. MoltenVK draws these views whole.
- Fix (ours, `.local/results/kosmickrisp/arcana/0021-swizzle-out-of-range-identity.patch`, one file,
  `kk_image_view.c`): a value outside the valid ones is read as identity for its component. With it, Drow and
  Broodmother are drawn whole and opaque as on MoltenVK (`fix1-t0.png`, debug build with the fix; `kkfix-*.png`, the
  clean build).
- Speed: the clean build with only patch 0021 (`build-fix/`) against the app's installed driver `3d777ca1`, each with
  its own empty Mesa cache (Mesa keys it by the driver build) and one warm-up run, then 3 interleaved warm pairs
  (`bench.sh` through `kk-launcher.sh`, `game-launch` with a run folder in `.local/`; replay 9036234584, window
  97250-98150, `-threads 8`; Steam spinning at 100% of a core throughout, both variants alike): before 74.01 / 74.02 /
  73.83 FPS (mean 73.95), after 74.43 / 74.49 / 74.42 (74.45); 1% low 33.21 / 41.18 / 40.47 against 41.55 / 36.65 /
  40.09; 0.1% low 21.48 / 33.66 / 34.39 against 33.24 / 25.41 / 32.79; worst frame 46.56 / 29.71 / 29.08 against
  30.08 / 39.36 / 30.50 ms; hitches 5 / 2 / 2 against 1 / 6 / 2 (`sw-old-*`, `sw-fix-*`, 23:33-23:38). The 0.5 FPS
  is in 3 of 3 pairs but within what two builds of one tree differ by; no loss either way. The runs are below the
  2026-11-30 KosmicKrisp numbers (76-77) because their Mesa caches hold only what one run filled.
- Not checked: whether game scenes outside the menu sample BC1 views alpha-tested (the fight screenshots of
  2026-11-30 looked like MoltenVK's); the fix covers every view either way.
Change (and how to revert): none in the repository, the app or the install. MoltenVK's `shaders.cache.blob` in the
install is unchanged (SHA-256 equal to `caches/blob.sha` after the series); the game's index `shaders.cache` grew, as
on every start. The Metal cache folder stayed KosmicKrisp's for the next session's runs, which put it back (`--metal mvk`).
Shipped the same day (owner's yes): `patches/kosmickrisp/0021-swizzle-out-of-range-identity.patch`, built with the
HUD fix (entry above) by `make kosmickrisp`; the new driver digest makes the KosmicKrisp cache due again (one rebuild).
Revert: remove the patch, `make kosmickrisp`.
Verdict: FIXED in the driver (a KosmicKrisp bug met by an invalid value from the game), no speed loss. Upstream Mesa
could take the same change.

## 2026-12-02 - Heroes partly not drawn on KosmicKrisp in the main menu background (Steam in Offline Mode, -insecure, 6 menu starts with screenshots) - FOUND: a KosmicKrisp fault, not ours; cause open
Question: the owner saw arcana heroes drawn wrong on KosmicKrisp after a start through Steam (main menu, "Trove of
Terror" background). Is it the app's driver build, its cache, or KosmicKrisp?
Method: the game started as Steam's launch option starts it (the app's `game-launch` with the app's run folder, the
text libraries, the owner's launch settings `-novid -threads 8 -prewarm_panorama -console`, plus `-insecure`), Steam in
Offline Mode, the owner's video settings (2560x1440, FSR); 3-5 full-screen screenshots 45-110 s after the start, at
the main menu; then quit. Each variant one start. Script: `.local/results/kosmickrisp/arcana/menu-kk.sh` (`menu.sh`
for MoltenVK through the app), screenshots and run folders next to it.
- MoltenVK (the app's start, KosmicKrisp's cache read as out of date, below): Broodmother, Drow Ranger (arcana set) and
  Tidehunter whole and opaque.
- KosmicKrisp, the app's driver `3d777ca1` with its cache: Tidehunter, the ice blades, webs, Drow's hat, collar and
  parts of her cape drawn; Drow's face, body and legs and almost all of Broodmother missing (a faint outline). As in
  the owner's screenshot.
- The same with an empty Mesa cache (3 MB written): the same. Not the cache, nor patches 0012 and 0020.
- steamac's full tree (all 98 patches, `steamac-prefix`, empty cache): the same. Not a patch we left out.
- `+r_morphing_enabled 0`: the same. `+r_skinning_enabled 0` (applied: the models stand in their rest pose): the same.
  Not morph targets, not skinning.
- Neither console variable was stored in the game's settings.
- The Metal HUD (the owner's launch setting) blinks on KosmicKrisp with the app's present path (`direct`, patch 0019),
  as the owner saw: it is in 2 of 20 screenshots of the four `direct` runs, against 3 of 3 on MoltenVK and 5 of 5 on
  steamac's tree, which presents through Mesa's ordinary path (the HUD says "Composited" there, "Direct" with ours).
  The game's own picture is whole in every shot; only Apple's overlay comes and goes. Cause found and fixed the same
  day (entry "The Metal HUD on KosmicKrisp..." above).
Found on the way: `make install` now signs the app ad hoc (2026-12-02); that changes the bytes of the bundled driver,
whose SHA-256 is KosmicKrisp's cache key (`driver`), so the app read the built cache as out of date ("this copy of the
app has another KosmicKrisp driver") and started the game on MoltenVK. Mesa's own cache still hit (it did not grow).
Change (and how to revert): none to the install; the Metal cache folder was put back to MoltenVK's (`--metal mvk`), the
KosmicKrisp switch left on.
Verdict: FOUND, a fault in KosmicKrisp's drawing of some hero materials (both builds); cause open. Next: a Metal frame
capture of one menu frame on KosmicKrisp to find the draws that come out empty, and what their pipelines use. Until
then the KosmicKrisp row and the README name it as a known problem.

## 2026-12-02 - Launch switches of the app's Launch settings checked again on build 6999 (library read, no game run) - FOUND: -novid, -threads, -prewarm_panorama, -console; NOT FOUND: -prewarm, map_enable_background_maps
Question: which launch options of the owner's Launch settings list (2026-12-02) does the game's current build have?
Method: as in the entry of 2026-11-25 on `-high`: a switch exists if the 32-bit MurmurHash2 of its lower-case name with
its dash (seed 0x31415926) is a constant in one of the game's 65 libraries (`game/bin/osx64`, `game/dota/bin/osx64`,
the game binary); a console variable exists if its name is stored as text. The method was checked again on this build:
`-high` and `-low` (libengine2), `-vulkan_disable_steam_shader_cache` and `-disable_async_shaders`
(librendersystemvulkan) are found, a made-up `-nosuchswitch_xyz` is not. A random 4-byte match in a large library is
possible, so "found" is strong evidence, not proof; "not found" means no library can compare against that name.
- Found: `-novid` (libclient, hash 43007fa2), `-threads` (libengine2 and libtier0, 953773af), `-prewarm_panorama`
  (libclient, 9511255e), `-console` (libengine2, 023d1f61). The owner confirmed `-novid` works in the game.
- Not found: `-prewarm` (hash abf2a31d in no library, its text in none), `map_enable_background_maps` (no library has
  its name), as on build 6988.
Change (and how to revert): the rows "Still main menu" and "Prewarm" were removed from the app's Launch settings
(`launchSwitches` in `src/launcher/Help.swift`); revert by putting them back there. Nothing in the install was touched
(read only). Script: `.local/results/launch-switches/switches.py`.
Verdict: FACTS; the two missing ones are not offered.

## 2026-12-01 - Fonts derived from the game's style files for the pre-warm, "Prepare fonts" (real install through the app, Steam offline, blast and fresh, 3 cycles of 3 states) - BETTER on a first run: the text frames 18 to 13-14 ms without a learned list

Question: the pre-warm (entry "Fonts pre-warmed at the game's start") only knows fonts the game used before, so a
first match still pays each font's first use. Can the list be derived from the game's files with Dota closed?

The rules, read from the game's libraries (build 6998) and confirmed on the answer keys:

- A font request is `"<family>,Arial"` at `(int)(size x 1024)`, with style, weight and stretch from tables; the context
  has the game's language, 72 dpi and no matrix.
- Styles: `font-family` tidied and `@define` names replaced; the weight by a name's substring in a fixed order
  (normal 400, medium 500, semi-bold 600, bold 700, black 900, thin 100, light 300); unset font fields inherit from the
  parent; `ui-scale` multiplies the size; the whole UI scales by window height / 1080.
- A label with `text-overflow: shrink` that does not fit is measured again at whole pixel sizes below its own; each is
  a new request.
- The 97 requests of the answer key, replayed as the game makes them, recreate all 92 of Pango's internal metrics
  fontsets in it exactly: those need no derivation of their own.

The styles are 1,917 style and 1,884 layout files in `dota/pak01_dir.vpk` (the bundled ValveResourceFormat CLI
decompiles them in 1.9 s). The cascade over every label gives 9,390 distinct requests at 1440 lines; they are ranked
(HUD files weighted 4x) and the best 512 kept, the pre-warm's table size.

Coverage: the share of an answer key's fontsets the derived list holds exactly, in every field:

| Derived requests kept | Key at 2560x1440 (197 fontsets, the owner's learned list) | Key at 1920x1080 (45, one new run pair) |
|---|---|---|
| 300 | 73.6% | 93.3% |
| 400 | 78.7% | 93.3% |
| 512 | 82.7% | 97.8% |

Misses at 512: 8 fontsets for Japanese and Russian player names (text, not styles), 16 mostly number labels whose
font class is set by code (among the candidates, ranked below 512), a rare literal family list, and sizes inside two
font-size transitions. The ranking's weights were tuned on the first key; the second checks that they carry over.

The pre-warm's cost: 72 ms for the 197 learned fontsets, about 360 ms for 512 derived ones (each shapes printable
ASCII and asks for metrics; the limit is 400 ms), 286 ms for 197 learned + 315 derived in the harness. Learned entries
always go first; derived ones are marked (a `d` line), are evicted first, and lose the mark when the game asks for
that font.

In the game (the real install through the app as Steam's launch option, Steam in Offline Mode, the owner's settings,
MoltenVK, warm; each run starts from the named list; 3 interleaved cycles; means of 3):

| Frame | Empty list | Derived only (512) | Learned (the owner's 197) |
|---|---|---|---|
| `blast` 97917 | 18.3 ms (18.0-18.7) | 14.3 ms (13.8-14.9) | 13.3 ms |
| `fresh` 61934 | 17.7 ms | 12.8 ms (12.3-13.2) | 11.0 ms |
| `fresh` 68094 | 35.9 ms | 33.8 ms | 31.8 ms |

Average FPS and the lows are within the noise. Every derived run's pre-warm finished all 512 entries (348-368 ms,
about 7 s after the process started). Screenshots in both windows show the HUD's text as usual. With a full table of
derived entries the game cannot record new fontsets in that run (22 of 45 were dropped in one); the pre-warm recreates
the metrics fontsets anyway, and some number fonts are learned one start later.

In the app: the button "Prepare fonts" of the text libraries row and `--textlibs prepare` (about 28 s with Dota
closed; `FontsDerive.swift`); the learned entries are kept and the derived part replaced on every press.

Verdict: BETTER on a first run (most of the learned list's gain: 4 of 5 ms and 5 of 6.7 ms), at a longer pre-warm
(about 360 against 77 ms during loading). Not checked: the button pressed in the window (run from the command line),
the merged list (learned + derived) in the game, a match played by the user, screens that are not 16:9 (the scale has
an aspect limit that was not read), languages other than English (no extra characters are shaped), a start by Steam
itself.

The owner's font list, `video.txt` and settings are as before (compared byte for byte). Revert: delete
`textlibs/fonts-seen.txt` in the data folder (the game learns again); the button is optional.
Data: `.local/research/fonts-derive.md`, `.local/results/fonts-derive/`.

## 2026-12-01 - Frame Boundary read: the main thread waiting for the render side, and a contended sampler cache lock (clone through Steam offline, blast) - EXPLAINED: no stock lever; a test-only lock replacement gains 2.2% average

Question: the engine's profile puts 2.8 ms of the 11.6 ms fight frame (24%) in the group "Frame Boundary" (entry
"The fight frame by the engine's own budget groups"). What is it, and can anything reach it?

Method: the engine's full VProf with a hierarchy report (3 runs; it needs a cfg script, so in the cloned install),
Time Profiler (3 runs, one disturbed and left out), 8 single-run screens of variables, 4 + 3 interleaved pairs with a
test-only hook. Two facts found on the way: the full VProf's times are 0.4167 of real time under Rosetta (it takes the
tick frequency from `hw.cpufrequency`, 2.4 GHz, while Rosetta's `rdtsc` counts at 1 GHz; the figures below are
corrected; the lite profile is not affected), and the engine drops async cfg scripts while `sv_cheats` is 0, which
demo playback sets.

What it is: the main thread's step at the start of a frame, and 85-87% of it is one scope of the scene system,
`WaitForRenderingToComplete`: the main thread waits until the previous frame's rendering is done (the Vulkan render
thread and the pool jobs it hands out: scene work, particle drawing, material and sampler binding, UI drawing). It
runs a few queued jobs, then blocks.

| Scope (real ms per frame, 3 runs) | h1 / h2 / h3 | calls per frame |
|---|---|---|
| whole frame | 13.74 / 13.48 / 12.98 | 1 |
| FrameBoundary | 3.91 / 3.83 / 3.51 | 1 |
| - WaitForRenderingToComplete | 3.39 / 3.33 / 3.00 | 1 |
| - - the wait itself | 3.17 / 3.12 / 2.82 | - |
| - - LockDynamicConstantBuffer | 0.18 / 0.17 / 0.15 | 145-175 |
| - Present_RenderDevice | 0.15 / 0.14 / 0.14 | 2 |
| - FrameBoundary's own time | about 0.29 | - |

Work against waiting (Time Profiler): the main thread is on the CPU 78.7% of the time, so off it about 2.7 ms per
frame; inside the wait it is on the CPU 0.52-0.57 ms, 0.40 of that running pool jobs. It is not presentation, not the
drawable and not a `sched_yield` spin. During the main thread's gaps the 11 pool workers use 5.1 cores (particle
rendering 1.16, renderer 0.71, scene system 0.41, material system 0.34, idle 0.65) and the render thread 75% of one.
0.58 of a core is contention on one lock: the Vulkan renderer's sampler cache, 4 shards each behind a C++ library
`shared_mutex`, taken by every sampler bind from every job thread; 97% of that contention falls while the main
thread waits. So in heavy fight frames the render side, not the main thread, is the critical path for about 3 ms:
making main-thread work faster partly turns into more waiting.

Tested (`blast`, the clone, base 79.24-79.66 FPS):

| Lever | Runs | Result | Verdict |
|---|---|---|---|
| `+r_late_particle_job_sync 1` | 1 | 80.03 FPS, Frame Boundary +0.08 ms, 1% low below the base | screened: no gain |
| `+r_frame_sync_enable 0` | 1 | 79.43 FPS | screened: no difference |
| `+r_limit_particle_job_duration 1` | 1 | 79.50 FPS | screened: no difference |
| `+r_ui_update_parallel_with_server 1` | 1 | 79.57 FPS | screened: no difference |
| test-only hook: every `shared_mutex` replaced by an atomic reader-writer lock | 4 pairs | 79.48 -> 81.22 FPS (+2.2%), P95 -3.7%, Frame Boundary 2.82 -> 2.64 ms; 1% low, 0.1% low and worst frame unchanged | BETTER on the average only |
| the hook, with and without `-threads 8` | 3 pairs | +0.6% average, within the spread; Frame Boundary unchanged | within the spread |

With the hook the lock's contention samples drop from 1,910 to 0 and a screenshot of the fight draws correctly. The
last row suggests that the part of `-threads 8`'s gain that shows in Frame Boundary was this lock.

Verdict: EXPLAINED. No stock setting reaches it; `-threads 8` or 9 stays the only stock lever. The hook is a
replacement of a C++ library lock for the whole game process: our code in the game beyond the two opt-in options,
not built into the app, and measured only in the clone (build 6997) with 4 pairs. What would remove the wait itself is
Valve's (less render-side work, another sampler cache) or the driver's (command-buffer work on the render thread).
Unknown: who takes the lock exclusively 0.96 M times per run, whether the gain holds on build 6998 and shows in the
lows with more runs, what `r_frame_sync_enable` does.

The clone and the user's cfg folder are as found (the game's launch counter put back). Revert: nothing to revert.
Data: `.local/research/frame-boundary.md`, `.local/research/frame-boundary/` (the hook is `rwlock.c`).

## 2026-12-01 - Fonts pre-warmed at the game's start by the rebuilt Pango (real install through the app, Steam offline, blast and fresh, 3 cycles of 3 variants) - BETTER: the text hitch frames become ordinary frames

Question: the text hitch that is left with the five rebuilt libraries (about 18 ms) is still a font's first use in
the process. Can our own Pango do that work while the game loads?

How it is built (`patches/textlibs/pango-0007-font-prewarm.patch`, ours, not a change of Valve's): the rebuilt Pango
records each fontset it creates (description, languages, matrix, resolution) and, per font in it, the characters
shaped, the glyphs PangoFT2 rendered and the metrics asked for, into
`~/Library/Application Support/Dota2Launcher/textlibs/fonts-seen.txt` (written 2 s after a change and at exit,
atomically; at most 512 fontsets and 1 MB; entries unused for 30 sessions dropped; only in the game's process, never
under the install or Steam's folders). At the next start, on the first fontset request once the font map is set up
as it was when learning (the same count of application fonts, the same font-opening hook), it repeats Pango's own
first-use work for the recorded entries on the calling thread, most recently used first, for at most 400 ms, and
keeps the fontsets referenced. No line of Pango's code moves, no export is added, no environment variable is read;
the other four libraries are byte-identical to the build before.

The gate (`src/textlibs/verify.sh`): the 16 pairs and the 117 Pango cases are identical to Valve's libraries both
cold and pre-warmed from the file the cold run learned, with the same 40 hook calls; the game's own libraries write
no file in the same runs. Outside the game (`experiments/textlibs/prewarm.c`, 32 font first uses, 10 interleaved
processes, medians): the game's libraries 49.3 ms, the five libraries 18.6, pre-warmed 2.55 (a warm pass is 1.5),
the pre-warm itself 16.6 ms.

In the game (the real install through the app as Steam's launch option, Steam in Offline Mode, the owner's settings,
MoltenVK, warm; off = the row unticked, five = the libraries of the entry below, pre = five with the pre-warm; one
warm-up each, 3 rotated cycles; means of 3):

| `blast` | avg FPS | 1% low | 0.1% low | 97917 ms | 97503 ms | 97544 ms |
|---|---|---|---|---|---|---|
| off | 78.75 | 39.29 | 29.55 | 26.8 | 21.5 | 22.5 |
| five | 79.26 | 42.03 | 32.14 | 17.7 | 18.9 | 19.6 |
| pre | 79.39 | 44.72 | 34.81 | 13.0 | 19.1 | 19.9 |

| `fresh` | avg FPS | 1% low | 0.1% low | 61934 ms | 68094 ms |
|---|---|---|---|---|---|
| off | 90.77 | 57.73 | 35.89 | 28.8 | 43.8 |
| five | 91.22 | 58.91 | 38.57 | 16.9 | 35.9 |
| pre | 90.71 | 58.76 | 39.68 | 11.3 | 32.7 |

- 97917 is 13.0 ms in all three pre-warmed runs against 17.1-18.1 with five (an ordinary frame there is about
  12.6 ms); 61934 is 11.3 against 16.9 ms. The scoreboard frame 68094 loses another 3 ms. 97503 and 97544 do not
  change: what is left in them is not a font's first use.
- The lows and the average are within the noise: the 1% low of five in `blast` is one low run (35.5) and two at
  44.6 and 46.0, the level of the pre-warmed runs.
- The pre-warm ran about 7 s after the process started and took 67-82 ms for 173-197 fontsets; the time from launch
  to the window is 2.7 s in every variant.
- Screenshots in both windows show the HUD's text as usual (Latin, Cyrillic, Japanese, an ellipsized label, numbers).

Verdict: BETTER on what it aims at: the two known text hitch frames become ordinary frames (26.8 -> 13.0 ms and
28.8 -> 11.3 ms against the stock game). In the option since this entry. Not checked: a start by Steam itself, the
first start after a Dota update that changes fonts (by design it waits for the same font map or skips), the 400 ms
limit being reached, the file's ageing, a match played by the user (other fonts than a spectated replay's; they are
learned in the first match and warm from the second).

Revert: untick the row; the learned file can be deleted at any time (it is learned again).
Data: `.local/results/textlibs-prewarm/`, runs `bench-pw-*` and `bench-pwf-*`.

## 2026-12-01 - The fight frame by the engine's own budget groups, and a sweep of stock settings against it (real install through Steam offline, blast, 62 runs) - NO NEW LEVER: only the job pool's size gains (about 1.5% average)

Question: what is the fight frame made of, and does any setting the stock game reads still gain there?

The harness first: every timedemo writes `game/dota/timedemo_profile.csv` (the engine's VProf-lite: per budget group
the average, percentiles and maximum) 1-3 ms after `frames.csv`. `bench.sh` compared whole seconds and so almost
never kept it (18 of 587 run folders). It now copies the file when its write time is after the run's launch
(`profile=fresh|stale|missing` in `run.txt`), and `experiments/profile-summary.py` tabulates one run or the mean of
several and diffs two sets with `ab-compare.py`'s overlap rule. The profile covers the whole playback (in `blast`
1324-1332 frames: the play window and the end of the seek), not only the fight window, and has no per-thread rows;
the top-level groups (those in the table and five small ones left out of it: Unaccounted 0.24 ms, InterpolationLatch,
Present, Input and SDL, 0.71 ms together) add up to the frame total within 0.03 ms, so they are taken to be the main
thread's frame (inferred).

`blast`, stock, the owner's settings, 3 warm runs (fight window 78.6-79.3 FPS, 1% low 40.4-42.5):

| Group | ms per frame | Share |
|---|---|---|
| FrameTotal | 11.58 | 100% |
| Client Rendering | 6.11 | 53% |
| - Frame Boundary (inside Client Rendering) | 2.82 | 24% |
| - PanoramaUI | 1.74 | 15% |
| - HUD | 0.68 | 6% |
| Client Simulation | 3.63 | 31% |
| - ClientSimulateTick (physics 0.55, think 0.49, fog of war 0.32, animation 0.29) | 2.60 | 22% |
| - ClientSimulateFrame | 1.03 | 9% |
| ClientProcessNetworking | 1.07 | 9% |
| Particle Simulation | 0.05 | 0.4% |
| Sound | 0.006 | 0.1% |

Tested against it, one variable at a time, 3 cycles interleaved and rotated (base 78.9-79.4 FPS, 1% low 41.5-42.4):

| Variant | avg FPS | 1% low | Group that moved | Verdict |
|---|---|---|---|---|
| `-threads 8` (own pairs, base 79.0-79.2) | 80.0-80.5 | 42.9-43.5 | FrameTotal -0.19 ms | average better (+1.5%); 1% low within the spread |
| `-threads 9` | 80.0-80.7 | 42.5-43.3 | FrameTotal -0.13 | average better (+1.5%; a second series +0.9%) |
| `-threads 7`, `-threads 10` | 79.6-79.9, 79.9-80.3 | overlap | FrameTotal -0.12 | within the spread |
| portrait animation off | 79.5-79.9 | 37.6-42.7 | Client Rendering -0.19 | mixed (one run with a 39.9 ms frame) |
| the top bar hidden (a size check, not a lever) | 80.7-81.0 | 43.8-45.2 | PanoramaUI -0.22 | average +2.1%; 1% low within the spread |
| FXAA off; `+r_size_cull_threshold 2` | no change | no change | none | no difference |

Screened with one run each, no gain: depth of field off, texture mip bias 1, normal maps off, parallax off, compute
bloom off, `-threads 6`, `+dota_portrait_world_renderer_off 1`, `+dota_hud_healthbars 0`. Skipped: settings that
would raise the shader quality level (the owner has them off; only "on" was left to test), particle and sound budgets
(0.05 and 0.006 ms), ambient creatures, grass and tree wind (already off). Screenshots of the base, portrait animation
off and the top bar hidden draw correctly. Hitch counts 2-4 throughout, the shader quality level stayed 0.

Verdict: NO NEW LEVER. The pool's size is confirmed a second time (`-threads 8` or 9, about 0.13-0.19 ms, +1.5%
average; the 1% low not resolved here). No stock setting reaches the rest of the 11.6 ms: rendering and submission
6.1 ms (Frame Boundary 2.8, the UI 2.4 with the HUD), client simulation 3.6, networking 1.1, the small groups 0.7. The top bar's health and mana bars
(FINDINGS "Panorama read") are worth up to 0.22 ms, reachable only with code in the game. Not done: a hierarchy below
Frame Boundary (the engine's full VProf needs a cfg file in the install; possible in the clone), a profile of the
fight window alone, a match played by the user (the replay is spectated).

The user's cfg folder: `video.txt` restored after every variant and compared; the game's launch counter put back;
`machine_convars.vcfg` unchanged. Revert: nothing to revert. Data: `.local/research/what-gains.md`,
`.local/research/what-gains/`, runs of 2026-12-01 16:00-17:30.

## 2026-12-01 - Pango and PangoFT2 rebuilt optimised with Valve's five changes reproduced; GLib stopped (real install through the app, Steam offline, blast 3 cycles of 3 variants) - SMALL: two text frames under 1 ms shorter, the lows the same

Question: do the rest of the unoptimised libraries add anything? A survey of all 61 libraries in the game's
`bin/osx64` (the share of functions that store their first argument to the stack right after the prologue) finds ten
unoptimised ones, all the 2014 text stack: HarfBuzz, Fontconfig, FreeType (rebuilt, entries below), Pango, PangoFT2,
GLib, GObject, GModule, GThread and GIO (which nothing in the game loads). Everything else is optimised.

Pango and PangoFT2 1.36.8 at `-O2`. Valve's changes, found by exported names and by an `-O0` build compared function
by function (759 and 276 functions: the functions each calls, its strings, offsets and constants) and reproduced in
`patches/textlibs/pango-0002` to `0006`:

1. Line height in a layout with a height: the spacing is subtracted from the remaining height (as upstream from
   1.38), the next line's height is estimated from an empty line in the layout's font, and a new layout's spacing is 0.
2. The font-opening hook `pango_ft2_new_face_substitute`.
3. Font size through `FT_Request_Size` (nominal, 72 dpi) at the size minus one pixel, without upstream's one-pixel floor.
4. A glyph the font lacks has empty extents and is not drawn (no box).
5. A glyph's logical height is the font's line height, not ascender minus descender.

The gate with all five libraries (`src/textlibs/verify.sh`, build 6998): exported names equal (Pango 405, PangoFT2
85); the 16 pairs and the page identical; a new program, `experiments/textlibs/pangocases.c`, 117 of 117 layouts
identical in lines, runs, glyphs, cursors, hit tests and bitmaps (Latin, Cyrillic, Greek, Vietnamese, combining
marks; 31 layouts in scripts the fonts on disk lack; mixed directions; widths 60-400 px; the wrap and ellipsize modes;
spacing, alignment, justify, indents; markup and attribute lists). Each of Valve's changes left out in turn fails it
(18, 117, 31 and 112 of 117 layouts differ; without the hook the program cannot start). The build needs no Dota
install and is reproducible; the three earlier libraries come out with the same bytes as before. Outside the game the
first layout of the 117 cases takes 22.1 ms against 66.8 ms with the game's libraries (one run each).

In the game (the real install through the app as Steam's launch option, Steam in Offline Mode, the owner's settings,
MoltenVK, warm, `blast`; "three" = the libraries of the entry below, "five" = with Pango and PangoFT2; one warm-up
each, then off three five / three five off / five off three):

| Run | avg FPS | 1% low | 0.1% low | 97917 ms | 97503 ms | 97544 ms |
|---|---|---|---|---|---|---|
| off 1 | 78.97 | 39.62 | 29.50 | 26.7 | 22.0 | 23.2 |
| three 1 | 79.63 | 38.96 | 29.32 | 18.6 | 20.0 | 19.9 |
| five 1 | 79.82 | 42.50 | 33.44 | 17.6 | 18.8 | 19.0 |
| three 2 | 79.86 | 45.16 | 35.82 | 17.5 | 19.6 | 20.3 |
| five 2 | 79.59 | 42.16 | 30.32 | 17.8 | 19.3 | 19.4 |
| off 2 | 78.99 | 41.40 | 33.30 | 26.5 | 22.7 | 23.6 |
| five 3 | 79.79 | 45.24 | 35.44 | 17.7 | 19.4 | 20.1 |
| off 3 | 79.13 | 41.89 | 34.58 | 26.5 | 22.0 | 23.0 |
| three 3 | 79.82 | 43.15 | 35.85 | 18.6 | 20.5 | 20.2 |
| mean off | 79.03 | 40.97 | 32.46 | 26.6 | 22.2 | 23.2 |
| mean three | 79.77 | 42.42 | 33.66 | 18.2 | 20.0 | 20.1 |
| mean five | 79.73 | 43.30 | 33.07 | 17.7 | 19.2 | 19.5 |

Warm-ups: off 79.50 / 41.83, three 79.21 / 45.16, five 79.43 / 45.06. A macOS background process (`mediaanalysisd`)
ran at 110-125% of a core throughout, so the lows are noisier than in the series below (three: 39.0 to 45.2); the
1% low does not separate five from three, and this series does not repeat the earlier 3 FPS gain of three over off
cleanly. The frame times do: 97917 is 8.4-8.9 ms shorter with either set; 97503 and 97544 are 0.1-1.2 ms shorter with
five than with three in every cycle. The game maps the five libraries from the app and the GLib family from the game
(separate run); a screenshot shows the HUD's text, Cyrillic and Japanese names and an ellipsized label as usual.

GLib, GObject, GModule, GThread 2.42.0: STOPPED, not shipped. Exported names and dependencies can be matched (libffi
3.1 linked in), but Valve's GLib was built without gettext in a way no 2.42.0 configuration gives (call sites
changed one by one), today's SDK changes `g_cond_timed_wait` (`CLOCK_MONOTONIC`), and 139 GLib and 65 GObject
functions still differ in the comparison, not all explained. For 0.02 ms per frame it is not worth guessing.

Verdict: SMALL. Pango and PangoFT2 join the option because they pass the gate and cost nothing (the app loads five
libraries; `known.txt` lists ten game files, GModule and GThread included because the rebuilt Pango calls them);
their measured gain is under 1 ms on two text frames. Not checked: cold starts, a start by Steam itself, other
replays, fonts that exist only as encrypted `.uifont` files (outside the game), a clean machine for the lows.
An LGPL point for releases: a download that carries these libraries must offer Pango's source from the same place
(MAINTAINING, "Text libraries (experimental)").

Revert: untick the row; or `rm -rf vendor/textlibs` and `make`. Data: `.local/results/textlibs-pg/`,
`.local/results/textlibs-app/`, runs `bench-pg-*`.

## 2026-12-01 - The text libraries as an option of the app: reproducible build, a fourth Valve change, the app's start path in the game (real install, through Steam offline, blast 3 pairs) - PROMISING: 1% low 42.1 to 44.9 FPS, opt-in

Owner's decision 2026-12-01: ship the three rebuilt text libraries as a second opt-in experimental row (off by default,
only in an app built with `make textlibs`; MAINTAINING "Text libraries (experimental)"). This entry is the build as
the repository now makes it and the first runs through the app.

The build (`src/textlibs/build.sh`): the three upstream tarballs and the Infinality patch by SHA-256,
`patches/textlibs/`, x86_64 `-O2`; no Dota install and no package manager needed; two clean builds and a build from
another folder give the same bytes (Apple clang 21.0.0, SDK 27.2). 45 s with the gate and the app.

A fourth change of Valve's, missing from the research builds of the two entries below: Valve's Fontconfig knows a
`<fontpattern>` element (82 entries in the game's `fonts.conf`, font file names) and scans a font file only when one
entry is part of its path; every other file is refused. Found by building all three libraries at `-O0` and comparing,
function by function, which functions each calls with Valve's code; for HarfBuzz and FreeType that comparison found
nothing new. Without it Fontconfig printed 81 "unknown element" warnings and took every font file in the folders the
configuration names (`~/.fonts`, `/usr/local/share/fonts`, `~/.local/share/fonts`). None of those exists on this Mac,
so the earlier in-game numbers stand; on a Mac with fonts there the research build would have loaded them.
Reproduced in `patches/textlibs/fontconfig-0003-fontpattern.patch`.

The gate (`src/textlibs/verify.sh` on the install, build 6998): exported names equal to Valve's (HarfBuzz 251,
Fontconfig 372, FreeType 465); 16 of 16 Pango pairs and the whole page byte-identical, 34 fonts added and 34 hook
calls in both; the same 2 of 7 `core/tools/fonts` files taken and 5 refused; the same Fontconfig messages; 1,148 of
1,148 glyph sets and all face and size metrics identical. Negative checks: a plain FreeType changes all 16 pairs;
Fontconfig without the fourth change takes 5 more files.

In the game, through the app (the app built in the checkout started as Steam's launch option would start it, bench's
`LAUNCHER`; the real install, nothing in it changed; Steam in Offline Mode, the owner's settings, warm, `blast`;
MoltenVK, the KosmicKrisp option switched off for the series; one variable: the row's setting; order off on / on off /
off on after one warm-up each):

| Run | avg FPS | 1% low | 0.1% low | 97917 ms | 97503 ms | 97544 ms |
|---|---|---|---|---|---|---|
| off 1 | 79.29 | 42.22 | 35.71 | 28.0 | 22.4 | 22.9 |
| on 1 | 79.76 | 45.11 | 34.23 | 17.5 | 19.3 | 20.3 |
| on 2 | 79.29 | 44.29 | 32.72 | 18.8 | 20.1 | 20.7 |
| off 2 | 79.09 | 41.62 | 32.53 | 26.7 | 22.6 | 21.6 |
| off 3 | 79.46 | 42.40 | 36.53 | 27.4 | 22.2 | 21.8 |
| on 3 | 80.18 | 45.22 | 35.34 | 17.6 | 19.5 | 20.7 |
| mean off | 79.28 | 42.08 | 34.92 | 27.4 | 22.4 | 22.1 |
| mean on | 79.74 | 44.87 | 34.10 | 18.0 | 19.6 | 20.6 |

Warm-ups: off 78.91 / 41.32, on 79.95 / 44.18. The 1% low is higher in every pair (44.3-45.2 against 41.6-42.4, no
overlap) and the text frame 97917 is 9.4 ms shorter; the average and the 0.1% low do not differ. The same sizes as in
the clone with the research builds (entry below).

Checked besides: the game's process maps the three libraries from the app's `Contents/Helpers/textlibs` (`vmmap` on
a separate run; `vmmap` suspends the game, so that run's numbers are not used: one frame of 3.3 s). Both experimental
options at once work: one run with KosmicKrisp and the text libraries, 76.86 FPS, 1% low 44.66, and a screenshot of
that configuration in the fight shows the HUD's text, with Japanese player names, drawn as usual. With the game's
files changed (a stand-in game) the app starts Steam's command unchanged and logs why.

Verdict: PROMISING, shipped as an opt-in experimental row. Not tested: online play (never, by the offline rule), a
start by Steam itself with the launch option set (the wrapper stands in for it), cold starts, `fresh` with the new
Fontconfig, other replays; subpixel rendering and synthetic bold (the game uses neither).

Revert: untick the row; or `rm -rf vendor/textlibs` and `make`. Data: `.local/results/textlibs-app/`, runs
`bench-tlm-*`, `bench-tla-*`.

## 2026-12-01 - FreeType rebuilt optimised with Valve's changes reproduced, all three text libraries in the game (clone, through Steam offline, fresh 3 cycles and blast 3 pairs) - PROMISING: blast 1% low 42 to 45 FPS, not a product path

Follow-up to the entry below: FreeType 2.5.3 at `-O2`, added to HarfBuzz and Fontconfig.

Valve's FreeType is 2.5.3 with the Infinality patch set of 2014-11-29 and two changes of Valve's own, read from the
disassembly: the patch's settings are constants instead of environment variables (the game sets none), and the line
metrics of a font with an OS/2 table come from its typographic or Windows values, not from `hhea` as upstream. A build
with the patch, those constants and those metrics has Valve's 465 exports.

Gate before any game run (no game; the game's fonts and font configuration): the 16 Pango (family, size) pairs render
byte-identically with FreeType alone and with all three libraries; FreeType called directly gives identical bitmaps,
metrics and advances for 1,148 of 1,148 sets (41 game fonts, 7 sizes, 4 hinting modes, about 350 characters each).
Builds that failed it on the way: plain 2.5.3 (line metrics), the patch with its settings unset, the patch's
"upstream backport" companions.

The small program (10 processes per variant, interleaved, medians): 16 font first uses 28.2 ms stock, 18.6 with
HarfBuzz + Fontconfig, 22.6 with FreeType alone, 13.2 with all three; adding the fonts at start 130 -> 43 ms.

In the game (the clone through Steam in Offline Mode at the owner's settings, Valve's MoltenVK, warm; S = stock,
O = HarfBuzz + Fontconfig, O3 = all three; `fresh` in the order S O O3 / O O3 S / O3 S O, `blast` S O3 / O3 S / S O3):

`fresh`, means of 3:

| Variant | avg FPS | 1% low | 0.1% low | 61934 ms | 68094 ms |
|---|---|---|---|---|---|
| stock | 91.51 | 61.71 | 40.85 | 28.4 | 42.7 |
| HarfBuzz + Fontconfig | 91.59 | 61.72 | 42.14 | 21.3 | 39.0 |
| all three | 91.46 | 62.41 | 44.34 | 17.6 | 36.3 |

`blast`:

| Run | avg FPS | 1% low | 0.1% low | 97917 ms |
|---|---|---|---|---|
| stock 1 | 79.39 | 41.45 | 33.49 | 26.8 |
| all three 1 | 79.63 | 45.34 | 35.40 | 18.3 |
| all three 2 | 79.89 | 45.69 | 36.68 | 18.5 |
| stock 2 | 79.66 | 42.40 | 36.07 | 26.3 |
| stock 3 | 79.65 | 42.76 | 37.46 | 26.4 |
| all three 3 | 79.70 | 44.91 | 36.04 | 17.8 |
| mean stock | 79.57 | 42.20 | 35.67 | 26.5 |
| mean all three | 79.74 | 45.31 | 36.04 | 18.2 |

- `blast`: the 1% low is higher in every pair (+3.9, +3.3, +2.2 FPS; 44.9-45.7 against 41.5-42.8, no overlap), and
  the text frame 97917 is 8.3 ms shorter in every pair; two more frames (97503, 97544) are 2-3 ms shorter. The 0.1% low
  and the average do not differ.
- `fresh`: 61934 is 17.4-17.8 ms against 28.2-28.6; the 0.1% low is higher with all three in every cycle (43.2-45.5
  against 40.4-41.2). The 1% low is within the spread, and HarfBuzz + Fontconfig alone show no 1% low gain here
  (61.7 against 61.7): the 1% low difference of the entry below (62.1 against 60.4) is not confirmed.
- Screenshots of each variant with the game in front: the same HUD text (glyphs, spacing, positions).

Verdict: PROMISING, measured with identical text: the first result since the shader caches that moves a fight
window's 1% low (about 7%). Still not a product path: three replaced libraries are our code in the game, unverified
for online play. Not done: Pango, PangoFT2 and GLib; subpixel rendering paths and synthetic bold (the game's text is
grayscale with real bold faces; not compared); cold runs, a start by Steam itself, other replays, other languages.

Revert: none needed; the clone holds Valve's files again. Data and rebuild steps: `.local/research/ui-libs.md`
("FreeType"), runs `bench-uil3-*` and `bench-uilb-*`.

## 2026-12-01 - Valve's text libraries are built without optimisation; HarfBuzz and Fontconfig rebuilt optimised (clone, through Steam offline, 3 interleaved pairs) - PROMISING: the text hitch 7 ms shorter, not a product path

Question: how much of a frame do the open-source UI libraries cost, and does a better build of any of them show in the
game? Smoke tests in the cloned install only; nothing here is in the app.

What ships (`game/bin/osx64`, the same files in builds 6997 and 6998): Pango and PangoFT2 1.36.8, HarfBuzz 0.9.35,
FreeType 2.5.3 (with the Infinality patch), Fontconfig 2.11.1, GLib and GObject 2.42.0, all from 2014 and all compiled
without optimisation (read from the disassembly: trivial getters store their argument to the stack and load it again).
PangoFT2 and Fontconfig carry a Valve hook that replaces `FT_New_Face` (the UI's fonts are opened from memory). Cairo
and Valve's own `libpanorama_text_pango` are optimised; no library of the game links Cairo. V8 is 11.9 (2023).

Share of the frame (one Time Profiler run of `fresh` through Steam at the owner's settings, 1 kHz, samples aligned to
frames; window 60150-71850, 11.17 ms per frame):

| Library | main thread, inclusive ms per frame | share |
|---|---|---|
| all text under `libpanorama_text_pango` | 0.074 | 0.66% |
| Pango | 0.067 | 0.60% |
| PangoFT2 | 0.033 | 0.30% |
| HarfBuzz | 0.021 | 0.18% |
| GLib + GObject | 0.019 | 0.16% |
| Fontconfig, FreeType | 0.003 | 0.03% |
| Cairo, V8 | 0 | 0 |
| for scale: `libpanorama` | 1.260 | 11.3% |

In the known worst frames: 61934 (29 ms) has 15 of 23 main-thread samples in the text stack (HarfBuzz 7, Fontconfig 4,
FreeType 3 by self time): the first use of a font in the process (`FcFontMatch` running the 23 rule files of the game's
font configuration, HarfBuzz checking the font's positioning table, FreeType loading glyphs for their extents). 68094
has 7 of 36. Such first-use work appears in 5 places in the window.

No lever outside the game: Fontconfig has no cache on disk here (its cache folders name a Windows token and an absent
home folder; the fonts are added file by file at start), and the first-use work is in memory, the same in every fresh
process (9 of 9 runs).

Outside the game first (a small program on the game's own Pango, fonts and font configuration, x86_64 under Rosetta,
16 font first uses, 10 processes per variant, medians):

| Variant | 16 first uses | warm layout | rendered bitmap |
|---|---|---|---|
| stock | 32.6 ms | 0.088 ms | reference |
| HarfBuzz 0.9.35 optimised | 25.8 | 0.027 | identical |
| Fontconfig 2.11.1 optimised (with Valve's hook) | 27.7 | 0.089 | identical |
| both | 21.2 | 0.027 | identical |
| HarfBuzz 15.2.0 in place of 0.9.35 | 25.8 | 0.023 | identical |
| both + FreeType 2.5.3 optimised | 12.3 | 0.026 | differs (no Infinality patch) |

In the game (the clone, started through Steam in Offline Mode so the owner's settings apply: 2560x1440, FSR, render
scale 0.8; Valve's MoltenVK, warm, `fresh`; one variable: the two library files, same versions built with `-O2`; order
S O / O S / S O):

| Run | avg FPS | 1% low | 0.1% low | 61934 ms | 68094 ms |
|---|---|---|---|---|---|
| stock 1 | 91.45 | 58.92 | 36.88 | 28.7 | 42.6 |
| optimised 1 | 91.94 | 62.33 | 42.99 | 21.2 | 37.8 |
| optimised 2 | 92.01 | 61.94 | 41.39 | 21.5 | 38.2 |
| stock 2 | 91.87 | 61.32 | 40.14 | 28.3 | 42.1 |
| stock 3 | 91.99 | 60.93 | 39.23 | 27.9 | 42.4 |
| optimised 3 | 91.90 | 62.03 | 42.10 | 21.4 | 37.9 |
| mean stock | 91.77 | 60.39 | 38.75 | 28.3 | 42.4 |
| mean optimised | 91.95 | 62.10 | 42.16 | 21.4 | 38.0 |

Four smaller text frames (60731, 63406, 69559, 61652) are 1.8-2.5 ms shorter each, in every pair. The 1% low is higher
in all 3 pairs (+3.4, +0.6, +1.1 FPS); the average is unchanged, as the shares say it must be. The HUD's text looks the
same in one screenshot per variant, and the small program's bitmaps are byte-identical.

Verdict: PROMISING as a measurement. The build matters, not the age (the current HarfBuzz is no faster than the 2014
one built properly). Not a product path: a swapped library is our code in the game, unverified for online play, and
the offline rule forbids testing it there. Not done: FreeType with the Infinality patch (about half of the remaining
first-use cost in the small program), Pango and GLib, `blast`, cold runs, a start by Steam itself, text in other
languages; one profiler run only.

Revert: none needed; the clone holds Valve's files again (compared byte by byte). Data and build notes:
`.local/research/ui-libs.md`, `.local/results/ui-libs/`, runs `bench-uil-*`.

## 2026-12-01 - Panorama read: what the scoreboard frame is, the UI's cost per frame, three layout variables (real install, through Steam offline, 3 interleaved runs each) - NO DIFFERENCE

Question: why does the UI's layout pass with the scoreboard update take a ~42 ms frame (68094 of `fresh`), what does
the UI cost per frame, and does any variable the stock game reads reduce either?

Read from `libpanorama.dylib` and the client library (function names and the console variables' registrations) and
from one diagnostic run with `+panorama_spew_layout_invalidates 1` (not timed):

- Frame 68094 is the whole scoreboard (10 player rows with stat rows, inventories, buttons and labels) styled and laid
  out in one frame, once per run: about 3,600 extra full layout invalidations in that second against 700-900 in a normal
  second. Whether a player's match pays it at a moment that matters is not checked (the benchmark is a spectated
  replay).
- Per frame, by the engine's own profile (below): the "PanoramaUI" group is 1.20-1.25 ms in `fresh` (12 runs) and
  1.67-1.95 ms in the `blast` fight (two earlier runs) of an 11.4-12.1 ms frame, 11-16%; the "HUD" group another
  0.65-0.85 ms. Text is 0.004 ms per frame outside its spikes.
- 166,260 full layout invalidations in the run, 66% of them from the top bar's health and mana bars: a progress bar's
  value is the width of a child panel, so every health or mana change of the ten heroes invalidates layout.
- A second layout pass runs when a label asks for it (text that does not fit, with `text-overflow: shrink`; inferred)
  and `panorama_enable_secondary_layout_pass` is on.
- 79 Panorama variables are registered in `libpanorama`; none is cheat-flagged and hidden ones are accepted on the
  command line. Besides the three below, those that touch styles or layout can only add work (`*_force_invalidate`,
  `panorama_force_desired_layout_traverse`, `panorama_disable_descendant_filtering`).
- Every timedemo writes `game/dota/timedemo_profile.csv`: per budget group the average, percentiles and maximum over
  the run, with no hook or profiler. `bench.sh` copies it only when it is newer than `frames.csv`.

Tested (`fresh`, the real install through Steam in Offline Mode, the owner's settings, warm; command-line variables
only, none saved into the user's config; order rotated per cycle; medians of 3):

| Variant | avg FPS | 1% low | 68094 ms | 61934 ms | PanoramaUI ms per frame |
|---|---|---|---|---|---|
| stock | 91.8 | 60.3 | 42.6 | 27.7 | 1.21 |
| `+panorama_enable_secondary_layout_pass 0` | 91.7 | 57.3 | 43.2 | 28.5 | 1.25 |
| `+panorama_allow_transitions 0` | 91.8 | 59.4 | 43.5 | 28.1 | 1.22 |
| `+panorama_label_wrap_before_shrink 0` | 91.3 | 58.0 | 46.0 | 29.1 | 1.23 |

One stock run was about 20% faster throughout (110 FPS; the unexplained fast state seen before) and one run of the
second variant had 24 frames of 25 ms or more spread over the run (the random stalls); neither follows its variant.
No screenshots were taken (transitions off changes how the UI animates).

Verdict: NO DIFFERENCE for all three; REJECTED. No variable reaches the cost of styling and layout itself. What would
(building the scoreboard earlier, bars that do not invalidate layout) is code in the game and was not sized. Not
tested: `panorama_worldpanel_update_culling 1` (world panels are not among the invalidated panels), hiding the top
bar to size its share.

Revert: nothing to revert. Data: `.local/research/panorama-re.md`, runs `bench-pre-*`.

## 2026-12-01 - Where the game yields, and the yield replaced by a spin (the kept trace's call stacks, `libtier0.dylib` disassembled; Steam in Offline Mode, 8 runs in 4 interleaved pairs with a test-only hook) - NO DIFFERENCE: the yield is the C++ library's wait back-off with no setting, and taking it out changes no number

Question (left open by the stall trace below): where does the game call `sched_yield`, is there a setting for it, and
what does the yield cost?

Method: the kept trace's `syscall` table has a call stack per call (`.local/results/stalls/bt.py` groups the
6,508,503 `swtch_pri` rows by their four callers). `libtier0.dylib` disassembled with `otool` at those addresses.
Then one variable in the game: `sched_yield` replaced by 16 `pause` instructions through a test-only interposed
library (`.local/results/stalls/noyield.c`, loaded with `bench.sh`'s `INJECT`; never app code), 4 interleaved pairs
against stock, the fight window, MoltenVK with the app's caches, the owner's settings. A background security scan
(XProtect, a full core) was running before the series; the series started after it ended.

Results:

- **Where.** Every yield is in one function of `libtier0.dylib`, the one behind `ThreadAtomicWait(unsigned int
  volatile*, unsigned int)`. It is the C++ standard library's `atomic::wait` back-off, compiled in: 64 polls, then by
  elapsed time: under 4 µs keep polling, from 4 to 64 µs `sched_yield`, after 64 µs sleep in the library's real wait.
  The two limits (4,001 and 64,000 ns) are constants in the code. No console variable or launch option reaches them.
- **Who.** 83% of the calls (5.42 of 6.51 million in 20 s, 5.6 s of thread time over the pool) come from
  `CAtomicSemaphore::DoWait` in the job-pool workers' loop (waiting for work); the rest from `CAtomicMutex::AcquireLock`
  and semaphore waits called by the renderer, the scene system, the client and physics. 12 of the 14 calls of 5 ms or
  more are the workers'; the main thread's 10 ms one is a wait called from the client library.
- **The yield replaced by a spin** (the hook counted about 100 million calls per run, loading included):

  | Variant | avg FPS | 1% low | 0.1% low | worst frame, ms | hitches |
  |---|---|---|---|---|---|
  | stock | 80.20 / 80.32 / 80.30 / 80.40 | 41.9 / 41.9 / 41.5 / 42.7 | 34.9 / 35.3 / 31.7 / 36.6 | 28.6 / 28.4 / 31.5 / 27.4 | 4 / 3 / 4 / 3 |
  | spin | 80.52 / 80.46 / 80.12 / 80.43 | 42.2 / 42.1 / 41.9 / 42.6 | 33.8 / 35.3 / 35.8 / 35.5 | 29.6 / 28.3 / 28.0 / 28.2 | 3 / 3 / 3 / 3 |

  Means 80.31 against 80.38 FPS, 1% low 42.0 against 42.2: inside the run-to-run spread.

Verdict: NO DIFFERENCE. The yield has no setting and costs nothing measurable in the ordinary frame. Not shown: that
removing it removes the rare stalls. One stock run of four had a 31.5 ms frame and no spin run did, which is one
event; the random stalls appear in about one run in six, so a series that could show it needs dozens of runs. Even
then the fix would be our code in the game, outside the safe rule. The stalls stay an open observation, not open work.

## 2026-12-01 - Four candidates closed by reading: Rosetta's switches, the unported driver patches, frame interpolation, MetalFX upscaling (no game run; Rosetta's runtime, steamac's 98 commits, the game's 537 Vulkan shader files and its libraries) - CLOSED: nothing to measure in any of the four

Question: the four candidates left on the private list after the stall trace. Does any of them give something to
measure?

Method: reading only, no game run. Rosetta: the strings of `/usr/libexec/rosetta/runtime` next to its `ROSETTA_`
prefix. Patches: the 98 commit messages of steamac's KosmicKrisp series against our 17 ported ones. Shaders: the
game's `shaders_vulkan_dir.vpk` (`game/core` and `game/dota`, 537 `.vcs` files) extracted to a scratch folder and
each file's `DATA` block printed with the bundled ValveResourceFormat CLI (`-b DATA`), searched for combo and
variable names; the scratch copy removed afterwards. Libraries: `strings` on the renderer, scene system and client.

Results:

- **Rosetta's switches.** The runtime reads twelve variables after the prefix `ROSETTA_`: `ADVERTISE_AVX`,
  `DISABLE_AOT`, `AOT_ERRORS_ARE_FATAL`, `ALLOW_GUARD_PAGES`, `DISABLE_EXCEPTIONS`, `DISABLE_SIGACTION`,
  `DEBUGSERVER_PORT`, `HARDWARE_TRACING_PATH`, `PRINT_IR`, `PRINT_SEGMENTS`, `SCRIBBLE_TRANSLATIONS`,
  `MEMORY_ACCESS_INSTRUMENTATION`. One is a feature switch and is measured (`ADVERTISE_AVX`, no difference,
  2026-11-24); `DISABLE_AOT` turns the ahead-of-time translation off (slower by design); the rest are debugging and
  tracing aids. There is no tuning switch left to try.
- **The unported driver patches.** Of the 81 not ported, none changes the present path or what the driver does on
  the game's main thread. The ones on the frame path are: Metal command buffers per render pass (`44eb52d1`, which
  repairs a cost an earlier steamac patch introduced; upstream does not have it), draws that need their indices
  rewritten (triangle fans, 8-bit indices, a flat varying with the last vertex provoking: `ab9bc09e`, `6c539926`,
  `8f16b076`; GPU time), a split after 4096 encoders (`9c4bed12`, a crash fix for another game), and sampler min/max
  emulation for older GPUs (`a40548fb`). The rest are geometry shaders, transform feedback, sparse resources, linear
  images and diagnostics. The measured facts stand against a port: the driver's own code on the main thread is
  0.06-0.07 ms per frame, the full port was about 7% slower, and the fights are CPU-bound. Whether the game issues
  draws that need the index rewrite was not checked.
- **Frame interpolation.** No shader in the game's Vulkan set has a motion-vector combo, a velocity output, a
  previous-frame transform or a jitter variable (the only "previous frame" name is the wind simulation's). The scene
  system has the engine-wide variable `sc_instanced_mesh_motion_vectors` and the renderer's enum names FSR 2 / FSR 3 /
  DLSS / XeSS, but Dota's shaders are compiled without that support; `fsr2_compute_reactive_mask` is the only FSR 2
  shader present and nothing upscales with it. Metal's frame interpolation needs motion vectors and depth for the
  image it is given. A driver sees only the final image with the UI drawn in, so it cannot supply them. Not possible
  without changing the game's shaders.
- **MetalFX upscaling.** The game's upscale is one pass (`fsr_upscale`, statics `S_FSR` and `S_RCAS`; FSR 1 with
  optional sharpening) followed by the UI at full resolution. The temporal MetalFX scaler needs motion vectors (see
  above). The spatial one could only be put in by recognising Valve's upscale shader in the driver and replacing its
  draw, on the experimental path only, for an image-quality change this project has no measure for; the fights are
  CPU-bound, so no frame time changes.

Verdict: CLOSED, all four. Reopening needs: a new Rosetta release with another switch; a driver patch that names the
present path or main-thread work; motion vectors in Dota's shaders (a `MOTION_VECTORS` combo appearing in the `.vcs`
files after an update would show it).

## 2026-12-01 - The whole-game stalls traced: a `sched_yield` that takes a full 10 ms time slice (System Trace on the game, Steam in Offline Mode; 1 pilot and 6 traced runs, 4 kept; the system log of 39 earlier runs) - CAUSE NAMED for the traced instances: the game's own spin-yield, not outside load

Question (open since 2026-11-27, "Profiling the game's main thread"): in the random long frames the whole game is off
the CPU for 11-21 ms. Blocked, or not scheduled, and by what?

Method: `xcrun xctrace record --template 'System Trace' --attach <pid>` started 21 s after launch and ended by the
game's exit (a time limit reached while the game still runs hangs the recorder; saving needs minutes, so no short
watchdog), on `experiments/bench.sh` runs (the fight window, MoltenVK with the app's caches, the owner's settings).
14-20 s of trace are 1.9 GB plus an 8 GB raw file in the temporary folder (removed after each run). Exported tables:
`thread-state` (4 million rows; only the attached process's threads) and `syscall`. Scripts and the kept trace:
`.local/results/stalls/` (`series.sh`, `ts2tsv.py`, `detect.py`, `gaps.py`, `sc.py`, `yields.py`; `st-3.trace`).
The profiler costs about 3 FPS (75.7-76.8 against 78.8-79.2) and one attach hitch outside the window.

Result:
- In 3 of 6 traces, at the same place (5.2-5.5 s into the trace, about 3 s into the timedemo), the main thread is
  "Preempted, yielding CPU to GlobPool/4" for exactly 10.00 ms while every other game thread is blocked (the 11 pool
  threads and the render threads for 10-11 ms) and the cores are idle. The system call is `swtch_pri`, 10.00 ms long:
  `sched_yield` / `pthread_yield_np` (the two yield calls `libtier0.dylib` imports). 0.5 s earlier 8 pool threads
  spend 6.9 ms each in the same call at once (main thread off the CPU 6.6 ms).
- The game yields constantly: 6.5 million `swtch_pri` calls in one 20 s trace (pool threads 4.9 million, render
  threads 1.5 million, the main thread 62,000). All but 14 return in under 5 ms, nearly all in under 0.1 ms. macOS
  lowers a yielding thread's priority for up to one time slice (10 ms); when nothing else of the game can run, the
  yielding thread sits the slice out.
- So for these instances the stall is the engine's own spin-wait meeting macOS's yield, with idle cores: not another
  process, not a page fault, not a lock held elsewhere. It is consistent with the 2026-11-27 picture (gaps of 10.9-21.2
  ms = one or two slices, a different place in the code each time) and with the pair of long frames at ticks
  97250-97264 that every MoltenVK run of 2026-11-30 shows (27-30 ms, then 24-25 ms); that pair was not aligned with
  the trace frame by frame. No traced run held a random stall away from that place (about 1 in 6 runs has one).

From the system log (no trace needed): WindowServer logs the display's present time for every frame ("Invalid
actual_host_time received from display", host-time units of 125/3 ns), so present intervals can be read after any run.
Over the fight windows of 39 runs of 2026-11-30: 117 intervals of 31 ms or more, 8 of them at a burst of Spotlight
worker launches (`mdworker_shared`), where about 4 would be chance: weak. The two largest stalls of that evening
(41 ms at 23:10:30, 35 ms at 23:11:21) fall at the end of an iPad display session (Sidecar; `SidecarDisplayAgent` and
`VTEncoderXPCService` active 22:35-23:10), with slow first starts and MoltenVK about 1 FPS low inside it. Steam's
client was found at 95% of a core with no game running (its `IPC:CSteamEngine` thread polling the clock; 0.3% on
2026-11-25); a restart of Steam cleared it and kept Offline Mode. `mediaanalysisd` used nearly 3 cores during the
traced runs (night).

Verdict: CAUSE NAMED for the traced instances (the game's `sched_yield` taking a full 10 ms slice). Levers: none in
the safe rules is known; fewer spinning threads is the one stock setting that touches it (`-threads 8`: 1% low about
1.5 FPS higher, entry of 2026-11-30). Not done: a random stall caught in a trace, the yield's call sites in
`libtier0.dylib`, whether a pool or spin setting of the engine changes the yield count, and the same trace on
KosmicKrisp (it shows no such pair at the window's start). Before a benchmark session check for a mirrored or Sidecar
display, Steam's CPU use and leftover processes.

## 2026-11-30 - KosmicKrisp's shader cache with each text stored once, patch 0020 (Steam in Offline Mode, the app's launch path; 2 cache builds, 3 first starts, 4 pairs against MoltenVK, 4 pairs against the old driver, 4 replays on a full cache, 2 screenshot runs) - KEEP: 290 MB instead of 6.69 GB, the same frames

Hypothesis: Mesa's cache for the tier is 6.69 GB because one MSL text is stored under many keys (a read of the
installed cache the same day: 638,928 entries, 955,922 stored texts but 7,041 distinct ones, 287 MB of 30.7 GB
unpacked; a shader's key hashes the whole graphics state since patch 0011, and a vertex entry also carries the other
stages' texts). Storing each text once under its digest shrinks the cache well under 1 GB with no cost in the game.
Change (and how to revert): `patches/kosmickrisp/0020-msl-text-once.patch` (ours, MIT). `kk_msl_serialize` writes a
text's blake3 digest and length instead of the text and queues the text as a disk cache entry of its own (key from a
namespace string and the digest) unless this process stored or read it already; `kk_msl_deserialize` takes it from a
per-device table (`kk_device::msl_texts`: own lock, never held over disk I/O or Metal; 64 MB of texts at most, least
recently used dropped) or from the disk cache, checks length and digest, and returns
`VK_ERROR_INCOMPATIBLE_SHADER_BINARY_EXT` for a missing or wrong text, which the runtime treats as a miss (it
translates the shader again, and serializing it stores the text again). Without a disk cache the text stays inline.
`kk_deserialize_shader` sets the shader's info before reading its texts, so a miss frees what it read. Cache format 3
in `kk_physical_device.c` (old entries are not read; the driver identity changes anyway). The app's estimate
`kosmicKrispBytesPerPipeline` (`Help.swift`) 19,020 -> 829 and the replay 7 -> 5.8 min in `kosmicKrispMinutes`: with
the old value the app's own check refused the first build ("the replay did not fill KosmicKrisp's cache (290 MB)",
it wants a quarter of the estimate); tests changed with them (`make -C src test`: 578 + 57 pass). Revert: remove the
patch, `make kosmickrisp`, `make install`, set the two values back, build the cache again. (Not the "patch 0020" of
"The rest of KosmicKrisp's gap" below: that upload-buffer experiment never went into `patches/`.)
Scenario / settings / build: M4 Pro, macOS build 26B131, Dota 6998, the owner's settings (2560x1440 fullscreen, FSR,
render scale 0.80, shader quality 0, `r_low_latency` 1), replay 9036234584, window 97250-98150. `make kosmickrisp`
(Mesa fetched again, 20 patches, 31 s with the build folders kept) gives driver `31d93fe542cd88e2`. The old cache
(`mesa-5713a28b82dcbd14`, 6.69 GB) and its stamp were moved to `.local/results/kosmickrisp/cache-dedup/old/` first.
K: `bench.sh` with a wrapper running the built app as `Dota2Launcher --quiet <game>/dota.sh ...` (the overlay entry's
`app-like.sh`, pointed at `src/bin` until the install); M: `bench.sh` alone. 22:46-23:35.
Results:
- The cache build (`--kosmickrisp build`, Dota closed, all cores): 425.6 s (7 min 6 s; replay 342 s) against 7 min
  19 s (replay 420 s) for the old driver; 290,121,963 bytes against 6,689,783,152 (23 times smaller; foz file 246.7 MB,
  its index 41.3 MB, Mesa's key index 2.1 MB). 645,936 entries: 7,035 text entries (57.9 MB stored, 287.3 MB unpacked,
  no two alike) and 638,901 shader entries (152.6 MB stored, about 240 bytes each, none with a text inline); counted
  in memory with `cache-dedup/cachestat2.c`. A first build, refused by the app's check, gave the same bytes.
- First start on the cache as built (cold for Mesa's cache; Apple's Metal cache for Dota as the earlier runs left it,
  the texts being the same as before, as in the overlay entry): `dd-first3`, the Mac idle for 11 minutes: 76.26 FPS,
  1% low 42.86, worst frame 27.72 ms, 2 hitches (baseline 76.64 / 43.03 / 27.85 / 2). Two earlier first starts ran
  while the Mac was in use (input 5-19 s before, avconferenced and a video encoder at 40-50% CPU in `dd-first`,
  NotificationCenter at 27-39% in `dd-first2`): 72.13 / 40.28 / 30.55 / 3 and 73.90 / 42.08 / 28.24 / 2, every 100-tick
  segment of the window 3-5% slower, not a hitch. For the second and third first start the cache files were cut back
  to their size after the build (append-only; each first start adds 27 shader and 6 text entries for game pipelines
  outside the tier, as the old cache held them too). No warm run added a byte to the cache.
- Warm against MoltenVK, 4 interleaved pairs (`dd-kk-1`..`4`, `dd-mvk-1`..`4`): 75.93 / 75.94 / 76.26 / 75.58 against
  77.94 / 78.18 / 78.83 / 78.23 FPS; 1% low 42.24 / 42.25 / 42.67 / 36.61 against 40.47 / 42.53 / 42.59 / 37.84; worst
  frame 29.14 / 27.31 / 27.93 / 40.96 against 27.83 / 27.50 / 27.44 / 34.94 ms; hitches 2 / 2 / 2 / 5 against
  4 / 3 / 3 / 4. Round 4 was disturbed for both (NotificationCenter in the fight). MoltenVK ran about 1 FPS below the
  afternoon's 79.2-79.7, so the old driver was run too:
- Old against new driver, 4 interleaved pairs (`ab-old-*`: the installed app with `5713a28b` and its cache; `ab-new-*`;
  the stamp swapped before each run, the launcher log naming the right driver every time): 76.16 / 76.35 / 75.86 /
  75.93 (mean 76.08) against 75.67 / 76.12 / 75.97 / 76.45 (76.05); 1% low 43.33 / 40.33 / 42.13 / 41.86 against
  41.23 / 41.04 / 43.22 / 43.53; worst 28.01 / 29.17 / 28.62 / 27.48 against 28.39 / 28.81 / 27.31 / 27.47 ms; hitches
  2-3 both.
- The load work: the build run again on a full cache replays all 352,578 objects as hits (8 threads, no byte
  written): new 16.1 and 15.4 s, old 26.4 s (the first read of its 6.7 GB in hours) and 15.8 s. In the game the
  loading screen (console, 1 s steps) took 9-18 s (new, 4 runs) against 11-14 s (old, 4 runs), MoltenVK 15-19 s, and the
  game's clock at the replay's first frame 14.3-24.0 s against 15.9-19.2 s: too noisy here to tell the two apart.
- Picture: screenshots 30 and 34 s into a run (`shot-new`, 76.03 FPS; `shot-mvk` 78.87) show the fight drawn as on
  MoltenVK. Every K run: "Loaded video settings config", no "Graphics Device changed", `video.txt` unchanged, MoltenVK's
  `shaders.cache.blob` put back by `kk-launch` and equal to `caches/blob.sha` at the end.
Meaning: the cache is 4% of its size and builds about 13 s faster; frames, lows and hitches are those of the old driver;
a full cache read costs the same when the file is in memory and less when it is not.
Verdict: KEEP. Installed: `make install` (the app in /Applications carries driver `31d93fe5`; `--kosmickrisp`: "cache
built (bytes: 290121963)"). The old cache (6.69 GB) stays in `.local/results/kosmickrisp/cache-dedup/old/` for the
owner to delete.
Limits: one window; the start time in the game not resolved; a miss path (a text missing on disk) was not forced in
the game, only read in the code; shader quality 1 and the full set not built with the patch; a start by Steam itself
not run with it. Data: `.local/results/kosmickrisp/cache-dedup/` (logs, scripts, screenshots), runs `bench-dd-*`,
`bench-ab-*`, `bench-shot-*`.

Amended 2026-12-01 (code review, no game run): a text the disk cache no longer has (evicted, or its queued write lost)
stayed marked as stored, so that process never wrote it again; the load now clears the mark and the next
serialization writes the text. Driver `3d777ca182046228`; its cache, built by the installed app, has the same
290,121,963 bytes. The numbers above are the earlier driver's.

## 2026-11-30 - The UI's JavaScript engine: interpreter-only by default, `+v8_jitless 0` against stock (Steam in Offline Mode; 8 runs in 4 interleaved pairs) - NO DIFFERENCE; whether the variable took effect is not verified

Hypothesis: the heaviest main-thread frames are UI work, and code V8 generates at run time is translated again by
Rosetta, so an interpreter-only engine might be steadier.

Read from the libraries first: it already is. `libv8system.dylib` (Valve's wrapper, the only caller of
`v8::V8::SetFlagsFromString`) builds the flags at 0x2c38-0x2d08: `--stack-size` from `v8_stack_size` (384 kB),
`--disallow-code-generation-from-strings` always, and `--jitless` when the console variable `v8_jitless` is non-zero;
its default is 1 (0x3c54; flags 2, probably development-only). V8 is 11.9.169.6, a normal build; no launch option or
environment variable reaches its flags. So the only test left is the reverse, the JIT on.

Method: `experiments/bench.sh`, the fight window, the owner's settings, MoltenVK with the app's caches, warm, clean
machine (206 GB free, nothing else running), `+v8_jitless 0` as a game argument against none.

| Pair | stock avg / 1% low / worst | `+v8_jitless 0` avg / 1% low / worst |
| --- | --- | --- |
| 1 | 79.55 / 42.51 / 27.2 ms | 79.29 / 41.86 / 29.2 ms |
| 2 | 79.59 / 43.25 / 26.8 ms | 79.04 / 42.01 / 27.9 ms |
| 3 | 79.32 / 42.20 / 28.2 ms | 79.17 / 42.72 / 27.1 ms |
| 4 | 78.99 / 39.24 / 30.3 ms | 79.34 / 43.34 / 28.7 ms |

Verdict: NO DIFFERENCE (average 79.0-79.6 against 79.0-79.3, 1% low 39.2-43.3 against 41.9-43.3). Not verified:
that the variable was applied; the console log shows no line about it, and a development-only variable may be ignored
in a retail build or read before the command line is. Either the JIT changes nothing here or it never switched on;
both leave nothing to use. Runs: `bench-v8-*` in `.local/results/bench-summary.tsv`.

## 2026-11-30 - Fixed 144 Hz against variable refresh, switched in macOS between runs (Steam in Offline Mode; 8 runs, 4 of them disturbed) - NOT VALID: in exclusive fullscreen the game picks the display mode itself; the evening's lower level was a runaway script, not the display

Question: stock runs were at 73-77 FPS in the evening against 79.2-79.7 in the afternoon (entry below); in between the
owner switched on Adaptive Sync on the monitor and chose the variable-refresh mode in macOS. Is that the cause?

Method tried: the display (2560x1440) lists two 144 Hz modes, id 100 (variable, 48-144 Hz by `NSScreen`'s refresh
intervals) and id 101 (fixed 144 Hz). A small tool set one or the other before each run
(`CGConfigureDisplayWithDisplayMode`, for the session), 4 interleaved pairs of `bench.sh`, and read the mode back 28 s
into the run.

- The mode read during the run was id 100 (variable) in every run that stayed fullscreen, also after 101 was set: the
  game, in exclusive fullscreen, sets the display mode itself. The one run that read 101 had lost fullscreen
  (swapchains of 2560x1412 and 2560x1022). So both variants ran in the same mode and the series compares nothing.
- 4 of the 8 runs were disturbed (swapchain recreated mid-run at 1920x1080 or window sizes; frames of 660-1,210 ms,
  12-76 hitches); one run stood for 5 minutes. Cause found afterwards: the disk was filling and ran full at 21:26
  (a 221 GB scratch file written by a script the session had left running since 20:46). In two runs the swapchain
  changed at the second the mode was read back, so that read may have added to it; do not read the mode during a run.
- The 4 undisturbed runs, all in mode 100: avg 75.2-76.3 FPS, 1% low 37.6-43.0, the evening's level.
- Afterwards: `video.txt` unchanged, the caches valid (`--info`), the display back on mode 100.

Verdict: NOT VALID as a comparison. What macOS's Displays setting says does not reach the game in exclusive
fullscreen. The question itself is answered another way: with the scratch file removed and Adaptive Sync still on
(mode 100, variable), 3 stock runs give 78.8-79.2 FPS, 1% low 40.7-42.8 (`bench-clean-stock-*`), the afternoon's
level. The evening's drop was the runaway script; variable refresh costs no FPS in the benchmark. Whether it changes
what is seen on screen is not something the benchmark measures. Runs: `bench-vrr-*`
in `.local/results/bench-summary.tsv`, mode readings in `.local/results/vrr/`.

## 2026-11-30 - The job pool's size, `-threads` 5 / 7 / 8 against the stock 11 (Steam in Offline Mode; 1 check run, 24 timed runs in 2 disturbed series, then 8 clean runs in 4 interleaved pairs) - SMALL GAIN with 8: average about 1% higher, 1% low about 1.5 FPS higher; worst frames the same

Hypothesis: the game sizes its job pool to every core (8 performance + 4 efficiency), so the main thread sometimes
waits on a job that landed on an efficiency core; a pool no larger than the performance cores gives steadier frames.

Read from the libraries first (no run): the pool ("GlobPool") is created in `libengine2.dylib` (0xd7f40) with
physical cores - 1 threads (`libtier0.dylib` 0x51ee0), 11 here. The game's core-type modes (`thread_pool_option`,
`GlobalThreadPoolMode` in `boot.vcfg`, `Engine2/ThreadPoolCoreTypeRequest` in `gameinfo.gi`: performance, efficiency,
split, ...) all give 11 on this Mac: its CPU detection reads only `hw.ncpu`, `hw.physicalcpu` and `hw.logicalcpu`,
so it never learns which cores are which, and it sets no QoS class on the pool's threads. The one stock switch is the
launch option `-threads N` (looked up by hash; `-threads 0` starts no pool: do not use).

Method: `experiments/bench.sh`, the fight window, the owner's settings (2560x1440, FSR, render scale 0.8), MoltenVK
with the app's caches, warm, AC, High Power, Dota 6998; variants interleaved run by run. Check run: `sample` of the
game with `-threads 7` shows 6 `GlobPool` threads (N - 1), 11 `Async Pipeline` and 5 `VKRenderThread` as before, so the
option works and changes only the job pool.

| Variant | Pool threads | Runs | Avg FPS (range) | 1% low (median, range) | 0.1% low (median) | Worst frame (median) |
| --- | --- | --- | --- | --- | --- | --- |
| stock | 11 | 8 | 73.3-76.7 | 43.5, 41.4-44.1 | 36.5 | 27.4 ms |
| `-threads 8` | 7 | 5 | 77.2-77.7 | 43.6, 40.9-44.7 | 36.7 | 27.3 ms |
| `-threads 7` | 6 | 8 | 76.0-77.7 | 43.7, 41.0-44.7 | 36.4 | 27.5 ms |
| `-threads 5` | 4 | 3 | 74.2-75.7 | 43.6, 43.0-44.0 | 36.4 | 27.5 ms |

- Series 1 (3 cycles: stock, 7, 5): 7 was ahead of stock in every cycle and on every number (1% low 43.4-43.7
  against 41.4-42.6). Series 2 (5 cycles: stock, 8, 7) did not repeat that: 1% low 43.4-44.1 stock, 40.9-44.7 for 8,
  41.0-44.7 for 7; each variant has one run with a 32 ms frame.
- The average is higher with 8 in all 5 cycles of series 2 (77.2-77.7 against 76.0-76.7, about 1 FPS, median frame
  12.71 against 12.91 ms); 7 is between; 5 is lower than stock (median frame 13.40 ms).

Both series above were disturbed: a scratch script left running by the session (20:46-21:26, one busy core writing
a 221 GB file until the disk was full) ran through all of them, which is why stock is at 73-77 FPS there against
79.2-79.7 in the afternoon. All variants shared it, but a busy core can favour a smaller pool, so the comparison was
repeated on the clean machine (file removed, 206 GB free; 3 stock runs first: 78.8-79.2 FPS, the afternoon's level):

| Pair | stock avg / 1% low / worst | `-threads 8` avg / 1% low / worst |
| --- | --- | --- |
| 1 | 78.88 / 40.11 / 28.4 ms | 79.18 / 42.52 / 27.9 ms |
| 2 | 78.73 / 41.56 / 28.7 ms | 79.50 / 42.04 / 27.4 ms |
| 3 | 78.75 / 40.58 / 30.4 ms | 79.79 / 43.00 / 28.2 ms |
| 4 | 79.02 / 41.73 / 27.6 ms | 79.79 / 42.68 / 28.4 ms |

`-threads 8` is ahead in all 4 pairs: average 79.2-79.8 against 78.7-79.0 FPS (median frame 12.33-12.50 against
12.48-12.65 ms), 1% low 42.0-43.0 against 40.1-41.7 (the 3 stock runs just before: 40.7-42.8). Worst frames 27-30 ms
on both.

Verdict: SMALL GAIN, about 1% in the average and about 1.5 FPS in the 1% low with a pool of 7 (4 clean pairs, one
window); the worst frames do not change, so the hypothesis that the pool causes the stalls is not supported. Nothing
for the app (it has no tuning switches); a user may add `-threads 8` to Steam's launch options at no cost. The
disturbed series' numbers (the table above) are kept for the record only.

Not checked: other windows (`fresh`, `blast`), `-threads 7` and 5 on the clean machine, the option on KosmicKrisp.
Runs: `bench-th-*`, `bench-th2-*` (disturbed), `bench-clean-stock-*`, `bench-th3-*` (clean) in
`.local/results/bench-summary.tsv`; the sample in `.local/results/threads/`.

## 2026-11-30 - The Steam overlay on KosmicKrisp: presenting through a Metal 3 command buffer (Steam in Offline Mode; 11 overlay check runs, 44 timed runs in 5 interleaved series, 1 driver build with its cache) - WORKS: Shift+Tab opens the overlay; avg 76.2-76.5 against MoltenVK's 79.2-79.7 FPS, as before

Hypothesis: the overlay does not open on KosmicKrisp (entry below, "KosmicKrisp started by Steam...") because the
driver never makes the Metal call Steam's overlay hooks; presenting the drawable through a Metal 3 command buffer
makes it open without costing frame time.

**The cause, read and then measured.** Steam's `gameoverlayrenderer.dylib` (universal; read with `strings` and `nm`,
not modified) swizzles `-[_MTLCommandBuffer presentDrawable:]` (also `...atTime:`, `...afterMinimumDuration:`,
`addScheduledHandler:`) and the GPU family's `commit` (`AGXG16XFamilyCommandBuffer`); it draws in that command
buffer's commit. Its log (`STEAM_OVERLAY_LOGGING=1`, `/tmp/gameoverlayrenderer.<pid>.log`) shows the same hooks
installed on both drivers, but only on MoltenVK does its renderer start (`ValveGetScreenSize`, `SetScaleFactors`) and
its hot key work. Upstream Mesa's hardware path also presents with `[drawable present]`
(`wsi_metal_swapchain_queue_present`); the `presentDrawable:` blit is its software-driver path. So `MESA_KK_WSI`
unset (candidate B) cannot help, and was not run.

**The check without the owner.** `bench.sh` with the overlay library in the game (`INJECT` on MoltenVK;
`STEAM_DYLD_INSERT_LIBRARIES` through `kk-launch`, as Steam passes it), `SteamGameId=570` and the log on, and a
small tool posting Shift+Tab to the game's process (`CGEventPostToPid`) mid-replay, with screenshots before and after
(`.local/results/kosmickrisp/overlay/`, `ov-key.sh`, `shifttab.swift`). With Steam offline the overlay opens ("Disconnected"
over the game). MoltenVK: opens, its log says "Enabling overlay", closes on the second Shift+Tab. Shipped driver
(`6a7b26b2`): nothing, not even the hot key in its log (the owner's report reproduced).

**Candidate A, its parts measured apart.** In `direct` mode, present through a command buffer of a Metal 3
`MTLCommandQueue` on the same device: the Metal 4 queue signals an `MTLEvent` after the frame, the Metal 3 command
buffer waits on it (`encodeWaitForEvent:`), calls `presentDrawable:` and commits. Same window, warm, no overlay
library, the same driver binary and Mesa cache for the variants (a scratch cache warmed on the window; avg FPS, 1%
low, hitches per run):
- A with `signalDrawable:` kept on the Metal 4 queue (4 series, 9 runs): 72.6-74.7, 1% low 31.0-36.7, 9-14 hitches;
  the same binary with the old `[drawable present]` 75.9-76.5, 38.6-43.7, 1-4. About 3 FPS slower; the overlay opens.
- Without the event wait (2 runs): 76.65 / 76.39, 1% low 44.0 / 43.3, 2 hitches; the overlay opens. Not taken: the
  Metal 4 header says Metal does not guarantee that command buffers committed after `signalDrawable:` execute before
  presentation, so the overlay's own drawing could miss its frame.
- Without `signalDrawable:`, the event wait kept (2 + 3 runs): 76.13 / 76.39 / 76.07 / 76.15 / 76.38 (mean 76.22),
  1% low 39.2-43.2, 2-4 hitches; the old present in the same rounds 75.91 / 76.29 / 76.31 / 76.59 / 76.71 (mean 76.36),
  38.6-43.4, 2-4; the shipped driver with its full cache 72.42 (first of the series, p50 13.9 ms: an outlier) / 76.16 /
  75.96; MoltenVK 79.15 / 79.71 / 79.28. The overlay opens, draws over the game and closes; the frames before and
  after it are drawn correctly (screenshots). Every rendering command is ordered before the present by the event,
  the overlay's too. This is the shipped form.

**In the product.** `patches/kosmickrisp/0019-metal-wsi-present.patch`: `direct` now presents this way (no new
value: the shim still sets `MESA_KK_WSI=direct`, `shim.c` unchanged; `signalDrawable:` and `[drawable present]` stay
as the fallback when the Metal 3 queue or the event cannot be made). `make kosmickrisp` (Mesa fetched again,
19 patches), `make -C src test` (559 + 57 checks), `make install`; driver `5713a28b82dcbd14`; `--kosmickrisp build`
with Dota closed: 7 min 19 s, 6.69 GB. The app's launch path (`--quiet`, the installed app, Steam offline):
- first start on that cache: 76.64 FPS, 1% low 43.0, worst frame 27.9 ms, 2 hitches;
- 3 interleaved pairs: 76.53 / 76.25 / 76.15 against MoltenVK 79.66 / 79.29 / 79.24 FPS; 1% low 41.6 / 43.7 / 42.5
  against 41.6 / 41.0 / 42.1; worst frame 28.2 / 27.5 / 28.0 against 29.1 / 29.6 / 27.8 ms; 2 hitches against 3-4
  (the old driver in "KosmicKrisp in the app": 76.2-76.7 against 79.6-79.9);
- with the overlay library passed as Steam passes it: Shift+Tab opens and closes the overlay; `video.txt` unchanged,
  no "Graphics Device changed", MoltenVK's `shaders.cache.blob` equal to `caches/blob.sha` afterwards.

Checked afterwards by the owner (same day): started by Steam itself with the new driver, Shift+Tab opens the overlay.

Not checked: the overlay used for longer than a few seconds (chat, browser),
and a start with Steam online. The old driver's Mesa cache (6.69 GB) was moved, not deleted, to
`.local/results/kosmickrisp/overlay/mesa-6a7b26b20323e85d/` (the build removes caches of other drivers).

Verdict: KEEP. The overlay opens on KosmicKrisp at no measurable cost. Data: `.local/results/kosmickrisp/overlay/`
(runs `ov-*`, series `s1`-`s4`, `p-*` in `.local/results/bench-*`).

## 2026-11-30 - KosmicKrisp started by Steam through the app's launch option, and Dota 6997 -> 6998 (1 start, Steam in Offline Mode) - WORKS; the Steam overlay does not open

The start that was still open in "KosmicKrisp in the app": Steam itself as the parent. No benchmark; one start by the
owner to the main menu and out (77 s), with the installed app (`/Applications`), the option on, the cache of that
entry (driver `6a7b26b2`, 6.69 GB), and Steam logged off (its connection log: first logon of that Steam run 21 s after
the game had quit). Launch option: `"/Applications/Dota 2 Launcher.app/Contents/MacOS/Dota2Launcher" %command% -high
-prewarm +map_enable_background_maps 0 +r_low_latency 1`.

- Steam accepts the quoted path with spaces in the app's name (unchecked until now, README "Install").
- Steam's `%command%` on macOS is `<game>/dota.sh` followed by Steam's own `+@panorama_min_comp_layer_dimension 0
  -prewarm_panorama` and the user's arguments (`launcher.log`); `kosmicKrispGameCommand` reads that shape.
- Without `--quiet` the app shows its window in this mode; with "Start Dota 2 automatically" off it waits for Play
  (10 s here). It then became `kk-launch`; Steam showed the game as running until it quit (content log: "App Running"
  16:05:32 to 16:06:59), so Steam tracks the process through the execv and the spawn.
- `shim.log`: loaded into `dota2`, KosmicKrisp through the bundled loader, the driver's device ID `00000064` reported
  as `1b0203f0`, `vkCreateInstance` and `vkCreateDevice` 0. No crash report.
- After the quit: the user's `video.txt` byte for byte as before (SHA-256), the installed MoltenVK `shaders.cache.blob`
  equal to `caches/blob.sha`, no kept copy left in the run folder.
- The Steam overlay does not open (owner: Shift+Tab does nothing). Cause read from the files, not measured: Steam's
  `gameoverlayrenderer.dylib` hooks `-[CAMetalLayer nextDrawable]` and `-[MTLCommandBuffer presentDrawable:]` (its
  strings: `steamoverlay_nextDrawable`, `steamoverlay_presentDrawable:`, `...afterMinimumDuration:`, `...atTime:`).
  MoltenVK presents through a command buffer. KosmicKrisp is on Metal 4, whose command buffers have no
  `presentDrawable:`; with `MESA_KK_WSI=direct` it presents with `[drawable present]` after `signalDrawable:`
  (`wsi_common_metal_layer.m`, `mtl_command_queue.m`), so the overlay's hook never runs. Upstream's blit path does
  call `presentDrawable:` on a Metal 3 command buffer, so the overlay may work with `MESA_KK_WSI` unset, at that
  path's cost (3.3 ms per frame in `nextDrawable`, entry "Where KosmicKrisp's extra frame time went"). Not tried:
  that, and presenting in `direct` through an empty Metal 3 command buffer. (Later the same day, entry above, "The
  Steam overlay on KosmicKrisp": the cause confirmed; upstream's hardware path also uses `[drawable present]`, the blit
  with `presentDrawable:` is its software path; `direct` now presents through a Metal 3 command buffer and the overlay
  opens.)
- Not checked: a start with Steam online.

Dota 6997 -> 6998 arrived minutes later (the owner went online; 47 MB, depots 373301, 381455, 373304). The second real
update: `--plan` in 1.6 s, "entries changed S0,M0,P0,G0,H0", stamp only (level 1), 0 new pipelines. Two things it showed:
- The next start (online, option still on) went to MoltenVK by itself: the KosmicKrisp cache's key held the game
  build, so it was "out of date (Dota 2 was updated)". The fallback works as designed.
- The key was too strict: nothing a shader depends on had changed, and the row asked for a new build of a 6.7 GB cache.
  Changed the same day: the game build is no longer in the key (driver, macOS build, installed list). After a Dota
  update the game starts on MoltenVK until the app's update check has run (`kosmicKrispTakesEffect` needs the stamp's
  build to be the game's); the cache is due only when that check changed the installed list. After the change and
  `--update`: cache "built" again without a rebuild (state only; no game start on KosmicKrisp with 6998 yet).

Also the same day, from a code review before the commit (no game run; `kk-launch` checked on a stand-in game folder):
the shim's fallback to Valve's MoltenVK could never work (with the run folder first in `DYLD_LIBRARY_PATH`, `dlopen`
of `libMoltenVK.dylib` by full path finds the shim again; forwarding to itself would overflow the stack), so
`kk-launch` now leaves the run folder out when the shim, the loader or the manifest cannot be read, and the shim
refuses itself as the fallback; `kk-launch` passes SIGTERM/SIGINT/SIGHUP on to the game and waits (the put-back then
runs); a second `kk-launch` keeps nothing (`kk-launch.lock`); the cache build reads only what its own replay wrote to
`shim.log`; a run with `GAME_DEBUGGER` or `STEAM_RUNTIME_PREFIX` goes to Steam's command.

Verdict: WORKS started by Steam (one start, offline), without the Steam overlay (fixed later the same day, entry
above). Data: `launcher.log`, `caches/kosmickrisp/shim.log`,
`.local/results/kosmickrisp/steam-start/` (`video.txt.before`).

## 2026-11-30 - KosmicKrisp answering the game with MoltenVK's features, limits and formats (Steam in Offline Mode, the app's launch path; 1 checked run + 3 interleaved cycles) - NO GAIN: the median frame moves 0.01 ms

Hypothesis (the untested candidate of the entry below): the game does less main-thread work when the shim reports
what MoltenVK reports. Experiment only (`.local/results/kosmickrisp/mirror/`, nothing in `src/`): a shim variant loads
a copy of Valve's MoltenVK beside the driver (a copy under another name: with the shim's folder first in
`DYLD_LIBRARY_PATH` the leaf name `libMoltenVK.dylib` loads the shim itself and the first try hung before the window),
asks it the same physical-device questions and answers the game with the conservative merge: features AND, `max*`
limits the lower, `min*`/alignment/granularity the higher, flags AND, driver identity MoltenVK's, format feature flags
AND (never more than KosmicKrisp has). Field names from the Vulkan registry (`gen.py`).

What the game asks (run `mr-v1`, `diff-game.txt`): `VkPhysicalDeviceProperties2` with subgroup and subgroup-size-control
properties; `VkPhysicalDeviceFeatures2` with 1.1/1.2 features, memory priority, subgroup size control and swapchain
maintenance1; format properties of 19+ formats; no image format query, no driver properties (driver ID / name are
never read; of the identity only `driverVersion`). Differences the game saw:
- Features: KosmicKrisp has `geometryShader`, `logicOp`, `shaderCullDistance`, `drawIndirectCount`, uniform/storage
  buffer array non-uniform indexing, `vulkanMemoryModel` (+ device scope); MoltenVK not. Memory priority: MoltenVK
  leaves the struct empty (its extension list has none), KosmicKrisp's answer kept.
- Limits (60 fields): descriptor limits are KosmicKrisp 1,048,576 per stage / set against MoltenVK 8-640 (sampled
  images 128 per stage, 640 per set, 8 bound sets, `maxPerStageResources` 159); geometry limits 0 on MoltenVK; vertex
  and varyings 31/124 against 32/128; `maxPushConstantsSize` 256 against 4096 and `maxUniformBufferRange` 64 KB against
  4 GB (KosmicKrisp's kept); `maxSamplerLodBias` 4 against 15; `optimalBufferCopyOffsetAlignment` 16 against 1;
  `timestampPeriod` 41.67 against 1 (kept). Subgroup operations 0xbf against 0x6ff.
- Formats: 19 differ (buffer features of a few formats, optimal-tiling bits of the depth and BC formats).

Check: the first run drew the fight at 38:42 with the whole HUD (screenshot), 3 hitches, no sign of cache misses (the
pipeline keys did not change measurably).

Warm, 3 interleaved cycles (V = mirror, A = shipped shim, M = MoltenVK; avg FPS / 1% low / 0.1% low / median ms /
worst ms):

| Run | Avg | 1% low | 0.1% low | Median | Worst |
| --- | --- | --- | --- | --- | --- |
| `bench-mr-v2` V | 76.94 | 41.25 | 33.60 | 12.76 | 29.76 |
| `bench-mr-a1` A | 76.72 | 42.26 | 36.08 | 12.78 | 27.71 |
| `bench-mr-m1` M | 79.28 | 41.56 | 35.77 | 12.45 | 27.96 |
| `bench-mr-a2` A | 76.76 | 42.02 | 36.40 | 12.85 | 27.47 |
| `bench-mr-v3` V | 76.87 | 42.74 | 35.93 | 12.72 | 27.83 |
| `bench-mr-m2` M | 79.26 | 42.05 | 36.52 | 12.45 | 27.38 |
| `bench-mr-m3` M | 79.47 | 38.53 | 25.23 | 12.41 | 39.63 |
| `bench-mr-v4` V | 76.10 | 42.85 | 34.93 | 12.95 | 28.63 |
| `bench-mr-a3` A | 76.54 | 42.41 | 36.30 | 12.83 | 27.55 |

(checked run `bench-mr-v1` V: 77.09 / 41.46 / 34.53 / 12.75 / 28.96.) Median frame V 12.81 against A 12.82 ms (mean of
3); MoltenVK 12.44. Below the 0.2 ms bisection threshold, so no bisection by group. V's 0.1% low and worst frame are
slightly worse (33.6-35.9 / 27.8-29.8 ms against 36.1-36.4 / 27.5-27.7), possibly the second Vulkan implementation
loaded in the process.

Verdict: NO GAIN. What the driver reports to the game (features, limits, subgroup and format properties, driver
version) is not what makes the game's main thread slower on KosmicKrisp. Not tested: the memory-priority struct and
the memory types (heap/budget was tested, entry below), and changing what KosmicKrisp itself does (the merge only
changes what the game is told). Data: `.local/results/kosmickrisp/mirror/` (`mshim.c`, `mirror.inc`, `gen.py`,
`diff-game.txt`, `game-v1.log`, series logs). State: shipped shim back in the app (cmp), `kosmicKrisp` preference
unset, the app's Mesa cache `mesa-6a7b26b20323e85d` (6.2 GB) reused unchanged in size, installed MoltenVK
`shaders.cache.blob` equal to `caches/blob.sha`.

## 2026-11-30 - The rest of KosmicKrisp's gap: where the main thread's extra half millisecond goes (Steam in Offline Mode, the app's launch path; 13 profiled runs, 4 one-variable series of 3 interleaved rounds, 1 driver build with its cache) - NOT CLOSED: the main thread runs the game's own code about 5% longer; no driver, shim, clock or scheduling change found closes it

Question (the owner's goal for the session: KosmicKrisp at least equal to MoltenVK in the fight window): the entries
below leave KosmicKrisp `direct` 0.4-0.5 ms of median frame behind MoltenVK at both resolutions. Find that time and
remove it. Leads in the owner's order: name the functions; the call path; compiler output for Rosetta; scheduling; the
driver's per-draw work on the thread that gates the frame.
Change (and how to revert): nothing kept. Tried and taken back: a driver patch `0020-keep-command-pool-upload-bos.patch`
(a command pool keeps 1,024 spare upload buffers instead of 32), built with `make kosmickrisp` into the app, and three
shim variants swapped into the app's bundle for single runs. Afterwards the app's driver, its Mesa cache and stamp
are the ones of the entry below again (driver `6a7b26b2`, checked with a KosmicKrisp start through the app: 76.76 FPS,
2 hitches, `bench-rv-k1`); the patch, its driver's 6.2 GB cache and stamp are kept in
`.local/results/kosmickrisp/app-ec6b-0020/` (delete when not needed). `vendor/kosmickrisp/src/mesa` still has 0020
applied with a marker that no longer matches `patches/`, so the next `make kosmickrisp` fetches Mesa again.
Scenario: build 6997, the owner's settings (2560x1440 fullscreen, render scale 0.80, FSR, shader quality 0,
`r_low_latency` 1), replay 9036234584, window 97250-98150, 10:45-12:35, all cores, Claude and Steam running. K: the
app's own launch path (`bench.sh` with `LAUNCHER=` a wrapper that runs `Dota2Launcher --quiet <game>/dota.sh ...`, the
option on for the run), the app's driver and the cache it built with Dota closed. M: `bench.sh` alone, the app's
MoltenVK caches. Scripts, traces and dumps: `.local/results/kosmickrisp/gap2/`.

Attribution (Time Profiler attached about 24 s after the start for 20 s; samples kept only inside ticks 97520-98150,
the same 631 frames in every run, aligned by the game's frame times and the trace's start time; 2 K and 2 M runs,
`bench-p2-*`, and 2 + 2 more with the process's memory map, `bench-p4-*`; per frame):
- Frame 13.32 against 12.82 ms with the profiler attached. The main thread is on the CPU 10.59 against 10.05 ms, off it
  2.73 against 2.77 ms; no render thread is busier than 27% (K's busiest) or 18% (M's). The main thread gates the frame
  on both, and the gap is its extra CPU time. (`sample` counts the main thread as running about 96% on both; the
  profilers disagree on the level, not on the difference.)
- Total CPU of the process the same: 70.5-71.6 against 70.5-71.7 ms per frame, 5.3-5.4 against 5.5-5.6 busy threads.
  MoltenVK's encoding runs on its dispatch threads (`libdispatch`, 7.3 ms), KosmicKrisp's inline on the game's render
  threads (+4.4 ms there).
- Where the main thread's leaf instructions are (native PCs mapped to Rosetta's translations with `vmmap`): the game's
  `libclient` 4.19 against 3.79 ms (+0.40, +10.6%), `libpanorama` 0.90 against 0.83, Rosetta's runtime 0.74 against
  0.78 (NOT more: the "+0.7 ms in Rosetta's runtime" of the 8 s `sample` in the entry below did not reproduce), the
  driver's own code 0.06-0.07. Both drivers map the same Rosetta translation files (`/var/db/oah/...`), so the game's
  translated code is identical.
- By frame phase (top-down call tree of the main thread): the client systems' update (`libengine2` -> `libclient`
  0x2e7c79 -> a loop of indirect calls at 0x2a9959) +0.40 ms, each system 15-50% longer, not one hot spot (the top 20
  of 1,395 code blocks hold 0.33 of 1.23 ms of increases); the UI phase +0.26; one other phase -0.23; the render
  phase +0.17, of which `vkCmdBlitImage` through Mesa's `vk_meta` 0.13-0.15 ms (MoltenVK only records it there); the
  scene phase -0.12.
- Work moves between threads, consistently in every run: on K the job workers do 1.6 ms less scene-system work
  (15.9-16.2 against 17.5-17.8 ms), the UI work moves from the workers (1.8-1.9 against 2.1) to the main thread
  (2.04-2.13 against 1.74-1.83), and the main thread's client work grows (8.66-8.74 against 8.16-8.20).
- Not the clock: an arm64 probe timing 1,000,000 dependent adds every 5 ms during the window reads the same P-core
  clock on both, median 3.92 GHz (3 runs each, `bench-fq-*`).
- Not more stalls: Instruments' CPU Counters (bottleneck mode) give the main thread the same mix on both (16.9 / 50.4 /
  22.6 / 9.6% against 15.7 / 52.2 / 22.1 / 9.5%; 1 run each, whole trace).
- Not cluster load: MoltenVK's main thread shares its 4-core cluster with more busy threads (1.81-1.85 against
  1.56-1.59 on average). Not priority: `ps -M` in the window, main thread 37, workers 31, a few at 47 on both;
  KosmicKrisp adds 13 idle threads (`bench-ps-*`).
Lead by lead:
1. Named: above. The extra is the game's own main-thread code, plus about 0.12 ms more of driver calls on it.
2. Call path: the Khronos loader is on no stack in any trace; the game takes device functions through
   `vkGetDeviceProcAddr`, so they reach the driver's entry points directly. The driver's dispatch trampolines
   (`kk_cmd_tramp_*`) and everything under them take 0.14-0.15 ms per frame on the main thread, Apple's Metal layers
   included. Nothing measurable to remove; not built.
3. Compiler output: the driver's own code on the main thread is 0.06-0.07 ms per frame, so a faster driver build can
   take at most a few hundredths of a millisecond off the frame, below MoltenVK's run-to-run spread (about 0.15 ms of
   median). Not built.
4. Scheduling: same clock, same priorities, no saturated render thread, fewer co-running threads on K (above).
5. The driver's work on the gating thread, and what it tells the game:
   - Upload-buffer churn: the render threads made new Metal heaps every frame (`kk_alloc_bo` from
     `kk_upload_descriptor_root` 0.09 ms, freed past 32 spares at each command buffer reset; KosmicKrisp's process has
     9,035 GPU mappings against MoltenVK's 571). Patch 0020 cut it to a third (0.030 ms, `bench-bo-tk1`). The app built
     the new driver's cache in 7 min (6.7 GB). Series `bench-bo-*`: first start on the prebuilt cache k0 77.56 FPS /
     1% low 42.80 / 0.1% low 35.30 / worst 28.33 ms / 3 hitches; warm k1-k3 76.56, 76.66, 76.72 FPS, 1% low 42.93,
     39.48, 42.89, 0.1% low 34.44, 25.36, 35.89, median 12.88, 12.80, 12.86 ms, worst 29.03, 39.44, 27.87 ms; M m1-m3
     79.83, 79.46, 79.55 / 42.21, 40.73, 40.38 / 35.85, 36.60, 33.76 / 12.32, 12.40, 12.49 / 27.89, 27.32, 29.62.
     The main thread's time did not move (10.66 ms on the CPU). NO MEASURABLE GAIN.
   - What the driver reports (a dump through the app's shim against Valve's MoltenVK): the memory budget from the
     Mac's free memory (8.7-17 GB, varying) against MoltenVK's fixed 19.07 GB, the heap 19.07 against 25.8 GB,
     `maxMemoryAllocationCount` 4,096 against 1,073,741,824, `maxUniformBufferRange` 65,536 against 4,294,967,295,
     `maxPushConstantsSize` 256 against 4,096, `minUniformBufferOffsetAlignment` 64 against 16, one memory type against
     four. Shim variants, one each, 3 interleaved rounds with the plain shim (A) and MoltenVK:
     B, MoltenVK's heap and budget (`bench-bu-*`): 76.09, 75.50, 76.19 FPS against A 76.41, 76.70, 76.63 and M 79.20,
     79.20, 79.53 (the game read only the heap, never the budget); C, `maxUniformBufferRange` 4 GB (`bench-lc-c*`):
     76.18, 76.44, 76.52; D, `maxMemoryAllocationCount` as MoltenVK (`bench-lc-d*`): 76.84, 76.34, 76.44; A 76.68,
     76.50, 76.53; M 79.10, 79.85, 79.40. NO DIFFERENCE from any. (Driver: only reported values; nothing else reads
     them.)
   - The main thread's own driver calls (0.12 ms more than MoltenVK's): moving the encoding of primary command buffers
     off the recording threads was measured on 2026-11-30 (deferred recording, entry below) with no gain.
Meaning: KosmicKrisp's remaining 0.4-0.5 ms per frame is the game's main thread doing about 5% more CPU work in its
own code (client systems, UI), with identical translated code, clock and stall mix, while the total CPU work of the
process is the same; part of it is work the main thread takes over from the job workers (UI), part is longer client
systems. The driver's own share on that thread is about 0.12 ms, and the measured ways to move or shrink it gave
nothing. What makes the game's code take longer under KosmicKrisp is not identified: candidates left are the game
deciding differently from something else the driver reports (features, formats, driver ID; not tested), and memory
effects of the driver's 16-times-more GPU mappings that the counter mix does not show.
Verdict: TARGET NOT MET; STOPPED because every lead is measured and the attribution names nothing further a driver or
shim change was found to remove. KosmicKrisp stays as shipped (3-4% behind on average, level on the 1% low).
Limits: one window, the owner's settings only; counter and clock data 1 run per driver and 3 runs each; profiled runs
are perturbed (attaching costs a hitch, `vmmap` stops the game about 3 s; those runs are used for shares only);
System Trace was not usable (it wrote 45 GB of temporary files in minutes, removed; `bench-st-m1` aborted).
Data: runs `bench-p1-*` .. `bench-p5-*`, `bench-bo-*`, `bench-bu-*`, `bench-lc-*`, `bench-fq-*`, `bench-ps-*`,
`bench-rv-k1`; `.local/results/kosmickrisp/gap2/` (scripts `run.sh`, `align.py`, `wcmp.py`, `leafmap.py`, `topdown.py`,
`freq.c`, `vkdump.c`; traces, memory maps, dumps, shim variants); `app-ec6b-0020/` (patch 0020, its cache).

## 2026-11-30 - KosmicKrisp in the app: the driver build, the shim, the start and the cache built with Dota closed (Steam in Offline Mode; the app's launch path without Steam as its parent; 1 first start, 3 interleaved pairs) - WORKS, as measured in the experiment: avg 76.4 against 79.7 FPS, 1% low 42.8 against 42.3, worst frame about 1.4 ms longer

Hypothesis (the owner's decision of 2026-11-30: ship KosmicKrisp as an experimental opt-in option): the best
configuration of the entry "Where KosmicKrisp's extra frame time went" can be built and run by the app itself, with no
environment variable as a switch, nothing written into the Dota install or Steam's settings, and the cache built with
Dota closed.
Change (and how to revert): the app's option (MAINTAINING, "KosmicKrisp (experimental)"): `src/kosmickrisp/`
(`shim.c`, `kk-launch.c`, `build-driver.sh`), `patches/kosmickrisp/`, `src/launcher/KosmicKrisp.swift`, texts and
decisions in `Help.swift`, `make kosmickrisp`. Revert: untick the option; remove `vendor/kosmickrisp` and run `make`;
"Remove the shader caches" removes `caches/kosmickrisp/`.
Checks without the game (M4 Pro, macOS build 26B131, Dota 6997, all cores, 09:00-09:25):
- The patches reproduce build E: Mesa `674c54fd` + `patches/kosmickrisp/` gives exactly the working tree of
  `mesa-porte` (diff of both against `467db89f` byte-equal). `make kosmickrisp` from fetched sources at pinned commits:
  2 min 59 s with fetches. The driver and loader are x86_64, link only `/usr/lib` and `/System/Library`, carry no checkout
  path. The driver is not byte-equal to build E's (another LC_UUID), so it has its own Mesa cache; none of the
  experiment's caches could be reused.
- The shim (a stand-in x86_64 probe that `dlopen`s `libMoltenVK.dylib` as the game does): Vulkan 1.2, device ID
  `1b0203f0` (driver's own `64`), 73 device extensions (MoltenVK lists 85; the driver lacks 12 of them, as in the
  experiment). Without its configuration it forwards to Valve's MoltenVK unchanged. `cachetool` against Valve's
  library reads `device=0x1b0203f0`, which the build stores (the ID holds the macOS version, FINDINGS 2026-11-25).
- `kk-launch` against a copy of the game's `dota.sh` on a stand-in binary: the same working folder, arguments,
  `ulimit -n` 2048/2048, stack 2,097,152, the two GL variables, the restart on exit 42; `DYLD_LIBRARY_PATH` the same
  with the run folder first; `STEAM_DYLD_INSERT_LIBRARIES` becomes `DYLD_INSERT_LIBRARIES` as in the script.
- The cache build (`Dota2Launcher --kosmickrisp build`, the same function as the row's button, in the app's real data
  folder): device ID 3 s, derivation 83 s (1,741,379 pipelines, quality 0), replay of the installed first tier
  (349,996 pipelines: 352,578 objects with the compute pipelines and modules) on 8 threads 420 s, 504 s in all. Mesa's
  cache 6,689,783,152 bytes (19,114 per pipeline; the row's estimate uses 19,020); Apple's Metal folder for Dota 244 ->
  434 MB (under its 1 GiB cap). The derived database (1.9 GB) is removed at the end. The shim's log names the bundled
  loader and driver and "reported 1b0203f0" for the replay process.
- `make -C src test`: 558 checks pass (the key and its due reasons, the row's states, the start decision, Steam's
  command shapes, the refusals and texts, the cleanup). The window in `--preview` in every state of the row; an app
  copy without the helper folder shows no row and `--kosmickrisp` says it has no driver.
In the game (10:03-10:25, Steam in Offline Mode, the owner away; build 6997, the owner's settings: 2560x1440 fullscreen,
render scale 0.80, FSR, shader quality 0, `r_low_latency` 1; replay 9036234584, window 97250-98150). K went through the
app's own launch path: `bench.sh` with `LAUNCHER=` a wrapper that runs the built app as `Dota2Launcher --quiet
<game>/dota.sh <arguments>`, which is what Steam's launch option runs, with the option on (`defaults write ...
kosmicKrisp`, removed after each run); only Steam as the app's parent and the overlay (`STEAM_DYLD_INSERT_LIBRARIES`)
were missing. M: `bench.sh` alone, the app's MoltenVK caches. The launch option itself was not set (the owner's to do).
- Every K run: the app logged "the game starts on KosmicKrisp" and became `kk-launch`; the shim's log in `dota2`:
  "reported 1b0203f0, Vulkan 1.2"; the game: "Creating render device ... DeviceId 0x1B0203F0", "Loaded video settings
  config", no "Graphics Device changed"; `video.txt` not changed in any run (bench.sh's check). Only
  `user_convars_0_slot0.vcfg` (and its `_lastclouded`) changed, as in every MoltenVK run.
- Found: on KosmicKrisp the game rejects MoltenVK's `shaders.cache.blob` ("UUID mismatch in pipeline cache blob ...
  will start fresh") and writes its own data into it when it quits. In the first series (`kka`) the app's next start
  saw the changed file, put back its kept copy (seconds, correct) and then, with `--quiet`, opened its window instead
  of starting the game: k1 and k3 hit the 300 s watchdog with no frames, and m0, run on the file KosmicKrisp had
  written, was cold (75.3 FPS, 1% low 19.9, 16 hitches). Fix (kept): `kk-launch` clones the file into the run folder
  before the start and puts it back (copy, rename) after the game when it changed. In the second series (`kkb`) it said
  so after every K run, and every next start found the caches valid. The game's index file `shaders.cache` changed
  (its own; MoltenVK's runs after it were normal).
- Results (second series; first start from the first series, before the fix, which does not touch it):

| | K first start on the prebuilt cache (kka-k0) | K warm (kkb-k1, k2, k3) | M MoltenVK, app's caches (kkb-m1, m2, m3) |
| --- | --- | --- | --- |
| avg FPS | 76.96 | 76.71, 76.20, 76.37 | 79.87, 79.78, 79.59 |
| 1% low FPS | 41.92 | 43.19, 41.99, 43.27 | 42.89, 43.25, 40.89 |
| 0.1% low FPS | 35.71 | 35.36, 34.27, 33.93 | 36.68, 36.72, 35.29 |
| median frame, ms | 12.77 | 12.84, 12.92, 12.87 | 12.31, 12.37, 12.36 |
| 99th percentile, ms | 21.31 | 20.28, 19.89, 20.25 | 19.38, 19.71, 19.13 |
| worst frame, ms | 28.01 | 28.28, 29.18, 29.47 | 27.26, 27.23, 28.34 |
| hitches | 2 | 2, 3, 2 | 4, 4, 4 |

  Warm-ups: kkb-m0 80.28 / 43.61 / worst 26.64 (not counted). The first series' valid runs agree (kka-k2 76.40 / 43.48 /
  28.51; kka-m1-m3 80.04-80.36 / 42.55-43.56 / 26.56-27.16).
Meaning: the app's own build of the driver, its shim, its launch path and its cache built with Dota closed give what the
experiment measured: about 4% lower average (0.5 ms of median), the 1% low level with MoltenVK's, worst frames about 1.4
ms longer, fewer hitches; the first start on the prebuilt cache is as good as a warm one (2 hitches, worst 28 ms).
Verdict: KEEP as the experimental opt-in option (the owner's decision); not a gain over MoltenVK.
Limits: one window, 3 pairs; the app started by a wrapper, not by Steam: what Steam passes as `%command%` (dota.sh or
the binary; both handled) and the Steam overlay with the shim are untested; Game Mode not looked at (both from the
real install, so both get it); shader quality 1, the full set and a Dota or macOS update with the option on are untested.
Data: `launcher.log` (2026-11-30 09:15-10:25), `caches/kosmickrisp/` (stamp, shim log), runs `bench-kka-*`, `bench-kkb-*`.

## 2026-11-30 - Steam's Linux pipeline list as the source of KosmicKrisp's shader cache (Steam in Offline Mode, the clone; 2 untimed game runs, 1 replay of a list sample) - PARTLY: a list record for 555 of 616 game pipelines (90.1%), 555 of 623 driver keys in the replay; the app's derived tier has 613

Question: the entry of 2026-11-26 showed the Linux list cannot be turned into MoltenVK pipelines (state left dynamic,
links to missing parts, render passes, D24S8). On KosmicKrisp the game uses extended dynamic state by itself when the
shim does not limit the driver to Vulkan 1.2, and dynamic state is not in the driver's key. Do the list's records hit
the keys the game produces there? Measurement with a known method; no cache built for use, the app unchanged.
Change (and how to revert): none in the real install, `src/` or the app. Two runs of the clone through Steam in Offline
Mode with the shim's real-driver setting; afterwards `kk-check.sh restore` (Apple's Metal cache folder `diff -rq` equal to
`metal-cache-backup/`, the clone's `libMoltenVK.dylib` Valve's by SHA-256, no `video.txt` in the clone), the owner's
`video.txt` equal to `usercfg-backup-22/` after each run. Revert: delete `.local/results/kosmickrisp/linux-list/`.
Material (private, git-ignored; counts only here): the list fetched on the Mac with no account (Valve's `steamcmd` for
macOS from Valve's download address, self-updated, signed by Valve): `swarm_get_bucket_manifest 570 SteamSwarm
G7:VulkanPipelinesV6` gave `<manifest id>` (not the one of 2026-11-26), size 3,213,817,509 bytes, bucket 23199309;
`download_depot 570 570 <manifest id>` took about a minute. SHA-256 and the id are in `linux-list/README.md`. The records
carry no Dota build; Steam's public build id for Dota equals the Mac's installed one (`steam.inf` 6997 in the install
and the clone), so the list is the one served for the Mac's build (inferred: served now, for the current build).
One command reruns the comparison: `.local/results/kosmickrisp/linux-list/rerun.sh` (`REPLAY=1` adds the replay).

Record kinds (the columns of 2026-11-26; that list in brackets):

| kind | count |
| --- | --- |
| graphics pipelines | 2,408,969 (2,288,383) |
| links (four library parts each) | 1,527,763 (1,470,517); 6,111,052 part references, 1,110,750 to parts not in the list; 417,278 links with every part present |
| parts | 489,670 (477,391): fragment shader 382,745, pre-rasterization 106,292, vertex input 386, fragment output 247 |
| complete, render pass | 281,449 (251,790); 194,951 of them with the Mac's 7 dynamic states |
| complete, dynamic rendering | 110,087 (88,474); depth format 129 in 71,851, 130 in 32,788 |
| shader modules, pipeline layouts, set layouts, render passes, samplers | 355,864; 9,943; 1,283; 200; 34,762 |
| application infos | 16 (14 Dota) |

No list record leaves blend, vertex input or the vertex stride dynamic: the dynamic states seen are extended dynamic
state 1 without the stride, depth clamp and polygon mode, fragment shading rate. The blend state of a link sits in its
fragment-output part, and only 247 such parts are in the list, so a link rarely resolves.

Game side (Steam in Offline Mode, the owner's settings, driver C's logging copy `portd-prefix`, shim with `KKSHIM_API`
and `KKSHIM_EXT_ALLOW` empty, which the shim treats as unset, `KKSHIM_DEVICE_ID=1b0203f0` kept; run `ll-keys` with both
key logs, run `ll-capture` with the capture hook):
- The game enables the 21 device extensions of 2026-11-28 (`VK_EXT_extended_dynamic_state` 1-3 among them, no
  `VK_EXT_graphics_pipeline_library`) and logs that it disables the dynamic-state-3 group (depth clamp and polygon mode
  missing). Feature key 0 in every driver key; application info as on Linux (Vulkan 1.3, `robustBufferAccess` 0).
- 616 graphics pipelines, all whole (no library), all dynamic rendering; depth 130 (558) or none (58); no push
  constant range in any layout; one dynamic set of 17 states, the same as the list's most common complete one: topology,
  viewport and scissor with count, cull mode, front face, depth bias, blend constants, depth bounds and all depth and
  stencil states. Blend, vertex input and the sample state stay static.
- Drawn normally: a screenshot at 45 s of the run shows the fight at 38:28 with effects and the whole HUD; the game kept
  the owner's settings (`video.txt` unchanged). Both runs were cold for Mesa (avg 52 FPS, 1% low 7; not a timing).
- Key result not asked for: the driver's key does not see the difference. Of the game's 623 linked keys in this mode,
  603 are keys of the game on the MoltenVK-like path (`keylog2-game-q0.txt`), and the app's derived tier replay of
  2026-11-29 (`keylog2-replay.txt`, made with the 1.2 limit) has 613 of them. The reason is in the driver: the
  depth-stencil state enters the key only when none of the depth and stencil states is dynamic, and the stencil masks
  are dynamic on both paths, so it never does; blend, vertex input, formats and samples are static on both paths.

Comparison by record (`compare.py`): for each game pipeline, a list record with the same shader pair (module, entry,
specialization) and, after render pass to formats and 129 to 130, the same values in what the driver keys:

| game pipelines | shader pair in the list | + vertex input, blend, topology, colour formats | + depth format, samples, raster, view mask | + layout (same hash), dynamic state equal | everything KosmicKrisp keys |
| --- | --- | --- | --- | --- | --- |
| real-driver path, 616 | 606 (98.4%) | 601 (97.6%) | 601 (97.6%) | 522 (84.7%) | 555 (90.1%) |
| MoltenVK-like path (`bench-kkq0v`), 635 | 625 (98.4%) | 620 (97.6%) | 620 (97.6%) | 574 (90.4%) | 577 (90.9%) |

"Everything KosmicKrisp keys" compares the layout by content (bindings, types, counts, push ranges) and the dynamic state
only where it removes a keyed value. Every covering record is a complete one; no resolved link covers a game pipeline.
The 61 uncovered: 44 have a list record equal in all but the layout, and every such record's layout has a push constant
range for vertex, fragment and mesh stages (Linux devices with mesh shaders; the game on the Mac has none), 3 more
differ in the layout and in colour formats or blend, 10 have their shader pair only in links with a part missing, 4
differ in colour formats (1), blend (2) or vertex input (1) alone.

Replay (`sample.py`, `replay.sh`): every complete list record and every fully resolved link with a game shader pair,
rewritten as whole pipelines with dynamic rendering (formats from the render pass, 129 to 130, library and link flags
off, the fragment shading rate, depth clamp and polygon mode removed from the dynamic list, the game's application
info): 26,029 pipelines (11,604 complete, 14,425 links). On 2 threads at low priority, Mesa's cache off, same shim
setting as the game: 72 s; the replayer skipped 104 layouts as not supported (task or mesh stages) with their
pipelines and created 18,817; 29 failed in Metal (8 samples). `keycmp.py` against the game's key log:

| | game | in the replay of the list sample |
| --- | --- | --- |
| linked keys | 623 | 555 (89.1%) |
| state keys | 157 | 151 |
| per-stage keys | 378 | 370 |
| set layout hashes | 46 | 45 |

The 68 keys left: 51 whose parts all exist in the replay but not together (the layout with the push range above), 10
whose per-stage key is missing (the pairs only in incomplete links), 7 with a push range and at most one set, the
driver's own pipelines (as on 2026-11-29). So the replay confirms the record comparison exactly: 555 of the 616 keys
of the game's own pipelines.

What it would take to use the list for real (inferred from the counts and the measured rate, nothing built):
- Records cannot be replayed as they are: every render-pass record needs its formats moved into dynamic rendering and
  D24S8 mapped (Apple's GPUs have no D24S8), links need their parts merged into one whole pipeline (the game creates no
  library on KosmicKrisp, so a library-made key would not be the game's), and unsupported dynamic states removed.
- Usable share: 808,814 of 2,408,969 graphics records (391,536 complete, 417,278 resolvable links), 597,228 after the
  layouts with task or mesh stages; at the measured 261 pipelines a second on 2 threads that is about 38 minutes, not
  counting Mesa's cache writes. The cache size was not measured; the tier's 350,000 pipelines gave 6.6 GB on 2026-11-29.
- Open: the list follows Valve's collection from Linux players and changes with every Dota update; it is other
  players' data, so it may not ship in the app or a release (publishing rules) and could only be fetched on the user's
  Mac; coverage tops out at about 90% of the game's pipelines because Linux mesh-shader devices give the game a push
  range the Mac does not have; pipeline-library support in the driver is not needed and was not tested.
Verdict: PARTLY, 90.1% of the game's pipelines (555 of 616, confirmed by replay at the key level). It does not beat
what is there: on the same game run the app's own derived first tier covers 613 of 623 keys (98.4%) with no
rewriting and no outside data, and the list adds 3 keys to it (union 616 of 623). The list is no better source for
KosmicKrisp's cache.
Limits: one window, one run each (keys, capture), the owner's settings at shader quality 0, the logging driver; the
list as served on 2026-11-30; the real-driver path not timed; the derived tier's key log is from the 1.2-limited path
(the keys are the same, measured above), not a new replay. Not tested: a cache built from the list in a game start;
shader quality 1; other windows.
Data: `.local/results/kosmickrisp/linux-list/` (`kinds.out`, `compare-real.out`, `keycmp-real.out`, `work/`), runs
`bench-ll-keys-*` and `bench-ll-capture-*`.

## 2026-11-30 - Where KosmicKrisp's extra frame time went: the game blocked in vkAcquireNextImageKHR, and a swapchain without that wait (Steam in Offline Mode; 3 interleaved rounds per present mode, 4 pairs against MoltenVK) - GAP MOSTLY CLOSED: avg 76.8 against 79.3 FPS, 1% low 42.5 against 41.8, worst frame about 1 ms longer

Hypothesis (the owner's go-ahead for driver work, 2026-11-29): KosmicKrisp's 22% gap at the owner's settings is driver
overhead a patch can remove: the swapchain's full-screen blit at present, or something the game's threads wait on.
Change (and how to revert): experiment only. A new driver build "E" (`.local/results/kosmickrisp/mesa-porte/`,
`porte-prefix/`; the reference `portz-prefix/` untouched) with `port/metal-wsi-present.patch` on top of the 17-patch
port and the blend-key patch, built by `port/build-porte.sh`. It adds two modes to Mesa's Metal swapchain, chosen
with `MESA_KK_WSI` (unset: upstream behaviour): `late` takes the drawable at present instead of at acquire (the blit
into it stays); `direct` takes it when the driver first renders to the swapchain image, renders straight into the
drawable's texture and draws no blit (the layer opaque for an opaque swapchain, `framebufferOnly` off when the
swapchain asks for more than colour attachment use; the software-driver path unchanged). Revert: remove the worktree,
`build-porte-*/` and `porte-prefix/`. After the runs Apple's Metal cache folder was put back to its saved copy (checked
with `diff -rq`), the clone has Valve's library again, `video.txt`, `video.txt.bak` and `machine_convars.vcfg` equal
the copies in `usercfg-backup-22/`, the installed cache file has its recorded hash.
Scenario: build 6997, Steam in Offline Mode, the owner's settings (2560x1440 fullscreen, render scale 0.80, FSR, shader
quality 0, `r_low_latency` 1), replay 9036234584, window 97250-98150, 00:11-01:12. K from the clone with the shim, M
from the real install with the app's caches (`steam-series.sh`, now with `DRV`, `MCACHE`, `SHIM` and `GAMEARGS`). Build E
has a new cache identity: its Mesa cache (`mesa-cache-e`) was filled by the game (one cold run, not counted), not
built with Dota closed. Tools: `sample`, Instruments' Time Profiler with the Virtual Memory Trace for 4 s inside the
window (19 MB per trace), and a call trace in the shim (`KKSHIM_TRACE=<file>`: start, duration and thread of every
acquire, submit, present and fence call; `KKSHIM_PASS=1` forwards to another library, here the game's MoltenVK, so
both drivers are traced the same way). Scripts in `.local/results/kosmickrisp/gap/`.

Attribution (the old driver, upstream swapchain):
- The time profile: the game's main thread is on the CPU 60% of the window on KosmicKrisp against 80% on MoltenVK.
  KosmicKrisp's main thread is off the CPU once per frame for 4-12 ms (mean 7.1 ms; 399 ms per second in gaps of 2 ms
  or more), MoltenVK's for 2-3 ms (172 ms per second). In those gaps the render threads are mostly off the CPU too.
- The call trace names the wait: on KosmicKrisp `vkAcquireNextImageKHR` takes 3.34 ms per frame (median 2.55, 95th
  percentile 8.4, at most 13.8), on MoltenVK 0.013 ms. MoltenVK's game instead waits 2.44 ms per frame in its own
  frame throttle (`vkWaitForFences`), which on KosmicKrisp never waits. Submits cost 0.17 against 0.01 ms per frame,
  presents 0.057 against 0.006 ms.
- Cause, from the source and the trace: Mesa's acquire calls `[CAMetalLayer nextDrawable]` and holds the drawable from
  acquire to present. The game acquires about a frame before it renders (in the trace about 9 ms after the previous
  present and 9 ms before its own submit), so with three drawables the acquire blocks on the display and the frame
  waits behind it. The pixel-count dependence of the 2026-11-29 entry fits this: the longer the GPU work, the longer
  each drawable is held.
- Page faults (Virtual Memory Trace, `top`): more on KosmicKrisp (about 9,600 against 5,700 per second), most in the
  driver's `kk_flush_gfx_state` on the render threads, but only about 0.03 ms per frame in all. Not a cause.
- Per-pass or per-encoder GPU times were not taken. Metal's HUD log is unusable on KosmicKrisp (a run with the HUD on
  is 27-30 FPS with 74-80 hitches, as on 2026-11-29). The blit's share comes from the A/B below instead.

Results, 2560x1440 (owner's settings), 3 interleaved rounds after one round not counted:

| | upstream (u1-u3) | `late` (l1-l3) | `direct` (d1-d3) |
| --- | --- | --- | --- |
| avg FPS | 61.5, 62.0, 62.1 | 75.4, 75.6, 76.0 | 76.8, 76.6, 76.2 |
| 1% low FPS | 36.1, 35.7, 37.0 | 41.7, 42.5, 42.4 | 42.5, 43.0, 42.2 |
| 0.1% low FPS | 31.8, 33.0, 32.8 | 34.8, 35.3, 35.8 | 35.7, 35.9, 35.7 |
| median frame, ms | 14.68, 14.56, 14.70 | 13.08, 13.05, 13.02 | 12.84, 12.88, 12.91 |
| 99th percentile, ms | 26.1, 26.2, 25.5 | 21.2, 21.2, 20.8 | 20.5, 19.9, 20.2 |
| worst frame, ms | 31.5, 30.3, 30.5 | 28.7, 28.3, 27.9 | 28.0, 27.9, 28.0 |

- Not blocking at acquire is the fix: `late` alone, with the blit kept, gives +22% average and 1.6 ms off the median.
  Dropping the blit (`direct`) adds about 1 FPS, 0.15 ms of median and 1 ms at the 99th percentile. So of the 2.2 ms
  median gap, about 2 ms was the wait and 0.1-0.2 ms the blit.
- Build E with the mode unset matches the old driver (62.3-62.7 FPS against 62.2-62.4 on 2026-11-29).
- With `direct` the trace shows the wait where MoltenVK has it: acquire 0.004 ms, `vkWaitForFences` 0.80 ms per frame
  (95th percentile 7.0), submits 0.20 ms per frame.
- Screenshots: `direct`, 36 s into a run, the fight with the whole HUD drawn, correct colours, no black frame
  (`gap/e-direct-w0.jpg`, `-b.jpg` 3 s later). Metal's HUD in a `direct` run reads "Direct" (direct presentation) and
  "Game Mode Off" (`gap/p2-d-hud.jpg`; Game Mode was not compared with MoltenVK's runs).

1920x1080 (`-w 1920 -h 1080` on the command line, `video.txt` restored by `bench.sh`), K against K, 3 interleaved
rounds after one: upstream 72.1, 72.5, 72.7 FPS (1% low 42.2, 43.4, 43.3; worst 27.4, 27.6, 28.8 ms; median 13.00,
13.03, 12.87), `direct` 79.8, 81.3, 81.1 (1% low 42.7, 44.2, 44.7; worst 35.6, 30.7, 29.6; median 12.37, 12.21,
12.26). The average and the 1% low gain, but `direct`'s worst frames and 0.1% lows (28.1, 32.6, 33.8 against 36.4,
36.3, 34.7) are worse at this resolution; the cause was not looked for.

Against MoltenVK with the app's caches, `direct`, 4 interleaved pairs after one each (d0 76.4 / m0 79.3 not counted):

| | K `direct` (d1-d4) | M MoltenVK 1.2.5 primed (m1, m2, m4) |
| --- | --- | --- |
| avg FPS | 76.9, 76.7, 76.6, 76.9 | 79.2, 79.5, 79.0 |
| 1% low FPS | 42.4, 42.9, 41.2, 43.6 | 40.9, 41.7, 42.8 |
| 0.1% low FPS | 34.7, 35.4, 34.4, 33.4 | 34.9, 35.5, 36.8 |
| median frame, ms | 12.80, 12.92, 12.81, 12.78 | 12.50, 12.44, 12.50 |
| 99th percentile, ms | 20.6, 20.3, 21.0, 20.0 | 19.9, 19.4, 19.2 |
| worst frame, ms | 28.8, 28.2, 29.1, 30.0 | 28.7, 28.2, 27.2 |
| hitches | 2, 3, 3, 1 | 4, 3, 4 |

- m3 is not counted: in it the game recreated its swapchain at 1920x1080 "for screen ." and back mid-run (the owner
  most likely turned the monitor off during the run, by their account; 86.0 FPS, 1% low 11.0, worst 228.8 ms). m4
  replaced it.
- Against the target: average 3.1% behind (target within 5%: met), 1% low 42.5 against 41.8 (met), worst frame
  29.0 against 28.0 ms on average (not met by about 1 ms), 0.1% low 34.5 against 35.7 (slightly worse). Before the
  change the gap was 22% / 6.5 FPS in the 1% low / 6 ms in the worst frame.
Meaning: KosmicKrisp's large deficit at the owner's settings was not GPU work but its swapchain making the game wait
for a drawable at acquire; MoltenVK does not. With that removed KosmicKrisp is within 3% of MoltenVK with the app's
caches and as steady on the 1% low; the remaining median gap is about 0.3 ms. Generated shaders (step 3 of the plan)
were not compared: nothing in the attribution names them as a large piece any more.
Verdict: KEEP the present-path change for KosmicKrisp experiments (`direct`; `late` is the simpler change with most of
the gain). For the app gate (a measured win over MoltenVK): CLOSE but NOT PASSED: no win, the worst frame is about
1 ms longer, and at 1920x1080 `direct`'s worst frames are worse than upstream's.
Limits: one window, 3-4 runs per cell; K from the clone and M from the real install; build E's Mesa cache filled by
the game, not built with Dota closed (a first start on such a cache with build E is unmeasured); `direct` takes the
drawable inside `vkCmdBeginRendering` on the recording thread, and image views made for sampling or storage of a
swapchain image still point at the image's own texture (Dota renders to it only, and the picture is correct; other
applications may not); no per-pass GPU times; Game Mode state of the K runs against M's not compared.
Data: runs `bench-gap-*`, `bench-e-*`, `bench-p2-*`, `bench-r1080-*`, `bench-fin-*`; traces, samples, screenshots and
scripts in `.local/results/kosmickrisp/gap/`; patch `port/metal-wsi-present.patch`, build `port/build-porte.sh`.

Second part, the rest of the gap (same night, 01:20-02:20; same scenario and method; the owner asked for KosmicKrisp
at least equal to MoltenVK on the average, the 1% low, the worst frame and the 0.1% low). No restores or clean-ups
after the runs (the owner's rule since 01:15): Apple's Metal cache folder is as the last run left it (306 MB, under
the 1 GiB cap), the clone holds the shim in place of Valve's library and its KosmicKrisp pipeline cache file
(`cache-sets/current` = kk), `mesa-cache-e` is 60 MB. Every driver rebuild gives Mesa's cache a new identity, so each
build got one uncounted run first; the restore at 01:15 also made the next KosmicKrisp runs cold in Apple's layer.
- Game Mode: Metal's HUD reads "Game Mode On" for MoltenVK from the real install and "Off" for KosmicKrisp from the
  clone for the whole run, and also "Off" for Valve's MoltenVK started from the clone. macOS keeps its list of
  installed games by path (`installedGames` and the hints in `com.apple.GamePolicyAgent`; only the real install's
  `dota2.app` is listed), so the clone never gets Game Mode, whatever the driver. MoltenVK from the clone against the
  real install, 3 interleaved pairs: average 79.3 both; 0.1% low 33.3, 35.6, 33.2 against 35.6, 36.9, 36.2, worst
  frame 30.1, 28.1, 30.2 against 28.1, 27.1, 27.6 ms. Both drivers from the clone (Game Mode off for both), 3 pairs:
  KosmicKrisp `direct` 76.6, 76.7, 76.5 FPS (1% low 42.0, 42.5, 43.2; 0.1% low 34.1, 34.6, 35.6; worst 29.3, 28.9,
  28.1 ms) against MoltenVK 79.4, 79.3, 79.5 (42.3, 42.6, 42.0; 37.1, 36.3, 35.3; 26.9, 27.6, 28.4). So Game Mode
  explains at most part of the worst-frame and 0.1%-low gap; the average gap is the same with it equal. Xcode's
  `gamepolicyctl game-mode set on|off|auto` can force Game Mode (a system setting; not used: it needs the owner's yes).
- The drawable wait in `direct`: `nextDrawable` blocks 0.03 ms on average (`MESA_KK_WSI_LOG=1`; at most 3.2 ms).
  Not a cause.
- Deferred recording (`MESA_KK_DEFER_RECORD=1`, in the patch): the application's primary command buffers only store
  their commands; they are encoded into Metal at submit through the driver's existing replay path. It works (no
  error, same picture), but Mesa's submit thread never engages with this driver, so the encoding moves into
  `vkQueueSubmit` on the game's submitting thread: 6.5 ms per frame there instead of 0.2, and still the same frame
  rate. 3 interleaved rounds: `direct` 76.9, 76.5, 76.7 FPS; with `MESA_VK_ENABLE_SUBMIT_THREAD=1` 76.4, 76.7, 76.7;
  deferred with it 77.1, 77.0, 76.7 (1% low 43.8, 43.5, 43.2 / 42.7, 42.8, 43.0 / 43.6, 44.1, 42.1). No measurable
  gain from either. Meaning: the driver's encoding (several ms of CPU per frame) is off the critical path; the game's
  render thread has slack.
- What the game does is the same on both drivers (call counters in the shim, one run each): 558 against 560 draws,
  1,012 against 1,006 indexed draws, 6 queries begun and 10.6 query result reads per frame. The game does not enable
  `robustBufferAccess` (logged by the shim), so no bounds checks either way.
- Where the time is (`sample`, 8 s in the window, `direct` against the MoltenVK sample of the first part): the main
  thread runs about 96% of the time on both; per frame it spends about 1.0 ms more in the game's `libclient` and about
  0.7 ms more in Rosetta's runtime routines on KosmicKrisp, less in particles and pthread waits. None of it is driver
  code. The rest of the attribution says it is a fixed cost per frame, not pixel work: at 1920x1080 MoltenVK 84.2,
  84.0, 83.9, 84.0 FPS (median 11.77-11.79 ms) against `direct` 81.6, 81.6, 81.5 (12.16-12.33 ms), the same 0.4-0.45
  ms of median as at 2560x1440 (12.85 against 12.47). So the generated shaders (step 3 of the plan) were not compared.
- The 1920x1080 worst frames of `direct` (first part) did not reproduce: 3 more interleaved rounds upstream / `late` /
  `direct`, avg 72.2, 72.8, 72.3 / 81.0, 79.9, 80.7 / 81.7, 81.2, 80.8 FPS, 1% low 42.8, 42.9, 43.5 / 43.6, 44.7, 44.0
  / 45.3, 44.3, 44.8, worst frame 28.8, 27.2, 27.6 / 28.5, 28.0, 29.3 / 27.3, 29.0, 30.2 ms, 0.1% low 34.7, 36.8, 36.2 /
  35.1, 35.8, 34.1 / 36.6, 34.5, 33.1. Worst frames and 0.1% lows overlap within the spread MoltenVK also shows.
- Game Mode forced on for both drivers (owner's yes; `xcrun gamepolicyctl game-mode set on`, before and after
  `automatic`, set back with `set auto`; `game-mode status` said "on" during the runs). The clone otherwise gets no Game
  Mode, the real install does. 1 KosmicKrisp warm-up (cold: another experiment had replaced the clone's pipeline cache in
  the meantime; 28 FPS, discarded), then 3 interleaved pairs, `direct` against MoltenVK: avg 76.98, 76.54, 76.49 against
  79.26, 79.69, 80.12 FPS; 1% low 43.6, 43.3, 42.5 against 42.2, 43.1, 42.9; 0.1% low 36.6, 35.7, 33.2 against 35.1,
  35.3, 35.9; worst frame 27.3, 28.0, 30.2 against 28.5, 28.4, 27.8 ms; median 12.74-12.93 against 12.33-12.46 ms.
  KosmicKrisp is where it was without Game Mode (76.5-77.0 FPS, 1% low 42-44), MoltenVK where it was; with both in Game
  Mode the worst frames and 0.1% lows overlap. NO MEASURABLE DIFFERENCE from Game Mode: it is not what separates the
  two drivers. Runs `bench-gmf-*`.
Verdict of the second part: TARGET NOT MET; STOPPED by the rule (two changes in a row without a measurable gain, and the
attribution names no further piece a driver patch can remove). KosmicKrisp `direct` stays about 3% behind MoltenVK on
the average (0.4 ms of median at both resolutions), level on the 1% low, about 1 ms behind on the worst frame and
1-2 FPS on the 0.1% low; the remaining time is in the game's own main-thread code and Rosetta's runtime, which is not
explained. The best configuration, for an experimental option:
  1. Driver: `porte-prefix/` (Mesa `674c54fd` + the 17 ported patches `467db89f` + `port/normalize-blend-key.patch` +
     `port/metal-wsi-present.patch`, zstd), built by `port/build-porte.sh`; `VK_DRIVER_FILES` = its
     `lib/kosmickrisp_icd.json`.
  2. `MESA_KK_WSI=direct`; `MESA_VK_ENABLE_SUBMIT_THREAD` and `MESA_KK_DEFER_RECORD` unset (no gain).
  3. Mesa cache: `MESA_SHADER_CACHE_DIR=<a folder per driver build>`, `MESA_DISK_CACHE_SINGLE_FILE=1`,
     `MESA_SHADER_CACHE_MAX_SIZE=32G`; built with Dota closed for a first start (2026-11-29), refilled after every
     driver build.
  4. Shim `shim/out/lib/libMoltenVK.dylib` in the game's library folder or first in `DYLD_LIBRARY_PATH`:
     `KKSHIM_VULKAN=<the x86_64 loader>`, `KKSHIM_API=1.2`, `KKSHIM_EXT_ALLOW=<MoltenVK's device extension list>`,
     `KKSHIM_DEVICE_ID=1b0203f0` (MoltenVK's, required), `KKSHIM_TS=show`, `KKSHIM_OQ_CLAMP=0`.
  5. Game Mode: the clone gets none (the real install's path does); forcing it on for both changed nothing measurable
     (`bench-gmf-*`), so the start path does not matter for these numbers.
Data: runs `bench-gm-*`, `bench-gmr-*`, `bench-gmc-*`, `bench-dl-*`, `bench-df-*`, `bench-q-*`, `bench-x-tr-*`,
`bench-h-*`, `bench-cl-*`, `bench-hm-*`, `bench-hd-*`; `gap/` (traces `tr-x.txt`, `tr-qd.txt`, `tr-qm.txt`, sample
`gap-d-samp.sample.txt`, HUD screenshots `gm-*.jpg`); the shim source now also has `KKSHIM_NO_ROBUST`, the draw and
query counters and `KKSHIM_PASS` (built as `shim/out/lib-t/`; `shim/out/lib/` is the unchanged build).

## 2026-11-29 - Where KosmicKrisp loses to MoltenVK at the owner's settings: one setting changed at a time (Steam in Offline Mode; 6 variants, 2 warm runs per driver each; 1 run each with Metal's HUD log) - ATTRIBUTED: the gap grows with the pixel count; no setting or driver option closes it

Hypothesis (next step of the deciding series): one of the owner's settings costs KosmicKrisp the 22%, and changing it
or a driver option closes the gap.
Change (and how to revert): for each variant one value of the owner's `video.txt` in Steam's settings folder was
changed for the runs (the folder saved first as `.local/results/kosmickrisp/usercfg-backup-22/`); `video.txt`,
`video.txt.bak` and `machine_convars.vcfg` are byte for byte as saved afterwards, Apple's Metal cache folder is back
to its saved copy, the clone has Valve's library, the installed cache file has its recorded hash.
Scenario: as the deciding series (K from the clone with the shim and driver C, M from the real install with the app's
caches, replay 9036234584, window 97250-98150, Steam in Offline Mode), 20:49-21:21. Per variant: one run each first
(not counted: a changed setting compiles its own shaders once), then K, M, M, K. `find22.sh`.

| variant (one change from the owner's settings) | K avg FPS | M avg FPS | K median ms | M median ms | K 1% low | M 1% low |
| --- | --- | --- | --- | --- | --- | --- |
| owner: 2560x1440, render scale 0.80, FSR | 62.2, 62.4 | 80.0, 79.9 | 14.57, 14.53 | 12.45, 12.38 | 36.0, 35.8 | 41.7, 40.6 |
| 1920x1080 | 73.2, 72.8 | 84.5, 84.9 | 12.80, 12.79 | 11.75, 11.75 | 42.9, 42.8 | 45.1, 43.6 |
| FSR off | 64.0, 64.1 | 80.6, 80.1 | 14.23, 13.97 | 12.20, 12.33 | 36.5, 37.2 | 37.7, 37.2 |
| render scale 1.0 | 59.2, 59.4 | 78.8, 79.0 | 14.67, 14.60 | 12.41, 12.44 | 32.2, 31.6 | 41.4, 42.3 |
| render scale 0.5 | 68.8, 68.8 | 80.7, 80.9 | 13.72, 13.74 | 12.21, 12.23 | 40.7, 40.8 | 39.7, 42.6 |
| `r_low_latency` 0 | 61.8, 62.7 | 80.1, 79.7 | 14.71, 14.46 | 12.29, 12.36 | 35.9, 35.7 | 39.1, 40.8 |
| owner, K without `MESA_VK_ENABLE_SUBMIT_THREAD` | 61.9, 62.7 | - | 14.60, 14.37 | - | 35.3, 35.6 | - |

- MoltenVK hardly moves with the pixel count (78.8-84.9 FPS over all variants): the window is CPU-bound for it, as
  measured before. KosmicKrisp moves with it: 59 FPS at render scale 1.0, 62 at 0.80, 69 at 0.5, 73 at 1920x1080.
- The gap in the median frame is 2.2 ms at 2560x1440 and 1.05 ms at 1920x1080, about 0.5-0.6 ms per million output
  pixels in both. Render scale 0.5 takes 0.83 ms off K's median and 0.2 off M's; FSR off 0.4 and 0.15.
- No variant makes K faster than M. At 1920x1080 the 1% lows are close (42.9 against 44.3); at render scale 0.5 too.
- `r_low_latency` and the submit thread change nothing for K at these settings.
- In the two render-scale variants the game rewrote `video.txt` during every run (`bench.sh` put it back each time);
  what it changed was not read, so those two rows may not be exactly the scale named.
- Metal's HUD log (`MTL_HUD_LOG_ENABLED=1`, one run each at the owner's settings; K's run was cold with the HUD on,
  27 FPS, so only its GPU numbers are used): GPU time per frame, median over the window, 9.05 ms for K against 7.39
  for M (+22%). Neither is at its frame interval (15.1 and 12.3 ms).
- Read in the source: KosmicKrisp compiles with fast math (as MoltenVK does). Mesa's Metal swapchain never hands the
  application the drawable: the game renders into an image of the driver's and every present draws a full-screen
  blit into the drawable (`wsi_common_metal.c`, `WSI_SWAPCHAIN_IMAGE_BLIT`). Its share of the gap was not measured.
Meaning: KosmicKrisp does more GPU work per pixel than MoltenVK for the same frame (about a fifth more GPU time at
2560x1440), partly tied to the output resolution (the present blit is one known piece) and partly to the 3D scene's
resolution (the generated shaders). It is a property of the driver, not of a setting. Closing it means driver work
(presenting without the blit; cheaper generated shaders) of unknown size, and at the smallest pixel load measured
KosmicKrisp still does not pass MoltenVK. REJECTED as an optimization on this Mac with these drivers.
Limits: 2 warm runs per cell (below the method's 3); one window; K and M from different folders; per-pass GPU times
were not taken (a GPU capture would give them).
Data: runs `bench-f22-*`; `.local/results/kosmickrisp/find22.out`.

## 2026-11-29 - KosmicKrisp against MoltenVK with the app's caches, through Steam at the owner's settings (Steam in Offline Mode; 8 runs, 3 interleaved pairs) - WORSE: avg 62 against 80 FPS, 1% low 35.5 against 42

Hypothesis (the plan's deciding series): with its caches built with Dota closed, KosmicKrisp is steadier than MoltenVK
with the app's primed caches at the owner's settings.
Change (and how to revert): none kept. K ran from the clone (the shim in place of `libMoltenVK.dylib`, driver C with
the blend-key patch and zstd, `KKSHIM_API=1.2`, `KKSHIM_EXT_ALLOW`, `KKSHIM_DEVICE_ID=1b0203f0`,
`MESA_DISK_CACHE_SINGLE_FILE=1`, `MESA_VK_ENABLE_SUBMIT_THREAD=1`); M ran from the real install, stock, with the app's
installed first tier. After the series Apple's Metal cache folder was put back to its saved copy (identical), the
clone has Valve's library again, `video.txt` is as before and the game's `video.txt.bak` was put back from the run's
copy. In the real install only the engine's usual benchmark files changed (console.log, Source2BenchV2.csv,
timedemo_profile.csv, cfg/boot.vcfg and the like); the installed cache file has its recorded hash.
Scenario: build 6997, Steam in Offline Mode (`steam_running=yes`), the owner's settings as Steam gives them (2560x1440
fullscreen, render scale 0.80, FSR, shader quality 0, `r_low_latency` 1; both drivers log "Loaded video settings
config", device ID `1B0203F0`, no reset), replay 9036234584, window 97250-98150. K's caches: Mesa's cache empty and
Apple's folder as saved, then one replay of the first tier (8 threads, 6.2 GB, Apple's folder 231 -> 426 MB), so run
k0 is a first start on prebuilt caches. One warm-up each (k0, m0), then 3 pairs in alternating order, 18:53-18:59.
`.local/results/kosmickrisp/steam-series.sh replay|series|noid`.

| | K: KosmicKrisp (k0 first start; k1, k2, k3) | M: MoltenVK 1.2.5 primed (m0; m1, m2, m3) |
| --- | --- | --- |
| avg FPS | 62.3; 62.3, 62.2, 61.8 | 80.1; 80.1, 79.8, 80.0 |
| 1% low FPS | 32.7; 36.3, 35.2, 35.1 | 43.1; 42.6, 41.1, 42.6 |
| 0.1% low FPS | 21.5; 30.4, 30.1, 28.3 | 38.3; 37.2, 33.2, 36.2 |
| median frame, ms | 14.60; 14.54, 14.55, 14.62 | 12.34; 12.29, 12.35, 12.28 |
| 99th percentile, ms | 26.6; 26.0, 26.1, 25.5 | 19.0; 19.1, 19.2, 19.2 |
| worst frame, ms | 46.5; 32.9, 33.3, 35.4 | 26.1; 26.9, 30.1, 27.6 |
| hitches | 3; 1, 3, 2 | 3; 4, 4, 4 |

- MoltenVK is better in every pair and on every measure but the hitch count: avg +29%, 1% low +18%, median frame
  2.3 ms shorter, worst frame 5-6 ms shorter.
- The prebuilt cache works through Steam too: the first start (k0) has the warm runs' average and 3 hitches; its
  worst frame is 46.5 ms against 33-35.
- At the game's default settings without Steam (2026-11-28) the gap was 6% in the average and KosmicKrisp had the
  better 1% low (against MoltenVK without primed caches). At 2560x1440 with FSR the gap is 22%; which setting makes
  the difference was not looked for.
- Without the device ID (1 run, `noid`): "Graphics Device changed, resetting video config", the game ran at its
  detected defaults (24.9 FPS, 68 hitches on caches built for other settings) and rewrote `video.txt` and
  `video.txt.bak`; `bench.sh` put `video.txt` back. A start on KosmicKrisp without that shim setting changes the
  user's video settings.
Meaning: at the owner's settings KosmicKrisp is slower and less steady than MoltenVK with the app's caches. By the
project's rule it is not an optimization here. The gate set for the app work is not passed.
Limits: one window, 3 pairs, shader quality 0, the first tier, one resolution; K and M ran from different folders
(the clone and the real install, the same files); no screenshot in this series.
Data: runs `bench-kks-k0..k3-*`, `bench-kks-m0..m3-*`, `bench-kks-noid-*`; `.local/results/kosmickrisp/steam-series.out`.

## 2026-11-29 - KosmicKrisp cache built with Dota closed: why the first start missed, and the fix (cloned install, no Steam; 3 game runs after one tier replay) - WORKS in the experiment: first start 75.8 FPS, 8 hitches

Hypothesis (from the entry of 2026-11-28, "Why the prebuilt cache misses"): the derived pipeline list differs from what
the game creates in things Mesa's cache keys hash (set layouts, push ranges, per-stage inputs), and derivation rules
learned from captures on KosmicKrisp would close the gap.
Result: the hypothesis was wrong. The derivation needs no new rule. The game run it was compared with had reset its
video settings and ran at shader quality 1; the derived set was quality 0.
Change (and how to revert): none in the real install (0 files newer than the experiment's `build.sh`) and none in
`src/`. The shim got one setting (`KKSHIM_DEVICE_ID`); the clone's `cfg/video.txt` was a copy of the owner's file during
the runs and is removed again; Apple's Metal cache folder is back to its saved copy (`diff -rq` empty); the clone has
Valve's `libMoltenVK.dylib` again. Revert: delete `.local/results/kosmickrisp/`.
Setup: the clone, build 6997, `NOSTEAM=1`, replay 9036234584, window 97250-98150, the shim with `KKSHIM_API=1.2`,
`KKSHIM_EXT_ALLOW` (MoltenVK's device extensions) and now `KKSHIM_DEVICE_ID=1b0203f0`; driver C with the blend-key
patch and zstd (`portz-prefix`), its logging copy for the key runs (`portd-prefix`). One command per check:
`.local/results/kosmickrisp/kk-check.sh derive|keys|real|restore`.

What differs between the game's objects and the derived database, per kind (capture of the game on MoltenVK,
`bench-mvkmiss-*`, and on KosmicKrisp with the fix, `bench-kkq0v-*`; the two captures are equal: 635 graphics
pipelines, 4,316 modules, 20 samplers, 1 compute pipeline, record for record):

| kind | game | derived | difference and the convention behind it | part of Mesa's key |
| --- | --- | --- | --- | --- |
| sampler | 20 | 0 | the derivation writes none; 5 are the immutable samplers of the global set 3 (bindings 14-18) | none (the set layout hash reads an immutable sampler only for a YCbCr conversion) |
| set layout | 84 created, 49 used by a pipeline | 221 | no record equal by Fossilize hash: the game lists bindings grouped by type (samplers, images, buffers), the derivation by binding number (`Derive::layout`); set 3 has no immutable samplers in the derived record. With bindings sorted and samplers left out, 633 of 635 pipelines have the derived layout of their shader pair | none: the driver's hash walks the bindings by number and takes type, count, offset and stride; not the order given, not the stage flags |
| pipeline layout | 109 created, 62 used | 303 | follows the set layouts; no push constant range in any game layout (the derived layouts have none either) | set layout hashes and push ranges: equal |
| shader module | 4,316 | 12,904 | 2,726 equal. The other 1,590 are modules the game creates at load and no pipeline of the window uses (0 of the 367 used modules is missing): `hero` and `global_lit_simple` vertex variants, `cull_instanced_meshes`, tools and MSAA shaders. Same bytes where derived (the hash is over the SPIR-V) | module hash in the per-stage key: equal for every used module |
| graphics pipeline | 635 | 1,740,977 | 0 equal by Fossilize hash (the layout hash is inside, and the derived records carry their own FNV hashes); the state is equal as far as the driver keys it | 141 of 148 state keys |
| compute pipeline | 1 | 402 | same module and the same layout after sorting | - |

Two pipelines are not derived as the game makes them: one `global_lit_simple` shader pair, and `dota_fow` vertex with
`gpu_debug_draw2d` pixel shader, which the game gives the four-set layout and the derivation a one-set layout.
The three groups asked for:
- The derivation's own conventions (also on MoltenVK): binding order, no samplers, set 3 without immutable samplers,
  FNV record hashes. None of them enters a Mesa key. A driver patch or a rule is needed for none.
- Only on KosmicKrisp: the game compares the device ID with the one in `video.txt` and on a difference resets the
  settings ("Graphics Device changed, resetting video config", then "Detected video config level 1"). KosmicKrisp
  reports device ID `64`, the game's MoltenVK `1b0203f0` (it holds the macOS version, FINDINGS 2026-11-25). After the
  reset the game ran at shader quality 1: 377 of its 709 pipelines used a pixel shader the quality-0 set does not have
  (`hero` 219, `global_lit_simple` 121, `multiblend` 22; static `S_SHADER_QUALITY`, with `S_SPECULAR`, `S_NORMAL_MAP`
  and others). With the shim reporting MoltenVK's ID the game keeps the settings and creates what it creates on
  MoltenVK. Nothing else differs once Vulkan 1.2 and MoltenVK's extension list are reported.
- The test setup: the entry of 2026-11-28 says the game ignores a `video.txt` in its `cfg` folder without Steam. It
  does read it (`Loaded video settings config from 'cfg/video.txt'`; the MoltenVK capture is at quality 0 because of
  it). What that entry saw was the reset above. The file was in the clone during the two captures of 06:27 and removed
  after; without it the game runs its detected defaults (quality 1 here). The console variables of `video-args.txt`
  do not set the shader quality.

Mesa-key coverage (one game run and the tier's replay, both with the logging driver; `keycmp.py`):

| | game run after the reset (2026-11-28) | game run with `video.txt` and the device ID |
| --- | --- | --- |
| linked keys of the game found in the replay | 297 of 674 | 594 of 603 (98.5%) |
| state keys | - | 141 of 148 |
| set layout hashes | 37 of 68 | 45 of 46 |
| per-stage keys | 274 of 452 | 367 of 373 |

The 9 keys left: 6 have a push constant range and no descriptor set (5 share one layout). The game creates no such
layout, so these are the driver's own internal pipelines (inferred from that, not traced). 1 is the `dota_fow` /
`gpu_debug_draw2d` pipeline, 2 are combinations of parts that each exist (the pair not derived). Of the 597 keys from
the game's own pipelines 594 are found (99.5%).

The real test (`kk-check.sh real`; non-logging driver, Apple's folder pristine, Mesa's cache empty; replay of the
first tier, 349,570 graphics and 401 compute pipelines, on 2 threads at low priority: 1,030 s; then three starts with
`MESA_DISK_CACHE_SINGLE_FILE=1` and `MESA_VK_ENABLE_SUBMIT_THREAD=1`):

| | start 1 (prebuilt caches only) | start 2 | start 3 | 2026-11-28, start 1 |
| --- | --- | --- | --- | --- |
| avg FPS | 75.8 | 76.8 | 76.7 | 27.3 |
| 1% low FPS | 34.6 | 41.3 | 40.7 | - |
| 0.1% low FPS | 22.9 | 35.7 | 35.7 | - |
| median frame, ms | 12.12 | 12.09 | 12.04 | - |
| 99th percentile, ms | 23.5 | 21.5 | 22.1 | - |
| worst frame, ms | 43.7 | 28.0 | 28.0 | - |
| hitches | 8 | 3 | 5 | 73 |
| the game added to Mesa's cache | 48,029 bytes | 0 | 0 | 7.9 MB |
| the game added to Apple's folder | 173,152 bytes | (61,440 less) | 0 | - |

After the replay Mesa's cache is 6.2 GB and Apple's folder 426 MB (231 MB before).
Size of Mesa's cache (`cachestat.py` on the first 40,000 of about 639,000 entries of the tier's file, 6.65 GB): an
entry is the driver's shader record with the Metal source text of one linked shader, 49 KB on average unpacked, and
each entry is already compressed by itself (421 MB stored for 1,972 MB, ratio 4.7 with zstd; the build without zstd
used zlib, which is why zstd changed nothing). The key includes the pipeline state, so the same text is stored under
many keys: 22,772 distinct contents in 40,000 entries (1,339 MB), and the distinct ones are near copies of each
other. Packed as one stream with long-range matching (`zstd -3 --long=27`) the distinct contents of the sample are
28.9 MB, a fourteenth of what the file holds for them; without long-range matching 148.6 MB. Scaled to the file that
is roughly 0.5 GB to ship (estimate from one sample, not built). The installed file stays 6.6 GB unless the driver
stores a text once per content, or packs entries against a shared dictionary; neither was tried.

Meaning: a KosmicKrisp cache can be built with Dota closed from the app's present derived list. What it takes sits in
the shim and the driver, not in `src/invoker.cpp`: report MoltenVK's device ID, Vulkan 1.2 and MoltenVK's device
extensions to the game and to the replayer, and keep the blend-key patch. No table is to be learned.
Limits: one cold start (the method asks for 3; each needs a 17 minute replay); one window; the first tier only; no
Steam, so the settings are the owner's `video.txt` copied into the clone plus the console variables, not a start
through Steam; nothing online; start-up time with the 6.6 GB file not measured; a screenshot of this run was not
taken (the same shim and driver drew correctly on 2026-11-28). Not tested: whether each of Vulkan 1.2, the extension
list and the blend-key patch is still needed now that the settings match; shader quality 1; the full set. Open for a
start through Steam: there the game can save `video.txt` (here every save failed), so a start on KosmicKrisp
without the device ID would overwrite the user's settings; needs Steam in Offline Mode to check.
Data: `.local/results/kosmickrisp/` (`kk-check.sh`, `keycmp.py`, `cachestat.py`, `kk-real.out`, `keylog2-game-q0.txt`,
`mesa-cache-z/`), runs `bench-kkq0-*` (no `video.txt`), `bench-kkq0v-*` (capture and keys), `bench-kkreal-1..3-*`.

## 2026-11-28 - KosmicKrisp under Rosetta in place of MoltenVK (cloned install, no Steam; 8 warm runs interleaved) - PROMISING, experiment only

Hypothesis: Mesa's KosmicKrisp (Vulkan on Metal 4) can replace the game's MoltenVK 1.2.5 while the game stays the
native x86_64 binary under Rosetta, and is steadier once its shaders are cached. New reason against "Carried over -
alternative libVulkan / MoltenVK build": another driver, not another MoltenVK build.
Change (and how to revert): none in the real install (0 files changed, MoltenVK and the cache file hash as before).
The game ran from an APFS clone of the install under `.local/results/kosmickrisp/clone/`, where `libMoltenVK.dylib` was
replaced. Apple's Metal cache folder for the game was copied before and put back after (identical to the copy).
Revert: delete `.local/results/kosmickrisp/`.
What was built (all from source, x86_64, `.local/results/kosmickrisp/build.sh`): upstream Mesa `674c54fd70`
(27.0.0-devel) with `-Dvulkan-drivers=kosmickrisp`, the Khronos Vulkan-Loader 1.4.369 and `vulkaninfo`. Upstream
needs no patch for x86_64: a Meson cross file and the native `mesa_clc`, `vtn_bindgen2` and `kk_clc` built first
(GNU `ranlib` from Homebrew's binutils breaks the archives; system tools first in `PATH`). The community fork's
prebuilt x64 package was not downloaded or run (binaries of unknown origin); its documents were read.
Facts:
- `vulkaninfo` (an x86_64-only binary, so under Rosetta) with the driver: Apple M4 Pro, Vulkan 1.4.368, driver
  KosmicKrisp, conformance 1.4.6.2, 146 device extensions, no `VK_KHR_portability_subset`.
- The renderer (`librendersystemvulkan.dylib`, build 6997) links no Vulkan library. It calls
  `dlopen("libMoltenVK.dylib")`, `dlsym`s only `vkGetInstanceProcAddr` and asks that for every other function,
  MoltenVK's private ones too (`vkGet/SetMoltenVKConfigurationMVK`, `vkGetPhysicalDeviceMetalFeaturesMVK`,
  `vkGetPerformanceStatisticsMVK`, `vkGetVersionStringsMVK`); it always asks for the instance extension
  `VK_MVK_moltenvk`. It creates its surface with `vkCreateMetalSurfaceEXT` and needs no `VK_EXT_metal_objects`.
- A forwarding shim is enough to start (`shim/mvkshim.c`, about 300 lines, one exported symbol): it forwards to the
  loader, lists and drops `VK_MVK_moltenvk`, and answers the five private functions (the Metal features struct, 328
  bytes, as the game's own MoltenVK returned it on this Mac).
- On KosmicKrisp the game enables 21 device extensions, among them `VK_EXT_extended_dynamic_state3`,
  `VK_EXT_multi_draw`, `VK_KHR_present_id2` and `VK_KHR_present_wait2`, which MoltenVK 1.2.5 does not have.
- Two things in upstream stop the game, both worked around in the shim: (1) the device has 32,768 occlusion queries
  in all (one Metal visibility buffer) and the game creates pools of 16,384, the third fails with
  `VK_ERROR_OUT_OF_DEVICE_MEMORY` and the game asserts; the game used query indices up to about 32 per pool, so the
  shim creates the pools with 2,048. (2) Timestamp queries were hidden (`timestampValidBits` 0) after the same error
  in the first run; not tested again without it, the failing pools were the occlusion ones.
- Not supported and logged by the game: `fillModeNonSolid` (wireframe), two dynamic-state-3 items. Two
  `QueuePresentAndWait() looped ... without a present event` lines in some runs, none in the timed warm runs.
- Screenshot at game clock 38:13 (`poc5-shot-45.jpg`): the fight, effects and the whole HUD drawn.
- Pipeline cache: the game rejects MoltenVK's file (device ID `1b0203f0` against `64`) and starts fresh. As with
  MoltenVK it compiles in six per-thread caches it never saves, so every run repeats the same hitches (4 runs: avg
  59.4-60.0 FPS, 1% low 6.2-6.3, worst frame 388-397 ms). With the shim giving all threads one cache and writing it
  to a file (95.7 MB for this window), the second run after is warm. KosmicKrisp's cache UUID is a hash of the
  driver build, so the file dies with every driver build.
- A clone at a new path costs one Rosetta translation of every game library: the first start took 15 min before
  the renderer loaded, later starts about 20 s.
Scenario: build 6997, `NOSTEAM=1` (Steam not running, all outbound network denied, `-insecure`), the game's default
settings (video config level 1 with both drivers; resolution not read), replay 9036234584, fight window
97250-98150 (901 frames), warm, K and M alternating, 18:22-18:28.

| | KosmicKrisp (shim, kept cache) | MoltenVK 1.2.5 (stock library in the clone) |
| --- | --- | --- |
| avg FPS | 76.2, 76.2, 76.6, 75.3 | 80.5, 80.9, 80.8, 79.3 |
| 1% low FPS | 42.5, 42.9, 43.1, 42.8 | 36.2, 35.8, 37.0, 36.9 |
| 0.1% low FPS | 32.8, 34.8, 34.5, 34.6 | 30.5, 29.4, 30.4, 29.9 |
| median frame, ms | 12.84, 12.80, 12.78, 13.00 | 12.20, 12.18, 12.18, 12.33 |
| 99th percentile, ms | 20.1, 20.5, 20.4, 20.6 | 21.8, 22.1, 23.2, 22.6 |
| worst frame, ms | 30.5, 28.7, 29.0, 28.9 | 32.8, 34.1, 33.0, 33.5 |
| hitches | 3, 3, 3, 2 | 8, 9, 8, 6 |

Meaning: feasible as an experiment. Warm, KosmicKrisp is about 5% slower on average and at the median, and steadier:
1% low about 17% higher, worst frame about 4 ms lower, in all 4 pairs.
Limits: default settings without Steam, not the user's; MoltenVK in the clone had the app's cache file but Apple's
Metal cache only as 8 runs at the clone's path filled it, not the app's primed state; the loader sits between shim
and driver; one window; no long session; nothing online. Not a product path as it stands: it loads our library into
the game in place of Valve's (MAINTAINING, "What counts as safe"), and upstream needs the occlusion-query fix.
Loading the shim without changing a file (same day, 19:20-19:35; the clone with Valve's own `libMoltenVK.dylib` back in
place, hash checked before and after):
- The game takes the shim when its folder comes first in `DYLD_LIBRARY_PATH` (`LIB_FIRST=<folder>` in `bench.sh`, 1
  run: device ID `64`, the shim's log written). The game binary is not hardened (code signature flags none).
- `launchctl setenv DYLD_LIBRARY_PATH` cannot deliver it (macOS 27.2.1): the command returns 0 and stores nothing
  (`launchctl getenv` empty, also for `DYLD_FOO`; `XDYLD_LIBRARY_PATH` and a plain test variable are stored and reach
  an app started with `open`). Tested with a harmless folder and two test apps, then unset.
- Two more links would drop it anyway (tested with the test apps from a shell): a hardened-runtime parent removes
  `DYLD_*` from its own environment and so from its children (`steam_osx` is hardened, no entitlement for it seen),
  and `/bin/bash` removes every `DYLD_*` name (the game's `dota.sh` is a bash script and then puts the game's folder
  first). A variable named `DYLD_FIRST` was lost in `bench.sh` the same way.
- So the only route seen is a launcher that starts the game binary itself with the variable set (the app's launch
  option form, if it starts the binary and not `dota.sh`; not tested with Steam).
- That run was cold in Apple's Metal cache (the folder had been put back; KosmicKrisp's kept pipeline cache was
  given): avg 18.9 FPS, worst frame 1,648 ms. KosmicKrisp needs both layers, like MoltenVK.
Patched drivers (same day, 20:59-21:32; same clone, scenario and method; the shim with no query cap, timestamps
shown and no kept pipeline cache; each driver with its own `MESA_SHADER_CACHE_DIR`). steamac
(github.com/fxgl/steamac, read from a local checkout) carries 98 KosmicKrisp patches on Mesa `ce576c29` (2026-10-05).
A sub-session ported them to `674c54fd`: 90 ported, 6 already upstream, 2 skipped (`port/PORT-NOTES.md`, branch
`kk-port`). Four x86_64 drivers were run:
- S: steamac's tree unchanged (October base + 98). P: the full port (90 on `674c54fd`). C: the port's first 17
  commits only, `467db89f`: query pools (0025 0037 0045 0064 0103), `fillModeNonSolid` (0022), caches and compile
  threads (0050-0055, 0057, 0062, 0063, 0076, 0080). U: unpatched upstream with the shim's workarounds (the table
  above).
- All three patched drivers run the game with no workaround in the shim and are warm from the second run by
  themselves (Mesa's disk cache, 26-41 MB for this window; Apple's Metal cache filled by the first run).

| warm, per run | C (17 patches) | P (full port) | S (steamac tree) | MoltenVK 1.2.5 |
| --- | --- | --- | --- | --- |
| avg FPS | 76.2, 76.1, 75.4, 75.7, 76.1, 76.5 | 71.1, 70.9, 71.0, 70.6, 70.5, 70.2 | 70.5, 69.8, 69.1 | 80.5-81.0 (8 runs) |
| 1% low FPS | 42.7, 42.4, 37.3, 38.6, 41.6, 42.2 | 38.7, 39.9, 39.8, 35.2, 34.2, 29.1 | 39.8, 32.1, 27.9 | 34.3-36.8 |
| 0.1% low FPS | 36.4, 33.7, 24.3, 26.2, 32.6, 32.2 | 27.6, 28.1, 27.2, 21.9, 22.6, 17.5 | 26.0, 21.1, 18.8 | 28.8-30.9 |
| worst frame, ms | 27.5, 29.7, 41.2, 38.2, 30.6, 31.1 | 36.3, 35.6, 36.7, 45.7, 44.3, 57.0 | 38.4, 47.3, 53.3 | 32.4-34.8 |
| median frame, ms | 12.74-12.88 | 13.35-13.53 | 13.49-13.70 | 12.09-12.22 |

- C is the pick: as fast as U with the hook (about 76 FPS, median 12.8 ms) and needs neither the hook nor the query
  cap. One more C run with a screenshot at 38:37 (`portc-shot.jpg`): scene and HUD drawn, 1% low 44.0.
- P and S are about 7% slower than C at the median and their lows fall run after run in the interleaved cycles
  (P 35 -> 29, S 40 -> 28 in three runs); cause not looked for. The 73 patches after the 17 serve other titles
  (sparse resources, transform feedback, sampler min/max, diagnostics) and cost Dota speed.
- C against MoltenVK in the clone: avg about 6% lower, 1% low higher in 5 of 6 runs (37-43 against 34-37), worst
  frame lower in 4 of 6. Two C runs had a 38-41 ms frame; MoltenVK's worst was steady at 32-35 ms.
- Licence (steamac `NOTICE`): its own changes in a patch take the licence of the project the patch applies to (MIT
  for the Mesa files).
Limits as above (default settings without Steam, MoltenVK without the app's primed caches, one window).
Options of driver C and a first cache build with Dota closed (same day, 21:49-23:00; same clone and method):
- `MESA_VK_ENABLE_SUBMIT_THREAD=1` against the default and `=0`, warm, 3 interleaved cycles: 1% low 43.7, 43.6, 44.0
  against 42.8, 43.1, 43.5 (default) and 41.0, 44.1, 40.7 (`=0`); worst frame 27.6-27.7 against 27.3-29.5 and
  27.8-33.9; avg 76.4-76.6 against 76.2-76.3. Small and inside what 3 runs can show; carried as the candidate.
- `MESA_DISK_CACHE_SINGLE_FILE=1`: same speed (3 runs), 3 files instead of 2,317.
- `MESA_KK_COMPILE_THREADS` 4, 12 (default), 16 on cold runs (2 each, Apple's folder put back and Mesa's emptied
  before each): no difference (avg 19.0-19.5 FPS, 104-110 hitches).
- Cache build: the app's derived list (`--derive`, 1,741,379 pipelines; first tier 349,570 by whitelist) replayed by
  the app's replay helper, copied to a path as long as the clone's game binary, against the shim and driver C.
  Playback 582 s for the tier (MoltenVK: about 9 min). The whole run took 2,391 s because Fossilize then wrote a
  pipeline cache file of 31.0 GB (KosmicKrisp stores the translated source per pipeline); that file is not needed
  when Mesa's disk cache is used and must not be asked for. Mesa's disk cache: 6.6 GB for the tier (the build has
  no zstd). Apple's folder: 229 -> 441 MB.
- First start of the game on those caches alone: avg 27.2 FPS, 74 hitches, worst frame 1,243 ms, against 19.0 /
  110 / 1,663 fully cold and 76 / 2-3 / 28-32 warm (runs 2 and 3 after it were warm). The game added 9.7 MB to
  the disk cache in that start against 22 MB in a fully cold one: about half of what it translates was not in
  the prebuilt set.
- Not the extension list: with the shim showing only the device extensions of the game's MoltenVK (the game
  then enables 11 instead of 21) the first start was the same (27.1 FPS, 63 hitches, again 9.7 MB added).
  Cause open: the first tier alone, or the driver's cache key differing between the replayer and the game.
So a prebuilt KosmicKrisp cache is not there yet: half coverage at first start, and 6.6 GB for one tier.
Why the prebuilt cache misses (2026-11-29, 00:39-06:35; same clone; a logging copy of driver C, `mesa-portd`, that
writes the parts of its cache keys; replays on 2 threads from 01:45 at the owner's request):
- The shim until here gave the game's compile threads one shared in-memory pipeline cache whenever
  `KKSHIM_PCACHE` was set, also when set empty, so the runs above called "no kept cache" had that part (nothing was
  saved). Fixed; the C numbers above have not been repeated with the shim passive.
- Dynamic state: on a Vulkan 1.4 driver the game uses extended dynamic state (dynamic set `20600f08.0407fe00.1`
  against the replay's `20000a00.04070000.0`), which changes the depth, stencil and blend state in every key. With
  the shim reporting Vulkan 1.2 and only the device extensions of the game's MoltenVK (`KKSHIM_API=1.2`,
  `KKSHIM_EXT_ALLOW`), to the game and to the replayer alike, both use `20000a00.04070000.1`. (The replayer
  otherwise enables all 139 extensions, the game 21; with the list, 11.)
- Without Steam the game ignores a `video.txt` copied into its `cfg` folder; the settings passed as console
  variables on the command line take away the passes of the default settings (a two-target pass, a D32 depth pass).
- Blend state of attachments with blending off: the driver hashes the factors and operations byte for byte; the
  game leaves other values there than the derived pipelines carry. A 15-line patch that leaves them out of the key
  (`port/normalize-blend-key.patch`) takes the state keys found in the tier's replay from 89 of 150 to 139 of 145
  (1,415 of 1,425 lookups).
- The full list adds nothing: all 1,741,377 pipelines replayed (2 h 51 min on 2 threads, keys only) cover the same 89
  game keys as the tier.
- The rest of the key does not match: of the game's 674 linked keys 297 are in the tier's replay; set layouts 37 of
  68, push ranges 1 of 3 variants, per-stage keys 274 of 452. First start with the patched driver, zstd built in and
  a clean replay: 27.3 FPS, 73 hitches, 7.9 MB added (unchanged); with every translation present and Apple's folder
  as the replay left it: 28.2 FPS, 67 hitches (the game added 4.2 MB of libraries to the replay's 116 MB).
- The cause is in what the derived list is: the miss logger (it works through the shim once the shim exports the
  14 functions it links) shows 0 of the game's 709 graphics pipelines in the derived set by Fossilize hash, and the
  same for MoltenVK in this setup (0 of 635). `fozjoin compare`: no set layout or pipeline layout in common, no
  sampler in the derived database, 2,726 of 4,316 shader modules equal. The derived pipelines are equal to the
  game's for MoltenVK's own cache, not object for object; Mesa's keys include the layouts.
- zstd in the driver did not shrink Mesa's single-file cache (6.2 GB for the tier); not looked into.
So a KosmicKrisp cache cannot be prebuilt from the present derivation: it would need set layouts, push ranges and
per-stage inputs equal to the game's (rules learned from captures on KosmicKrisp, as the engine table was learned),
or a driver key that leaves them out. Until then the driver warms itself from the second start (Mesa's disk cache).
Next, if the owner wants it: the same series with Steam in Offline Mode and the user's settings, five windows, the
MoltenVK side with the app's primed caches; a Fossilize replay against KosmicKrisp to build its cache with Dota
closed (the derived pipeline list is driver-independent; the cache file and Apple's entries are per driver).
Data: `.local/results/kosmickrisp/` (build, shim, `ab.sh`), runs `bench-kkw-*`, `bench-kkab-*`, `bench-kkpc*`,
`bench-kk-poc*`.

## 2026-11-27 - The early stop of the tier's spread passes in the app: the app's `--tier-run` with it files the same function entries in 183 s of passes instead of 434 s (1 offline run against a test Metal cache; no game run) - KEEP for the first tier only; the rest, the full set and the delta run every pass
Change (and how to revert): the rule of "The first tier's spread passes" in code: `SpreadCutoff` (Incremental.swift,
tested in `make -C src test`) and `spreadPasses(..., earlyStop:)` (Invoker.swift). After each v pass the app compares
the bytes of the helper's own `.list` files under its Metal folder (by the helper's bundle identifier; Apple appends a
record for each entry added or removed); after 8 v passes in a row that added nothing the remaining v passes are
skipped, b, f and m always run (a resumed tier counts from 0 again: at least 8 more v passes). Only `tierBuild` passes
`earlyStop: true`; the rest, the one-step full set and the
update's delta keep every pass. `DOTA2_LAUNCHER_ALL_PASSES=1` runs every pass in the first tier too. Revert: the commit,
or that variable.
Scenario: build 6997 (the scratch derivation of "The first real Dota update"), the app built from this branch,
`DOTA2_LAUNCHER_REPLAYER` = the test helper of run A (`local.spreadtest`, the same path; its function keys match), an empty
test Metal cache, `DOTA2_LAUNCHER_DATA` a scratch folder, `--tier-run <derive> <out> --first-only`, the game closed.
Result: tier replay 349,996 pipelines (349,570 graphics + 426 compute; 349,971 compiled), 0 failed, 0 shader libraries
failed; spread passes 189 scheduled, **149 v passes skipped** (v28 on), **183 s** (every pass: the script's run A
434 s, the app's own rebuilds 429-459 s; the script's cut runs B and D 168 and 167 s); 328 s in all.
Entries against run A: **functions.list 15,228 of 15,228 identical** (the passes add only function entries);
libraries.list 2,623 against 2,623 with the same stored sizes (checked against run A's snapshot after its replay before
the test cache was removed; `.local/results/prof-2026-11-27/notes.txt`), but 2,622 keys differ: the libraries come
from the tier replay (before any pass), so this is the replay step, which the rule does not touch; why two replays from
empty caches key their libraries differently was not determined (two replays without the rule were not compared). By
the earlier entry's condition ("if any entry differs, a first-sight series decides") the function entries decide here.
Not measured: the app's own path (the same-length helper with the game's identifier, into Dota's Metal folder that
already holds entries; growth is measured the same way there); the rule for the rest and the one-step full set (about 40 min; not run, the owner stopped further runs
on 2026-11-27) and level 1 (about 30 min): that is why the code limits it to the first tier; a game series (the
function entries are identical, the cache file is not written by the passes). The window's time estimates for the
first tier (`tierEstimate`, about 12 min at level 0) were not changed (about 4 min less now).
Verdict: KEEP (first tier only): the same function entries, 0 failed libraries, pass time 183 s in the app against
429-459 s for the app's every-pass rebuilds (about 58% less).

## 2026-11-27 - Profiling the game's main thread: what 68094, 61934 and the random frames are (Instruments' Time Profiler attached, offline: 1 `blast` test run, 2 `fresh` runs; 1 System Trace run and 1 all-process run that saved nothing) - NAMED: 68094 is the UI's style and layout pass with the scoreboard's update, 61934 a label's text layout; in the random frames the whole game is off the CPU for 11-21 ms, cause not determined
Owner's yes for a profiler on the game (unsafe category, experiments only) on 2026-11-27, offline.
Method: `xcrun xctrace record --template 'Time Profiler' --attach <pid>` from the game's start to its exit, then
`xctrace export` of the time-profile table (1 kHz samples of running threads, x86_64 backtraces under Rosetta; the
game's libraries have few names, so frames are library + offset, named afterwards by `source-reader` from the
strings and vtables in the binaries). Alignment: trace start (`start-date`) plus sample time, against the engine time
of `frames.csv` with an offset fitted so the render thread's samples fall in the 3 ms after each frame start (run 1
0.371 s, score 13,422 against a median of 3,800; run 2 0.387 s, 12,842 against 3,647). Per frame: the main thread's
samples against the normal frames' share (9.0 samples per normal frame of 10.7-10.8 ms). Scripts:
`.local/results/prof-2026-11-27/` (`tp2tsv.py`, `attrib.py`, `gaps.py`; outputs `attrib-fresh.txt`).
The profiler does not move the frames: `blast` 80.1 FPS / 1% low 42.8 (plain 79.8-80.1 / 41.7-42.2 in "The hitch
series"); `fresh` 91.1 / 59.9 and 91.5 / 58.2 (the evening's other `fresh` runs 88.7-94.9 / 54.5-60.8).
Result:
- `fresh` 68094 (41.8 and 42.0 ms; 28 and 34 main-thread samples, about 35 at the normal rate: the difference is where
  they fall): the excess over normal frames is in libpanorama's
  `CUIEngine::LayoutAndPaintWindows` -> `CTopLevelWindow::LayoutAndPaintIfNeeded` (its profiler scopes "ApplyStyles"
  and paint) -> `CTopLevelWindow::PerformLayout` and `CUIPanel` layout traversals, called each frame from libengine2
  (job name "Panorama Anim Update"), and libclient's `CDOTA_Hud_Scoreboard::EventHudUpdate` chain (7 and 10
  samples; in the whole recording only in this frame) through a UI event dispatch. Names: `source-reader` from profiler
  scope, log strings and vtables in the binaries (list in `.local/results/prof-2026-11-27/notes.txt`). So: the UI restyles and lays out the HUD when the scoreboard changes.
- `fresh` 61934 (28.6 and 28.8 ms, 26 and 25 samples): the same layout pass, reached from the client's
  `CRenderGameSystem::OnClientPreOutputParallelWithServer`, ending in a `CLabel` virtual -> pango
  `pango_layout_get_extents` -> FreeType's CFF glyph interpreter and fontconfig: measuring a label's text (12-17
  samples). `blast` 97917 (27.0 ms, test run) is the same text path (10 pango samples; notes.txt).
- The start event (60230-60233, 6.28-6.37 s after the first timedemo frame by `worst-frames.py`): libclient's spawn-group shutdown ("SpawnGroupActuallyShutdown", "SyncUnloadSpawnGroup")
  and the network system: the replay unloading spawn groups as the timedemo starts.
- Random frames (3 frames, all in run 2: 60923 31.8 ms, 60924 30.2 ms, 64912 26.0 ms; run 1 had none of 25 ms or
  more): only 9-11 main-thread samples each, with gaps of 10.9-21.2 ms without one, and in those gaps all the game's
  other threads together have 6 to 13 or more samples, where 50-100 are expected (each worker thread runs about a
  third of the time otherwise). The whole game is off the CPU. These three fall outside the three stretches of "The
  hitch series" (60923/60924 before the first, 64912 between the first two), so those stretches are not a rule. The main
  thread's last sample before each gap is in a different place (scene system, particles, animation, sound), with an
  unresolved address on top (outside every loaded image: Rosetta's runtime, inferred), so it is not one lock.
  Blocked (a page fault or a system call) or not scheduled by the OS: the time profile cannot tell.
- Thread states, tried: Instruments' System Trace on a 60 s slice wrote a 38 GB raw recording into the temporary
  folder and filled the disk (a 37.8 GB raw file, notes.txt; recording lost; the raw files removed; the user's config files and the installed cache
  file checked unchanged afterwards). A Time Profiler run over all processes (who has the CPU in the gaps) hung in
  xctrace's processing after the recording and was stopped with SIGINT: nothing saved. xctrace leaves its raw
  recordings (`instruments*.ktrace`, 0.17-0.85 GB per Time Profiler run, notes.txt) in the temporary folder.
Meaning: the two fixed frames are the game's UI code on the main thread (style, layout, text measurement), which no
safe setting reaches (the render-target cache was rejected the same evening). The random frames are not work at all
but the game stalled as a whole.
Not measured: why the game is off the CPU in the random frames (3 frames of one run) (needs thread states: a System Trace only seconds long,
or an all-process profile that saves); the frames in cold runs; `blast`'s random frames of 2026-11-25.
Verdict: NAMED (68094 and 61934: UI work in the game's code, no lever in the safe rules; random frames: the game
stalled as a whole, cause not determined).

## 2026-11-27 - The UI's render-target cache on (`+panorama_disable_render_target_cache 0`) against stock, `fresh` (8 runs in the game, Steam in Offline Mode, warm; 2 miss-logger probe runs, 1 short probe of the variables) - REJECTED: 87% fewer new render targets, frame 68094 about 1 ms (2%) lower, the 1% low and the random frames unchanged; the UI looks the same
Hypothesis (from "The hitch series", next step 1, reworded after reading the game): 68094 comes with the window's
largest burst of new images (113 render targets), and the UI creates render targets all through the window (this
entry's stock probe: 5,738 in the window, one 1019x162 target 746 times); if creating them is the cost, reusing them makes 68094 and the window
cheaper.
What the variables are (`source-reader`, `libpanorama.dylib` of build 6997, disassembly; no help texts in the game):
- The step as proposed cannot be run: Steam's `+@panorama_min_comp_layer_dimension 0` names no variable in this build
  (the string is in no library of the game), so it changes nothing. The nearest, `panorama_temp_comp_layer_min_dimension`
  (default 512), only enlarges temporary layers to at least 512 pixels; the image log cannot tell which targets are
  temporary layers, and the repeated small ones are not enlarged, so it was left out (one variable).
- `panorama_disable_render_target_cache` (default 1: the UI's render-target cache is **off** in the stock game): with
  0, a released target goes into a cache capped by `panorama_render_target_cache_max_size` (default 30 MiB, 4 bytes
  per pixel) and a request of the same or a smaller size reuses it instead of creating a new one. Flags 0x10 (hidden,
  inferred not archived), no min/max. This was tested, one variable, value 0.
Change (and how to revert): `+panorama_disable_render_target_cache 0` on the bench's command line only (after the
bench's own `+@panorama_min_comp_layer_dimension 0 -prewarm_panorama`). Nothing to revert: `machine_convars.vcfg` was byte for byte unchanged after every run and no
UI variable appeared in the user's config files; the only change in `user_convars` is the game's launch counter
(every run). Script: `.local/results/pano-2026-11-27/series.sh` (it compares and would have put the file back).
Scenario: build 6997, the installed first tier at level 0, the user's settings of 2026-11-27 (2560x1440, render
scale 0.80, `r_low_latency` 1; "The hitch series"), `fresh`, warm. Steam offline (no logon since 17:52, checked
before each part). Probes first: one short run with `+find` of the variables (22:15, another replay; it printed nothing), then one
miss-logger run per variant, both with `+panorama_stats_log_time 20` (22:18-22:24); then one warm-up run per variant with
8 screenshots each (not timed), then 3 cycles, V0 (stock) and V1 (cache on), the order alternating per cycle
(22:24-22:45).
Result:

| | V0 stock | V1 cache on |
| --- | --- | --- |
| new render targets in the window (probe, M) | 5,738 | **749** |
| of them before 68094 (frames 68086-68094) | 113 | **25** |
| 1019x162 render targets created in the run | 746 | **0** |
| frame 68094, ms (3 runs) | 41.8, 41.6, 41.4 | 41.7, 39.9, 40.9 |
| frame 61934, ms | 28.3, 30.0, 28.9 | 29.1, 28.9, 29.4 |
| avg FPS | 92.1, 91.2, 91.8 | 92.2, 91.7, 92.1 |
| 1% low FPS | 60.2, 56.4, 57.8 | 59.0, 55.6, 59.8 |
| 0.1% low FPS | 40.9, 32.2, 36.2 | 35.7, 29.3, 37.6 |
| other frames of 25 ms or more (30 or more), per run | 0, 6, 3 (0, 5, 1) | 3, 10, 2 (3, 5, 1) |

- 68094 is lower with the cache on in all 5 pairs: timed 0.1, 1.7 and 0.5 ms (mean 41.6 -> 40.8 ms), warm-up 43.3 ->
  41.1, probe 42.5 -> 41.4. About 1 ms of a 40 ms frame.
- Screenshots (`.local/results/pano-2026-11-27/shots-*`, matched to frames by the clock offset of "The hitch
  series"): pairs 68144/68154 (just after the burst) and 68449/68462 (game clock 24:52/24:53) show the same UI: top bar,
  hero panel, kill feed, health bars, minimap, replay controls, no missing or stale parts. The differences are the
  game moment (frames apart) and the mouse pointer (a hover tooltip in one).
Meaning: the cache does what it says (87% fewer new render targets in the window, none of the repeated 1019x162 ones),
and the UI draws the same, but 68094 gets only about 1 ms cheaper and the 1% low and the random frames not at all:
creating render targets is a small part of the time at 68094 and none of the random frames. The 40 ms are other main-thread work of the UI or the game (layout, styles, scripts: not visible without
a profiler). No other UI variable in the game's list targets that work.
Not measured: the cache with a larger `panorama_render_target_cache_max_size`; `panorama_composition_atlas` and the
layer-cache variables (`panorama_disable_layer_cache`, `panorama_min_comp_layer_cache_cost` 16,
`panorama_comp_layer_lru_lifetime` 1 s), whose effects were not traced in the code; cold runs; `blast`.
Verdict: REJECTED (68094 about 1 ms lower, the 1% low and the random frames unchanged; 3 timed runs each, interleaved;
`fresh` only, warm, 2560x1440, build 6997). No useful gain for a variable that changes how the UI renders; stock
stays. The 68094 item closes as UI work with no known safe lever.

## 2026-11-27 - The hitch series: what the worst frames left are (16 runs in the game, Steam in Offline Mode, warm, 2 windows; plain against MoltenVK's activity log, interleaved, 3 cycles; 1 miss-logger run per window) - ATTRIBUTED (by kind): no frame of 20 ms or more in the D runs is shader work; `fresh` 68094 comes with a burst of new images and command buffers on the main thread (a UI panel, inferred); `fresh`'s random frames are main-thread stalls with no shader or image signature, in three stretches of the replay
Question (previous entry, "What still hitches"): what are the 45 ms frame at `fresh` 68094 and the random 30-45 ms
frames: shader work (a set gap), the GPU or presentation side, or the game's main thread?
Scenario: `experiments/hitch-series.sh --i-am-offline` as prepared, 21:03-21:30 (27 min, not 40); Steam's
`connection_log` showed a user-initiated logoff at 17:52 and no logon since, `WantsOfflineMode` 1. Build 6997, the
installed first tier at level 0 (the game's cache file byte for byte the installed copy after the series; nothing
rebuilt or put back). 2 warm-up runs, then `fresh` and `blast` x {P plain, D with
`MVK_CONFIG_PERFORMANCE_TRACKING=1 MVK_CONFIG_ACTIVITY_PERFORMANCE_LOGGING_STYLE=1`}, order alternating per cycle,
3 cycles, `CACHE_STATE=warm`; then M, one run per window with the miss logger (planned as not timed; its `fresh` run
came out as fast as P: 91.9 FPS, median frame 10.65 ms, so its frames are counted below where said). All 16 runs exit 0.
**Settings changed since 2026-11-26**: the user's `video.txt` before every run of this series says 2560x1440 (before:
1920x1080), `r_low_latency` 1 (before: 0), `mat_viewportscale` 0.798978 (before: 0.803125); fullscreen, FSR and shader
quality 0 as before. The bench copies that file and does not write it. So frame times here are not comparable with
earlier series (`fresh` median frame 10.6-10.7 ms against 8.4-10.2 ms in the cold first-sight runs of 2026-11-26,
10.1-10.2 in that day's slower third cycle); within this series they are.
P against D (avg / 1% low FPS, per cycle): `fresh` P 91.9 / 57.2, 92.3 / 59.2, 91.7 / 57.2; D 91.2 / 58.8, 91.6 / 54.5,
91.5 / 56.9. `blast` P 79.8 / 42.2, 80.0 / 41.7, 80.1 / 41.7; D 75.8 / 42.2, 79.6 / 42.3, 79.2 / 41.6. About within the
run-to-run spread (one D `fresh` run's 1% low of 54.5 is below every P run; one D `blast` run is slower, median frame
13.0 against 12.3-12.5 ms), so D is used for attribution, not for timing.
Method of attribution (scripts `.local/results/experiments-2026-11-27/h/`, git-ignored: `align.py`, `attr.py`):
`frames.csv` has, per frame, the start and the swap; MoltenVK's "Frame interval" lines were matched to the swaps by
their sequence (clock offset 0.395-0.421 s in all six D runs, median spread 0.5 ms in `fresh`, 1.3 ms in `blast`;
`mvk-hitches.py` fits by logged work, which these frames hardly have). "Complete MTLCommandBuffer" is wall time from
commit to completion, not GPU time (MoltenVK 1.2.5 `MVKQueue.mm`, read from a copy whose commit is not proven;
`source-reader`); this corrects the reading of 2026-11-21 ("GPU completion time ... about 2.5x", `blast` 97684). The
miss logger's `imagelog.tsv` has no times, but one blit per frame (12,218 blits, 12,204 frames, 14 before the first
frame): blits counted give the frame, to within a frame.
Result ("D" = the 3 D runs; "runs" counts the 6 timed runs unless said):

| Frame (counter) | Runs | ms | Inside the frame | Kind |
| --- | --- | --- | --- | --- |
| `fresh` 68094 | 8/8 (P, D, M, warm-up) | 40.8-42.6 | start to swap 40-42 ms, swap to next start 0.7-1.1 ms; next two frames 18-20 and 16-17 ms. Shader work 0 (D); no pipeline created in the 150 ms before (M). 16 command buffers complete in it (12 of 0.0-0.6 ms; normal: 2) and 13 more in the next or the one after (10 of 6.5-8.7 ms), in 3/3 D. The largest image burst of the window just before it (M) | burst of images and command buffers, main thread |
| `fresh` 61934 | 8/8 | 28.1-29.1 | start to swap 28 ms; no shader work, no pipeline, 1 new image in the frame (M), 2-4 command buffers. Not over 20 ms at 1920x1080 on 2026-11-26 | main thread, replay content |
| `fresh` 61652, 63469 | 3/3 D | 23.3-23.6, 20.7-21.4 | 61652: 4-5 pipeline compiles of 1.2-1.6 ms in all, the rest of the ~13 ms above the median not logged (the previous entry's "set gap or replay content" row) | main thread, replay content |
| `fresh` random | 1 of 6 each | P 12 frames of 25 ms or more (6 of 30 or more), D 15 (7), at 21 counters; max per run 30.2-41.6 | start to swap = the frame; shader work 0 in every D run; no pipeline in the 150 ms before (M); 2-4 command buffers (one D frame, 61651, 4+5); an image created in the 3 frames before for 37% of them, the base rate over all window frames is 37% | main thread, cause not named |
| `blast` 97683/97684, 97917, 97503, 97544, 97453, 97575 | 6/6 each | 20.7-28.7 | logged shader work at most 1.5 ms (97544, 7 pipeline compiles), the rest main thread | replay content |
| `blast` random | - | none of 25 ms or more in the 6 timed runs (largest 23.9); the warm-up run has one of 31.3 (97890), not attributed | - | - |

- The burst before 68094 (M, frames 68088-68094): 133 new images (no other frame of the window has more than 25)
  and 119 buffer-to-image copies. 113 are render targets (usage colour attachment + sampled + transfer: 62x62 x34,
  43x43 x20, 50x4 x20, 43x29, 74x74 and 128x128 x10 each, 40x20 x3, 64x43 and 384x43 x2 each, one 1095x1080, one
  1019x162, all one mip level), 20 are uploaded textures (usage sampled + transfer: 32x32 RGBA, small BGRA ones).
  Inferred, not read: these are the UI's (Panorama's) composition layers and icons of a panel appearing; the miss
  logger does not name who creates an image. Steam starts the game with
  `+@panorama_min_comp_layer_dimension 0 -prewarm_panorama` (2026-11-20), the bench too.
- `fresh`'s random frames are not spread over the window: in the 6 timed runs all 21 counters fall in three
  stretches, 61428-61651, 65298-65883 and 69106-69756, none in 62000-65249, 66000-67999 or 70000-71850 (the other two
  runs: warm-up 63615 at 34.4 ms, a cold random frame on 2026-11-26 too; M 61354 at 30.0 ms). Within a stretch they
  land at a different frame in each run; the stretches' median frames are 10.4-10.5, 10.9-11.0 and 10.2-10.4 ms
  (window 10.6-10.7).
- In `blast` the random 30-45 ms frames of 2026-11-25 (6 in 9 warm runs; build 6988, 1920x1080, the full set) did not
  appear in the 6 timed runs (one in the warm-up); with build, resolution and set all different, this is no finding
  about them: they stay unexplained.
- Left of shader work in the windows: 2 SPIR-V conversions per window (1.8 ms at most) and a few hundred pipeline
  creations from cached functions (`fresh`: 479-480 per D run, 117-147 ms in all, at most 2.4 ms).
Meaning: no frame of 20 ms or more in the D runs of these windows is shader work: there is no set gap to close here.
68094 is main-thread work that comes with the window's largest burst of new images (most likely a UI panel), the other
frames are main-thread work too. MoltenVK's log and the miss logger see nothing in `fresh`'s random frames; naming them
needs a sampling profiler on the game's main thread (unsafe by "What counts as safe": experiments only, offline).
Not measured: cold first-sight runs (this series was warm); what the game does at 68094 (no profiler); whether the
settings change (resolution, `r_low_latency`) moved any frame; `blast`'s random frames.
Possible next steps (none run): (1) 68094: `+@panorama_min_comp_layer_dimension` above 0 as a launch option
(a stock variable; hypothesis: fewer composition layers make the panel's frame cheaper), `fresh`, plain against the
value, 3 cycles interleaved, about 20 min offline, screenshots checked (the UI must look the same; Steam passes 0 on
macOS for a reason not known).
(Later the same evening: that variable does not exist in this build; the render-target cache was tested instead and
gave about 1 ms at 68094, entry above.) (2) the random frames: one offline run with Instruments' Time Profiler attached (unsafe
category, experiments only; the owner's decision), the main thread's samples in those frames.
Verdict: ATTRIBUTED by kind (68094: main thread with an image burst, not shader work, 8 of 8 runs; `fresh`'s random
frames: main thread, no signature in MoltenVK's log or the miss logger, in three stretches of the replay). The caches
have no gap in these windows.

## 2026-11-27 - What still hitches with the caches in place: the worst frames left per window, from existing run data, and the plan for one attributing series (run data of 57 runs re-read; no game run) - PREPARED: one frame of 45 ms in `fresh` and random 30-45 ms frames are the unexplained ones; the series waits for Steam in Offline Mode
Question: with the caches in place, which frames over 20 ms are left in the fight windows, and which have no known
cause? The fights are CPU-bound and every setting tried is exhausted (Settled list), so the remaining gain is in these.
Data (no new run; build 6988, the user's settings since 2026-11-24): the cold first-sight series of 2026-11-26 with the
first tier installed (`t1-TIER`, 3 runs per window; the installed state today) and with the full set (`t1-FULL`), and
the warm runs with the full set of 2026-11-25 (`win-FS`, `res-S80`, `samp-CTL`, `set-CTL`: 9 blast, 12 timid, 6
wallachia; no warm `fresh` or `timid2` runs exist at these settings). New read-only tool `experiments/worst-frames.py`:
every frame of 20 ms or more in the window, merged across runs by counter (one counter apart counts as the same frame),
with how many runs show it and the time since the first timedemo frame; "start" marks the timedemo's start event (the
tool's band 6.3-6.8 s; 2026-11-25 measured 6.45-6.7 s, these runs 6.36-6.63 s).
Result (the largest frames of 20 ms or more per window, not every one; "runs" is how many of the window's runs show it):

| Window | Frame (counter) | Runs | ms | Kind | What is known |
| --- | --- | --- | --- | --- | --- |
| fresh (cold, TIER and FULL) | 68094 | 3/3 and 3/3 | 44.7-47.1 | fixed | In every run, second runs too (2026-11-24/25): not shader work. **Cause not known**; the worst frame left in any window. |
| fresh (cold) | 62394, 63615, 65713 (TIER); 65248, 65432, 69435 (FULL) | 1/3 each | 36-44 | random | **Not known.** Cold runs only (no warm `fresh` data): shader work or the random kind below. Smaller random ones 25.8-29.4 ms (61512, 67639; 69246, 61244, 62006). |
| fresh (cold TIER) | 61652 | 3/3 | 20.6-23.2 | fixed | Replay content or a set gap; not attributed. |
| blast (warm) | 97872, 97819, 97729, 97561, 97614, 97946 | 1/9 each | 30.7-45.1 | random | The "random 33-38 ms frame" of 2026-11-25 (Known oddities), here up to 45 ms. **Not known.** None over 26.5 ms in the 3 cold TIER runs. |
| blast (cold and warm) | 97684 | 3/3 and 3/3 cold, 9/9 warm | 21.6-26.7 | fixed | 2026-11-21: drawable wait and command buffers about 2.5x the usual GPU time: GPU or presentation side, replay content. |
| wallachia (cold and warm) | 90029, 90096 (warm also 90184, 3/6) | 3/3, 6/6 | 20.0-24.6 | fixed | Replay content (fixed in cold and warm alike); not attributed further. Once each: 90407 (20.6, FULL). |
| timid (warm) | 55579 (and 55651, 6/12) | 12/12 | 20.1-23.6 | fixed | Replay content; not in the cold TIER runs over 20 ms. |
| blast (cold TIER) | 97503, 97543, 97575 | 1/3 each | 20.4-23.1 | random | Small; the kind above. |
| timid2 (cold TIER) | 41092 | 1/3 | 28.3 | random | Once. |
| every window | the start event | 57/57 (one to three frames each) | 21.9-33.1 | start | The timedemo's own event 6.6 s after playback starts (2026-11-25); a harness artifact. |

- So the frames left are of three kinds: the start artifact (not the game), content-tied 20-26 ms frames at fixed
  counters (heavier replay frames; blast's attributed to the GPU or presentation side), and two unexplained ones: the
  45 ms frame at `fresh` 68094 in every run, and random 30-45 ms frames that appear once per run at no fixed place.
- Against the method: the TIER and FULL runs are cold first-sight runs, one per install; the warm runs come from four
  series of one day with the same caches and settings. Counts are of frames, not of a metric; nothing here is an A/B.
Plan (not run; the game is not started without Steam in Offline Mode, which only the person at the Mac can switch on):
one series, `experiments/hitch-series.sh --i-am-offline` (new, tracked), with the installed caches as they are (the
first tier at level 0; nothing rebuilt or put back), warm, at the user's settings, build 6997:
- Windows `fresh` (68094 and the cold random frames) and `blast` (97684 and the warm random frames).
- Variants, interleaved run by run, the order alternating per cycle, 3 cycles: P plain; D with MoltenVK's activity
  log (`MVK_CONFIG_PERFORMANCE_TRACKING=1 MVK_CONFIG_ACTIVITY_PERFORMANCE_LOGGING_STYLE=1`; did not move frames on
  2026-11-21). Then one run per window with the test-only miss logger (`INJECT=experiments/misslog/bin/libmisslog.dylib`;
  it slows the game, so its frames are not timed; it names the pipelines created and the images made at the frame's
  time). 2 warm-up runs, 12 timed runs, 2 logger runs: about 40 minutes.
- Attribution per frame from D (`experiments/mvk-hitches.py`): pipeline compiles or conversions in the frame
  (shader work: then the logger run names the pipeline), a drawable wait or long command buffers (GPU or presentation
  side), or neither (the game's main thread: replay content). A frame counts as one kind when that kind explains at
  least half of its time above the window's median; a random frame is attributed only if it appears in a D run.
- Expected: P against D within the run-to-run spread (if not, the log changes the frames and D is used only for
  attribution); 68094 attributed in 3 of 3 D runs; the random frames: at least one per D run in blast.
- What it decides: a shader-work frame is a set gap (an Invoker rule or table row, as ice_surface_dota was); a GPU or
  presentation frame and a main-thread frame have no lever in the safe rules (MAINTAINING "What counts as safe"), and
  the item closes as content.
Verdict: PREPARED; needs Steam in Offline Mode for about 40 minutes.
Run the same evening (27 min): the entry above, "The hitch series".

## 2026-11-27 - The first tier's spread passes: 169 of 189 file nothing; the v series stopped after 8 empty passes gives the same Metal entries in 168 s instead of 434 s (offline, test Metal cache; 1 tier replay + 4 pass schedules; no game run) - PROMISING (offline, entry for entry, 2 runs each); not the default
Hypothesis: almost all of the first tier's 189 spread passes file no Metal entry, the long tail of the v series above
all (its passes 20-176 hold 12-6,440 members each of the few largest v groups, and each pass costs a process start:
about 1.7 s for a pass of 12 pipelines). A pass that files nothing leaves Apple's cache as it was, so leaving it out
changes nothing for the passes after it. Proposed rule, which the earlier entries did not test (2026-11-25 cut the m
series by place, for the full set): **stop the v series after 8 v passes in a row that add no entry to Apple's cache;
then b 1-9, f 1-3 and m 2 as now.** It needs no new constant per build: the series runs as long as it files entries.
Scenario: build 6997 (a fresh `--derive` in a scratch data folder; the tier and its schedule are those of 2026-11-26,
349,570 pipelines, 189 passes, 1,091,778 pipeline replays); the replay helper copied into a bundle with the test id
`local.spreadtest` (so Dota's cache, the installed cache file and the app's data are untouched; the game was closed);
the same commands as the app's `tierBuild`: the tier replay with whitelist mask 40, then each pass read-only with
mask `pipeline`, 8 threads, one process at a time, with the app's MoltenVK logging variables. Entries: every
`functions.list` / `libraries.list` key with its stored size (hash of the key, compared entry for entry, not counted).
Pass times are of the replay process only; counting the entries after each pass is outside them. (The 2026-11-26
script's 407 s for the same 189 passes ran without MoltenVK's logging variables, which the app and these runs set;
the installed app's own log of today: 429 s.) Scripts:
`.local/results/experiments-2026-11-27/runA.sh` (A), `runS.sh` (B, C, D from A's snapshot after the replay), `common.sh`.
Result:

| Run | Schedule | Passes | Pass time | Entries | Against A |
| --- | --- | --- | --- | --- | --- |
| A | the app's (v 1-176, b 1-9, f 1-3, m 2), after the tier replay (147 s, 15,141 entries) | 189 | 434 s | 17,851 | - |
| B | v 1-27 (the rule: v20-v27 empty), b, f, m 2; from A's snapshot | 40 | **168 s** | 17,851 | **identical** |
| C | the app's again, from A's snapshot (the noise floor) | 189 | 430 s | 17,851 | identical |
| D | as B | 40 | 167 s | 17,851 | identical |

- The passes that file entries (A; B and D the same, pass for pass, entry for entry): v1 118, v2 848, v3 627, v4 399,
  v5 273, v6 200, v7 119, v8 37, v9 26, v10 23, v11 9, v12 4, v13 10, v14 3, v15 1, v16 3, v17 2, v18 1, v19 1, and
  **f3 6** (2,710 in all, all `functions.list`). Nothing from v20-v176 (157 passes, 287 s), b 1-9, f 1, f 2 or m 2.
  The libraries are complete after the replay.
- The result is deterministic here: the full schedule twice (A, C) and the cut one twice (B, D) end with the same
  17,851 keys.
- In the app's rebuild (727 s at level 0: export 32, derivation 84, replay 148, passes 459) the rule would make the
  passes about 180 s (the same 61% less), the rebuild about 7.5 min instead of 12. The check after each pass is two
  file sizes: every insert or removal appends to a `.list` file (next entry), so a pass that files nothing leaves both
  unchanged.
Why b 1-9, f 1-2 and m 2 stay in the proposal although they filed nothing: f3 did (6 entries), the b and f passes are
only 13, and 2026-11-25 found entries from b2, b3, b5, b6, f2, f3 and m2 in the full set. Cutting them is not tested.
Not measured: the rule for the rest and for a one-step full set (199 passes; nobody counted their v passes one by
one; a full-set run is about 40 min, over this session's budget); level 1 (1.23 M tier pipelines; not run); the app's own
code path (no code changed); the game-identity helper (its keys differ from the test helper's, the rule counts growth
and does not depend on them).
What would still be needed before it could become the default: (1) the rule in `spreadPasses` behind nothing,
then one app `--tier-run` at level 0 against a test cache, entry for entry with run A (about 8 min); (2) the same for
the rest (about 40 min) before it is used outside the tier; (3) one level-1 tier run (about 30 min). No game series is
needed while the entries are identical: the cache file is not written by the passes and Apple's cache ends with the
same keys, so the game sees the same caches. If any entry differs, the 2026-11-26 first-sight series (cold, 5 windows,
3 cycles) decides.
Verdict: PROMISING offline (same entries, 61% less pass time, twice each); the default schedule is unchanged.

## 2026-11-27 - Apple's Metal function cache has a size limit: 1 GiB of stored entries, least recently used go first (system binaries read, the level-1 snapshot's list replayed, 1 offline replay into a full test cache; no game run) - CONFIRMED: the cap is 1,073,741,824 bytes; the level-1 set alone fills it
Question (open item, 2026-11-26 "After a flip to shader quality 1 and back"): a level-1 build dropped 10,980 of 69,851
level-0 function entries; is that a size limit near 1.1 GB?
Read in the system (macOS 27.2, the dyld shared cache, `dyld_info -disassemble`; a `source-reader` subagent, read
only; addresses are of this macOS build):
- `Metal.framework`, `MTLCompilerFSCache::MTLCompilerFSCache`: the size limit starts at `0x40000000` (1 GiB); the
  environment variables `MTL_SHADER_CACHE_SIZE` and then `FS_CACHE_SIZE` can set it, but any value above 1 GiB is set
  back to 1 GiB, and 0 turns the cache off. So 1 GiB is the most it can be. `openSync` passes the value to
  `libCoreFSCache.dylib`.
- `libCoreFSCache.dylib`, `_fscache_insert_and_retain`: when the bytes in use plus the new entry exceed the limit,
  entries are dropped from the tail of a recency list until it fits; entries in use or touched by this process are
  skipped; a lookup (`_fscache_find_and_retain`) moves an entry to the head. Least recently used order. If it still
  does not fit, the insert is refused (an error, not a reset). The data file is never reset.
- The `.list` file: a 44-byte header (u32 at 36: the number of stored records), then 56-byte records {size, offset,
  32-byte key, flag}, then appended edits: an insert is a record with flag 0, a removal {0, index, key, 1}.
  Other strings: `FS_CACHE_RESET`, `FS_CACHE_REUSE_ON_REBOOT`, `MTL_SHADER_CACHE_READ_ONLY`. No `com.apple.Metal`
  defaults domain exists.
- Inferred, not read: `functions` and `libraries` are two caches with a limit each.
Checked on our own file (`tier-2026-11-26/snap-q1-full`, the level-1 build's Metal folder; `fsreplay.py` replays the
edits): 134,269 stored records plus 3,996 edits (2,106 inserts, 1,890 removals) leave 134,485 entries of
**1,073,739,160 bytes, 2,664 bytes under 1 GiB**. The file is 1.12 GB because it keeps freed space; the limit counts
stored bytes. Its `libraries` cache: 26,149 entries, 474.6 MB, no removals.
One live check (`.local/results/experiments-2026-11-27/captest.sh`; offline, a test bundle id `local.captest`, 2.5 min): an
APFS clone of that full folder as the test cache, then the level-0 first tier (349,570 + 402 pipelines) replayed into it
with the test helper. Stored bytes before 1,073,739,160, after **1,073,741,624 (200 bytes under 1 GiB)**: 4,718 new
function entries (43.8 MB) went in and **4,680 old ones were removed**; `functions.data` stayed 1,121,349,632 bytes
(the new entries reuse freed space). The other entries the tier needs were already in the folder. No library failed.
Meaning:
- The 10,980 lost level-0 entries are the cap: the level-1 set alone needs about 1.0 GiB of function entries, so the
  two levels can never share one folder, and the newest build pushes out the least recently used entries of the other.
  The app's per-level Metal folder (2026-11-26, swapped in at put-back) is the right design, not a work-around.
- A level-1 full set is at the limit by itself: if a later Dota update makes the level-1 set larger, its own first
  entries would be pushed out by its own later ones (the entries a build touches are skipped, but a build runs as
  hundreds of processes: each spread pass is a new process). Worth a check of the stored bytes after the next level-1
  rebuild (the `metal_bytes` the app records is the size of `libraries.data` only, so it cannot show this; `fsreplay.py` can).
- The level-1 tier alone (17% of the level-1 pipelines) is well below the limit, which fits it being at least as
  good as the full level-1 set in `timid` (2026-11-26) but does not explain it.
- The limit cannot be raised (an environment variable can only lower it). Level 0 is not at risk: 563 MB of
  functions for the full set in one step; Dota's own folder today (first tier and the game's sessions) 123.5 MB stored.
Not determined: whether the level-1 build also had inserts refused; how the game process orders its lookups
(it does not matter for a folder per level).
Verdict: CONFIRMED (binaries and our own file agree to 2,664 bytes; a live insert into a full cache removes old entries and stays under 1 GiB). Open item closed.

## 2026-11-27 - The first real Dota update (6988 -> 6997) through the installed app: level 2, the list unchanged (the app's log and data read only, one 6997 derivation in a scratch data folder; no game run) - KEEP: levels 1-2 did the right thing on a real update; level 3 (test V5) still not run; nothing in the tables due
Question: what did the installed app (1.0.0, first tier installed at level 0 the same afternoon) do with the first real
Dota update, what does that prove, and is any table due for a relearn?
What happened (`launcher.log`, `caches/updates.tsv`, `staleness.txt`, `--info`, `--fingerprint` of the installed app, all
read only): when the game quit, the update check found the stamp's `hint` changed (build 6988 -> 6997, `dirs`
6f215a8104b6cec8 -> 711a0df8af11ec25), brought the export up to date (153,605 entries: 49 read, 153,556 reused, 1 s),
derived the list (25 s), compared it with the new first tier (349,996 of 1,741,403) and wrote "update 6988 -> 6997:
list only (the list is unchanged)". Level 2, 0 new and 0 gone pipelines, 0 shader files changed, 28 s in all, cache
file 79,680,456 bytes before and after (not rewritten). The stamp's `env` (macOS, MoltenVK hash, path lengths, rules)
and `set` (export, quality, list digest 2762ca4346b49c8c) are as before; `--fingerprint` now says "changed: nothing".
The renderer libraries (`librendersystemvulkan.dylib`, `libscenesystem.dylib`) have the SHA-256 the engine table's
baseline was learned with.
What changed in the files (the manifest of the 6988 export kept from 2026-11-25, `quality1-2026-11-25/export-q1`,
against the installed 6997 one; materials left out, since that export was made at level 1 and its versions differ by
`:q1`): 49 `G` entries (models of the main package) have a new CRC, and 3 `P` entries are gone (Chaos Knight's
`chaos_knight_armageddon_charge_active`, `_bumper` and `_takeoff` particles). Shader files 0, materials 0 (the app's
own record), map models 0. The 49 are trees and plants (`models/props_tree/*`, `maps/*/trees/*`, the reef kelp and
corals, cavern crystals and spores): in all 49 the mesh gained a `BLENDINDICES R8G8B8A8_UINT` stream (stride 20 -> 24;
in the cavern ones the normal also went from `R8G8B8A8_UNORM` to `R32_UINT`) and the draw-call row changed (63 rows),
which looks like skinned trees (bones). Each new vertex layout is already used by 749-4,857 unchanged models
(counted by attribute name, index and format), which fits the derived list staying the same; the list's digest is the
proof, the layout count only the likely reason. Scripts: `.local/results/experiments-2026-11-27/u/` (`cmpg.py`,
`layouts.py`).
The tables:
- Engine table: the staleness signal says "learned on Dota 6988; this Dota is 6997; 0 new shader families" (0 new
  materials, renderer unchanged). By MAINTAINING ("After a Dota update") the check is due only when that signal fires.
  It did not, and no shader file changed, so: nothing to do.
- Tier table: a fresh `--derive` of 6997 in a scratch data folder (2 min) resolves 1,812 of 1,812 static and 1,048 of
  1,048 flag rows, and its tier is byte for byte the tier of 2026-11-26 (349,570 hashes). Whether Steam's Linux list
  has a new manifest id was not checked (`steamcmd`, 3.1 GB); since the set is the same, a relearn could only add
  rows for pipelines the set does not have. Nothing to do.
- Offline hit rate against the new build: not possible in a meaningful way. Our answer keys are captures of 6988 games;
  with 0 shader files changed and the derived set identical, scoring them again gives the 2026-11-25 numbers by
  construction. A 6997 key needs a capture run in the game (Steam in Offline Mode).
What it proves: levels 1 and 2 work on a real update with no shader change: the check ran by itself after the game
quit, read only what changed, wrote the list and the stamp, and left the installed caches alone, in 28 s (the
estimate in MAINTAINING was 39 s at normal priority). Also seen in the log: at 17:24, before the update, the launcher
found the cache file changed after one game session (Steam online) and put the kept copy back (0 s): the game's own
rewrite of the cache pair (Known oddities, 2026-11-20) happened again.
What it does not prove: level 3 (the delta replay, test V5): no pipeline was new, so the delta path never ran, and
`DOTA2_LAUNCHER_DELTA=1` stays off; the update check over a full-set install; an update that changes shaders or the
renderer. The 199-pass schedule against the full one on a new build (open item) has nothing to check either: the set
is the same.
Verdict: KEEP (levels 1-2 as designed on a real update). Test V5 still waits for an update with new pipelines.

## 2026-11-26 - The first tier as the default build and Apple's cache folder kept per level, checked in the app (offline; scratch data folder; 1 run per step; no game run) - KEEP: a rebuild ends after the tier (12.3 min with one interruption), a flip puts back cache file and Apple's cache with 0 entries missing (21 s to level 1, 8 s to level 0)
Hypothesis: the two changes of today (commits c0491ba and 7ccb86c: Apple's Metal cache folder kept with each kept
level; the first tier as the whole default rebuild, the rest on request) do in the app what their tests say.
Change (and how to revert): the build of branch `tier-default` at a141034. `results/tier-2026-11-26/verify.sh`:
`DOTA2_LAUNCHER_DATA=<scratch folder>` holding the level-1 full set of the entry "The app's own rebuild at shader
quality 1", that set installed in the game; then `--update` after each change of `video.txt`. The user's cache file,
Metal cache, `cfg` folder and `video.txt` were put back afterwards (0 differences against the backup). Revert of the
changes themselves: `DOTA2_LAUNCHER_FULL=1` builds the full set as before; the folder copy has no switch.
Scenario / settings / build: build 6988, macOS 27.2, M4 Pro, AC power, Dota closed.
Result:
- **Tier-only rebuild, level 1 -> 0, interrupted once**: SIGINT 60 s after the tier replay (206 s after the start:
  export, derivation 84 s, tier replay 54 s, 13 passes), exit 130, "interrupted (signal 2): helpers stopped". The second
  `--update`: "going on from the kept steps (metal-staged, set 1741379, tier-replay, tier-spreads 13)", "spread: going
  on after pass 13 of 189", then "first tier installed (349996 of 1741403 pipelines); the full set is optional and not
  built", 531 s. **737 s (12.3 min) in all**; cache file 79,680,963 bytes (the size of every tier build so far);
  `tier-state.txt` `stage=tier ... rest=-`; `caches/resume` gone; `--info` "valid; first part installed", `--plan`
  "nothing". This is also the resume of an interrupted rebuild that the earlier test missed (at level 0, in the tier).
- **The copy of Apple's cache before the first replay**: after the interrupt `caches/quality-metal/` holds `metal`
  and the stamp; its entries are those of the level-1 folder before the rebuild (165,659 library and function keys,
  0 missing, 0 extra). At the tier install: "kept the caches of shader quality 1 in quality1", "kept Apple's Metal
  cache of shader quality 1 as it was before this rebuild"; the kept folder again 0 missing, 0 extra.
- **Put-back to level 1: 21 s** (export 5 s, prime 13 s): the game's cache file is the kept one byte for byte; the live
  Metal folder has the 165,659 entries of before the rebuild, **0 missing** (without the folder copy: the level-0
  build had left 161,347 entries live). The level left, a first tier only, is kept with its `tier-state.txt` and its
  Metal folder ("kept ... in quality0 (the first part, 349996 of 1741403 pipelines)").
- **Put-back of the tier-only level 0: 8 s**: `tier-state.txt` back (`stage=tier`), the live folder entry for entry
  the state after the tier install (161,347, 0 missing, 0 extra), `--info` valid, `--plan` nothing.
- **The rest on request** (`DOTA2_LAUNCHER_FULL=1`): "the first tier is installed already (349996 pipelines); building
  the rest from it" after a new derivation (83 s; the kept steps were removed with the tier install); interrupted,
  started again: "going on from the kept steps (metal-staged, set 1741379, tier-installed, tier-metal ...)";
  interrupted again. The rest was not built to its end here (its 37.5 min are in "The app's own two-step rebuild at
  level 0"), and the window's "Build the full set" button was not clicked.
- **Update check over a first tier** (the stamp's `dirs` hint changed by hand, `--plan`): "update 6988 -> 6988:
  entries changed S0,M0,P0,G0,H0", "stamp only", 1.6 s. The level-2 comparison with the new tier needs changed
  entries and did not run (the next Dota update, test V5).
- Disk, logical sizes: a kept level 1 is 2.6 GB (the 997 MB file, its list, 1.6 GB of Apple's folder), a kept
  tier-only level 0 1.7 GB (Apple's two data files keep their size whatever is in them). Clones share blocks until
  one side changes.
Verdict: KEEP. Not measured: the game after a put-back with the folder (the state is entry for entry the one
measured as `FULL` and as the tier this morning), the "Build the full set" button, level 2 over a first tier.

## 2026-11-26 - Why the game does not exit after `timid2` with every quality setting on: one sample of the hanging process (offline; 1 run, level-0 caches, all-on `video.txt`) - FACT: the hang is in the game's own shutdown, after its main loop returned; not the caches, not the harness
Question (open item): all 9 all-on `timid2` runs of this morning wrote a complete frames file and then did not exit.
Change (and how to revert): none. `video.txt` = the all-on file for one run (`bench.sh --i-am-offline hang-timid2`,
limit 125 s), `sample dota2 5` at 95 s; the user's `cfg` folder and Dota's Metal cache put back afterwards (0
differences against the backup).
Result: the hang repeated (901 frames written; the harness ended the process at the limit). The game's console log
ends at 23:04:34 with "Dispatched EventAppShutdown_t", "MainLoop returning", "Source2Shutdown",
"ShutdownSource2Logging", and stdout has "** Unknown exception behavior: 0" in the same second. In the sample 61 s
later the main thread is in one place in all 2,986 samples: `Source2Main` (libengine2) -> libclient.dylib (four
frames) -> translated code (Rosetta), no system call below it; every worker thread (GlobPool, Async Pipeline,
VKRenderThread, audio) is parked in its wait. So the game hangs while shutting down its client library, after the
timedemo and the main loop ended. Which client code it is cannot be told without symbols (first-sight 1% low in this
run 6.5 FPS, worst frame 494 ms: the level-0 caches under all-on settings, as measured this morning).
Verdict: FACT. The frames of those runs are complete and valid; the no-exit is the game's shutdown with these settings
in this replay, outside what the caches or the harness do. Not pursued further (it would need a debugger on the game).

## 2026-11-26 - After a flip to shader quality 1 and back: the level-0 caches with Apple's cache as the level-1 build left it, against the fresh level-0 set at first sight (offline, cold, 4 windows, 1 run each: stopped after cycle 1) - WORSE, clearly, but below the method's 3 runs: 1% low 13-22 FPS against 44-54; decision: keep Apple's cache folder with each kept level
Hypothesis: the level-0 function entries that the level-1 build pushes out of Apple's cache (entry below: 10,980 of
69,851) belong to pipelines the game draws, so a put-back that restores only the cache file leaves first-sight
hitches.
Change (and how to revert): none in the code. Two snapshots installed by `results/tier-2026-11-26/series2.sh`
(prefix `b1`): `FULL` = the user's level-0 cache file and Dota's Metal cache folder as the one-step rebuild left
them; `BACK` = the same cache file with the Metal cache folder after the app's level-1 rebuild on top (the state a
put-back gives; the four put-backs of the entry below changed no entry). Each run: snapshot installed, one first
start, then the window. The user's caches, `cfg` folder and `video.txt` were put back and verified afterwards.
Scenario / settings / build: build 6988, the user's usual settings (shader quality 0), macOS 27.2, M4 Pro, Steam in
Offline Mode, `experiments/bench.sh`. Planned as 3 interleaved cycles of five windows; **stopped after cycle 1 on the
user's wish to keep runs short**, so one run per variant and window, `fresh` only for `FULL`. No screenshots (the
series ends with them); the variants differ in caches only, not in what is drawn.
Result (cold; avg / 1% low / 0.1% low FPS, worst frame, hitches; numbers in `results/tier-2026-11-26/b1-cycle1.tsv`):

| Window | FULL | BACK |
|---|---|---|
| wallachia | 112.5 / 49.4 / 32.3, 31 ms, 6 | 86.0 / 14.4 / 6.2, 162 ms, 22 |
| timid | 93.8 / 47.8 / 38.8, 26 ms, 3 | 86.5 / 12.7 / 6.3, 158 ms, 21 |
| timid2 | 108.4 / 53.7 / 38.5, 26 ms, 3 | 105.5 / 21.8 / 5.0, 199 ms, 13 |
| blast | 83.2 / 44.3 / 35.6, 28 ms, 3 | 78.1 / 16.7 / 8.4, 119 ms, 21 |

- Offline before the game runs: 4,762 of the 10,980 missing function entries are entries of the level-0 first tier
  (the tier snapshot's 15,133 function entries that the fresh set holds), so the loss is not in the undrawn part.
- Why they go: `functions.data` is 563 MB for level 0 alone, 1.12 GB for level 1 alone and 1.14 GB for level 1 built
  on top of level 0, not the sum. That fits a size limit near 1.1 GB in Apple's function cache; not verified. If it
  holds, the level-1 full set alone is at the limit, which may bear on why the quality-1 tier alone was steadier than
  the full set in `timid` (open item).
- Remedies by replay (the level-0 tier replay alone, or with its spread passes, on top of the `BACK` state) were
  started and gave no number: the watcher missed the end of the replay twice, and the user then chose the folder copy.
  Not measured.
- Cloning the 1.6 GB Metal cache folder (APFS) took 0.02 s.
Verdict: WORSE, by a margin far outside the run-to-run spread of these windows (the FULL values match the level-0
series of this morning), but with one run per window it does not meet the method; treat the sizes as indicative.
Decision (user, 2026-11-26): the app keeps a copy of Apple's Metal cache folder with each kept level and swaps it in
at put-back; `FULL` in this entry is exactly such a swapped-in folder. The folder must be copied before the rebuild
for the other level starts its first replay (when the level is set aside today, at the tier install, the new level
has already written into it). Implementation handed to the coordinating session; not built or measured here.

## 2026-11-26 - The app's own rebuild at shader quality 1, end to end from a level-0 install, and the flips between the levels (offline; scratch data folder; 2 level-1 rebuilds, 1 level-0 rebuild, 4 put-backs; no game run in this entry) - KEEP after one fix: the rebuild works (2 h 17 min, first part after 32 min, 997 MB, no failed shader library); the kept level was removed by every install (bug, fixed in 263629b), with the fix a flip is 11-17 s
Hypothesis: the app does at level 1 what the `--tier-run` build of the entry "A shader quality 1 set built for the
first time" did, keeps the level-0 caches aside while it does, and a later flip of the video settings puts the kept
level back in seconds.
Change (and how to revert): none in the code for the rebuild runs (the build of main at 7a251a3). The flips were
timed with the fixed build (commit 263629b, see the bug below). `results/tier-2026-11-26/q1app.sh` and `flips.sh`:
`DOTA2_LAUNCHER_DATA=<scratch folder>`, a clone of the user's app data (stamp version 1, level 0, built in one step),
`--update` after each change of `video.txt` (the user's file for level 0, the all-on file of
`results/quality1-2026-11-25/video/` for level 1). The runs install into the game: its cache file, Dota's Metal cache,
the `cfg` folder and the app data were backed up first and put back at the end of the evening.
Scenario / settings / build: build 6988, macOS 27.2, M4 Pro, AC power, Dota closed. One run per step unless said.
Result:
- **First update check on the version 1 stamp** (level 0): 39.3 s, "list only (first list for the installed caches)",
  a version 2 stamp and a list of 1,741,403 pipelines (`installed-set.txt` 33.1 MB); nothing rebuilt.
- **Level 0 -> 1, `--update`** (plan: "full rebuild (video settings changed the shader quality from 0 to 1); about 2
  hours, the first part ready after about half an hour"): export at the level 6 s (153,608 entries, 29,406 read,
  124,202 reused), derivation with shader extraction 187 s (7,219,665 pipelines, 23,880 modules; tier 1,232,297 of
  7,219,263, 17.1%), tier replay 6.4 min, 157 passes 1,337 s: **the first tier installed 32.0 min after the start**
  (the level-0 caches kept in `caches/quality0` at that moment). Rest replay 19.2 min, 189 passes 5,124 s: **the full
  set in place 104.9 min later, 2 h 16 min 56 s in all**. Cache file 997,130,277 bytes, 7,219,689 pipelines, 0 failed
  shader libraries in both replays, stamp `conventions=7c09... invoker=6 quality=1` (level 0: `4897...`, `5`),
  `tier-state.txt` `stage=full tier=1232723 full=7219689`. `installed-set.txt` **137,174,278 bytes (131 MB**; the docs
  guessed about 140), `installed-modules.txt` 1.55 MB; the app's data 1.4 GB after the run. The second level-1 rebuild
  (below) took 2 h 18 min 34 s, its first tier 29.2 min; cache file 997,129,368 bytes.
- The interrupt after the tier install did not reach the app (the script's fault: the signal went to a subshell), so
  the resume at level 1 was not exercised and there is no app-made level-1 tier snapshot.
- **Bug: the kept level is removed by every successful install.** Log, one second after "the full set is in place":
  "quality: removed the kept caches of shader quality 0". `pruneParkedLevels` (`Update.swift`) compared the kept
  level's stamp with the stamp of the level just installed; `conventions` (the table as that level reads it) and
  `invoker` (the rules version) differ per level, so a kept level never passed. Consequence, measured: the flip back
  to level 0 was a **full rebuild, 43.3 min** (first part after 11.6 min, 199 passes, cache file 354,575,151 bytes),
  and the flip forward again a full level-1 rebuild (above). `levelPlan`, which decides the put-back, was right and
  tested; the prune was not under test. Fix by the coordinating session's worker (commit 263629b): the prune compares
  a kept level with the stamp that level would have now (`keepParkedLevel` in `Incremental.swift`, `currentStamp`
  takes the level), with tests for "the other level kept, nothing else changed" in `make -C src test`.
- **Flips with the fixed build** (the level-1 set of the second rebuild installed; `caches/quality0`, which the app
  had kept at the tier install and the old build removed at the end, put back once by hand from a copy saved in
  between; everything after that is the app's own): `--update` at level 0 **13.6 s**, at level 1 **16.6 s**, at level
  0 **10.7 s**, at level 1 **16.4 s**. Each: export at the level 4-6 s, "kept the caches of shader quality <other>",
  "put back the caches of shader quality <n>", prime 4 s (level 0) or 10-11 s (level 1), "library cache grew by 0
  bytes while checking". After each flip the game's cache file is byte for byte the kept one, `--info` says "valid"
  and names the other level as kept (388 MB for level 0, 1,135 MB for level 1), `--plan` "nothing"; the kept folders
  survive every run. The window text for the plan: "... are still valid and are put back in a few seconds."
- **Apple's Metal cache across the levels** (entry keys from the `.list` files): the user's level-0 state has 12,971
  library and 69,851 function entries. After the level-1 rebuild on top of it: 28,843 library and 136,816 function
  entries (`libraries.data` 277.5 -> 560.7 MB, `functions.data` 1.14 GB); every level-0 library entry is still there,
  but **10,980 of the 69,851 level-0 function entries (15.7%) are gone**. The level-0 rebuild on top of that state
  dropped 14,420 of its 165,659 entries and added 10,452; the next level-1 rebuild ended at 165,564 unique entries,
  164,850 of them those of the first. The four put-backs changed no entry (prime checks libraries, and none was
  missing). So the function cache does not hold both levels whole: each level's rebuild pushes out part of the
  other's function entries, and a put-back does not bring them back. What that costs in the game after a flip back
  is measured in the entry above.
- **Start to window with the 997 MB file** (the swapchain mark in the 15 starts per variant of this morning's all-on
  series, `results/roadmap-2026-11-25/starttime.py`): quality-1 set **11.2-12.2 s, median 11.75**; quality-1 tier
  alone (270 MB) 4.0-4.3 s (4.2); the level-0 set (355 MB) under the same settings 5.6-6.1 s (5.8). At the user's
  usual settings: level-0 full set 5.7-6.0 s (5.8), level-0 tier alone (80 MB) 2.4-2.5 s (2.5). About 10-12 ms per MB;
  the docs' estimate for level 1 was about 13 s.
Verdict: KEEP. The app's rebuild at level 1 is measured end to end; the flips are seconds only with the fix (263629b,
not merged at the time of writing), and until Apple's cache folder is kept with the level they leave the game
hitching (entry above). Open: the resume of an interrupted level-1 rebuild in the app (not exercised), and
the window's "about 10" minutes for the level-0 first part (measured 12.1 and 11.6).

## 2026-11-26 - In the game with every quality setting on: the quality-1 set, the level-0 set and the quality-1 tier alone at first sight (offline, cold, 5 windows of which 4 by the method, 3 interleaved cycles) - KEEP: the quality-1 set removes the about 330-840 ms first-sight frames the level-0 set leaves (1% low 3-11 -> 19-47 FPS); the tier alone is at least as good as the full set
Hypothesis: with the high settings stored in `video.txt` (`shaderquality 1`) the level-0 caches miss what is drawn
(offline 31-53% of the keys) and the quality-1 set (offline 96.9-99.7%) removes the first-sight frames; the quality-1
tier (17% of the set) does the same in the windows.
Change (and how to revert): none in the code. `video.txt` was replaced by the all-on file of 2026-11-25
(`results/quality1-2026-11-25/video/ALLON.txt`: against the user's file shadows, SSAO, deferred lights / specular /
bloom / height fog, high-quality water, grass, cloth, creatures, tree wind, particle fallback 0, `shaderquality 1`;
resolution, FSR and render scale unchanged) for the whole series and put back at the end. Three variants, each a
snapshot of the cache file and Dota's Metal cache folder: Q1 = the quality-1 set of the entry below (164,414 entries),
Q1T = its first tier alone (49,608), Q0 = the level-0 set the app's `--rebuild` installed (entry below, 82,244). Each
snapshot was started once under the all-on settings before the series, so the game's own first-start work is in it.
Before every measured run the variant's snapshot was installed and the game started once (`timid`, `+quit`), so every
measured run is the first sight of its window (`results/tier-2026-11-26/c2.sh`, `series2.sh`). Revert: the user's
cache file, Metal cache folder and `video.txt` were put back from `results/tier-2026-11-26/user-backup/` after the
series and checked (cache file byte for byte and against the app's `blob.sha`, 82,822 Metal entries, `--info`
"valid", `shaderquality 0`).
Scenario / settings / build: build 6988, macOS 27.2, M4 Pro, AC power, Steam in Offline Mode (checked per
`offline-testing.md`), `experiments/bench.sh --i-am-offline`, `CACHE_STATE=cold`, windows wallachia, timid, timid2,
blast, fresh; 3 cycles, the order of the variants rotating per cycle; 1920x1080 fullscreen, FSR, render scale ~80%,
`fps_max` 240; nobody at the Mac (idle time logged before each run). `experiments/ab-compare.py --cache cold`.
Result (3 runs per variant and window, all cold; the three runs' values):

| Window | Variant | 1% low FPS | 0.1% low FPS | Worst frame ms | Hitches | Avg FPS |
| --- | --- | --- | --- | --- | --- | --- |
| wallachia | Q0 | 3.3 / 3.4 / 3.4 | 1.2 / 1.4 / 1.4 | 843 / 725 / 716 | 47 / 49 / 52 | 57.1 / 57.2 / 57.1 |
| | Q1 | 28.5 / 32.8 / 30.7 | 15.2 / 21.6 / 18.1 | 65.7 / 46.4 / 55.4 | 7 / 6 / 8 | 81.3 / 81.5 / 81.3 |
| | Q1T | 35.4 / 34.6 / 35.1 | 19.7 / 22.1 / 19.6 | 50.7 / 45.3 / 51.1 | 5 / 7 / 6 | 82.1 / 81.9 / 82.1 |
| timid | Q0 | 2.8 / 2.8 / 2.8 | 2.4 / 2.4 / 2.4 | 416 / 413 / 419 | 47 / 46 / 48 | 54.9 / 54.9 / 55.0 |
| | Q1 | 24.0 / 29.0 / 29.6 | 9.5 / 18.5 / 18.8 | 104.8 / 54.1 / 53.3 | 16 / 15 / 12 | 76.9 / 77.1 / 77.9 |
| | Q1T | 37.1 / 37.2 / 36.9 | 20.3 / 20.1 / 19.5 | 49.3 / 49.8 / 51.3 | 4 / 4 / 4 | 78.9 / 78.9 / 79.1 |
| timid2 (see below) | Q0 | 6.0 / 5.6 / 5.8 | 1.7 / 2.0 / 1.7 | 589 / 502 / 588 | 17 / 18 / 15 | |
| | Q1 | 32.5 / 32.0 / 30.5 | 14.1 / 13.0 / 12.8 | 71.2 / 76.9 / 78.0 | 9 / 7 / 8 | |
| | Q1T | 32.0 / 36.6 / 36.9 | 16.7 / 16.5 / 16.3 | 59.9 / 60.7 / 61.5 | 7 / 6 / 6 | |
| blast | Q0 | 4.5 / 4.6 / 4.6 | 3.0 / 3.1 / 3.0 | 331 / 326 / 330 | 67 / 67 / 68 | 51.6 / 51.5 / 51.1 |
| | Q1 | 32.1 / 31.3 / 19.4 | 21.0 / 16.3 / 5.3 | 47.7 / 61.6 / 187.4 | 5 / 4 / 10 | 71.3 / 71.1 / 70.0 |
| | Q1T | 35.5 / 31.8 / 35.9 | 21.0 / 17.2 / 21.4 | 47.6 / 58.3 / 46.8 | 4 / 5 / 5 | 71.4 / 71.9 / 72.1 |
| fresh | Q0 | 10.9 / 10.8 / 11.0 | 3.6 / 3.7 / 3.7 | 368 / 377 / 364 | 123 / 127 / 127 | 76.9 / 76.5 / 77.4 |
| | Q1 | 46.9 / 46.9 / 47.4 | 26.4 / 25.9 / 26.7 | 65.0 / 53.7 / 62.7 | 21 / 23 / 21 | 80.7 / 81.2 / 81.1 |
| | Q1T | 49.0 / 50.1 / 50.3 | 25.3 / 27.2 / 27.4 | 64.1 / 56.9 / 57.8 | 18 / 12 / 15 | 81.5 / 81.0 / 81.5 |

- Q1 against Q0, `ab-compare`: "better" in wallachia, timid, blast and fresh (1% low, P99 and hitches in all four;
  worst frame and 0.1% low in wallachia and fresh, in the others "separate ranges, gap within spread" because of one
  slow Q1 run each). Frames over 100 ms: Q0 14-35 per window and run; Q1 0, except one each in two runs (timid cycle 1, 104.8 ms; blast
  cycle 3, 187.4 ms).
- Q1T against Q1, `ab-compare`: "no measurable difference in lows, worst frame, P99 or hitches" in wallachia and
  blast; "better" in timid (1% low 36.9-37.2 against 24.0-29.6, hitches 4 against 12-16) and in fresh (1% low only,
  49.0-50.3 against 46.9-47.4). In no window is the tier worse. Why the tier alone is steadier in timid was not
  looked into (one guess, not tested: the full set's larger caches cost something while the game loads; its first
  start takes 20-22 s against 12-13 s for the tier and 14-15 s for Q0).
- timid2: in all 9 runs the game wrote its frames file (complete, 1,306 lines, as in the level-0 series) and its log
  ends with the normal shutdown lines about 45 s after the start, but the process did not exit and the harness ended
  it at its 300 s limit (exit code 137). `ab-compare` refuses such runs; the row is from `--force` and is not a
  result by the method. It points the same way as the other four windows. The hang at exit happened only in this
  window and only under the all-on settings (the level-0 series' timid2 runs, entry below, exited normally); not
  looked into.
- The median frame is the same for all three variants (11.8-12.1 ms; blast 13.6-14.0; timid2, forced, 10.4-10.5): the sets differ in the slow
  frames only. Against the user's usual settings (entry below) the all-on settings cost about 30% average FPS with
  the quality-1 set (for example wallachia 81 against 112, blast 71 against 107 in the faster cycles).
- With the quality-1 set the windows still show worst first-sight frames of 46-105 ms (one run 187 ms) and 1% lows of 19-47 FPS, where the
  level-0 set under the usual settings has 23-33 ms (fresh 45-47 ms) and 45-78 FPS (entry below): the sets are not
  the only difference between the two series (settings), so this is no measurement of what the quality-1 set misses.
- Screenshots (one more run per variant after the series, not measured, `results/tier-2026-11-26/shots/`): all three
  variants draw the scene and the fight normally, with shadows and the high-quality water visible.
- Machine state: no run-to-run warning from `ab-compare` in this series (in the level-0 series before it the third
  cycle was slower).
Not measured: warm runs (the second sight); the quality-1 set under settings between the user's and all-on; the app's
own `--rebuild` at level 1 with its install and the parking of the level-0 caches.
Verdict: KEEP. With the high settings stored in `video.txt` the quality-1 set is worth its rebuild: at first sight
the about 330-840 ms frames of the level-0 caches are gone and the 1% low goes from 3-11 to 19-47 FPS in four windows by the
method (and the same in the fifth, forced). The first tier alone (28.8 min of building instead of 2 h 14 min) is in no
window worse than the full set, so the app's order (tier first, playable, the rest later) holds at level 1 too.

## 2026-11-26 - In the game at level 0: the first tier alone against the full set at first sight (offline, cold, 5 windows, 3 interleaved cycles, the user's usual settings) - KEEP: no measurable difference in any window
Hypothesis: the first tier (349,570 of 1.74 M pipelines, offline the same hits as the full set on all 32 keys) is in
the game equal to the full set at first sight.
Change (and how to revert): none in the code. Two variants, each a snapshot of the cache file and Dota's Metal cache
folder taken during the app's own `--rebuild` (entry below): TIER = right after "first tier installed" (17,851
entries, cache file 79.7 MB), FULL = after the resume (82,244 entries, 354.6 MB). Install and first start before
every measured run as in the entry above (`results/tier-2026-11-26/series.sh`, `series2.sh`). Revert: as above.
Scenario / settings / build: as above, but the user's own `video.txt` (`shaderquality 0`; 1920x1080 fullscreen, FSR,
render scale ~80%).
Result (3 runs per variant and window, all cold; the three runs' values):

| Window | Variant | 1% low FPS | 0.1% low FPS | Worst frame ms | Hitches | Avg FPS |
| --- | --- | --- | --- | --- | --- | --- |
| wallachia | FULL | 49.0 / 51.1 / 49.6 | 30.2 / 36.2 / 36.9 | 33.1 / 27.6 / 27.1 | 4 / 5 / 6 | 107.2 / 113.1 / 113.3 |
| | TIER | 51.8 / 51.4 / 49.9 | 37.4 / 36.7 / 31.8 | 26.7 / 27.3 / 31.4 | 6 / 5 / 5 | 112.5 / 113.4 / 111.7 |
| timid | FULL | 55.8 / 56.0 / 55.4 | 38.6 / 39.4 / 40.1 | 25.9 / 25.4 / 24.9 | 4 / 4 / 4 | 117.7 / 118.1 / 116.9 |
| | TIER | 56.4 / 55.6 / 55.7 | 42.4 / 41.6 / 41.0 | 23.6 / 24.1 / 24.4 | 4 / 4 / 4 | 117.9 / 117.3 / 116.4 |
| timid2 | FULL | 64.7 / 66.9 / 54.8 | 39.9 / 42.2 / 39.4 | 25.1 / 23.7 / 25.4 | 3 / 2 / 4 | 128.1 / 127.0 / 108.7 |
| | TIER | 64.9 / 65.9 / 58.1 | 41.0 / 43.7 / 35.4 | 24.4 / 22.9 / 28.3 | 2 / 2 / 3 | 126.3 / 127.8 / 127.2 |
| blast | FULL | 51.4 / 52.2 / 44.9 | 38.3 / 39.2 / 37.5 | 26.1 / 25.5 / 26.6 | 5 / 4 / 3 | 106.8 / 107.4 / 83.5 |
| | TIER | 52.7 / 52.8 / 44.8 | 39.9 / 40.8 / 37.8 | 25.1 / 24.5 / 26.5 | 4 / 5 / 3 | 107.0 / 107.5 / 83.6 |
| fresh | FULL | 77.6 / 74.7 / 56.4 | 44.0 / 41.3 / 30.5 | 45.6 / 45.7 / 47.1 | 11 / 15 / 15 | 117.6 / 116.9 / 95.7 |
| | TIER | 74.3 / 77.7 / 60.3 | 38.9 / 45.8 / 36.1 | 46.6 / 44.7 / 46.1 | 16 / 11 / 8 | 117.1 / 117.9 / 96.7 |

- `ab-compare`: "no measurable difference in lows, worst frame, P99 or hitches" in all five windows; no metric of the
  ranked ones is called better or worse for either variant.
- The third cycle ran in a slower machine state for both variants in blast and fresh (average FPS about 20% lower,
  median frame 9.0 -> 11.8 ms in blast, 8.4 -> 10.1-10.2 in fresh; `ab-compare` warns) and for FULL in timid2: the kind of shift the interleaving is for.
  Cause not known (nobody at the Mac; idle time logged).
- The game's first start after an install: 10-13 s with the tier, 14-15 s with the full set.
- The first version of the series script counted those first starts (exit code 1, no frames file, normal for a start
  that quits) as failed runs and stopped after four measured runs; the corrected copy went on and kept the four.
- Screenshots (one more run per variant, not measured): both variants draw the fight normally.
Not measured: warm runs; a session longer than a window with the tier alone (the rest of a real match).
Verdict: KEEP. At the user's settings the first tier alone gives in the five windows what the full set gives, 12 min
after a cold start of the rebuild instead of 50. The two-step order stays.

## 2026-11-26 - A shader quality 1 set built for the first time: the first tier, then the rest, with the app's `--tier-run` (offline; 1 run, the tier twice; no game run in this entry) - MEASURED: tier 28.8 min, the rest 105 min, 2 h 14 min in all, cache file 997 MB, no failed shader library
Hypothesis: the level-1 set (7.22 M pipelines) builds as the level-0 one does; the estimates were about 30 min for
the tier, 1 to 2 hours for the rest and about 660 MB.
Change (and how to revert): none in the code. `results/tier-2026-11-26/q1run.sh`: `fozsynth derive --quality 1 --set
--hashes --tier src/invoker-tier.txt` from the level-1 export of 2026-11-25 (the same 7,219,263 graphics hashes as the
database `q1speed-2026-11-25/db1`, checked hash for hash), then `Dota2Launcher --tier-run` with a scratch data
folder. The replay helper was the app's own game-identity copy (`samelength-r`), so the entries went into Dota's
Metal cache, emptied first: the test helper's library entries are keyed differently (entry below) and the game would
not find them. The user's cache file, Metal cache folder and `video.txt` were backed up before
(`results/tier-2026-11-26/user-backup/`) and put back after the game series (entries above). Nothing was installed
into the game by this build; the cache files stayed in the scratch folder.
Scenario / settings / build: build 6988, macOS 27.2, M4 Pro, AC power, Dota closed, one process at a time, 8 threads,
nothing else heavy running.
Result:

| Step | Pipelines | Spread passes | Time | Cache file | Entries in Apple's cache | Libraries |
| --- | --- | --- | --- | --- | --- | --- |
| First tier: replay | 1,232,297 graphics + 426 compute | - | about 7 min | 269,641,868 bytes | | |
| First tier: passes | 3,873,735 replays | 157 | 1,302 s | | | |
| **First tier** | | | **1,729 s (28.8 min)**; alone, a second time: 1,727 s | 269.6 MB | **49,608** | 132.8 MB |
| Rest: replay | 5,986,966 | - | about 25 min | 997,129,741 bytes | | |
| Rest: passes | 18,603,705 replays | 189 | 4,799 s | | | |
| **Rest** | | | **6,305 s (105 min)** | | | |
| **Both steps** | 7,219,689 | 346 | **8,047 s (2 h 14 min)** | **997 MB** | **164,414** | 508.6 MB |

- 0 failed pipelines and 0 failed shader libraries in both steps.
- The tier's 49,608 entries are from the second tier build (`q1tier.sh`, `--first-only` into the emptied cache). The
  first run's snapshot "after the tier" was taken 21 min late (the app's output reached the watched file only when its
  buffer filled) and held entries of the rest; it is not used. Of the tier's entries 48,585 are among the full set's
  164,414; 1,023 are not (as at level 0, where 98 of the tier's entries are its own). The two tier files differ by
  134 bytes in size (269,641,868 and 269,641,734), as two replays of one set do.
- Against the estimates: the tier as estimated (about 30 min); the rest at the upper end (1 to 2 h); both steps 2 h 14
  min where one step was estimated at 1 h 40 min; the cache file 997 MB, not about 660 MB (2.8 times level 0's 355 MB,
  with 4.1 times the pipelines).
- Time per replayed pipeline in the passes: 0.26 ms in the rest's passes (level 0: 0.36 ms); the rest's passes are
  three quarters of the rest's time.
Not measured here: a one-step level-1 rebuild; the app's own `--rebuild` at level 1 (export at the level, install,
parking the level-0 caches); whether Apple's cache keeps both levels' entries side by side.
Verdict: MEASURED. A level-1 rebuild is about 2 h 15 min in two steps on an M4 Pro, the first part usable after
about half an hour; the cache file is about 1 GB.

## 2026-11-26 - The app's own two-step rebuild at level 0, start to end, with a scratch data folder (offline; 1 run; no game run in this entry) - KEEP: tier installed 12.1 min after a cold start, the full set 37.5 min later, the same entry counts as the script-built reference, the states as designed
Hypothesis: the app's `--rebuild` does what the script-built tier build of the entry "The first tier in the app" did:
the same tier, the same entries, an install after each step, and a rebuild that was interrupted after the tier goes on
with the rest.
Change (and how to revert): none in the code. `results/tier-2026-11-26/apprun.sh` (`--tier-run --first-only`, test
Metal cache) and `apprun-real.sh` (`--rebuild` with `DOTA2_LAUNCHER_DATA=<scratch folder>`, no export, no kept steps,
Dota's Metal cache emptied; the run installs into the game, whose cache file, Metal cache and `video.txt` were backed
up first and put back at the end of the day's game series). The first `--rebuild` got SIGINT 0.3 s after the log line
"first tier installed"; a second `--rebuild` did the rest. `DOTA2_LAUNCHER_TIER_DUMP=1` on the first one.
Scenario / settings / build: build 6988, shader quality 0 in `video.txt`, macOS 27.2, M4 Pro, AC power, Dota closed.
Result:
- `--tier-run --first-only` (test helper): 349,570 graphics + 426 compute pipelines, 189 passes, 597 s, cache file
  79,680,963 bytes, **17,851 entries: entry for entry the script's** (0 only in one of the two).
- `--rebuild`, first run: export 32 s (153,608 entries, none reused), derivation with shader extraction 84 s (tier
  349,570 of 1,740,977, 1,812 + 1,048 rows resolved), tier replay 148 s, 189 passes 459 s, install and first-start
  check 3 s: **the tier installed 727 s (12.1 min) after the start**. 17,851 entries, libraries 50.2 MB, cache file
  79,680,963 bytes. `tier-state.txt`: `stage=tier`, the table's digest, `tier=349996 full=1741403`. `--info`: "rebuild
  due: the first part of the shaders is installed; the rest (1391407 pipelines) is still to build"; `--plan`: "build
  the rest of the set (about 40 minutes) and install the full set; the kept steps are used when they are there".
- `--rebuild`, second run: "going on from the kept steps (set, tier-replay, tier-spreads 189, tier-installed,
  tier-metal)", export unchanged in 0.4 s, rest replay 690 s, 199 passes 1,551 s: **2,249 s (37.5 min)**. **82,244
  entries** (the script's two-step count; the one-step rebuild's 82,141 + 103), libraries 277.7 MB, cache file
  354,575,151 bytes, 0 failed shader libraries. `tier-state.txt`: `stage=full`; `--info`: "valid", "the full set is
  installed (1741403 pipelines, first tier 349996 ...)"; `--plan`: "nothing". Both runs: 49.6 min from nothing.
- `DOTA2_LAUNCHER_NO_TIER=1` with `--info` and `--plan` at both stages: "tiering off (DOTA2_LAUNCHER_NO_TIER)"; at the
  tier stage the plan is still to build the rest (the installed tier is not thrown away). Not run further.
- `fozsynth derive --module-hashes` ran for the first time (through `DOTA2_LAUNCHER_TIER_DUMP=1`): 12,904 lines, one
  per module of the set, next to `tier-dump.modules` and `tier-dump.pairs`.
- A fact about Apple's cache found on the way: the app's game-identity helper (`rrrrr`, bundle identifier Dota's) and
  the test helper (`ttttt`, `local.spreadtest`) file the same function entries (69,368 of 69,368 keys equal) but
  different library entries (12,875 of 12,876 keys differ, the counts equal). Both paths have the game's lengths, so
  the library key holds more than the two lengths (the bundle identifier or the name itself; not looked into).
  Entry-for-entry comparisons across the two helpers hold for functions only; a Metal cache built with the test
  helper is not a stand-in for the game's.
Verdict: KEEP. The app's two-step rebuild is measured start to end at level 0; the game series with the tier only is
the entry above.

## 2026-11-26 - The safe roadmap closed: `NEXT-SAFE-ROADMAP.md` deleted, its items placed (docs only; no run)
Request (the user): implement the safe roadmap, then remove it. Every implementable item was done or measured by
2026-11-26 (the entries of 2026-11-24 to 2026-11-26); the file was deleted and what it still held was moved:
- Done or measured (no new home; the entries named in the list are the record): the descriptor, specialization
  constant and variant audit, held-out coverage, creation-feedback scoring, game start time and cache size, the GPU
  device id, cache invalidation (its gaps built in the incremental rebuild), the build 6988 baseline, `make install`
  from a fresh clone (`MAINTAINING.md`, "Release checklist"), the quarantined zip before "Open Anyway"
  (`MAINTAINING.md`, "Troubleshooting"), other video settings (shader quality 1 support since), `sample steam_osx`.
- Still open: `MAINTAINING.md`, "Open items", in four groups: before 1.0.0 is tagged (release matters, among them the
  README's build 6986 headline against the measured 6988 baseline); needs a person at the Mac or a heavy run (the
  app's own first-tier run, the level-1 tier build, the tier against the full set in the game, the level-1 rebuild and
  its in-game series, incremental tests V2-V4 and V6, Steam overlay, power mode, a real-time run, light mode and the
  danger-zone confirmation); waits for an event (the next Dota update: test V5 and the `DOTA2_LAUNCHER_DELTA` decision,
  the spread schedule and table checks; a macOS update; a native arm64 Dota); unexplained (the ~20% faster series after
  an unlock, the game's own cache rewrite, the rest of the warm hitch frames, cache file size differences).
- The roadmap's "Settled", "Parked" and "Rejected, not carried over" lists, with the items parked since (remaining
  misses, the 94 families, texture streaming keys): `MAINTAINING.md`, "Settled, parked and rejected", each line with
  its entry date.
- "The rule" and "What Rosetta 2 changes": `MAINTAINING.md`, "What counts as safe" (the unsafe side stays in
  `NEXT-UNSAFE-ROADMAP.md`, now the only roadmap). "Target environment", "Engineering constraints", "Already in the
  repo" and "Milestones" were dropped: their content is in `.claude/CLAUDE.md`, "Baseline facts" below and the code.
Verdict: docs only. Revert: `git revert` of the commit that deletes the file.

## 2026-11-26 - The first tier in the app: the tier table shipped, the rebuild in two steps, one tier build measured at level 0 (offline, test Metal cache; 1 run; no game run) - KEEP: the first tier in 9.2 min of replay and passes, the full set after 36 min more (45 min in all against 40 in one step), no Metal entry of the full rebuild missing
Decision applied (the user, 2026-11-26: "yes, ship the tables"): the two tier tables are shipped; the Linux list, its
modules and pipelines stay private (git-ignored `results/`).
What was built (branch `worktree-agent-a63bd48e0b303a257`; how to revert: `DOTA2_LAUNCHER_NO_TIER=1` gives the
one-step rebuild of before at run time; in the code, revert the commits listed in the branch):
- `src/invoker-tier.txt`: one file, two row kinds (`static`: vertex and pixel shader as family + stage with their
  static values; `flags`: a vertex family with the dynamic flags of both stages), names, sorted, a header with the
  format version, `<manifest id>`, the Dota build and row counts. 1,812 static + 1,048 flag rows, 446 KB (14 KB
  compressed), bundled into the app; not in the stamp. Converted from the scratch table with
  `experiments/invoker/tier-table.py convert`; `tier-table.py learn` relearns it from the list's pairs and
  `fozsynth derive --tier-dump --module-hashes` and gives the same 2,859 list rows (checked with the new
  `--tier-dump` at both levels and the scratch session's module-hash maps; `--module-hashes` itself, which needs the
  SPIR-V extraction, was not run: it writes the hash the database writer already computes).
- `fozsynth derive --tier <table>` (`src/invoker.cpp`, rule and checks in `src/invoker-rules.h`): rule 7 of the
  hand-over (any configuration of the vertex module and any of the pixel module give a `static` row, any give a
  `flags` row; vertex-only pipelines and undescribed modules always in), unresolvable rows skipped and counted, a
  stale table (over a fifth of a kind unresolved, an empty tier or over half the set) writes no `tier.txt`. The set,
  `groups.tsv` and `set.txt` are byte-identical with and without `--tier` at level 0, and identical to the set of
  test V1 and of `q1speed-2026-11-25/db0`.
- The app: the rebuild in two steps (`rebuildInTwoSteps`, `tierBuild` in `Invoker.swift`): the tier and every compute
  pipeline replayed (whitelist mask 40), spread passes over the tier's own places, install (stamp and list name the
  tier, `caches/tier-state.txt` `stage=tier` with the table's digest); then the rest as a delta on the tier's file
  (`deltaBuild`, no quarantine) and install of the full set (`stage=full`). Resumable; a later launch builds the rest
  (`readState`). `--info`, `--plan` and the window say what is installed, what is left and roughly how long;
  `--tier-run` measures both steps on scratch copies. Tests: 130 Swift checks (21 new), 57 rule checks (32 new).
Size of the tier with rule 7 (wider than the scratch tool's "smallest description" rule, as expected):

| | Level 0 | Level 1 |
| --- | --- | --- |
| Full set | 1,740,977 | 7,219,263 |
| Tier, scratch rule (entry below) | 341,142 (19.6%) | 1,202,859 (16.7%) |
| Tier, rule 7 as shipped | **349,570 (20.1%)** | **1,232,297 (17.1%)** |
| Exact-state hits, full set / tier (32 keys) | 4,406 / **4,406** (7 keys) | 19,377 / **19,377** (25 keys) |

The level-1 pipeline the tier lost in all 11 all-on and SSAO keys (entry below) is the SSAO stage-2 pass:
`deferred_global_light` vs with `ssao` ps, `D_STAGE_2_RAW_SSAO=1`. The Mac's `ssao` pixel shader sets the static
`S_MOLTEN_VK`, which a Linux list cannot have, so only the row without it was learned. Its Mac twin (`static
deferred_global_light vs - ssao ps S_MOLTEN_VK`) is added, marked in the table as learned from our own keys
(`tier-table.py --keep-own` keeps it in a relearned table); `S_MOLTEN_VK` is in no other shader of the export. With it
the tier hits every key pipeline the full set hits at both levels (tables above; the scorer
`results/tier-2026-11-26/lost.py`, the exact-state key of `experiments/invoker/score.py`).
Tier build, level 0 (build 6988; `results/tier-2026-11-26/tier.sh`, the same commands as the app's `tierBuild` and
`deltaBuild`: the helper copy with the game's path lengths and the test bundle id `local.spreadtest`, the database of
`q1speed-2026-11-25/db0` (the same hashes), from an empty test Metal cache, one process at a time, 8 threads; Dota's
Metal cache, the installed cache file and the app's data untouched. A level-1 derivation and scorer (nice 10, one or
two cores) overlapped the rest's replay and part of its passes):

| Step | Time | Spread passes | Entries (functions + libraries) | Cache file |
| --- | --- | --- | --- | --- |
| Tier replay (349,570 graphics + 402 compute pipelines; 5,852 shader conversions) | 143 s | - | 15,147 | 79,680,963 bytes |
| Tier spread passes | 407 s | 189 | 17,851 (+2,710) | |
| **Tier, replay and passes** | **550 s (9.2 min)** | | | |
| Check: the tier once more, read-only, one process | 33 s | | +0; 0 conversions, libraries +0 bytes | |
| Rest replay (1,391,407 pipelines, 18,176 conversions) on a copy of the tier's file | 709 s | - | 73,866 | 354,575,093 bytes |
| Rest spread passes (places among the rest's members) | 1,448 s | 199 | 82,244 (+8,378) | |
| **Rest, replay and passes** | **2,157 s (36.0 min)** | | | |
| **Both steps** | **2,707 s (45.1 min)**; one step for the same set (test V1, arm c): 2,387 s | 388 (one step: 199) | **82,244** | 354,575,093 bytes (one step: 355,309,257) |
| Check: the whole set read-only against the two-step file, one process | 158 s | | +0; 0 conversions, libraries +0 bytes | |

- The tier's 17,851 entries against the full rebuild's 82,141 (test V1, `e-full.txt`): 17,753 in both, **98 only in
  the tier**. The 98 are entries a full rebuild does not file (as the 424 of the cover-list test below): the tier's
  pipelines are converted and compiled in another order and company. Which of the 82,141 belong to the tier's own
  pipelines cannot be read off the entries (Apple's key is not readable from outside); the check row shows the tier
  is complete in itself: replayed again in one process it converts and files nothing.
- **The two steps against the full rebuild's 82,141 entries: 0 missing, 103 more** (the tier's 98 and 5 from the rest, all function entries, no library):
  the full set's Metal cache is a superset of the one-step rebuild's, and the whole set replayed against the two-step
  cache file converts and files nothing. The file is 734 KB smaller than the one-step file (V1's delta was 7 KB
  smaller; not explained, no effect on the check).
- Cost: the game is good after 9.2 min of replay and passes instead of 39.8 (the one-step replay and passes; plus the
  export and derivation, a few minutes, before either), and the whole set costs 320 s (13%) more: 189 more process
  starts (the rest still has a 199-pass schedule, its largest sibling group being as large as the full set's).
- The app's own first step (`--tier-run --first-only`, the Swift code above, same helper and empty test cache) was
  started after this run as a check of the app's code path and stopped after 127 s, in its replay, at the user's
  request (fan noise at night); its partial entries mean nothing. **Not done**: the app's own `tierBuild` /
  `deltaBuild` path has compiled and its pure parts are tested, but its replays have not been run to the end. The
  numbers above are from the script, which issues the same replay and whitelist commands.
Not measured: the derivation with the database and SPIR-V extraction of this run (the app's log of earlier rebuilds:
about 82 s for the extraction and about 1 min of derivation, unchanged by `--tier`, which adds 0.2-0.4 s); the app's
own install of the two steps (it writes the game's cache file and Dota's Metal cache); a level-1 tier build (estimate
from these rates: about 30 min for the tier, 1 to 2 h for the rest); the app's own `--tier-run` to the end (above);
anything in the game.
Verdict: KEEP. Next: the in-game first-sight series with only the tier installed against the full set (commands in
the report), and one level-1 tier build.

## 2026-11-26 - The first tier applied: two tables in a scratch derive, scored with the exact-state scorer on all 32 keys (offline; no replay, no game run) - KEEP (offline): 20% / 17% of the set, level 0 identical to the full set, level 1 one pipeline short in 11 keys; build time only estimated
Decision recorded (the user, 2026-11-26: "yes, ship the tables"): the two tier tables learned from Steam's Linux
list may be shipped in the app. The list itself, its modules and its pipelines stay private as before.
Question: with the two tables of the entry below applied inside the derivation (not by pair arithmetic), how large is
the tier, how many passes does it need, and what does the exact-state scorer say on the Mac keys?
Change (and how to revert): none in tracked code. Scratch `fozsynth` (`results/steamos-2026-11-26/src/`,
`bin/fozsynth-tier`): every used shader module gets one description (file name, static value names, dynamic flag
names; of a module that several configurations share, the smallest as text), and `INVOKER_TIER=<table>` keeps a
pipeline when its static pair is in table A and its flag combination in table B (vertex-only pipelines and modules
without a description are kept). Tables: `learn_tier.py` -> `tier-q0.txt`, `tier-q1.txt`, `tier-pooled.txt` there.
Result (pooled tables: rows seen at either level; 1,811 static rows, 1,048 combination rows, 488 KB as text, 13 KB
compressed):

| | Level 0 | Level 1 |
| --- | --- | --- |
| Full set: pipelines / modules | 1,740,977 / 12,904 | 7,219,263 / 23,880 |
| Tier, pooled tables | 341,142 (19.6%) / 2,521 | 1,202,859 (16.7%) / 6,769 |
| Tier, tables of that level only | 287,824 (16.5%) / 2,513 | 1,179,989 (16.3%) / 6,767 |
| Largest sibling group v / b / f in the tier (full set) | 176 / 18 / 7 (186 / 18 / 7) | 144 / 20 / 9 (176 / 20 / 9) |
| Hits, exact state, full set | 4,406 of 4,424 (7 keys) | 19,377 of 19,689 (25 keys) |
| Hits, exact state, tier (pooled tables) | 4,406: every key the same | 19,366: 11 keys one pipeline short |

- Level 0: the tier scores 643/645, 610/614, 415/418, 634/635, 837/840, 564/566, 703/706, as the full set.
- Level 1: all on 96.7-98.1% (full set 96.9-98.2%), SSAO 99.2-99.6% (99.4-99.7%), the other settings unchanged; the
  loss is one pipeline in each of the 7 all-on and 4 SSAO keys (not identified here; a pair the list does not have).
  One row learned from the Mac keys would close it.
- Estimated tier build (from the measured rates of the entry "Where a shader quality 1 rebuild would spend its
  time": compiling in proportion to the modules, about 9,600 pipelines a second, a process start in proportion to
  the cache file): level 0 about 7-8 min (full 43), level 1 about 23 min (full about 1 h 40 min). The pass count stays
  near 190 / 157 because one large sibling group is in the tier; the passes get short because the cache file is a
  fifth to a quarter of the size. Not replayed.
Learning the tables on a Mac (measured here, one run each, while another scoring job used other cores):
- reading the list's 2,288,383 graphics records and resolving its links to shader pairs: 21.6 s, peak memory 1.0 GB
  in the Python script (0.45 GB in the dump tool); the 3.1 GB are mostly shader modules, which are not read;
- the derived set's pairs with module hashes: the derivation a rebuild does anyway (level 0: 45 s for the list,
  82 s with the shader extraction in the app's log; level 1: 101 s and about 3 min); both levels are needed for
  pooled tables;
- matching and writing the tables: 0.6 s, 132 MB.
  So about 1 min on top of a derivation, plus the download (3.1 GB of temporary disk; about 5 min on the Linux
  machine's line). With the tables shipped no user does this. It never has to be redone for correctness: the tables
  only decide the build order, and a configuration they do not know is built in the second tier. Relearning is
  worth it when the list's manifest id has changed after a Dota update that added content.
Table format as used here (for the implementation; names, not combination indices):
- Table A, static pairs: vertex shader file, its static values, pixel shader file, its static values, e.g.
  `hero vs: S_ALPHA_TEST, S_ENABLE_WIND, S_MODE_DEPTH, S_MORPH_SUPPORTED, S_USE_STATUS_EFFECTS_PROXY | hero ps:
  S_ALPHA_TEST, S_DETAIL, S_MASKS_1, S_MASKS_2, S_MODE_FORWARD, S_SHADER_QUALITY, S_USE_STATUS_EFFECTS_PROXY`. Rows by
  file: spritecard 615, hero 600, global_lit_simple 311, multiblend 137, projected_dota 39, cables 28, others 81.
- Table B, flag combinations per family: e.g. `hero | D_BLEND_WEIGHT_COUNT=4, D_COMPRESSED_NORMALS_AND_TANGENTS=1 |
  D_COLOR_WARP=1, D_SPECULAR_GBUFFER_DISABLED=1`.
- A value that is absent is 0, so a static or flag that Valve adds to a shader file later leaves old rows valid; a
  renamed or removed one makes its rows match nothing.
- Level tags are not worth their complexity: the pooled tables cost 53,318 pipelines more at level 0 (19.6% instead
  of 16.5%) and 22,870 at level 1.
Limits: as in the two entries below (pair-level tables from a list of build 6996 and earlier; build first, never
drop). The description of a shared module is "the smallest as text"; an implementation that accepts a pipeline when
any configuration of its modules matches a row keeps at least this tier.
Verdict: KEEP (offline). Next: implement the tier as build order in the app, then one tier rebuild per level to
replace the estimates (time, pass count, entries), then the in-game check at high settings.

## 2026-11-26 - A first tier from two tables of what is drawn: static shader configurations and dynamic flag combinations (offline, shader-pair comparison with the Linux list; no replay, no game run) - PROMISING: 16% of the set at both levels, no hit lost on the 32 Mac keys; not derivable from material facts
Question (continues the entry below): is there a per-material rule that says which optional dynamic flags a material
gets, so that a small first tier can be made by rule?
Method: as below, with the scratch `fozsynth` also writing each pair's material path classes; a shader pair is split
into its static part (shader file and static configuration of both stages, the pass variants included) and its
dynamic part (the dynamic flags of both stages). Scripts `combo.py`, `curve.py`, `classes.py`, `imply.py`, `static.py`,
`stok.py` in `results/steamos-2026-11-26/`. Key uses lost are scored on the 32 Mac answer keys at pair level
(4,335 at level 0 and 18,642 at level 1, without the vertex-only pipelines, which every variant keeps).
Result 1, what does not work:
- Material path (heroes, items, props, creeps, courier, maps, ...): no information. A table of drawn flag
  combinations per family and material class gives the same tier as the table per family alone (46.2% against
  47.2% of the level-0 set): shader pairs are shared across the classes.
- Static conditions for a flag ("flag X never with static Y"): a search over every flag and static value of hero,
  global_lit_simple and spritecard finds a few that make sense (wind never on a cloak-capable hero material; the
  specular G-buffer flag never on translucent; water fog to destination alpha only in forward mode) and many that are
  chance; all together well under a fifth of the set. No static value is undrawn at any size (the largest:
  10,368 pipelines at level 0, 60,240 at level 1).
- A shorter combination table (the combinations holding 99 / 95 / 90% of each family's list pairs) loses key hits
  at once at level 1 (28 / 379 / 593 of 18,642) for little size (38 / 32 / 29% of the set).
Result 2, the split that explains the surplus (level 0 / level 1; the vertex-only pipelines aside):

| Part | Count | Pipelines kept | Key uses lost |
| --- | --- | --- | --- |
| whole derived set | 106,333 / 335,901 pairs | 1,737,679 / 7,212,206 | - |
| dynamic combination seen in the list (per family) | 395 / 914 combinations | 819,755 (47%) / 2,963,170 (41%) | 0 / 0 |
| static pair seen in the list | 850 of 10,950 / 1,536 of 15,111 static pairs | 760,641 (44%) / 3,290,656 (46%) | 0 / 0 |
| both | - | **282,278 (16.2%) / 1,163,129 (16.1%)** | **0 / 0** |
| the pair itself in the list (not a rule: needs the list) | 3,307 / 12,862 pairs | 81,216 (4.7%) / 326,331 (4.5%) | 2 / 16 |

  So the surplus has two independent factors of about 2.2 each (static configurations nobody is recorded drawing,
  and flag combinations nobody is recorded drawing), and a third of about 3.5 that is which configuration met which
  combination, which no table short of the pair list removes.
- The two tables as a tier rule ("build first: static pair in table A and flag combination in table B") give
  282,278 pipelines at level 0 and 1,163,129 at level 1 and keep every one of the 4,335 and 18,642 key uses. The
  Mac keys took no part in making the tables, so this is a held-out score of the tables, at pair level.
- Combinations learned from the Mac keys of the other level instead of the list lose 400-5,400 key uses: captures
  are too narrow for these tables; the list is what makes them work.
Estimate, nothing replayed: tier build about 10 min at level 0 (instead of 43) and about 30 min at level 1 (instead of
about 1 h 40 min), from the pipeline counts and at most the modules of the tier; the number of passes inside the
tier was not counted, and the full set would still be built afterwards.
Open, and not mine to decide: the two tables are lists of shader file names with static value names and of dynamic
flag names (about 850-1,540 and 400-970 rows), learned from Steam's list of other players' pipelines. They hold
no shader code and no pipeline, but they are derived from that list; whether such a table may be shipped like the
engine table (learned from our own captures) is a publishing decision. Without shipping them there is no first
tier here: nothing found replaces them by rule.
Limits: pair level (the 16-25 pipelines per pair from vertex layouts and output states are all kept); list of
build 6996 and earlier against 6988 here; a new material configuration or state after a Dota update is not in the
tables and falls to the second tier until they are relearned; safe only as "build first", never as a drop.
Change (and how to revert): none; scratch files only.
Verdict: PROMISING. A six-times smaller first tier with no loss on the Mac keys exists, as two learned tables;
per-material rules do not exist in the data we have.

## 2026-11-26 - Which Invoker rules make the pipelines nobody draws, with the Linux list as answer key (offline, shader-pair comparison; no replay, no game run) - FACTS: the surplus is the product of optional dynamic shader flags per material; no simple rule gives a small tier without losing hits
Question: by shader family and rule, where do the 95% of derived pipelines come from whose shader pair is not in
Steam's Linux list (entry below), and is there a rule change that gives a small first tier with no hit lost on the
32 Mac answer keys?
Method: a scratch build of `fozsynth` (`results/steamos-2026-11-26/src/`, the tracked sources untouched) writes
every derived shader pair with the rule it comes from, its pipeline count and the dynamic combination of its two
shaders; pairs are joined with the Linux list's pairs and with the answer keys' pairs (7 quality-0 keys: 4,485
pipelines, 4,476 with their pair in the derived set; 25 quality-1 keys: 19,921 and 19,823). "Key uses" = answer-key
pipelines that use a pair; a rule change that removes a pair loses exactly those. Scripts `over.py`, `tok.py`,
`count.py` there. The list is private; counts only.
Result 1, by rule (level 0 / level 1):

| Rule | Pairs | Pipelines | Pairs in the list | Pipelines of those | Key uses |
| --- | --- | --- | --- | --- | --- |
| mesh, from draw calls | 39,280 / 181,577 | 954,964 / 4,473,314 | 2,188 / 11,110 | 68,885 / 299,642 | 2,041 / 10,629 |
| mesh, skin rule (hero, global_lit_simple with the 12 commonest skinned layouts) | 18,422 / 88,204 | 320,184 / 1,950,108 | 120 / 586 | 3,308 / 14,526 | 79 / 380 |
| particles | 39,252 / 50,644 | 368,476 / 566,128 | 760 / 860 | 7,223 / 9,438 | 1,304 / 4,365 |
| other | 9,379 / 15,476 | 94,055 / 222,656 | 239 / 306 | 1,800 / 2,725 | 911 / 3,268 |

  By family the surplus is `hero` (level 0: 26,384 pairs from draw calls, 1,606 in the list), `spritecard` (38,424,
  662), `global_lit_simple` (12,780, 557) and the skin rule. Key uses of pairs that are not in the list: 2 of 4,476
  at level 0, 16 of 19,823 at level 1 (particles and "other" only).
Result 2, what separates drawn from undrawn pairs: no single dynamic flag. Every value of every dynamic flag
(`D_ENABLE_CLOAK`, `D_COLOR_WARP`, `D_DETAIL_2`, `D_ENABLE_USER_CLIP_PLANE`, `D_WIND_ALLOWED`, `D_FOW`, blend weight
count 0-4, ...) occurs in list pairs; at level 0 the user clip plane and wind variants have no key use (74 and 88
list pairs), at level 1 they have 207 and 65 (water reflections). The rules pair every material's static
configuration with every combination of the optional dynamic flags its shader file has; the game uses few
combinations per material. Counting the optional flags set on a pair (all dynamic flags except blend weight count,
compressed normals, morph, normal map), mesh pairs:

| Flags set | Level 0: pipelines / list pairs / key uses | Level 1: pipelines / list pairs / key uses |
| --- | --- | --- |
| 0 | 51,818 / 555 / 1,310 | 225,281 / 1,707 / 3,850 |
| 1 | 223,813 / 898 / 550 | 882,718 / 3,986 / 3,983 |
| 2 | 396,332 / 664 / 246 | 1,651,115 / 3,836 / 2,099 |
| 3 | 366,033 / 191 / 14 | 1,795,026 / 1,799 / 1,002 |
| 4 | 184,442 / 0 / 0 | 1,191,792 / 342 / 75 |
| 5 | 47,122 / 0 / 0 | 499,558 / 26 / 0 |
| 6 and more | 5,588 / 0 / 0 | 177,932 / 0 / 0 |

  Particles and "other" have key uses up to 4 and 3 flags and too few pipelines above that to matter.
Result 3, rule changes and what they cost (key uses lost are scored on the 32 keys at pair level, not inferred):

| Rule change (mesh pairs only) | Removed, level 0 | Lost, level 0 | Removed, level 1 | Lost, level 1 |
| --- | --- | --- | --- | --- |
| A: no pair with 6 or more optional flags | 5,588 (0.3%) | 0 | 177,932 (2.5%) | 0 |
| B: 5 or more | 52,710 (3.0%) | 0 | 677,490 (9.4%) | 0 (26 list pairs) |
| C: 4 or more | 237,152 (13.6%) | 0 (no list pair) | 1,869,282 (25.9%) | 75 of 19,823 (0.4%) |
| D: 3 or more | 603,185 (34.6%) | 14 of 4,476 (0.3%) | 3,664,308 (50.8%) | 1,077 (5.4%) |
| E: skin rule only for blend weight counts 3 and 4 | 166,152 (9.5%) | 0 (24 list pairs) | 995,060 (13.8%) | 8 |

  Tiers that lose no key hit: level 0 with C, 1,503,825 pipelines (86% of the set); level 1 with B, 6,541,773 (91%).
  Their build time falls about in proportion to the pipelines (estimate: level 0 about 38 instead of 43 min, level 1
  about 1 h 30 min instead of 1 h 40 min). A tier of the size the list suggests (82,354 / 328,792) is not reachable
  with these cuts: D already loses hits and still keeps 65% / 49%.
- Safe to drop for good, not only to build later: A at both levels, and C at level 0 (no pair in the list, none in
  a key). B at level 1 and E touch pairs that the list has, so they are "build later" at most.
Not done (time box): the join the result points to. The list says which optional flags each material really gets;
the next rule would come from material facts (does the material have a second detail texture, a colour-warp
texture, wind; is the mesh drawn in the reflection pass), which the export does not carry per material today.
That needs the materials' parameters in the export and the pair-to-material link kept in the dump: about 2-3 h of
research, with the list as the answer key and the 32 Mac keys as the check.
Limits as in the entry below: the list is build 6996 and other builds, the Mac 6988; rare content may be missing
from it; pair level only (state and vertex layouts per pair, which make 16-25 pipelines of each pair, not analysed).
Change (and how to revert): none; scratch files only.
Verdict: FACTS. The surplus has one cause, the product of optional dynamic flags per material. Flag-count cuts are
safe but small (3-14% at no loss); the twenty-fold tier needs per-material rules that are not found yet.

## 2026-11-26 - Steam's Linux pipeline list for Dota against the Mac's pipelines: why nothing matches by hash, and what the list is good for (offline, hash and record comparison; no game run on either machine) - PROMISING as a private answer key: 99.7-100% of the Mac's shader pairs are in it, and only 4.7% of the derived set uses such a pair
Question: Steam ships Linux players a list of the pipelines other players' games created (Fossilize database). Can it
be translated into Mac pipelines, and can it say which part of the derived set a match really draws?
Material (private, git-ignored, nothing from it in tracked files; counts only here): the list as Steam delivered it on
2026-11-26 to a Linux arm64 machine with Dota build 6996 (the Mac has 6988), 3,104,780,415 bytes, copied to
`results/linux-list-2026-11-26/`. Scripts and outputs: `results/steamos-2026-11-26/` (`compact.py`, `score.py`,
`pairs.py`, `tags.py`). Mac side: the 7 quality-0 answer keys, the 25 quality-1 keys, and the derived sets as
databases (`results/q1speed-2026-11-25/db0`, `db1`: 1,740,977 and 7,219,263 graphics pipelines).
The coordinator's check (by hash only, same night): the list holds 2,288,383 graphics pipelines, 353,404 shader
modules, 9,836 pipeline layouts, 1,273 set layouts, 31,065 samplers, 199 render passes, 16 application infos,
3,362,405 blob links (and 1,741 compute pipelines); of two Mac captures' 7,450 modules 7,449 are in it, of their
1,439 / 1,047 pipelines none; of the derived level-0 set 0 pipelines, 0 of 524 layouts, 4,030 of 12,904 modules. From
Steam's log on that machine: the list is one depot of type "SteamSwarm / VulkanPipelinesV6", separate from the
driver-specific buckets, downloaded in about 5 min; Steam's own replay there ran 7 workers at about 550 pipelines a
second (about an hour for the whole list on that device).
Also the coordinator's fact, same day: the user downloaded the same list on the Mac with Valve's steamcmd and an
anonymous login (`+download_depot 570 570 <manifest id from the Linux shader log>`); the file is byte-identical
(same SHA-256, 3,104,780,415 bytes). Dota's app info lists no depot 570 and no `shadercachedepot` key; its
`workshopdepot` is 570, so the list is served from the workshop depot. The current manifest id is answered by
Steam's web API without a login or key (the coordinator's measurement, 2026-11-26):
`GET https://api.steampowered.com/IShaderService/GetBucketManifestUsingKeyHash/v0001/?format=vdf&appid=570&key_hash_hex=<h>`
with h = the SHA-1 (hex) of the lower-cased text `570\ng7:vulkanpipelinesv6\nsteamswarm` (app id, driver text, GPU
text, separated by newlines, no trailing newline) returned X-eresult 1 with the manifest id of the Linux shader log,
depotsize 3104780415 and bucketid 23199309; 129 other text variants returned eresult 42, hashes of another length
eresult 8. With `steamcmd +login anonymous +download_depot 570 570 <manifest id>` that fetches the current list on
a Mac with no account.
steamcmd also has its own command for the id, so the unlisted web route is not needed (measured on the Mac the
same day): `steamcmd +login anonymous +swarm_get_bucket_manifest 570 SteamSwarm G7:VulkanPipelinesV6 +quit` printed
the same manifest id, size 3104780415 and bucketID 23199309. The whole fetch is two anonymous steamcmd commands:
`swarm_get_bucket_manifest`, then `download_depot 570 570 <manifest id>`. Side facts: `steamcmd +find shader` lists
the convar `@bShaderClientGetBucketManifestUseWebAPI = 1` and the commands `swarm_shader_download`,
`shader_process`, `swarm_shader_upload`, `swarm_shader_compile`, `swarm_shader_prepopulate`, `shader_upload` (none
run); the web route also answered for app 730 and gave eresult 42 for Dota's audio / video / V5 bucket names;
`v0002` and `GetBucketManifest` as web routes are 404; IShaderService is not in `GetSupportedAPIList`.
Result 1, why no pipeline hash matches (measured on record pairs with the same modules):
- A Mac capture pipeline and its Linux twin are the same record field for field, the pipeline layout hash included,
  except: Linux names a render pass object where the Mac uses dynamic rendering (no render pass, the attachment
  formats in the create info), and the depth format is 24-bit with stencil (129) on Linux where the Mac has 32-bit
  float with stencil (130). Both are regular: the formats can be read from the render pass, the depth format mapped.
- The list is not one kind of record: 1,470,517 of the 2,288,383 are links that join four pipeline-library parts
  (477,391 part records; 1,070,054 part references point to parts that are not in the list), 251,790 are complete
  pipelines with a render pass, 88,474 complete with dynamic rendering. Links and many complete ones leave state to
  dynamic state (17-20 dynamic states instead of the Mac's 7), blend among it, so that state is not in the record.
Result 2, Mac answer keys against the list (render pass turned into formats, depth format mapped, links resolved
where the parts are there):

| Mac pipelines | Keys | Shader pair in the list | + vertex input, blend, topology, colour formats | + depth-stencil, raster, samples, depth format | + layout, dynamic state |
| --- | --- | --- | --- | --- | --- |
| quality 0 (user's settings) | 7 | 99.8-100% | 88.6-91.7% | 88.6-91.7% | 88.4-91.3% |
| all on | 7 | 99.8-99.9% | 95.1-96.6% | 89.1-91.2% | 86.7-89.4% |
| deferred | 4 | 100% | 89.0-91.0% | 88.7-90.7% | 86.3-88.5% |
| shadows | 5 | 99.9-100% | 86.6-89.7% | 76.6-80.5% | 72.9-77.6% |
| SSAO | 4 | 99.7-99.9% | 81.0-85.6% | 78.7-82.7% | 78.3-82.2% |
| water | 4 | 100% | 73.5-80.5% | 71.7-79.3% | 70.4-78.8% |
| only shader quality 1 | 1 | 100% | 85.8% | 72.2% | 68.9% |

  Where full state is lost, it is mostly the blend state (blast, quality 0: 592 of 653 with it, 639 without) and
  after it the vertex input: what Linux leaves dynamic or in parts that are not in the list. So the list cannot be
  turned into complete Mac pipelines directly; as a list of shader pairs it is all but complete for what the Mac draws.
Result 3, the derived sets against the list (shader pair only; the derived records' other state is written
differently from the game's in fields this comparison includes, so the wider columns say nothing for them):
- Level 0: 82,354 of 1,740,977 derived pipelines (4.7%) use a shader pair that is in the list. Level 1: 328,792 of
  7,219,263 (4.6%). The derived module hashes agree with the game's (652 of 653 and 571 of 572 answer-key pipelines
  have their pair in the derived set), so this is not a hash mismatch.
- The module figure explained: the derived level-0 set uses 12,904 modules of which 4,030 are in the list (level 1:
  10,665 of 23,880): the set derives about three times the shaders, and about twenty times the pipelines, that any
  Linux player's game is recorded to have created. The captures' modules are in the list nearly all (4,646 of 4,647;
  8,211 of 8,212) because a capture holds what the game created; 1,710 of the 4,647 are not in the derived set and
  are modules no captured graphics pipeline of the derived kind uses (not looked into).
- So a first tier "derived pipelines whose shader pair the list has" would be 82,354 pipelines at level 0 and
  328,792 at level 1. Inferred, not scored: it keeps the derived set's coverage of the answer keys minus the pairs
  the list lacks (0-0.3%), because a covered answer-key pipeline is covered by a derived pipeline with its own pair.
- Cost of such a tier (estimate, nothing replayed): level 1 about 25-30 min instead of about 1 h 40 min (compiling
  for at most 10,665 of 23,880 modules, 0.33 instead of 7.2 million pipelines, the passes with a smaller cache
  file); level 0 about 10-12 instead of 43 min. The number of passes (largest sibling group inside the tier) was
  not counted.
Result 4, devices: the blob links tie records to 16 application infos: 14 are Dota with different device feature
sets and API versions, 2 are not Dota (gamescope, RenderDoc; 28 graphics pipelines). 2,097,728 of 2,313,418 linked
graphics pipelines belong to exactly one application info, so most of the list's pipeline count is the same content
per device variant; the shader-pair comparison above ignores the variant, which is why it is unaffected.
Limits: the list is collected from players, so rare content may be missing and nothing says how complete it is (the
Mac answer keys are the only check, 32 keys); it is for build 6996 and other builds before it, the Mac is on 6988;
it must stay an experiment-only answer key like captures, so the tier cannot be shipped as a list. What it can do
is show which of Invoker's pair rules produce the 95% of pipelines nobody draws; that analysis (derived pairs not in
the list, by shader family and rule) was not done here.
Change (and how to revert): none; scratch files only.
Verdict: PROMISING as an answer key. Not usable as Mac pipelines directly (state missing), but it says the derived
set is about twenty times larger than what is drawn, at both quality levels.

## 2026-11-26 - Cover-list rebuild at level 0: one pipeline per model key, per-function passes, against the full rebuild's entry list (offline, test Metal cache; 1 run; no game run) - REJECTED as modelled: 12,772 of 69,265 function entries missing
Hypothesis (entry below, result 3b): replaying only the pipelines that bring a new key of the count model, with
passes in which a vertex module has one key and a pixel module one key, files every Apple Metal cache entry the full
rebuild files, in about half the time.
Change (and how to revert): none in the app or the game. `results/q1speed-2026-11-25/` (`covertest.sh`, `cov/`,
`db0/`; git-ignored).
Scenario: build 6988, engine table at quality 0 (1,740,977 graphics + 402 compute pipelines, the shipped set, same
hashes); the helper copy with the game's path lengths and the test bundle id `local.spreadtest` (Dota's Metal cache
and the installed cache file untouched), from an empty test cache, one process at a time, 8 threads, nothing else
running. Cover list: 61,005 pipelines (first fit over the keys (vertex module, vertex input, colour and depth
formats) and (pixel module, colour formats, blend)); 103 passes. Steps: the compute pipelines in a process of their
own; the cover list in one writing replay; the 103 passes read-only. Entries compared by the 32-byte key of every
`functions.list` / `libraries.list` entry with the full schedule's list (`results/spread-2026-11-25/e-full.txt`,
82,141).
Result:

| Step | Time | Entries | Missing against the 82,141 | Not in the 82,141 |
| --- | --- | --- | --- | --- |
| compute pipelines (401) | 14 s | - | - | - |
| cover list, one replay (20,087 shader conversions) | 634 s | 62,827 | 19,526 | 212 |
| 103 passes | 523 s | 69,793 | **12,772** | 424 |
| whole test | 1,171 s (19.5 min; a full rebuild's replay and passes: 2,387 s) | | | |
| then the whole set once, read-only, one process | 197 s | 79,815 | 2,750 | 424 |

- All 12,876 libraries are there; every missing entry is a function entry (18% of the 69,265).
- The cover's cache file is 298,252,503 bytes against 355 MB: the whole set then needed 3,540 more shader
  conversions. So even MoltenVK's conversion of a shader depends on pipeline state outside the model's key.
- 424 function entries are filed here that the full schedule never files: the full rebuild's 82,141 is reproducible
  but not every entry the set can produce.
- The whole set replayed once on top filed 10,022 of the missing entries in a single process, so Metal's reuse in
  memory does not block these: they belong to pipelines the cover list left out, and the key is too narrow.
Which key was wrong: not found. A refit with the pipeline layout, depth-stencil and raster fields added, against
four numbers now (68,462 graphics function entries, the 36 of V1's delta, 23,627 conversions for the whole set,
20,087 for the cover) gives no exact key for the conversions (closest: vertex module with the vertex formats, pixel
module with depth-stencil state and attachment count, 0.7% off) and none for the function entries. Counting cannot
settle it; Apple's function key is not readable from outside, MoltenVK's conversion key is (its source).
Is a corrected cover list cheap: only as another guess. A wider key (both stages with blend, layout, depth format,
topology class and samples) has 187,268 keys and a cover of 184,917 pipelines at level 0 (10.6% of the set; level 1:
561,456, 7.8%), 2.7 times the measured entry count, so it would be a superset if it is sufficient at all; a still
wider one (depth-stencil state, vertex input on the pixel side) 481,529 (level 1: 2,079,036). Each try is one run
like this one (20-40 min) and the pass schedule for it is not designed (per-function passes would be many more).
Verdict: REJECTED as modelled. The 36-entry agreement of the entry below was a coincidence of a small sample. What
the run does show: the pipelines, not the compiling, are where the entries are, and one cheap replay of the whole set
after a partial build recovers most of them (96.7% after 1,368 s, not equal).

## 2026-11-25 - Where a shader quality 1 rebuild would spend its time, and whether it can be shorter (list arithmetic on the derived sets and the logs of earlier rebuilds; no replay, no game run) - FACTS and one PROMISING reduction, not validated
Question: the quality-1 set has 4.1 times the pipelines of quality 0; is the rebuild 4 times the work, can level 1 be
a delta on the installed level 0, and can the list be reduced before the replay?
Method: both sets derived with the merged `fozsynth` (`1f27dd0`, scratch build) and reduced to one line per pipeline
(shader modules, vertex input, attachment formats, blend, topology, the rest):
`results/q1speed-2026-11-25/` (`compact.py`, `model.py`, `fit.py`, `delta.py`, `cover.py`, outputs beside them;
git-ignored). Level 1: 7,219,263 graphics pipelines, 23,454 graphics modules, sibling groups v 488,183 (largest 176),
b largest 20, f 9, m 81; rules 63 s. Times are from the logs of V1 and the spread tests (level 0), not new runs.
Facts (level 0, measured earlier, read together here):
- One process replays about 9,600-9,900 pipelines a second when nothing compiles (whole set read-only, 1,741,378
  pipelines in 176 s; V1), and a process start costs about 5 s with the 355 MB cache file (a delta pass with 877
  pipelines 5.1 s, a full pass with 26,800 pipelines 7.8 s). So the 826 s first replay is about 176 s of pipelines and
  650 s of conversion and Metal compiling; the 1,534 s of spread passes are 199 starts (about 1,000 s) and 5.34 million
  pipeline replays (3.07 times the set: the v passes play every pipeline once, b 1-9 and f 1-3 nearly all again, m2
  359,068). b, f and m together filed 63 of the 82,141 entries ("Spread schedule").
- Apple's cache at level 0: 12,876 libraries (one per module) and 69,265 function entries; without the compute
  pipelines 12,475 and 68,462.
Result 1, Metal-level size of level 1 (estimate from a count model):
- A model with two entry kinds for a vertex function and one for a pixel function, (vertex module, vertex input) +
  (vertex module, vertex input, colour and depth formats) + (pixel module, colour formats, blend), counts 69,514 at
  level 0 against 68,462 measured (+1.5%), and gives exactly the 36 entries V1's delta added (12 + 24 + 0). No single
  key per stage out of 14 state fields gives both numbers. The model is a fit to these two numbers, not a known key.
- The same count at level 1: 8,741 + 37,884 + 85,613 = 132,238 function entries and 23,454 libraries: about 157,000
  entries with the compute pipelines, 1.9 times level 0, not 4.1 times.
- But the rebuild time follows the pipelines and the process starts more than the compiling. Estimate for level 1
  with the schedule as built: first replay 730 s of pipelines + about 1,240 s of compiling; spread 189 starts at
  about 9.4 s (cache file about 670 MB) = 1,780 s + 22.2 million pipeline replays = 2,310 s; derivation 1-3 min.
  About 1 h 40 min, of which compiling is 21 min.
Result 2, level 1 as a delta on level 0 (measured on the lists): no. Only 423,633 pipelines are in both sets (5.9% of
level 1); 6,795,630 are new, in 471,781 v groups (largest 176, so the delta schedule has as many passes); 13,008 of
21,282 pixel modules and 333 of 2,173 vertex modules are new. Level 1 mostly uses other pixel shaders. What a Mac with
level 0 built keeps is Apple's cache for the shared part (about 10,100 of 23,454 libraries and, by the model, 53,700
of 132,238 function entries), which shortens the compiling part, not the pipeline or start part.
Result 3, reductions (estimates; none run):
- (a) Leave out b, f and m: 14.9 million replays and 13 starts less, about 28 min of the 1 h 40 min; at level 0 that
  loses 63 entries (0.08%).
- (b) A cover list: replay only pipelines that bring a new key of the model. First-fit cover: 61,005 pipelines at
  level 0 (3.5% of the set), 123,231 at level 1 (1.7%). The pipeline time then all but disappears (2,310 + 730 s ->
  seconds), and the passes would be scheduled per function instead of per shader pair: at most 155 keys per vertex
  module and 20 per pixel module at level 1 (93 and 10 at level 0). Level 1 would be about 21 min of compiling plus
  up to 155 starts (24 min with the full cache file; less if a pass loads only the cache entries of its own modules,
  not tested): 25-45 min instead of 1 h 40 min, and level 0 about 20 instead of 43 min.
  Not validated: it stands on the fitted model, and how Metal's in-memory reuse groups siblings per function is
  inferred, not measured. The test has a known answer: at level 0, replay the cover list with per-function passes
  into an empty test cache and compare entry for entry with the 82,141 list (`results/spread-2026-11-25/e-full.txt`):
  about 30-45 min of machine time, 1-1.5 h with the scripts.
- (c) A staged first tier was not examined (the question list stops at the first candidate); a validated cover list
  would itself be a first tier made by rule, without captures.
Change (and how to revert): none; scratch files only.
Tested the same night (entry above): the cover list of this model loses 18% of the function entries; result 3b and
the entry count of result 1 do not stand (the model's key is too narrow, so about 157,000 is a lower bound at best).
Verdict: FACTS (results 1 and 2 as far as they are counts) and PROMISING (the cover list). A level-1 rebuild as built
is about 1 h 40 min; level 1 as a delta on level 0 saves almost nothing; the large saving needs the cover-list test at
level 0 first.

## 2026-11-25 - Incremental rebuild, test V1: delta replay and spread passes over the new pipelines only, against a full rebuild, entry for entry (offline, test Metal cache; 2 full rebuilds + the delta; no game run) - PASSED: the same 82,141 entries, 185 s instead of 2,387 s
Hypothesis (`incremental-rebuild.md`, V1): on top of the old set's full rebuild, a replay of only the new pipelines
into the same cache file, then spread passes whose places are counted among the new members of each sibling group,
file every Apple Metal cache entry a full rebuild of the new set files.
Change (and how to revert): none in the app or the game. Scripts, logs and entry lists:
`results/incremental-2026-11-25/v1/` (`prep.sh`, `places.py`, `v1.sh`, `v1b.sh`, `v1.log`, `v1b.log`; git-ignored).
The design session's own scripts, not the app's `--delta-run` (not run here).
Scenario: build 6988, engine table v4c, quality 0; the helper copy with the game's path lengths and the test bundle
id `local.spreadtest` (Dota's Metal cache, the installed cache file and the app's data untouched); one process at a
time, 8 threads, no game or benchmark running (another session's one-core scoring pass overlapped arm a's replay
for about a minute). One database of the new set (1,740,977 graphics + 402 compute pipelines); the old set and the
delta are whitelists over it. Old set = the stand-in of the entry "How much a Dota update changes..." (the export
without the 3,049 possibly changed entries: 1,731,985 graphics pipelines); delta = 8,992 new pipelines, 0 new shader
modules. Sibling-group keys were rebuilt from the pipeline text and reproduce `fozsynth`'s m/f/b/v places for all
1,740,977 pipelines with 0 mismatches; delta places are counted in ascending hash order. Entries compared as in
"Spread schedule" (the 32-byte key of every `functions.list` / `libraries.list` entry), not counts.
Result:

| Arm | Replay | Spread passes | Entries | Cache file |
| --- | --- | --- | --- | --- |
| a: old set, full rebuild | 826 s | 199 passes, 1,534 s | 80,901; with the compute pipelines 82,105 | 355,302,242 bytes |
| b: a + delta | 6 s (8,992 pipelines, 0 shader conversions, +36 entries) | 35 passes (v 22, b 9, f 3, m 1), 179 s, +0 entries | **82,141** | 355,302,242 bytes (+0) |
| c: new set, full rebuild from empty | 827 s | 199 passes, 1,560 s | **82,141** | 355,309,257 bytes |

- **b against c: 0 entries only in c, 0 only in b.** c also equals the full-schedule list of the "Spread schedule"
  entry, 0 either way: the entry set is reproducible across runs.
- The whole new set replayed read-only against b's cache file, from b's Metal cache: 0 shader conversions logged
  (1,741,378 pipeline compiles and 401 compute pipelines in the same log, so the logging was on), `libraries.data`
  +0 bytes, 0 entries added. b's file is 7,015 bytes smaller than c's; not explained (the entries were not compared
  inside the files), and without effect on this check.
- A mistake in the first run, corrected: `fozsynth whitelist` writes graphics hashes only and the mask `pipeline`
  filters compute pipelines too, so arm a at first had no compute pipelines and b came out 1,204 entries and 401
  conversions short. The 401 compute pipelines were then replayed into a's file in a process of their own (a
  whitelist with no real hash, mask `40`), which completes the old set; table rows a and b are from that state. So
  in this test the compute pipelines were compiled after the old set's spread passes, not in its main replay.
  For the app: a whitelisted replay plays no compute pipeline, so a new compute pipeline must force a full rebuild
  (as built) until the whitelist can carry them.
- That step is also the only evidence here for appending NEW shader modules: 401 conversions appended to an existing
  file, after which the whole set converts nothing.
- All 36 new entries came from the delta replay itself; the 35 passes added none. One delta, so no reason yet to drop
  them.
- A pass over the delta takes 5.1 s (179 s / 35), a pass of the full schedule 7.8 s.
Limits: one delta, from a stand-in old set, with 0 new modules and none gone, on one build; no real update (V5); the
caches were not measured in the game (V4), though equal entry sets and a cache file that converts nothing leave no
known difference to measure; the app's own delta code (`--delta-run`) was not run.
- The app's own delta code, same day (the merged app built from `HEAD` in a scratch copy, its data folder pointed
  at a scratch folder; `Dota2Launcher --delta-run` with the test replay helper, from the snapshot of the
  complete old set, the set list and group ids from the merged `fozsynth derive --set`): 8,992 pipelines replayed, 0
  failed libraries, 35 spread passes, 217 s (passes 203 s). **Its Metal cache has the same 82,141 entries as the full
  rebuild, 0 either way**, and the same list as arm b; its cache file is as large as the base (355,302,242 bytes);
  the base file was not changed. The derivation of the list without a database took 38.8 s at normal priority
  (1,741,403 list lines: 1,740,977 graphics, 426 compute).
Verdict: PASSED, with the test scripts and with the app's own delta code. The delta path files the same Metal cache
as a full rebuild in 185-217 s instead of 2,387 s (replay plus passes). Nothing in this test speaks against switching
it on (`DOTA2_LAUNCHER_DELTA`); the limits above remain (one stand-in delta, no new graphics modules, no game run).

## 2026-11-25 - Shader quality 1 in the app: narrowing the quality-1 pass rule, quality 0 kept identical, one set per level (offline scoring with the shipped code path; no rebuild, nothing in the game) - KEEP (offline); the quality-1 rebuild and its in-game effect NOT MEASURED
Question: (1) with the five changes of the two entries below ported into `src/` (not the scratch copies), are the
research scores reproduced; (2) how far can the widest quality-1 pass rule be narrowed without losing a hit; (3) does
the quality-0 set stay what it was.
Change (and how to revert): branch `claude/shader-quality-1-944522`. `src/invoker-rules.h` (the rules as small
functions, tested by `src/tests/rules.cpp`), `src/invoker.cpp` (uses them; multiblend out of `other_pairs` at quality
1; table lines with `q1:` in front skipped below quality 1), `src/VcsExport.cs` (`VCS_QUALITY`: materials resolved at
that level, the manifest's material versions end in `:q1`), `src/invoker-engine.txt` (the 73 learned rows, tagged
`q1:`), the app's per-level state (stamp digest and rules version per level, the other level's caches kept in
`caches/quality<n>/`). Revert: `git revert` the branch's commits; nothing on disk needs undoing (a level kept aside is
removed by the next successful install whose stamp it no longer matches, or by deleting `caches/quality*`).
Scenario: build 6988; exports of the installed game with the branch's `VcsExport.dll` at level 0 and 1 (scratch
folders; the level-0 export is byte-identical to the app's own, `.bin` and manifest); `fozsynth derive` of the branch
with `INVOKER_DUMP_TEXT=-` scored with the research session's `score-why.py` (exact state) against the 25 quality-1
keys (`results/bench-q1s-*`, `results/bench-cap-SQ1-*`) and the 7 quality-0 keys (the five of
`results/roadmap-2026-11-25/keys.txt`, H1, H2). Rule variants through a temporary switch, removed before commit.
Result, narrowing (25 quality-1 keys, 19,689 pipelines; A = which quality-0 combos a file with quality variants may
still use at quality 1, B = which pass-key states, C = whether the two stages must agree on quality):

| Variant | Pipelines | Modules | Hits | Against the widest rule |
| --- | --- | --- | --- | --- |
| widest (research scratch): A any non-forward, B any, C no | 7,487,821 | 24,365 | 19,377 (98.42%) | - |
| A only depth passes | 7,219,263 | 23,880 | 19,377 | same hits, 268,558 fewer pipelines |
| A none | 7,195,401 | 23,828 | 17,971 | 1,406 lost on all 25 keys |
| B forward, depth or deferred (no "no pass key") | 5,997,432 | 21,298 | 14,860 | 4,517 lost on 24 keys |
| B "no pass key" only in files without S_MODE_DEFERRED | 7,484,945 | 24,357 | 19,358 | 19 lost on 4 all-on keys |
| C stages agree on quality (as at quality 0) | 7,487,821 | 24,365 | 19,377 | the identical set |

  Kept: A only depth passes, B any, C agree (the old rule): 7,219,263 graphics pipelines (+426 compute), 23,880
  shader modules, the same 19,377 hits. The pass-key rule cannot be narrowed along these lines: the deferred path and
  the combos with no pass key (hero) carry a quarter of the hits. Most of the 4.1x growth over quality 0 does not come
  from the pass rule: the strictest variant above still has 6.0 million pipelines (not analysed further).
Result, reproduced with the shipped code path (range over the keys; research numbers of the entry below in brackets):

| Setting stored in `video.txt` | Keys | Branch | Research |
| --- | --- | --- | --- |
| all on | 7 | 96.9-98.2% | (96.9-98.2%) |
| shadows | 5 | 98.2-98.9% | (98.2-98.9%) |
| SSAO | 4 | 99.4-99.7% | (99.4-99.7%) |
| deferred lights and specular | 4 | 99.1-99.5% | (99.1-99.5%) |
| high-quality water | 4 | 97.7-98.6% | (97.7-98.6%) |
| only `shaderquality 1` | 1 | 99.0% | (99.0%) |
| the user's settings, quality 0 | 7 | 643/645, 610/614, 415/418, 634/635, 837/840, 564/566, 703/706 | (the same) |

Result, quality 0 (the important correction): with the learned rows applied at every level, as the research did, the
quality-0 set grew to 2,052,720 pipelines but was NOT a superset of the shipped one: 24,562 shipped pipelines
(1.4%) were gone, all in five families whose pass had no exact table row before and took the family's other output
states: water_dota 9,690, spring_meteor 7,560, hero_fluid 3,780, multiblend 3,306, cables 226. The quality-1 rows give
those passes an exact row (the deferred path's three render targets 43/37/64, or one target 43) that then replaced
the fallback at quality 0 too. None of them is in the 7 quality-0 keys (coverage the same key for key), but that does
not show the game never draws them at quality 0. So the rows are tagged `q1:` and apply only at quality 1 or higher:
the quality-0 derivation is then the shipped one exactly (1,741,403 pipelines, 12,904 modules, the same hashes), and
since the stamp's table digest and rules version are taken per level (the digest over the table without `q1:` lines,
the rules version 5 at level 0 and 6 above), an install built at quality 0 keeps its caches: its first launch with
this version needs no rebuild (with the 1.0.0 stamp of before: the one-time level-2 check that writes the installed
list, as already). The staleness baseline stays as it was (its families are the level-0 report; at level 1 seven of
them have rows now, which never warns).
Per-level state (checked on scratch copies, a scratch game tree of links with its own cache folder, prime off): a flip
0 -> 1 with nothing kept: `--plan` says full rebuild for quality 1, about 1 to 3 hours; with the level kept: put back,
5 s (the export re-read 29,406 material entries in 3.5 s), and the round trip back to 0 the same; `--plan` then
"nothing".
NOT MEASURED: a full quality-1 rebuild (time, blob size, failed shader libraries), the in-game first-sight effect at
high settings, and whether Apple's Metal cache keeps the other level's entries while a level is set aside (the put
back runs `cachetool prime`, which compiles what is missing; spread-pass sibling entries it cannot restore).
Verdict: KEEP (offline). The narrowest rule found keeps every hit at 3.6% fewer pipelines; quality 0 is now unchanged
by construction instead of by sampling. Next: one quality-1 rebuild and a first-sight series in the game at high
settings (commands in the hand-over note of this session).

## 2026-11-25 - Shader quality 1: the engine table learned from high-settings keys, how many keys it needs, held out, and the cost (24 capture runs, offline scoring; no rebuild run) - PROMISING offline: 96.9-99.7% at quality 1, quality 0 unchanged; rebuild time and blob size only estimated
Hypothesis: with the derivation and export changes of the entry below, a table that also holds rows learned from
answer keys at higher settings covers those settings as the present one covers the user's.
Change (and how to revert): nothing tracked. Scratch table `results/quality1-2026-11-25/invoker-engine-quality1-scratch.txt`
= the tracked table's 277 rows plus 73 learned ones (50 `out`, 16 `eng`, 7 `vonly`); scratch tools in `bin/` there
(built from copies of `src/invoker.cpp` and `src/VcsExport.cs` in `src/` there); `learnscore.sh` is the whole recipe.
Scenario: build 6988, Steam in Offline Mode, capture hook. Settings stored in the user's `video.txt` the way the game
stores them (the entry below says why), one file per variant in `video/`: SHADOW, SSAO, DEFER (deferred lights and
specular), WATER, ALLON (all of them and the cheap settings), each with `shaderquality 1`. Windows blast, timid,
wallachia, timid2 for every variant; ALLON also on `fresh` and on the held-out stretches H1 and H2 (as on 2026-11-25,
"Held-out coverage"), SHADOW also on H1 (`series-keys2.sh`). The user's `video.txt` was put back after the series (same
hash); Apple's Metal cache was put back from a clone taken before it.
How many keys: rows the table gains per added key (on top of the tracked table): ALLON-blast +55, SHADOW-blast +11,
SSAO-blast 0, DEFER-blast +1, WATER-blast +1, ALLON-timid +4, the next four timid keys 0, ALLON-wallachia +1,
WATER-wallachia +1, everything after 0. Seven keys were used for the table (ALLON on blast, timid and wallachia;
SHADOW, SSAO, DEFER and WATER on blast); the other seventeen never entered it.
Result (exact-state coverage; "installed" = the shipped quality-0 set, what a player with these settings has today
even after the app's quality-1 rebuild is no better, entry below; "new" = quality-1 derivation with the three changes
and the scratch table; range over the windows):

| Setting stored in `video.txt` | Keys | Installed set | New, keys in the table | New, keys not in the table | New, held-out stretches |
| --- | --- | --- | --- | --- | --- |
| all on | 7 | 30.9-35.8% | 97.5-98.2% (3) | 96.9-98.1% (timid2, fresh) | 97.4% (H1), 97.2% (H2) |
| shadows | 5 | 42.8-49.7% | 98.7% (1) | 98.2-98.9% (3) | 98.8% (H1) |
| SSAO | 4 | 46.3-52.7% | 99.5% (1) | 99.4-99.7% (3) | - |
| deferred lights and specular | 4 | 39.3-48.2% | 99.1% (1) | 99.1-99.5% (3) | - |
| high-quality water | 4 | 38.9-44.9% | 98.6% (1) | 97.7-98.5% (3) | - |
| only `shaderquality 1` (earlier capture) | 1 | 49.0% | - | 99.0% | - |
| the user's settings, quality-0 derivation with the scratch table | 7 | 99.3-99.8% | | 99.3-99.8% (unchanged, key for key: 643/645, 610/614, 415/418, 634/635, 837/840, 564/566, 703/706) | |

- Keys in the table and keys outside it score alike, and so do the held-out stretches: the rows generalize, as at
  quality 0.
- What is left at quality 1 (312 misses over the 25 keys, 1.6%): vertex-only passes with another vertex layout
  (shadow-map depth passes: 147), hero layout variants (62) and pairs (21), `global_lit_simple` pairs and layouts
  (48), `grasstile` pixel shaders not in the set (21; grass quality 2), spritecard pairs (4).
- Cost, from the derivation and the logged step times of the last quality-0 rebuild (872 s replay, 1,630 s spread
  for 1,741,379 pipelines and 12,904 shader modules; blob 355 MB):

| Set | Pipelines | Shader modules | Blob (by modules) | Start to window (13 ms/MB) | Rebuild |
| --- | --- | --- | --- | --- | --- |
| quality 0, shipped | 1.74 M | 12,904 | 355 MB (measured) | 6.2 s (measured) | 43 min (measured) |
| quality 0, scratch table | 2.05 M | 13,086 | ~360 MB | ~6.2 s | ~50 min |
| quality 1, new | 7.49 M | 24,365 | ~670 MB | ~10 s | 55 min if the time follows modules, about 3 h if it follows pipelines |
| both levels in one set | up to 9.5 M | 26,724 | ~735 MB | ~11 s | more than quality 1 alone |

  NOT RUN: a full quality-1 rebuild (over the time box at either estimate), so blob size, rebuild time, failed
  libraries and the in-game effect are unmeasured. The quality-1 set is 4.3 times the pipelines for 1.9 times the
  modules: most of the growth is the mesh path (6.66 M), where the pass rule of the entry below is as wide as it can be.
  Without the multiblend change of that entry the set has 49,575 modules (26,153 of them `multiblend` pixel shaders)
  for the same coverage.
Verdict: PROMISING offline. Seven keys are enough for the table; coverage at the higher settings rises from 31-53% to
97-99.7% without touching quality 0. Before it can ship: the changes below in the app's code, one full quality-1
rebuild (time, blob, 0 failed libraries), and a first-sight series in the game at high settings against the shipped
set. One set for both levels is possible (the quality-1 set already holds 82% of the quality-0 modules) but makes
every quality-0 player pay twice the blob and the start time; keep one set per level, selected by the stamp as now.

## 2026-11-25 - Why `fozsynth derive --quality 1` loses coverage: one filter bug, two pass rules, and the export resolves materials at quality 0 (code read, scratch builds, offline scoring) - EXPLAINED; four changes specified, none made in the tracked code
Question: the quality-1 derivation covers less than the quality-0 one (2026-11-25, "Other video settings"). Which
families does it drop and why, and what is the correct rule?
Findings, each tested with a scratch build against the quality-1 keys (all-on blast key unless said):
1. Filter bug in `other_pairs` (`src/invoker.cpp`, the `ok` lambda: `if ((present || f.second != ZERO) && get(st,
   f.first, ZERO) != f.second) return false;` with `FIX` holding `{ K_QUALITY, QUALITY }`). At quality 1 the wanted
   value is not zero, so every static combo that does not have `S_SHADER_QUALITY` set is rejected, including every
   combo of a shader file that has no such setting at all: panorama, panorama_fancyquad, ui, solidcolor,
   projected_dota, blur, fsr_upscale, colorcorrection, occlusion and the rest of the engine-drawn families. Fix: apply
   the quality test only to files that have the setting (`skeys[file].count(K_QUALITY)`, as `rt_ok` already does).
   Effect: quality 0 unchanged (1,740,977 candidates, the same number); the quality-1-only capture 51.5% -> 69.1%.
2. The export resolves every material's static combo at quality 0. `VcsExport.cs` calls VRF's
   `ResolveStaticConfiguration(features, program, featureState, null)`; the last argument is the list of static
   settings that are not feature-driven, and with none given `S_SHADER_QUALITY` is 0, so the shader's own rules strip
   what needs quality 1 (`S_SPECULAR_CUBE_MAP`, `S_DIFFUSE_WARP`, `S_FRESNEL_COLOR_WARP`, `S_SPECULAR_WARP`,
   `S_MASK_CUBE_MAP_BY_SEPARATE_MASK` in `hero`; `S_SPECULAR` and `S_NORMAL_MAP` combinations in `global_lit_simple`).
   Those are the pixel shaders the game draws at quality 1. Fix: resolve with `{ "S_SHADER_QUALITY": quality }`; a
   scratch export with that (38 s for all 153,608 entries) lifts the quality-1-only capture 69.1% -> 97.1% with the
   tracked table.
3. Pass rules in `rt_ok` (the mesh path). (a) It requires the quality value on every combo of a file that has the
   setting, but depth-pass combos have no quality-1 variant (the game draws the quality-0 one), so at quality 1 every
   `S_MODE_DEPTH` pixel shader is dropped; and the vertex and pixel combos are required to agree on quality. (b) It
   accepts only combos with `S_MODE_FORWARD` or `S_MODE_DEPTH` set, but with shadows, SSAO, deferred lights or
   high-quality water on the game draws the deferred path: `global_lit_simple` with `S_MODE_DEFERRED`, `hero` with no
   pass key set. Scratch rule: at quality 1 accept a quality-0 combo when it is not a forward combo, drop the
   quality agreement between the stages, and accept any pass-key state. With the table of the entry above: all-on
   59.9% (changes 1 and 2 only) -> 68.2% (table rows added) -> 97.8% (pass rules).
4. `multiblend` goes through `other_pairs` (it is not in its `SKIP` list), which at quality 1 pairs every one of its
   3,276 quality-1 pixel-shader static combos: 26,153 shader modules, more than the rest of the set together. The material path
   already selects the ones the maps use. Scratch rule: `multiblend` in `SKIP` at quality 1. Same coverage on all 25
   keys, 49,575 -> 24,365 modules. (At quality 0 it has 92 modules there and was left alone.)
A correction to the entry "Other video settings" below: its captures passed the settings as console variables. That
switches the features on for the run, but the game takes the shader quality from the stored `video.txt` at start and
only writes the new value (1 as soon as shadows, SSAO, deferred lights / specular or high-quality water is on) at
exit. Those captures are therefore "feature on, quality 0", a state a player has at most in the session in which the
setting was changed (not checked whether the menu switches quality at once). The real state, measured in the entry
above with the settings stored in `video.txt`, is worse: 31-53% instead of 64-75%.
Does the app need a new input? No: `setting.shaderquality` in `video.txt` is what the game stores and what the stamp's
`quality=` already reads with the game closed; the four settings need no stamp field of their own, since one
quality-1 set with the learned rows covers all five variants.
Verdict: EXPLAINED. Change list for the app (not made): (1) the one-line filter fix; (2) the quality as an input of the
export's material resolution (both levels kept in the export, or the export re-read when the level changes: the
manifest then has to name the level); (3) the two pass rules, best narrowed with the keys of the entry above before
shipping; (4) `multiblend` out of `other_pairs` at quality 1; (5) the learned rows into `invoker-engine.txt` and
`invokerVersion` raised. Unknown: how far rule 3 can be narrowed (it decides the set size), whether quality 2 or
higher exists on this platform (the game only ever stored 0 or 1 here), and the transient state after a settings
change in the menu.

## 2026-11-25 - Incremental rebuild, levels 1-2 built; level 3 built and off (offline, scratch copies)
Hypothesis: the design in `incremental-rebuild.md` (entry "How much a Dota update changes of what the rebuild reads", below) can be built so that a Dota update that changes
nothing the rebuild reads costs about a second, one without new pipelines a derivation, and the launch check stays
cheap.
Change (and how to revert): the stamp has three parts (`env`, `set`, `hint`); the update check (levels 1-2) in
`src/launcher/Update.swift`, decisions in `Incremental.swift`; level 3 behind `DOTA2_LAUNCHER_DELTA=1` (off); failure
memory, single-instance lock, `pathlen` in the stamp, the Metal-cache check, the staleness baseline
(`src/invoker-engine-known.txt`); `fozsynth derive --set/--families` and group ids in `groups.tsv`. Revert: revert the
branch's commits; the old app reads a v2 stamp as foreign and rebuilds once.
Scenario / settings / build: build 6988, no game run; the app's export and installed caches copied into a scratch
data folder (`DOTA2_LAUNCHER_DATA`, with a scratch Steam folder whose `video.txt` has shader quality 0, the quality the
caches were built with) and `DOTA2_LAUNCHER_CHECK_ONLY=1`, so nothing could write the game's cache file. Background
priority (`taskpolicy -b`), two other sessions using the CPU meanwhile.
Results:
- Launch: the stamp of now (`--fingerprint`) 0.12 s inside the app (sw_vers, the MoltenVK and table hashes, stats of
  the package directories and renderer libraries); `--info` with `cachetool check` 1.1 s wall clock.
- Level 1 (the stamp's build set back to 6987 by hand): `--plan` "stamp only", `--update` 2.06 s wall clock, most of it
  the export listing (153,608 entries unchanged, 1.6-2.8 s in these runs); next `--plan` "nothing" (0.96 s).
- Level 2: the first run after a version 1 stamp derives the list once ("list only (first list for the installed
  caches)"): 139 s for the whole `--update`, the derivation 156 s in another run, 196 s for `fozsynth derive --set` alone
  (1,741,403 pipelines: 1,740,977 graphics, 426 compute; list 33 MB; peak memory 1.19 GB).
- Perturbed by hand: `pathlen` in the stamp -> full rebuild naming `env.pathlen`; the table hash -> full rebuild naming
  `env.conventions`; `metal_bytes` above the real total -> "macOS emptied Apple's Metal cache"; one material CRC in the
  manifest and `--plan --no-export` -> "list only (the list is unchanged)" (132 s); the same with 1,025 pipelines removed from the installed list ->
  "full rebuild (1025 new pipelines; the delta path is off until test V1 passes)" and, with `DOTA2_LAUNCHER_DELTA=1`,
  "delta of 1025 pipelines"; files put back -> "nothing".
- The delta's places against the design session's check value (its 6987 -> 6988 pair, 8,992 new pipelines):
  `--diff` wrote a `delta-groups.tsv` byte-identical to `results/incremental-2026-11-25/v1/delta-groups.tsv`; largest
  places m 2, f 3, b 11, v 22; 35 spread passes (v 22, b 9, f 3, m 1), as the design estimated.
- `make -C src test`: 81 checks pass (fixture manifests, list diff, thresholds, delta schedule, failure memory and
  back-off, quarantine search, staleness, the lock including a holder killed with SIGKILL).
- Seen in passing: during these checks this Mac's `video.txt` said shader quality 1 (a high-settings capture of
  another session; it put the file back to 0 afterwards). That is why the scratch Steam folder pins quality 0; with
  quality 1 the update check would correctly derive the quality-1 list and find it new.
Verdict: levels 1 and 2 behave as designed on copies of real data; the level 1 cost is about 2 s, below the design's
estimate only in that the export listing took 1.6-2.8 s here instead of 0.35-0.58 s (load from other sessions). The
level 2 derivation takes about 2.5-3.3 min at background priority, not the design's 25-45 s (not measured at normal
priority). Level 3 and the delta schedule's equivalence are unverified until V1; nothing was run in the game.

## 2026-11-25 - Other video settings than the user's: does the rebuilt set cover them? (11 capture runs, offline scoring; no frame numbers) - NOT COVERED once a setting raises the game's shader quality: 64-75% instead of 99.7%; the quality-1 derivation does not fix it
Corrected later the same day (entry above): the settings here were console variables for the run, so the shader
quality stayed 0 during it; with the settings stored in `video.txt` (quality 1 from the start) coverage is 31-53%.
Question (safe roadmap, "Other video settings than the user's (resolution, quality preset): does the rebuilt cache
still cover them at first sight?"). Every answer key so far is at the user's settings, which are the low end
(shadows, SSAO, deferred lights, specular and high-quality water off).
Method: answer keys with the capture hook on the blast window, one per variant, settings given as console variables
for that run (`bench.sh` put the user's `video.txt` back each time; it is identical at the end), scored against the
installed set (Invoker v4c, quality 0) by exact state (`experiments/invoker/score.py`'s key; misses named with
`results/roadmap-2026-11-25/score-why.py`). Control: the key at the user's settings, 643/645. Scripts:
`series-cap.sh`, `series-cap2.sh` in the same folder. Build 6988, Steam in Offline Mode.
Result:

| Variant | Covered | `shaderquality` the game stored | Missed |
| --- | --- | --- | --- |
| control (the user's settings) | 643/645 = 99.7% | 0 | the two known leftovers |
| every quality setting off, render scale 0.5, FSR off | 630/632 = 99.7% | 0 | the same two |
| FSR off, render scale 1.0 | 641/643 = 99.7% | 0 | the same two |
| height fog on | 643/645 = 99.7% | 0 | the same two |
| particle quality high | 652/654 = 99.7% | 0 | the same two |
| ambient creatures, cloth, grass 2, tree wind | 648/655 = 98.9% | 0 | + grasstile 2, cables 2, global_lit_simple 1 |
| deferred lights and specular on | 572/763 = 75.0% | 1 | hero 109, global_lit_simple 66, multiblend 6, deferred light shaders 8 |
| SSAO on | 489/669 = 73.1% | 1 | hero 109, global_lit_simple 58, multiblend 5, ssao 4 |
| high-quality water (`dota_cheap_water 0`) | 507/771 = 65.8% | 1 | hero 131, global_lit_simple 89, vertex-only passes 31, multiblend 6 |
| shadows (`cl_globallight_shadow_mode 2`) | 464/721 = 64.4% | 1 | hero 134, global_lit_simple 76, vertex-only passes 34 (shadow maps), multiblend 6 |
| every quality setting on | 629/991 = 63.5% | 1 | hero 162, global_lit_simple 106, vertex-only 65, deferred and SSAO shaders 12 |
| only `setting.shaderquality` 1 written into `video.txt` | 352/719 = 49.0% | (the game wrote 0 back) | hero 215, global_lit_simple 114, multiblend 22, spritecard 10 |

- Resolution-side settings (render scale, FSR) and the cheap quality settings change nothing: the set covers them.
- Shadows, SSAO, deferred lights / specular and high-quality water each make the game switch `shaderquality` to 1 by
  itself (it stores the value in `video.txt`; written by hand without one of those settings it puts 0 back at exit).
  Then most hero, `global_lit_simple` and `multiblend` pipelines use other shader combos, none of which the quality-0
  set holds ("shader not in the set": 189 of the 362 misses with everything on), and new passes appear that the
  engine table has no rows for (shadow-map depth passes, deferred light and SSAO shaders, other attachment formats:
  the rest).
- The app's answer to this is the stamp's `quality=` field: a rebuild with `fozsynth derive --quality 1`. That
  derivation was scored for the first time here and does not work: 3,806,235 pipelines (2.2 times the set), and it
  covers 51.5% of the quality-1 capture, 27.2% of the everything-on capture and only 34.6% of the control key: at
  quality 1 it no longer contains families that do not depend on quality at all (panorama, ui, solidcolor,
  fsr_upscale, blur; "interface drops" 1,431,582 against 24,996 at quality 0). A user with one of the four settings
  on gets, after the 43+ min rebuild, a cache that covers less than the quality-0 one did.
- Can the table learn it? `fozsynth learn` over the five keys plus the everything-on capture (6 s; 51 new rows) and a
  quality-0 derivation with that table: the everything-on capture goes from 63.5% to 79.5%, the control stays at
  643/645. So the engine rows are learnable from captures made at high settings; what is left is the quality-1
  shader selection (179 hero and global_lit_simple pipelines), which needs the broken quality-1 path fixed.
- The capture runs themselves (hook loaded, so no pacing numbers) showed the effect: 1% low 20 FPS and a 79 ms frame
  with everything on, 4.8 FPS and 324 ms at quality 1 alone, against 47 / 29 ms with everything off.
Change (and how to revert): none in the repo. Apple's Metal cache for Dota gained 541 function and 205 library
entries from these runs; it was put back to the clone taken before the first run.
Verdict: the rebuilt caches are complete only for players whose settings keep shader quality 0. That limit is not in
the README (it says a rebuild follows the shader quality setting). Needed before a release that claims coverage in
general (app and helper code, a job of its own): (1) find why `--quality 1` drops the quality-independent families
(`src/invoker.cpp`, the interface check and the `QUALITY` filter) and score a fixed derivation against the two
quality-1 keys here; (2) learn the engine table from answer keys at high settings too (shadows, SSAO, deferred, water;
the seven captures of this entry are a start) and keep one table for both; (3) put what selects the passes into the
stamp (the four settings, or the stored `shaderquality` as now once (1) works); (4) measure the rebuild time and the
blob size of the larger set (start time grows about 13 ms per MB, entry below). Until then the README should say:
measured at low settings; with shadows, SSAO, deferred lighting or high-quality water on, coverage is about two
thirds.

## 2026-11-25 - Held-out coverage: Invoker v4c on two stretches it never saw (2 capture runs, offline scoring) - KEEP: 99.6% on both
Hypothesis (safe roadmap: "v4c's table was learned from all five answer keys; score it on a new window it never
saw"): coverage on unseen play is as high as on the keys the table was learned from.
Scenario: two stretches no capture, answer key or rule has used, 6,000 timedemo counters each, at the user's settings,
with the capture hook: H1 = wallachia's replay 8783006717, counters 40000-46000, camera on hero 7; H2 = blast's replay
9036234584, counters 50000-56000, camera on hero 4 (`results/roadmap-2026-11-25/series-cap.sh`). Scored against the
installed set (1,740,977 graphics pipelines) by exact state.
Result: H1 564/566 = 99.6% (572 pipeline records, 2 compute, both in the set); H2 703/706 = 99.6% (718 records, 2
compute, both in the set). Five misses in all; four are the known leftovers of the learned keys (entry below:
`global_lit_simple` with the stream on binding 2, twice; the `S_PAINT_VERTEX_COLORS` pair; the hero cloak pipeline with
stride 20). One is new: `cables` (vs static 12 with ps static 1; that vertex shader combo is not in the set at all).
The keys the table was learned from score 99.3-99.8% (re-run today, the same numbers as on 2026-11-25 "Invoker v4c").
Verdict: KEEP. Held out equals learned-from: the table generalizes at these settings, and no new family appeared. The
maintenance text can say "99.6% held out (two windows, build 6988)" instead of "held out before v4c: 99.0%". Settings
that raise the shader quality are another matter (entry above).

## 2026-11-25 - Shader system audit: descriptor coverage, specialization constants and pipeline variants, as numbers (offline, 7 answer keys; no game run) - FACTS: nothing outside the scorer's key varies in a way Metal compiles
Question (safe roadmap, shader system audit: "Verify complete graphics and compute pipeline descriptor coverage" and
"Verify specialization constants and pipeline variants").
Method: `results/roadmap-2026-11-25/score-ext.py` compares, for every answer-key pipeline the exact-state scorer counts
as covered, the create-info fields the scorer's key leaves out with the derived pipeline of the same key; the five
keys of 2026-11-24 (2,995 graphics pipeline records) and the derived set (1,740,977 graphics, 426 compute).
What the scorer's key holds: both shader modules, depth test / write / compare, vertex attributes and bindings, colour
and depth attachment formats, blend per attachment, topology class. Result for everything else:
- Specialization constants: none. 0 of 2,995 graphics records and 0 of 8 compute records carry specialization data
  (confirms 2026-11-24, "Cache robustness": the game's variants are shader combos).
- Constant in every key and equal in the derived set: 1 sample, alpha-to-coverage off, no multiview, rasterizer
  discard off, fill polygons, depth bias on, no tessellation, pipeline flags 0, dynamic rendering (no render pass
  object), the same seven dynamic states (viewport, scissor, depth bias, blend constants, stencil compare mask, write
  mask, reference), stencil attachment format (58-63 records per key without one, the rest format 130, D32_SFLOAT_S8_UINT;
  no covered pipeline differs).
- Fields that do differ between a covered key pipeline and its derived twin: cull mode (270-410 per key; the derived
  set always says "none"), stencil test on (47-100), depth clamp on (5-14), triangle strip against list (16). Metal
  sets all four when drawing (cull mode, depth-stencil state object, depth clip mode) or treats them as one class
  (strip / list); none is part of the Metal pipeline state or of MoltenVK's shader conversion. The creation-feedback
  replay agrees: 0-1 conversion per key with the rebuilt blob (entry below).
- Duplicates: a key has slightly more records than distinct Metal keys (blast 653 records, 645 keys).
- Compute: each key has 1-2 compute pipelines (2 distinct modules over all keys); both are in the derived set. The
  derivation leaves out 193 compute modules (descriptor sets other than 0, 1, 3) and those with push constants
  (2026-11-25, "Invoker v4b alone"); no key uses one of them.
- Graphics coverage by exact state: 99.3-99.8% on the five keys, 99.6% on two held-out stretches (entry above).
Verdict: FACTS. At the user's settings descriptor coverage is complete up to the named leftovers, there are no
specialization constants, and the only variants outside the key are draw-time state. Both audit items can be closed
for shader quality 0; at quality 1 neither holds (first entry above).

## 2026-11-25 - The remaining misses named: eight pipelines in four groups (offline, 7 answer keys; no game run) - PARKED: derivable in principle, no measurable cost
Question (safe roadmap, "Identify remaining runtime compilation stalls": what is left, can Invoker derive it, and what
would the change be?).
Result (`results/roadmap-2026-11-25/why-keys.txt`, `why-heldout.txt`; static combo names from the shader lister):

| Group | Pipeline (vs static / ps static) | Keys | What is wrong in the set |
| --- | --- | --- | --- |
| `global_lit_simple`, painted vertex colours | vs `S_PAINT_VERTEX_COLORS, S_SPECULAR` + ps `S_ALPHA_STIPPLE, S_ALPHA_TEST` | blast, fresh, H2 | both shaders are in the set (96 and 1,680 pipelines), the pair is not |
| `global_lit_simple`, engine stream | vs `S_SPECULAR` + ps forward, attribute 1 as RGBA32F from binding 2 (per instance), stride 16 | timid, timid2, H1, H2 | the pair is in the set with the model's layout only; the table has this layout as an `eng` row, but mesh readers get `eng` rows only through the family's input signature |
| hero, cloak / translucent | vs `S_USE_STATUS_EFFECTS_PROXY` + ps `S_ENABLE_CLOAK, S_TRANSLUCENT, S_MASKS_1/2` (and with `S_DETAIL=2`) | blast, H2; timid, timid2, fresh | stride 20 instead of 24; or the unused morph slot stays bound (binding 2, stride 0) |
| hero, morph-capable vs with a non-morph ps | vs `S_MORPH_SUPPORTED` + ps forward / cloak | timid, timid2, fresh | pair not in the set |
| spritecard trail | vs `S_DRAW_AS_TRAIL, S_GLOBAL_LIGHT, S_TEXTURE_LAYERS=2` + ps `S_BLENDFRAMES_SEQ0, S_DRAW_AS_TRAIL, S_TEXTURE_LAYERS=2` | wallachia | pair not in the set |
| cables (new, held out) | vs static 12 + ps static 1 | H1 | the vertex shader combo is not in the set |

- All are pairing or layout cases, not missing shaders (cables apart): the creation-feedback replay finds 0-1 shader
  conversion per key, so what these cost at first sight is one Metal pipeline state each, which Apple's cache then
  keeps. In the v4c confirmation run none took 20 ms (hero 1.6-1.8 ms, `global_lit_simple` 9-16 ms, spritecard
  3.7-18 ms).
- What a change would be (not made; `src/invoker.cpp`): one pairing exception per group (as `D_BAKE_GRASS` was made a
  free key in v4c), and for the engine-stream case letting a mesh reader take `eng` rows whose attribute set matches
  its inputs rather than only its own signature. Each needs its own offline scoring and a check of the set size;
  the hero cases look like the cloak (invisibility) variant of a material, which no draw-call list names (not checked).
Verdict: PARKED. No rule each: a few pipelines of under 20 ms, once per install. Reopen if a miss logger run shows one
of them above the hitch line in a fight.

## 2026-11-25 - Offline scoring with creation feedback: cache hits as MoltenVK sees them (offline replay of the five answer keys, test Metal cache; no game run) - FACTS: 0-1 miss per key with the rebuilt blob
Question (safe roadmap, coverage): count hits with `VK_PIPELINE_CREATION_FEEDBACK_APPLICATION_PIPELINE_CACHE_HIT_BIT`
instead of the exact-state scorer.
Method: the game's MoltenVK offers `VK_EXT_pipeline_creation_feedback`, and Fossilize's replayer already counts the
bit when it is given an on-disk cache ("Pipeline cache hits reported" / "misses reported"; a pipeline counts as a hit
when the pipeline or every stage reports the bit). Each answer key (`capture.foz`) was replayed against a clone of the
installed blob, read-only (`FOSSILIZE_PIPELINE_CACHE_READONLY=1`), by the helper copy with the test bundle id
`local.spreadtest` (the game's caches untouched), and against an empty cache file as the control
(`results/roadmap-2026-11-25/feedback.txt`).
Result (pipelines, graphics and compute):

| Key | Rebuilt blob: hits / misses | Empty cache: hits / misses | Exact-state scorer |
| --- | --- | --- | --- |
| blast | 653 / 1 | 313 / 341 | 643/645 |
| timid | 622 / 1 | 284 / 339 | 610/614 |
| timid2 | 423 / 1 | 169 / 255 | 415/418 |
| wallachia | 646 / 0 | 308 / 338 | 634/635 |
| fresh | 855 / 1 | 434 / 422 | 837/840 |

- The control shows what the bit means here: with nothing in the cache, 46-51% of the pipelines still report a hit,
  because their shaders were converted earlier in the same process (other pipelines share them). So "hit" is "no
  shader conversion was needed for this pipeline", not "this pipeline was in the blob", and the hit count overstates;
  the miss count with the blob is the meaningful number: at most one pipeline per key needed a conversion.
- The feedback counts fewer misses than the exact-state scorer (0-1 against 1-4) because it sees only the shader
  conversion (the blob's content). A pipeline whose shaders are in the blob with the same conversion settings but
  whose vertex layout or attachment state differs is a hit here and still a new Metal pipeline state for Apple's
  cache; the exact-state scorer counts that one as a miss. The two measure the two cache layers.
- The first replay loaded the whole blob into the empty test cache: 537 s (Apple's library cache being filled, as in
  a first start without priming); the later ones 4-5 s.
Change (and how to revert): none in the repo; the test bundle's Metal cache was deleted afterwards.
Verdict: FACTS. For the blob layer the rebuilt cache leaves 0-1 conversions per answer key (99.8-100%). Creation
feedback is a cheap second scorer (seconds per key, no JSON), but it cannot replace the exact-state scorer: it is
blind to Metal pipeline-state misses and its hit count needs the empty-cache control.

## 2026-11-25 - The 94 shader families without output rows: does a match draw them? (file list, 18 captures scored today; no dedicated run) - NOT SEEN in any capture; stickers are standalone UI art; PARKED
Question (safe roadmap, coverage): the engine table has no output rows for 94 pixel-shader families that 7,592
materials select, mostly `stickers` (7,122); does a match draw them?
Evidence:
- A family without output rows that the game draws shows up as a miss in the exact-state scorer. In the 18 captures
  scored today (five keys of 2026-11-24, two held-out stretches of 6,000 counters, eleven at other settings) no miss
  belongs to `stickers`, `tools_sprite`, `spring_meteor`, `refract`, `error`, `tools_wireframe`, `copytexture` or
  `3dskyboxstencil`, the eight families the derivation names (the other 86 are not listed by name in its log line).
- The sticker materials are not attached to models: they are `materials/stickers/<season or event>/{players,talent,
  ...}/materials/*.vmat` (season 6 to 13, crownfall, monster hunter), one material per player, team and talent
  sticker, and the only sticker models are UI ones (`models/ui/battle_pass/ti11_sticker_book`, `..._sticker_card`,
  `models/ui/treasure/.../crownfall_sticker_capsule`). The shader itself is small (144 pixel and 12 vertex combos).
  `tools_sprite` and `tools_wireframe` are editor shaders.
Not decided: whether a stickered item shows its sticker during play (hero loadout, the versus screen). No replay
window showed one. It would take the user's own items in a Demo Hero session or a bot match with the miss logger
(about 10 min, the user at the Mac).
Verdict: PARKED. Not drawn in any measured play; if drawn at all, it is in menu and showcase scenes, where a
first-sight compile is not a fight hitch. The staleness line the app logs stays as the signal.

## 2026-11-25 - BASELINE on build 6988 at the user's settings: stock pair against the rebuilt caches, three replays (1 series, 18 measured runs + 2 warm-ups) - KEEP; the README's stock comparison holds on the current build
Question (safe roadmap, "Before 1.0.0": baseline and the three-replay check on the current game build; the published
stock numbers are from build 6986 at 1512x982).
Change (and how to revert): the variable is the cache pair in `game/dota/shadercache/vulkan/`: STK = the stock pair
the app kept from build 6986 (`caches/stock-6986`: blob 23,707 bytes), REB = the installed rebuilt pair (Invoker v4c,
355 MB). Installed by clone and rename before every run; the rebuilt pair is back at the end (same hash). Apple's Metal
cache was not touched: it is warm for both (filled by the rebuild and the day's runs), so STK is "the stock game on its
second and later starts": it converts SPIR-V to MSL again in every process and gets the compiled result from Apple's
cache. The game did not rewrite the stock pair in any of the 10 STK runs (same size and hash after each).
Scenario: build 6988, macOS 27.2.1, Steam in Offline Mode, the user's settings of 2026-11-24 (1920x1080 fullscreen,
FSR, render scale 0.80; `+fps_max 240 +r_low_latency 0`), AC, High Power; blast, timid, wallachia; 3 cycles, the two
variants back to back per window, order alternating by cycle (`results/roadmap-2026-11-25/series-base.sh`); no build beside it; the
context logs show macOS's `mediaanalysisd` (about 50% of a core) in 9% of the samples and Spotlight's `mds_stores` in
7%, spread over both variants.
Result (range over 3 warm runs; `ab-compare.py --force`, forced only because the pair is the variable; JSON in
`results/roadmap-2026-11-25/ab-base-*.json`):

| Window | Avg FPS STK / REB | 1% low STK / REB | 0.1% low STK / REB | Worst frame STK / REB | Hitches STK / REB |
| --- | --- | --- | --- | --- | --- |
| blast | 79.1-79.3 / 83.2-83.8 | 19.8-19.9 / 38.0-45.6 | 8.1-10.7 / 25.4-36.3 | 94-124 / 27.6-39.4 ms | 14-17 / 3-4 |
| timid | 87.4-87.7 / 92.8-93.6 | 15.8-16.6 / 48.8-49.1 | 7.8-8.9 / 35.7-37.2 | 112-128 / 26.9-28.0 ms | 20-24 / 3 |
| wallachia | 87.7-88.0 / 92.1-92.6 | 21.5-22.6 / 46.1-47.0 | 9.9-10.7 / 32.6-35.5 | 93-101 / 28.2-30.7 ms | 17-18 / 4 |

Every pacing metric is better in every window, ranges far apart; average FPS +5 to +6.5%. One REB run of blast (cycle
3) had a 39 ms frame (1% low 38.0); the other two 27.6-27.8 ms (45.1-45.6). Frames over 50 ms: STK 3-5 (blast), 4-5
(timid), 1-2 (wallachia); REB none.
Against the README (build 6986, 1512x982, FSR off, `fps_max` 120, the capture-based rebuild, blast only): stock 1% low
20.8-22.0 -> 19.8-19.9 here, worst frame 112-131 -> 94-124 ms, hitches 15-19 -> 14-17; complete caches 43.7-45.3 ->
38.0-45.6 (45.1-45.6 without the one run), 26.5-29.7 -> 27.6-39.4 ms, hitches 2-3 -> 3-4. The claim is unchanged; the
numbers are for other settings and another rebuild, so they are not a regression measure. What the README could now
say that it could not before: the current rebuild (Invoker, no capture) against the stock game, on the current build,
in three replays (the engine table was learned from keys of all three windows).
Not measured here: the README's third row (first fight with Apple's cache emptied: 398 ms / 57 hitches against
30 ms / 6). It needs Apple's cache moved aside and a ~8 min first start per variant; the row stays a build 6986 number.
Verdict: KEEP. The baseline holds on build 6988. README: the headline table and "Stock game against complete caches"
can be replaced by the table above (three windows, current build and settings), keeping the 6986 tables as history; the
emptied-cache row keeps its 6986 label.

## 2026-11-25 - Game start time with the stock and the rebuilt blob, and blob size (18 measured starts + 30 starts of 2026-11-24) - FACTS: the blob costs about 13 ms per MB at every start, 4.5 s for 355 MB
Question (safe roadmap, "Game start time with and without the rebuilt cache, measured properly, and whether cache
size matters").
Measure: every `bench.sh` run stamps the game's output lines with the wall clock (`stdout.log`) and records
`launch_epoch`. Marks, in seconds after the launch (`results/roadmap-2026-11-25/starttime.py`): "swapchain" =
MoltenVK's "Created 3 swapchain images" (the window is up; the blob is read before it) and "menu" = the last library
load before the map load. Apple's Metal cache warm in every run (these are second starts; a first start after a rebuild
is the 16 s / ~470 s case of 2026-11-24).
Result (range, median):

| Blob | Runs | Swapchain | Menu mark |
| --- | --- | --- | --- |
| stock pair of build 6986 (24 KB) | 9 (today, interleaved with the next row) | 1.61-1.69 s (1.67) | 7.3-8.0 s (7.4) |
| rebuilt, Invoker v4c (355 MB) | 9 (today) | 6.11-7.22 s (6.15) | 11.8-13.3 s (12.0) |
| Invoker v4b (352 MB) | 15 (2026-11-24, interleaved with the next row) | 5.83-6.19 s (5.91) | - |
| union (526 MB) | 15 (2026-11-24) | 8.12-8.62 s (8.33) | - |

- The rebuilt blob adds 4.5 s to every game start before the window appears (6.15 against 1.67 s), and the delay
  carries through to the menu mark (+4.6 s). The stock runs do not get that time back later: they convert shaders
  during the load and in the fight instead (the baseline entry above), but their whole run is about 5 s shorter
  (39-40 s against 43-47 s for the same window).
- Size matters, about linearly: 24 KB 1.67 s, 352-355 MB 5.9-6.15 s, 526 MB 8.33 s, that is 12.5-13 ms per MB
  (MoltenVK reads and decompresses every entry and makes its Metal library, from Apple's cache when warm).
Verdict: FACTS. A complete cache costs about 4.5 s at each start on this Mac; every further 100 MB about 1.3 s. That
is the price of a larger derived set and a reason not to grow it without a measured gain (the union's extra 174 MB cost
2.4 s per start for no measurable gain, 2026-11-25 "Invoker v4b alone").

## 2026-11-25 - The warm hitch frames with no shader work: one is the harness, the rest are replay content (1 series, 6 measured runs + run data of 36 earlier runs) - EXPLAINED in part; the published worst frame includes a start artifact
Question (safe roadmap, "Unexplained"): what are the warm hitch frames that contain no shader translation?
Evidence from run data (no new run): `frames.csv` has no CPU / GPU split (tick, frame start, swap, deltas). Over the
warm control runs of 2026-11-25 (blast 15 runs, timid 21) the frames over 20 ms are of two kinds: (a) frames at fixed
replay positions (blast counter 97683/4 in 15 of 15 runs, 24-27 ms; 97502/3 and 97543/4 in 14 of 15; timid 55578/9 in 21
of 21); their swap is late while the next frame starts on time, so the time is spent after the main thread's part
(render thread, GPU or presentation), as on 2026-11-21; (b) one or two frames of 24-30 ms whose counter moves from run
to run but which always fall 6.45-6.7 s after the first timedemo frame, in every window (blast, timid, timid2,
wallachia, fresh, and the 2026-11-21 runs).
Test of (b) (`results/roadmap-2026-11-25/series-lead.sh`): blast, warm, STD (playback from counter 97000 as always)
against LONG (playback from 96400, 600 counters = 300 frames earlier), 3 runs each, interleaved; build 6988, the user's
settings, rebuilt caches. The same replay content is counters 97250-98150 in STD and 96950-97850 in LONG (after the
seek the counter counts frames, two ticks each; the content-tied frames confirm it: 97684 / 97544 / 97503 in STD are
97384 / 97244 / 97203 in LONG, in every run).
Result:
- The 6.6 s frame stays at 6.58-6.60 s after the first frame in all six runs (STD counters 97275-97279, LONG
  96691-96696; 27-30 ms, followed by a 23-25 ms frame). It is tied to the time since the timedemo started, not to the
  replay: something the game does once about 6.6 s after playback begins. In STD it lies inside the measured window
  (which starts 4.5 s after the first frame), in LONG before it.
- Same content, with and without that frame in the window (STD / LONG): worst frame 27.9, 28.0, 37.9 / 23.6, 23.7,
  33.6 ms; 1% low 45.4, 45.1, 40.9 / 49.8, 49.0, 42.3 FPS; hitches 2-3 / 1-3; average 82.9-84.0 / 83.8-84.3. One run of
  each variant has an extra 33-38 ms frame at a position no other run shows (97991, 97398): a third kind, random.
  Ranges of the lows overlap (3 runs); the worst frame of the two ordinary runs differs by the 6.6 s frame.
Meaning for the published numbers: the "worst frame 26.5-29.7 ms" of a warm run with complete caches is this start
event, in every window of `workloads.sh` (all start their window about 4.5 s after the first frame). The longest frame
that belongs to the fight is the content-tied one, 24-27 ms in blast.
Not separated: render-thread CPU against GPU time for the content-tied frames (no per-frame source without a profiler
on the game: `NEXT-UNSAFE-ROADMAP.md`, Instruments), what the game does at 6.6 s, and the random 33-38 ms frame.
Change (and how to revert): none. Suggested for the harness, not done (it would break comparison with every earlier
series): start playback 300 counters earlier in each workload and shift the window by 150, or cut the first 2.5 s of
the window.
Verdict: EXPLAINED in part. The moving hitch is a start event of the timedemo, not a fight cost and not a cache miss;
the fixed ones are heavier frames of the replay itself (CPU-bound windows, 2026-11-25). No lever in either.

## 2026-11-25 - `sample steam_osx` while the game plays (1 diagnostic run) - FACTS: one thread, Steam's IPC server answering the game; nothing a safe switch removes; the A/B NOT RUN
Question (safe roadmap, "Steam's client uses ~45% of a core while the game plays"): what is it doing, and is it avoidable?
Run: one unmeasured blast run (`results/roadmap-2026-11-25/series-steam.sh`), `sample steam_osx 12` from 28 s after the
launch (playback), and the same sample 20 s after the game closed. `ps` showed 40.6% of a core at the end of the first.
Result (1 ms samples that are not in a wait call, by thread):
- Playing: 2,063 of 8,057 samples on a CPU in all (26% of one core while being sampled). 1,822 of them (88%) are one
  thread, `IPC:CSteamEngine`: `read` on its pipe, `clock_gettime` / `mach_continuous_time`, and a little
  `steamclient` code. Steam's main thread 1%, three short-lived worker threads under 1% each, everything else idle.
- Game closed: 141 of 8,483 samples (1.7% of a core), the same thread at 0.7%.
So the load is Steam's side of the Steam API pipe: the game calls into Steam every frame and that thread answers and
polls. It is not the Steam window, the overlay (not loaded in these runs), downloads or networking (Offline Mode).
Verdict: FACTS. Not avoidable from outside the game: the calls are the game's, the server thread is Steam's, and there
is no setting for either. The only switch is `-nosteam`, which is not a way to play (no account, and the game ignores
the user's video settings, 2026-11-20). The `NOSTEAM=1` A/B was NOT RUN: it could only say how much the pipe costs,
not remove it (about 30 min, and it needs a copy of `video.txt` in the install, unproven to be read).

## 2026-11-25 - Does the game rewrite its cache pair at quit? (2 diagnostic runs, run data) - STAYS UNEXPLAINED; not reproduced offline
Question (safe roadmap, "Unexplained": why the game rewrote its cache pair itself in one normal online session,
2026-11-20: blob 7,371,689 -> 7,376,355 bytes, index 149,614 -> 118,857).
Evidence so far: the library has a save path ("Flushing Pipeline Cache..." in the shutdown sequence, an asynchronous
flush helper, the main cache only); Demo Hero sessions with the capture hook grew the blob at their end (2026-11-21);
the installed blob still has the hash the app stored at the rebuild after every `+timedemoquit` run since, and today
the stock pair stayed identical over 10 runs (baseline entry).
Runs today (rebuilt pair, no hook): (1) a start with `+quit`, the engine's own shutdown right after start-up: pair
unchanged (blob and index the same hash), no "Flushing" line in the console log; (2) a scripted Demo Hero session to
quit from inside play: the script did not start (no hero shown) and the run ended at the harness timeout, so it
decided nothing.
What is left as the likely cause: the normal shutdown saves the main cache when it gained entries (menu and dashboard
scenes, new content of the 6987 update on that day); `+timedemoquit` and `+quit` at start either skip that path or
add nothing. Not shown.
What would decide it: one session by hand (open the game through Steam in Offline Mode, wait in the menu, a minute of
Demo Hero, Quit from the menu), with the pair hashed before and after and `cachetool info` on both; 5 min, the user at
the Mac.
Consequence if it happens: the blob's hash differs from `blob.sha`, and the app's next start puts the kept copy back
(2026-11-24, "Cache robustness"); what the game added is dropped, which costs nothing the rebuild had.
Verdict: STAYS UNEXPLAINED. Harmless for the app as built.

## 2026-11-25 - Why the GPU device id the game sees changed once (file and log read, MoltenVK source; no game run) - EXPLAINED: the id contains the macOS major.minor version
Question (safe roadmap, "Unexplained"): why did the device id change, and can it change again outside macOS updates?
Evidence:
- The two values: `video.txt.bak` (written by the game when it reset the settings, 2026-11-20 19:36) has
  `DeviceID 452985840` = 0x1B0003F0; `video.txt` since then has `453116912` = 0x1B0203F0. The one mismatch line in
  all run logs is `Device ID mismatch in pipeline cache blob (Got: 1b0003f0 Expected: 1b0203f0)` (2026-11-20, smoke
  run). All 1,152 `facts.txt` files since say `DeviceId 0x1B0203F0`; all run records say macOS 27.2.1.
- The bytes: 0x1B = 27, 0x02 = 2, 0x03F0 = 1008 = `MTLGPUFamilyApple8`. MoltenVK at the revision the game bundles
  (`fd418aa`, 1.2.5; upstream source, `MVKDevice.mm`) builds the device id of an Apple GPU as
  `(OS major << 24) + (OS minor << 16) + highest GPU family`, and uses the same word in the pipeline cache UUID. The
  blob header of the installed cache reads `FD418AA7 1B0203F0`, the same word.
- The Mac went from macOS 27.0.1 to 27.2.1 on 2026-11-11; the logs with the old id are from before that. The reset of
  `video.txt` came only on 2026-11-20 because the runs before it were `-nosteam` (no user settings read or written):
  it was the first start through Steam after the update.
Answer: the id changed because macOS went from 27.0 to 27.2. It changes at every macOS major or minor update, not at
a patch update (27.2 -> 27.2.1 keeps it), and otherwise only with another MoltenVK revision or another GPU family
(this MoltenVK knows no family above Apple8, so M2 to M4 chips share one id; an M1 is Apple7). A display, a resolution
or an environment variable does not enter it.
Consequence: after every macOS minor update the game resets the user's video settings once ("Graphics Device changed,
resetting video config") and ignores the old blob. The app's stamp (macOS build) already triggers the rebuild; the
settings reset is the game's and worth one line in the README's troubleshooting.
Verdict: EXPLAINED. The roadmap item can be closed.

## 2026-11-25 - Cache invalidation: what each change triggers and what nothing catches (code read, no game run) - FACTS; four gaps, none fixed here
Question (safe roadmap, shader system audit): verify cache invalidation across game, GPU, compiler, OS and MoltenVK
versions.
How the app decides (`readState`, `src/launcher/Core.swift`; first test that fires wins): (1) the stamp differs
(`macos=` build, `moltenvk=` library hash, `build=` game build, `export=` hash of the last export's manifest,
`conventions=` engine table hash, `quality=` shader quality from `video.txt`, `invoker=` rules version) -> rebuild;
(2) blob under 1 MB and no kept copy -> rebuild; (3) blob hash differs from `blob.sha` -> the kept copy is put back
(seconds), or a rebuild without one; (4) `cachetool check` exit 1 (header: vendor, device id, cache UUID = MoltenVK
revision + macOS major.minor + GPU family, entry above) -> rebuild; (5) Apple's Metal cache folder for Dota does not
exist -> rebuild. The checks run when the app runs: at its start (window or `--quiet`), so at every Play only in the
launch-option mode or when the user opens the app; a start with Steam's Play button and no launch option checks nothing.

| Change | Caught by | What the app does |
| --- | --- | --- |
| New game build | `build=` | rebuild |
| Game files changed, same build number | nothing at the check (`export=` is the last export's manifest; the check runs no export) | nothing until the next rebuild |
| MoltenVK library changed | `moltenvk=`, and the header check | rebuild |
| macOS major or minor update | `macos=`, and the header check (device id) | rebuild |
| macOS patch or build-only update | `macos=` only (the header is unchanged) | rebuild (on purpose: Apple's compiler may differ) |
| Metal compiler / GPU driver | no check of its own; ships with macOS, so `macos=` | rebuild |
| Other GPU family (M1 against M2 and later) | header check | rebuild |
| Same GPU family, same macOS build, data copied to another Mac | only the missing Metal folder | rebuild if the folder is missing |
| Apple's Metal cache folder deleted | folder test | rebuild |
| Apple's Metal cache partly gone (files removed or shrunk, folder left) | nothing | nothing |
| Game moved to a path of another length | nothing (the Metal library key has the path length, 2026-11-24) | nothing; the next start compiles for minutes and the spread entries are lost |
| Shader quality changed | `quality=` | rebuild |
| Resolution, FSR, render scale, other video settings | nothing | nothing (coverage: the "other video settings" entry) |
| App update: rules version or engine table | `invoker=`, `conventions=` | rebuild |
| App update: a helper changed without a rules version bump | nothing | nothing |
| Blob damaged or replaced (the game's own rewrite at quit included) | blob hash | kept copy put back |
| The game's `shaders.cache` index rewritten | not read | nothing (the game rewrites it itself) |

Gaps and the change each needs (not made here; app code):
1. Path length: add the length of the game executable's real path to `invokerStamp` (`Invoker.swift`), so a moved
   install rebuilds. Costs every existing install one rebuild at the update that adds it; cheaper is a prime-only
   path (`primeGameLibraries` already runs from a same-length copy), but the spread entries would still be missing.
2. Partly emptied Metal cache: save `metalLibraryBytes()` at install (`installRebuiltCache`) and treat a clear drop
   (below 90%) in `readState` as "Apple's Metal cache shrank" -> rebuild. The function cache needs its own size.
3. Game files changed without a build bump: a cheap `files=` field (path, size and modification time of the shader
   packages, the two `pak01_dir.vpk` and the map packages). Not seen to happen so far.
4. Helper changed without a version bump: put the app version (or a hash of `fozsynth`) into the stamp, or keep the
   rule "bump `invokerVersion` when the derived set changes" and say so in `MAINTAINING.md`.
Smaller: the rebuild reason does not say which stamp field changed (log the old and new stamp); a real macOS update
is still untested (it needs one).
Verdict: FACTS. The versions the roadmap names (game build, GPU family, OS, compiler through the OS, MoltenVK) are all
caught when the app runs. Not caught: a moved install, a partly emptied Metal cache, same-build file changes, and any
start that bypasses the app.

## 2026-11-25 - Texture streaming keys in `gameinfo.gi` (library and file read, no game run) - FACTS; no edit made, PARKED
Question (safe roadmap, coverage): which texture streaming keys does the engine read from `gameinfo.gi`, and is there
a reason to change one?
Facts (build 6988):
- `librendersystemvulkan` reads these `RenderSystem` keys that touch textures: `MinStreamingPoolSizeMB`,
  `MinStreamingPoolSizeMBTools`, `MaxPreloadTextureResolution`, `AllowPartialMipChainImmediateTexLoads`,
  `ReserveMemoryForNonTextureUseMB`, `VulkanStagingPMBSizeLimitMB` (and `...ToolsMB`). Dota's `game/dota/gameinfo.gi`
  sets none of them: its `RenderSystem` block holds only `"LowLatency" "1"`; `game/core/gameinfo.gi` has no
  streaming key either. The file is as shipped (sha256 `841d0765...`, the same as on 2026-11-20).
- The same library has console variables that need no file edit: `r_texture_stream_mip_bias` (also in the user's
  `video.txt`, value 0), `r_texture_stream_max_resolution`, `r_texture_stream_throttle_amount` / `_count` /
  `_count_over_budget`, `r_texture_streaming_timesliced`, `r_texture_streamout_unthrottle_ms`,
  `r_texture_stream_resolution_bias_*`, `r_texture_budget_dynamic` / `_threshold` / `_update_period`.
- What is known about the cost: streaming makes texture copies, whose driver kernels compile at first sight
  (2026-11-24, "First-sight frames left after the union"); compiling those kernels ahead gave no measurable gain in
  the game (2026-11-24, "blitwarm"), and the fight windows are CPU-bound warm (2026-11-25).
Verdict: FACTS, PARKED. There is no measured cost that a streaming key would remove, an edit of `gameinfo.gi` is a
change to a game file that Steam's file check reverts, and the keys' defaults and units are not known (no source).
If a streaming hypothesis appears, test it with the console variables on the command line first (no file edit;
3 runs x 2 variants on one window, about 6 min), a screenshot check included (mip bias changes the picture).

## 2026-11-25 - Power mode: what can be read and switched without root (no game run) - FACTS; the A/B NOT RUN (needs the user or root)
Question (safe roadmap, "Power mode"): High Power against Automatic and Low Power, and can `bench.sh` record it?
Facts:
- Reading needs no root: `pmset -g` prints `powermode` (0 Automatic, 1 Low Power, 2 High Power) and `lowpowermode`;
  `pmset -g custom` shows the value per power source (this Mac: battery 0, AC 2).
- `bench.sh` records it already: `run.txt` has `power=<source>, powermode <n>` for every run and `bench-json.py`
  carries it (`power.source`, `power.powermode`); `bench.sh` refuses to start in Low Power Mode. All 1,161 run
  records in `results/` say `AC Power, powermode 2`: every number in this log is High Power on AC.
- Switching needs root: `pmset -c powermode 2` (the value already set) answers "'pmset' must be run as root". The
  other way is System Settings > Battery, by hand. There is no per-process switch.
NOT RUN, and what it would take: 3 modes x 3 runs on one window, interleaved (9 runs, about 8 min of runs), with the
user switching the mode in System Settings before each run (or one `sudo pmset -c powermode <n>` per run); the
harness has to allow Low Power Mode for that series (one line in `bench.sh`). About 20 min with the user at the Mac.
Verdict: FACTS. Nothing to add to `bench.sh`; the comparison stays open and needs the person at the Mac.

## 2026-11-25 - A real-time run at the frame cap, `VK_GOOGLE_display_timing` and vsync in it - NOT RUN: no frame-time source without new harness code (about 2 h)
Question (safe roadmap, "Validation beyond the timedemo"): pacing in normal playback at the cap, with an on-screen or
logged frame-time source; within it display timing at a cap and vsync on / off.
Why not run: `bench.sh` only plays timedemos, and its frame times come from the timedemo's own CSV. Real-time
playback has no such file; the Metal HUD's log carries no usable per-frame times (2026-11-25, "CPU or GPU") and the
HUD is a variable itself. A sound series therefore needs new experiment code first, over the 30 min box of this pass:
- a present-time logger in the test-only hook (`experiments/misslog/misslog.cpp`: one timestamp per
  `vkQueuePresentKHR`, written at exit), about 30 lines plus a summary script that reuses `frames-summary.py`;
- a real-time scenario in `bench.sh` (`playdemo` and `demo_gototick` from an `+exec_async` cfg as the herodemo
  scenario does, quit after a fixed time), with a check that playback really runs at 1x;
- then, on one window at the user's cap: control, display timing switched as on 2026-11-25, vsync on
  (`+mat_vsync 1`; needs a screenshot check), 3 runs each, interleaved, about 90 s per run.
About 2 h in all, no user needed. The hook is test-only, so the result describes the stock game plus a logger.
What is known meanwhile: the fight windows are CPU-bound and run below the user's 144 Hz cap (83-93 FPS average), so a
cap does not bind there (2026-11-24, "Stock pacing knobs"); a cap can only matter in calm play, where pacing is not
the problem this project set out to fix.
Verdict: NOT RUN. Worth doing after 1.0.0 as its own experiment, mainly for vsync.

## 2026-11-25 - How much a Dota update changes of what the rebuild reads (Steam's depot records, 3 offline derivations, code read; no game run, no replay) - FACTS: in the one update on disk no shader file changed and at most 0.52% of the pipelines are new; design in `incremental-rebuild.md`, not built
Question: every change of the game's build number forces the whole rebuild (about 43 min). How much of the
rebuild's input really changes between two builds, and can the caches be extended instead of rebuilt?
Change (and how to revert): none in the app or the game. New document `docs/incremental-rebuild.md` (the design).
Scripts and outputs: `results/incremental-2026-11-25/` (git-ignored). Nothing was replayed and no cache was touched;
the derivations ran on copies at background priority while another session's benchmarks ran.
Scenario: build 6988 installed. History on disk: Steam keeps the previous record of each depot it updated
(`Steam/depotcache/*.manifest`: every file's SHA-1 and its chunk hashes), so the last update can be compared file by
file without the old files. The pair is 6987 -> 6988 (records made 3 h 22 min apart on 2026-11-20, a same-day
follow-up patch; the newer one's time matches `steam.inf`). No export, manifest or derived set of an older build
exists (Invoker started on 6988), and the engine table exists only for 6988. So: one pair, and upper bounds.
Result:
- Files, 6987 -> 6988 (`depotdiff.py`): 28 of 7,021 depot files changed (0.89 GB of 77 GB): `steam.inf`,
  `dota/pak01_dir.vpk`, 7 of the `pak01_NNN.vpk` archives, the maps `dota_autumn.vpk` and `dota_winter.vpk`,
  `libclient.dylib`, `libserver.dylib`, 13 text files and 2 others. **Unchanged: all six `shaders_vulkan_*.vpk` files (537 of 537
  shader files), `libMoltenVK.dylib`, `librendersystemvulkan.dylib`, `libscenesystem.dylib`, `libengine2.dylib`,
  `core/pak01*`.**
- Exported entries (`vpkdiff.py`: an entry counts as possibly changed when its bytes overlap a depot chunk whose
  hash the older record of that file does not have; data that only moved inside an archive counts too, so this is
  an upper bound): at most 3,049 of 153,608 (2.0%): 210 of 29,406 materials, 685 of 83,776 particle systems, 307 of
  18,738 models, 1,847 of the 21,151 map meshes (two maps almost whole, most likely moved data). Shader files 0.
- Derived pipelines (`exfilter.py`, `fozsynth derive` without a database, `delta.py`): the current export without
  those 3,049 entries stands in for the older build. Current set 1,740,977 graphics pipelines (the hash list equals
  the other session's derivation of the same day, so the derivation is deterministic); without the entries
  1,731,985. **At most 8,992 pipelines are new (0.52%), none gone, 0 of 12,904 shader modules new.** The new ones
  use 600 shader pairs that the older set already had with other state.
- A content-patch stand-in: the export without one hero (Kez: 75 materials, 385 particle systems, 42 models) gives
  1,739,145; adding the hero back is 1,832 new pipelines (0.105%) and 5 new modules of 12,904 (0.04%).
- Sibling groups among the new pipelines only (group keys rebuilt from the pipeline text, close to but not the
  derivation's own): largest v group 22 new members, b 11, f 3-4, m 2. A spread schedule over the new pipelines
  alone is then at most 22 + 9 + 3 + 1 = 35 passes instead of 199.
- Earlier entries: 6986 -> 6987 kept 4,528 of 4,537 captured modules and all 480 used ones (2026-11-20); the two
  content depots with `pak01_040...` and `pak01_080...` did not change at all in that update (their records on disk
  are still the 6986 ones). 6971 -> 6987 (17 days): 2,022 of 132,257 distinct modules new (1.5%), 9 new shader
  files. So a large patch changes shaders; small ones often do not.
- The cheap check already exists: the export's listing of the package directories (entry path and CRC32, no
  content read) took 347-576 ms in 20 logged runs of 153,608 entries (`launcher.log`), and its manifest is the
  fingerprint of every file the derivation reads. A changed build number with an unchanged manifest needs no
  rebuild; today it costs 43 min because the stamp also names the build.
- Pipeline identity already exists: `groups.tsv` holds each pipeline's hash, FNV-64 of the pipeline text in which
  shader modules are named by the SHA-256 of their SPIR-V (`invoker.cpp`, `derive`). It does not depend on the
  build number or on file order.
- MoltenVK's cache file can be extended (source read, 1.2.5 at `fd418aa`, `MVKPipeline.mm` / `MVKShaderModule.mm`):
  it is a header and a flat list of entries (shader module key = SPIR-V size and hash, conversion settings,
  compressed Metal source), one list per module in file order; a lookup takes the first entry whose settings match,
  a miss appends at the end, nothing is ever removed. So a replay into an existing file leaves every earlier entry,
  and its order, as it was: pipelines that matched before match the same entry after. That is what the ordered
  union did (2026-11-24, KEEP in the game; the `cachetool merge` variant was a little worse in blast because
  merging changed which entry some pipelines get). Fossilize's replay loads the file given with
  `--on-disk-pipeline-cache` and writes it back at exit, not atomically (`fossilize_replay.cpp`), so it must work on
  a copy as today. Entries of shader modules the game no longer has stay as dead bytes.
Not measured: any replay. The time of an incremental run, whether a spread schedule over the new pipelines alone
files the same Metal entries as the full one, and the true (not upper-bound) change of an update are open; the
design lists the offline tests. Derivation time at normal priority was not re-measured (117-160 s here at
background priority beside a benchmark; 23-25 s for the rules in the 2026-11-24 entry).
Verdict: FACTS. An incremental rebuild is worth building: estimate about 1 s when the files the rebuild reads are
unchanged, about 1 min when they changed but the pipeline list did not, about 5-8 min for an update like this one,
against 43 min. The estimate's replay part is reasoned from logged step times, not measured.

## 2026-11-25 - Background load during the series: what the run records show (444 run records, no new game run) - FACTS; Spotlight and Time Machine absent, Steam's client uses ~45% of a core while the game plays; A/B NOT RUN (no clean control inside the budget)
Question (roadmap, "background load (Spotlight, Time Machine, Steam overlay)"): what was running next to the game
in the existing series, and is any of it a controllable variable worth an A/B?
Evidence: every run folder has `context.log` (`bench.sh`: the frontmost app and the three busiest processes every
5 s). Over the 444 runs of 2026-11-24 and 2026-11-25, in the 2,730 samples with the game above 300% CPU (playback):
- Steam's client (`steam_osx`) is the second-busiest process in 86% of the samples, 50% of one core on average
  (max 102%); a `top` sample in this session's diagnostic run shows it by name at 43% (the game at 451%, the
  system 36-43% idle on 8 performance + 4 efficiency cores). With the game closed the same process uses 0.3%, so
  the load is Steam serving the game (its API calls), not Steam's window.
- WindowServer is third in 83% (18% average). coreaudiod appears in 13% (6%).
- Spotlight: `mdworker_shared` in 12 samples (0.4%), `mds_stores` in none during playback (it shows at game start
  in some runs). Time Machine: no destination is configured on this Mac; `backupd` never appears.
- Anything else is rare: MTLCompilerService 3.2% of samples (the first-sight series), sysmond 2.1% (Activity
  Monitor was open), every other process under 2%. One run had `fozsynth` next to it (a rebuild was running).
- Steam overlay: `bench.sh` starts the game binary itself, so Steam does not inject its overlay library (no
  overlay line in any run's log). The numbers in this log are therefore without the overlay; a start through
  Steam (the app's Play button) has it unless the user switched it off in Steam.
Verdict: FACTS. Spotlight and Time Machine were not a factor in any series and need no A/B on this Mac. The two
things that are real and constant are Steam's client (~45% of a core) and the overlay in everyday play; neither has
a clean switch inside the harness: without Steam the game ignores the user's video settings (2026-11-20), and the
overlay only exists in a start through Steam, which `bench.sh` does not do.
NOT RUN, and what it would take: (a) overlay on / off: a `bench.sh` mode that starts the timedemo through
`steam://rungameid/570` with the launch options set in Steam (still Offline Mode), then 2 variants x 3 runs on one
window, with the user switching the overlay in Steam's settings between cycles; about 45 min of harness work and
10 min of runs, user at the Mac. (b) Steam's 45%: one `sample steam_osx` during a run to see what it does (1 run,
5 min); an A/B needs `NOSTEAM=1` with the user's `video.txt` copied into the game's own cfg folder (a file in the
install, with backup), unproven that the game then reads it; about 30 min.

## 2026-11-25 - Video settings that can change CPU work per frame: portrait animation off, and every CPU-side quality setting on together (1 series, timid, 9 measured runs + 2 screenshot runs) - portrait off MIXED (average +2%, 0.1% low and worst frame slightly worse); the bundle costs 8% average and 7-11% in the lows; the full per-setting table NOT RUN (over budget)
Hypothesis (roadmap, "a per-setting cost table"): the fights are CPU-bound (entry of this date), so only settings
that add or remove CPU work per frame (draw calls, simulation) can move pacing. Which are those, is the user
already at the cheap end, and what is the upper bound of the rest?
Which settings (the keys of the user's `video.txt`): CPU-side by mechanism are shadows
(`cl_globallight_shadow_mode`, a second pass over the scene), effects quality (`cl_particle_fallback_base` /
`_multiplier`), ambient creatures, ambient cloth, grass (`r_grass_quality`), wind on trees, and the animated hero
portrait (`dota_portrait_animate`, a second small scene). GPU-side, and so without effect here (render scale entry
of this date): render scale, FSR, FXAA, bloom, depth of field, SSAO, normal maps, parallax, specular, water
quality, texture quality. The user already has every CPU-side one at its cheapest value except the portrait
(shadows 0, particle fallback 4, creatures, cloth and tree wind off, grass 0).
Change (and how to revert): cvars on the command line, for the run only: PORT0 = `+dota_portrait_animate 0`;
HICPU = `+cl_globallight_shadow_mode 2 +cl_particle_fallback_base 0 +dota_ambient_creatures 1 +dota_ambient_cloth 1
+r_grass_quality 2 +r_dota_allow_wind_on_trees 1` (six settings at once: an upper bound, not one variable; the game
also raised `shaderquality` to 1 by itself). The game stores them in `video.txt`; `bench.sh` put the user's file
back after every run (identical at the end). `results/leftovers-2026-11-25/series-set.sh`.
Scenario: build 6988, Steam in Offline Mode, the user's settings otherwise (render scale 0.803125, fps_max 240 and
r_low_latency 0 explicit), Invoker caches warm, the timid fight window only (the window with the tightest control
spread in both earlier series of the day, so 3 runs resolve the smallest difference), 3 cycles, order rotated. One
unmeasured screenshot run per variant first: PORT0 shows the still portrait, HICPU shows shadows and grass; both
draw correctly.
Result (warm; ab-compare against the interleaved control, JSON in `results/leftovers-2026-11-25/ab-set-*.json`;
HICPU with `--force`, several variables by design):

| Variant | avg FPS | 1% low | 0.1% low | worst frame ms | P99 ms |
| --- | --- | --- | --- | --- | --- |
| CTL | 93.6-94.1 | 47.8-49.2 | 36.5-37.4 | 26.7-27.4 | 16.3-16.7 |
| PORT0 | 95.2-96.1 (better, +2.1%) | 47.7-48.8 (no difference) | 34.5-35.1 (worse) | 28.5-29.0 (worse) | 16.0-17.1 (no difference) |
| HICPU | 85.7-86.2 (worse, -8.4%) | 45.2-45.6 (worse) | 32.5-33.4 (worse) | 30.0-30.8 (worse) | 18.3-18.6 (worse) |

- HICPU's first run (the screenshot run) had a 139 ms frame and a 1% low of 16 FPS: the installed cache is built
  for the user's settings (stamp `quality=0`), so shadows and shader quality 1 draw pipelines it does not hold;
  from the second run on Apple's cache had them. Anyone who raises these settings needs a rebuild.
Verdict: the user's settings are already the cheap end for the CPU; the whole CPU-side bundle is worth 8% average
and 7-11% in the lows, so no single setting in it can cost more than that. Portrait animation off is MIXED: a
real 2% in the average and the median, but the 0.1% low and the worst frame came out 1.5 ms worse in all three runs
(ranges apart, 3 runs, one window); not a pacing gain, no recommendation. Entries added to Apple's Metal cache by
the HICPU runs stay there (additive, harmless).
NOT RUN, over budget: the per-setting table. Smallest useful version: the six HICPU settings one at a time plus
PORT0 again on a second window (blast), 3 interleaved runs each with a shared control: 24 measured runs + 6
screenshot runs, about 25 min, no rebuild. It would only say how the 8% splits up.

## 2026-11-25 - MoltenVK fast math (`MVK_CONFIG_FAST_MATH_ENABLED`) - NOT RUN: over budget (needs its own rebuilt caches, 2 x 43 min); already on by default
Question (roadmap, untested environment variables): does the bundled MoltenVK read the variable, what is its
default, and is an A/B affordable?
Facts (bundled MoltenVK 1.2.5, x86_64 code read with `otool`): the library reads `MVK_CONFIG_FAST_MATH_ENABLED` as
an integer and uses 1 when it is not set. In 1.2.5 the values are 0 never, 1 always, 2 on demand (upstream's
documentation of that version, from memory, not re-read here), so fast math is already always on; the library sets it on Metal's compile options
(`setFastMathEnabled:`) for every shader library. The only untested values turn it off (0) or off for some
shaders (2): slower or equal GPU arithmetic, and the fights are CPU-bound (entry of this date).
Why not run: the setting is part of how every MSL shader is compiled, so Apple's Metal cache entries built with
it on do not serve a run with it off (as with argument buffers, entry of this date: own rebuilt caches for a fair
comparison). That is one rebuild to test and one to restore, 43 min each, plus 6 runs.
Verdict: NOT RUN. No mechanism by which values 0 or 2 could steady a CPU-bound fight; the default is the fast one.
Not verified: that the cache identity really changes (inferred from the compile option, not tested).

## 2026-11-25 - Launch options `-high`, `-prewarm`, `+map_enable_background_maps 0` (library read + 1 diagnostic run) - NO EFFECT: `-high` is refused by macOS; the other two do not exist in build 6988
Question (roadmap, launch options listed in the README as untested): what do they do in this build?
Method: the engine does not keep its switches as text; it compares a 32-bit hash of the switch name
(MurmurHash2 of the lower-case name with its dash, seed 0x31415926; checked on three switches whose names appear
in help texts, `-vulkan_track_pipeline_compile_times`, `-disable_async_shaders`,
`-vulkan_disable_steam_shader_cache`). A switch exists if its hash is a constant in one of the game's libraries.
- `-high`: exists (`libengine2`, next to `-low`). It calls `ThreadSetProcessPriority(3)` in `libtier0`, which on
  macOS is `setpriority(PRIO_PROCESS, pid, -10)` (table 15, 8, 0, -10, -20). macOS refuses a negative value to a
  process that is not root (`Permission denied`, tried from a shell). In the diagnostic run with `-high` the game's
  nice value stayed 0 (`ps` at 5, 25 and 38 s). No effect, so no A/B.
- `-prewarm`: neither its hash nor its text is in any library of the game: the switch does not exist. What
  exists is `-prewarm_panorama` (`libclient`), which `bench.sh` has passed in every run of this log. No timing run.
- `map_enable_background_maps`: the name is in no library (convar names are stored as text): no such cvar. The
  diagnostic run with `+map_enable_background_maps 0` ran normally; the console log does not report unknown
  command-line commands either way.
Change (and how to revert): none; one unmeasured run (`results/leftovers-2026-11-25/stage1.sh`).
Verdict: NO EFFECT, all three; remove them from the README's "untested" list as not applicable on macOS.

## 2026-11-25 - `VK_GOOGLE_display_timing`, prefill values 2 and 3, and scheduling tiers set from outside (1 series, timid, 15 measured runs + 3 screenshot runs) - NO EFFECT, all four
Three leftover roadmap items in one interleaved series with a shared control.
Display timing, facts: the bundled MoltenVK offers `VK_GOOGLE_display_timing` (in its list of 99 supported
extensions in every run's log). The game asks for it only when started with `-vulkan_enable_google_display_timing`
(a hashed switch in `librendersystemvulkan`, name found by hashing candidates; method in the entry above). With
the switch the device has 13 extensions instead of 12 and the console prints "Using VK_GOOGLE_display_timing for
frame pacing."; without it neither.
Prefill, facts: the library reads `MVK_CONFIG_PREFILL_METAL_COMMAND_BUFFERS` as an integer, default 0; 1.2.5
defines 0 none, 1 deferred encoding, 2 immediate encoding, 3 immediate without autorelease (upstream's
documentation of that version, from memory, not re-read here). Value 1 is the black screen of 2026-11-20. Not verified in the binary that 2 and 3 take different paths.
Scheduling, facts (roadmap, "P-core scheduling of the main and render threads"): macOS has no public way to pin a
thread to a core on Apple Silicon, and nothing outside a process can raise its threads' QoS. What exists:
`taskpolicy` can lower a process (`-b`, `-c utility|background`) or set its throughput and latency tiers
(`-t`, `-l`; 0 is the highest), also on a running process of the same user (`-p <pid>`, exit 0, no root). Started
through `taskpolicy` the game would lose `DYLD_LIBRARY_PATH` (a protected binary drops it), so the tiers were set
on the running game right after start. The game's libraries import no QoS call; SDL sets thread priorities with
`pthread_setschedparam`. Game Mode is on in fullscreen (entry of this date) and is Apple's own lever for this;
whether it already gives tier 0 cannot be read without root. `-high` does nothing (entry above).
Change (and how to revert): for the run only. GDT = `-vulkan_enable_google_display_timing`; PF2 / PF3 =
`MVK_CONFIG_PREFILL_METAL_COMMAND_BUFFERS=2` / `3`; TP = `taskpolicy -t 0 -l 0 -p <game pid>` within a second of
the start (exit 0 in all three runs). `results/leftovers-2026-11-25/series-lo.sh`.
Scenario: build 6988, Steam in Offline Mode, the user's settings (render scale 0.803125, fps_max 240 and
r_low_latency 0 explicit), Invoker caches warm (one warm-up first), the timid fight window only (tightest control
spread of the three in both earlier series of the day; one window to fit the clean-up budget), 5 variants rotated
per cycle, 3 cycles. Screenshot runs first (blast, 30 / 38 / 44 s in) for PF2, PF3 and GDT: all three draw the
scene and the HUD normally.
Result (warm; ab-compare against the interleaved control, JSON in `results/leftovers-2026-11-25/ab-lo-*.json`):

| Variant | avg FPS | 1% low | 0.1% low | worst frame ms | P99 ms | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| CTL | 93.6-93.9 | 48.5-49.9 | 36.3-38.3 | 26.1-27.6 | 16.3-17.0 | |
| GDT | 93.4-94.1 | 48.8-49.3 | 37.2-38.4 | 26.1-26.9 | 16.1-16.5 | no measurable difference |
| TP | 93.6-93.9 | 48.3-49.7 | 36.3-37.8 | 26.5-27.5 | 16.3-17.1 | no measurable difference |
| PF2 | 93.5-94.3 | 48.2-49.0 | 37.2-38.1 | 26.2-26.9 | 16.2-16.6 | no measurable difference |
| PF3 | 92.9-94.2 | 44.5-49.8 | 35.5-38.6 | 25.9-28.2 | 16.2-18.3 | no measurable difference (one slower run) |

Verdict: NO EFFECT, all four, in a timedemo. Display timing is a pacing feature for presentation at the display's
rate; a timedemo renders as fast as it can, so this says it costs nothing, not that it could not help real-time
play at a cap (not measured: needs the real-time run of "Validation beyond the timedemo"). Prefill 2 and 3 render
correctly and change nothing measurable; no reason to set them. The scheduling tiers change nothing; with `-high`
refused and no public affinity, there is no outside scheduling control left to test.

## 2026-11-25 - `vulkan_pipeline_cache_max_size_mb`: the limit is 4096 MB (library read, no game run) - FACTS; the 355 MB cache is not at risk
Question (roadmap): the game deletes a pipeline cache over a size limit; is ours (355 MB) near it?
Facts (`librendersystemvulkan`, build 6988, x86_64 code read with `otool`): the convar's default is 0x1000 = 4096
(MB; flag 0x80000, help "Max pipeline cache size"). The check is in the code that writes the cache to disk: it
compares the size MoltenVK reports for the cache data with the convar shifted left by 20 bits and, if larger, logs
"Shader cache size %s exceeds limit %s, deleting cache files to reset." No run of this log contains that line.
Verdict: FACTS. 355 MB is 9% of the limit; nothing to do. A user who set the convar below the cache size would
lose the cache at the next write; the app does not set it.

## 2026-11-25 - The game's own compile logging as a hook-free miss list (library read + 1 diagnostic run) - FACTS: all three exist; `vulkan_pipeline_compile_spew 1` logs every frame that created pipelines, with count and time, no names
Question (roadmap, "Coverage"): do `-vulkan_track_pipeline_compile_times`, `r_vulkan_print_pipeline_compile_times`
and `vulkan_pipeline_compile_spew` exist in the macOS build, what do they print and where, and can the output
replace the test-only miss logger (`experiments/misslog/`)?
Facts (`librendersystemvulkan`, build 6988): the switch exists (hashed, see the launch options entry) and sets a
tracking flag; the command prints a table "Shader | Time(ms)" with one line per shader name ("%-160s | %8.2fms",
optional number argument) or, without the switch, a note to run with it and clear the shader cache; the convar is a
boolean, default off. All output goes to the console (`console.log` with `-condebug`).
One diagnostic run (blast, warm caches, `-vulkan_track_pipeline_compile_times +vulkan_pipeline_compile_spew 1
+r_vulkan_print_pipeline_compile_times`; `results/leftovers-2026-11-25/stage1.sh`):
- The spew works. One line per frame in which pipelines were created:
  `[RenderSystem] Total PSOs: 264 (Per-Stage Libraries: 0) This frame [Pre-Warmed: 0, Draw-Time: 42, Per-Stage: 0,
  Linked Libraries: 0] (Total time this frame: 31.96 ms Driver time this frame: 31.79 ms)`.
  The warm run has 167 such frames, 673 draw-time pipelines, 287 ms in total (284 ms of it in the driver, that is
  MoltenVK). The worst are at load (32, 26 and 15 ms within one second); during playback 58 frames, 128 pipelines,
  56 ms, worst 3.3 ms. Lines carry the time of day to the second, not the frame number.
- The print command, given on the command line, ran at start and printed the table's header only (nothing compiled
  yet). To list names it has to be typed into the console after the scene; a `+timedemoquit` run cannot do that.
  Not tested.
- The run's frame times were ordinary (1% low 45.4 FPS, worst frame 28.8 ms): the logging itself is cheap.
Verdict: FACTS. The spew is a usable hook-free measure of draw-time pipeline cost per frame (how many, how long),
good for checking a cache in a real session without a hook; it does not name pipelines or their state, so it cannot
replace the miss logger for finding what Invoker's set lacks. A list by shader name needs the print command typed
at the end of a manual session (about 10 min with the user at the Mac, cold spot included); not run.

## 2026-11-25 - Long session: memory, thermal and pacing drift over ~38 min of back-to-back load, sampled by the launcher (1 series: 12 sampler runs, 6 drift runs, 2 whole-replay runs) - NO DRIFT; footprint grows ~1.1 GB per process, no pressure, no swap, thermal nominal
Hypothesis (safe roadmap, "extended gameplay" and "telemetry overhead"): over a long session the game's memory
footprint, the system's memory pressure, swap or heat could build up and degrade frame pacing late in a session.
The launcher's sampler (`Dota2Launcher --system-json <pid>`, `SystemInfo.swift`: memory pressure, compressed
memory, swap, thermal state, power, the process's footprint) is the tool; first check that it does not disturb
frame times.
Change (and how to revert): none persistent; `results/safe-2026-11-25/series-long.sh` runs the sampler as a
separate process next to the game.
Scenario: build 6988, Steam in Offline Mode, the user's settings (render scale 0.803125, fps_max 240 and
r_low_latency 0 explicit), Invoker caches warm, on AC power, low power mode off, back to back from 15:48 to 16:27
local time with no idle gap: (a) sampler overhead, CTL against SAMP (a sample every 2 s, 15x the long-run rate) on
blast and timid, 3 cycles, alternated; (b) 3 PRE runs (blast fight window); (c) the whole timid replay, then the
whole blast replay, each one game process from the first tick to the end, sampled every 30 s; (d) 3 POST runs
(blast). The timedemo plays a whole replay in 12.6 (timid) and 10.4 min (blast), not the ~27 min estimated from the
tick count, so the session is ~38 min of load in 20 processes; the longest single process is 12.6 min.
Result (warm; ab-compare, JSON in `results/safe-2026-11-25/ab-samp-*.json` and `ab-drift-blast.json`):
- Sampler overhead: no measurable difference in blast or timid (lows, worst frame, P99, hitches; timid's average
  0.7% lower, gap within spread). One CTL run (blast, the first of the series) played unusually fast (96.6 FPS
  average, median 10.1 ms against 11.9-12.0 in every other blast run): the unexplained fast-phase effect noted on
  2026-11-24; it is in the control, not the sampler.
- Drift, PRE against POST (same window, after ~30 min of load): no measurable difference (average 83.1-83.9 ->
  83.3-83.7 FPS, P99 18.6-19.2 -> 18.6-18.9 ms).
- System during the long runs (samples every 30 s): memory pressure normal throughout, swap 0 MB before, during and
  after, compressed memory steady at 5.6-6.0 GB (system-wide), thermal state nominal in every sample (also before and
  after the session; `pmset -g therm` recorded no warning level), power AC.
- Game process footprint: timid 6.41 GB at the first sample -> 7.56 GB at the last before shutdown (+1.15 GB in 12.5
  min, steady); blast 5.86 -> 7.02 GB, flat at 7.02 GB for its last 2 min. Replay content grows too (later game, more
  units and effects), and blast levels off, so this reads as the working set of the match, not a leak; a single
  process longer than 13 min was not measured (the replays are not longer as a timedemo).
- Pacing inside each long run (whole-replay frame times; first ~10 min against the last part, which overlap, and
  in 2-min slices): the first 2 min hold the start-up hitches (worst frames 349-377 ms, the replay's early game at
  ~160 FPS); after that the 1% low stays 47-58 FPS (timid) and 55-65 (blast) with no trend, and frames over 33 ms
  are 0-2 per 2-min slice. Average FPS falls in timid's late game (97 -> 80 FPS) along with heavier content
  (median 10.0 -> 12.1 ms); blast does not fall (99.8 -> 103.8). Different content per slice, so this is not a
  controlled drift measure; PRE/POST is.

Verdict: NO DRIFT in a ~38 min session on this Mac: no memory pressure, no swap, no thermal change, no pacing change
in the same window after the session. The sampler is safe to run during play at one sample per 2 s or slower.
Not measured: power draw (`powermetrics` needs root) and a single game process past 13 min.

## 2026-11-25 - Game Mode, and exclusive fullscreen vs a borderless window at 1920x1080 (1 series, 18 measured runs + 2 HUD runs) - KEEP fullscreen (borderless no better; wallachia worse); Game Mode cannot be toggled apart from it
Hypothesis (safe roadmap): Game Mode (CPU/GPU priority for the frontmost fullscreen game) and the presentation
path could change pacing in the CPU-bound fights. Two questions: can Game Mode be set or observed without
private APIs, and does fullscreen beat a borderless window of the same size?
Game Mode, what can be controlled (macOS 27.2): the system's game policy agent knows `dota2.app` (its preferences
hold only a cache of game metadata and the list of installed games; no per-game switch), there is no command-line
tool, and its log shows nothing per launch at debug level. The only switch is the Game Mode item in the menu bar,
which appears only while a game is fullscreen and frontmost; flipping it from a script would mean driving the UI
during a run, so it cannot be interleaved run by run reliably. Observable: the Metal HUD (`MTL_HUD_ENABLED=1`)
shows "Game Mode On/Off" and the presentation path. Result of the HUD runs (blast, 38 s): fullscreen = Game Mode
**On**, **Direct**; borderless window = Game Mode **Off**, **Composited**. So Game Mode follows the window mode: the
comparison below is fullscreen + Game Mode + direct presentation against a composited window without Game Mode;
the parts cannot be separated with public means. (Fullscreen also switches the display mode to 1920x1080; the
borderless window draws 1920x1080 on the 2560x1440 desktop.)
Change (and how to revert): BW = `"setting.fullscreen" "0"` in the user's `video.txt` (`nowindowborder` is already
1); `results/safe-2026-11-25/series-win.sh` wrote it before each BW run and put the user's own file back after
every run, checked byte for byte (and once more at the end: identical).
Scenario: build 6988, Steam in Offline Mode, the user's settings otherwise (render scale 0.803125, fps_max 240 and
r_low_latency 0 explicit), Invoker caches warm (one warm-up per mode and window), blast, timid and wallachia, 3
cycles, order alternated.
Result (warm; ab-compare FS vs BW, `--force` because the video settings differ by design, JSON in
`results/safe-2026-11-25/ab-win-*.json`):

| Window | Lows, worst frame, P99, hitches | Average FPS FS -> BW |
| --- | --- | --- |
| blast | no measurable difference (BW's lows looked steadier: 1% low 36.5-42.5 -> 44.5-44.9, gap within spread) | 83.0-83.5 -> 82.7-83.2 |
| timid | no measurable difference | 93.1-93.9 -> 91.5-92.3 (median frame worse, +1.9%) |
| wallachia | worse: 0.1% low 33.9-35.3 -> 27.6-30.3, worst frame 28-30 -> 33-36 ms | 92.4-92.6 -> 91.0-91.4 (worse) |

Verdict: KEEP fullscreen (the user's setting). The borderless window is not steadier anywhere measurable and is
worse in wallachia and 1.5-2% slower on average. Game Mode on its own: not measurable without a UI-driven toggle;
in this pairing it comes with fullscreen anyway.

## 2026-11-25 - MoltenVK argument buffers (`MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS=1`) with their own rebuilt caches, warm (1 series, 18 measured runs + 2 diagnostic runs; 2 rebuilds) - REJECTED (much worse: 1% low ~47 -> ~15 FPS)
Hypothesis: the fight windows are CPU-bound (CPU-or-GPU entry below); Metal argument buffers bind descriptor sets
as one buffer instead of per-resource calls, so they could cut MoltenVK's encoding work per draw. The variable
changes the MSL that SPIRV-Cross writes, so neither cache layer of the user's install fits it: the variant needs
caches rebuilt with the variable set, compared against the user's own caches.
Change (and how to revert): `results/safe-2026-11-25/ab-prep.sh` cloned the app's `caches/` to
`abstate/app-caches-O`, renamed the game's `shadercache/vulkan` and Apple's Metal folder to `*.O` (state O) and
rebuilt both with the variable set (state AB). `ab-states.sh` (`use_state O|AB`) swapped the two pairs of folders
by renaming before every run. Way back (done after the series): `use_state O`, delete `vulkan.AB` and the Metal
folder's `.AB`, put `abstate/app-caches-O` back as the app's `caches/`. Checked afterwards: blob sha256 and size
as before the effort, the app's `caches/` identical to the clone (the AB rebuild had created `caches/original/` from
the diagnostic runs' 36 KB blob; removed with the rest).
Rebuild: the app's rebuild (Invoker v4c, 199 spread passes) with the variable set replays every pipeline (1741375
compiled, 0 failed) but **4 shader libraries fail to compile to Metal** (0 without the variable, same export). The
app refuses to install a rebuild with failed libraries ("caches left as they were", 16 min). For the test only, a
throwaway copy of the app in the scratch folder skipped that check (no tracked source changed; deleted after);
it rebuilt and installed in 62 min: blob 623 MB (user's 355 MB), Metal folder 937 MB (user's ~830 MB).
Diagnostic runs before the rebuild (state AB with no blob; not comparable): drawn normally, no MoltenVK errors,
1% low ~12 FPS.
Scenario: build 6988, Steam in Offline Mode, the user's settings (render scale 0.803125, fps_max 240 and
r_low_latency 0 explicit), one screenshot run per variant (blast, 30/38/44 s), one warm-up per state and window,
then blast, timid and wallachia in 3 cycles, order alternated (`series-ab.sh`). Both render the same picture; no
`[mvk-error]` lines in either.
Result (warm; ab-compare CTL vs MAB1; it refused because MAB1's pipeline cache (`shadercache-before`) differed
between its own runs (the game kept writing to the AB blob every run), numbers with `--force`, JSON in
`results/safe-2026-11-25/ab-mab-*.json`):

| Window | 1% low CTL -> MAB1 | 0.1% low | worst frame ms | hitches | avg FPS |
| --- | --- | --- | --- | --- | --- |
| blast | 41.3-46.0 -> 17.1-17.8 | 30.6-36.9 -> 6.9-7.9 | 27-33 -> 126-146 | 2-4 -> 22-23 | 82.1-83.8 -> 77.9-78.4 |
| timid | 47.0-47.6 -> 12.9-14.8 | 36.8-37.3 -> 6.7-7.5 | 27 -> 133-149 | 5-6 -> 27-28 | 92.8-93.3 -> 85.9-86.5 |
| wallachia | 46.1-47.6 -> 18.5-19.3 | 29.2-36.5 -> 10.2-11.3 | 27-34 -> 88-98 | 4 -> 20-22 | 92.3-92.5 -> 86.0-86.9 |

Median frame time is unchanged (no measurable difference in all three windows); the loss is hitches. Their count is
the same in every run of a window, and the blob kept changing, so the same pipelines miss in every new process:
with argument buffers on, the cache the game writes does not cover what it later needs (the 4 failed libraries
are one candidate; not traced further).
Verdict: REJECTED. Argument buffers on are much worse in every fight window, and the app's rebuild cannot even
produce a complete cache with them. Not worth a deeper look while the stock path has no such hitches.

## 2026-11-25 - MoltenVK settings, warm: command pooling, active command buffers 16 / 256, MTLEvent semaphores (1 series, 45 measured runs + 1 diagnostic run) - REJECTED (pooling off worse; the others no measurable difference)
Hypothesis: the fight windows are CPU-bound (entry below), so MoltenVK settings that change its CPU work per frame
could steady them: command pooling, the limit of Metal command buffers in flight, and how Vulkan semaphores map to
Metal. Under Rosetta MoltenVK's default semaphore style ("Metal events where safe") falls back to the single-queue
style (MoltenVK 1.2.5, `MVKDevice.mm` line 3212: `isRosetta2` is true for an x86_64 build on an Apple GPU), so style
2 (always MTLEvent) changes what the game gets.
What the bundled library reads (MoltenVK 1.2.5 per its own log; source of tag v1.2.5, `MVKEnvironment.h/.cpp`,
`mvk_config.h`; all four names are in the library's strings):

| Variable | Default | Values | Tested |
| --- | --- | --- | --- |
| `MVK_CONFIG_USE_COMMAND_POOLING` | 1 | 0 / 1 | 0 |
| `MVK_CONFIG_MAX_ACTIVE_METAL_COMMAND_BUFFERS_PER_QUEUE` | 64 | count | 16, 256 |
| `MVK_CONFIG_VK_SEMAPHORE_SUPPORT_STYLE` | 1 (events where safe; single queue under Rosetta) | 0 single queue, 1, 2 MTLEvent, 3 CPU callbacks | 2 |
| `MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS` | 0 never | 0, 1 always, 2 with descriptor indexing | 1 (entry above) |

The game does not override them: one diagnostic run with the capture hook (`fozcapture`, logs the bytes the game
passes to `vkSetMoltenVKConfigurationMVK`) and the three variables set showed 16, style 2 and pooling 0 in the
struct the game sets (offsets 16, 92, 120 of the 160-byte struct); the game changes only the fields named on
2026-11-20. Every SEM2 run logged "Vulkan semaphores using MTLEvent" (the control: "Metal implicit guarantees
within a single queue"). Style 0 equals the default here and style 3 is documented as the slowest; not run.
Change (and how to revert): one variable per variant, for the run only (`results/safe-2026-11-25/series-mvk.sh`).
Nothing persistent.
Scenario: build 6988, Steam in Offline Mode, the user's settings (render scale 0.803125, fps_max 240 and
r_low_latency 0 explicit), Invoker caches warm (one warm-up per window first), blast, timid and wallachia, 5
variants rotated per cycle, 3 cycles. One unmeasured screenshot run per variant (blast, 38 s in): all render
normally.
Result (warm; ab-compare against the interleaved control, JSON in `results/safe-2026-11-25/ab-mvk-*.json`):

| Variant | blast | timid | wallachia | swap-delta jitter ms (blast / timid / wallachia), CTL 0.95-1.01 / 0.89-0.90 / 0.71-0.79 |
| --- | --- | --- | --- | --- |
| POOL0 | avg FPS worse (83.1-83.5 -> 81.0-81.6), p99 18.7 -> 19.2-20.7 | avg FPS worse (93.0-93.9 -> 90.5-90.7), 1% low 47.3-48.5 -> 46.1-46.7 | avg FPS worse (92.2-92.5 -> 90.2-90.4) | 1.04-1.17 / 0.98-1.03 / 0.82-0.86 |
| CB16 | no measurable difference (one run with a 54 ms frame) | no measurable difference | no measurable difference | 0.91-1.03 / 0.87-0.92 / 0.72-0.74 |
| CB256 | no measurable difference (1% low 39.0-41.6 against 42.3-45.3, gap within spread) | no measurable difference | no measurable difference | 0.97-1.00 / 0.86-0.96 / 0.71-0.73 |
| SEM2 | no measurable difference | no measurable difference | no measurable difference | 0.91-0.94 / 0.84-0.87 / 0.70-0.73 |

Verdict: REJECTED, all four. Command pooling off costs 2-3% average FPS and raises jitter in every window (the
default, pooling on, is right). The in-flight limit is never the constraint (16 and 256 equal 64), and MTLEvent
semaphores neither help nor hurt. `MVK_CONFIG_SYNCHRONOUS_QUEUE_SUBMITS` stays untested: the game sets it itself.

## 2026-11-25 - CPU or GPU: render scale 0.5 / 0.8 / 1.0 in the three fight windows (1 series, 27 measured runs + 6 HUD runs) - CPU-BOUND in every window
Hypothesis (safe roadmap, "coarse CPU/GPU bottleneck classification"): if a fight window is GPU-bound, its frame
times follow the number of pixels rendered; if they do not move when the pixels change 4x, the CPU side (game,
Rosetta, MoltenVK's translation and encoding) sets the frame time. Chosen as the cheapest sound method: it needs
only the existing harness and stock settings, and the HUD cannot be used for pacing (it is a variable itself).
Change (and how to revert): `+mat_viewportscale 0.5` / `0.803125` (the user's value) / `1.0` on the command line,
one per run. The game stores it in `video.txt`; `bench.sh` put the user's file back after every run (it reported
the change each time). Output stays 1920x1080 with FSR; the internal render resolution has 0.25 / 0.64 / 1.0 of
the full pixels. `results/safe-2026-11-25/series-res.sh`.
Scenario: build 6988, Steam in Offline Mode, the user's settings otherwise (fps_max 240 and r_low_latency 0
explicit in every run), Invoker caches installed and warm (one warm-up run per window first), blast, timid and
wallachia, 3 cycles with the variant order rotated. Before this series a macOS prompt "Allow Python to find
devices on local networks" (from the network check in `bench.sh`) was covering the game; the user dismissed it
and the runs made while it showed were discarded. It may have been on screen in earlier series of the day too.
Result (warm; ab-compare against S80, JSON in `results/safe-2026-11-25/ab-res-*.json`):

| Window | S50 vs S80 | S100 vs S80 | avg ms per frame (swap) S50 / S80 / S100 | Class |
| --- | --- | --- | --- | --- |
| blast | no measurable difference | no measurable difference | 11.86-11.96 / 11.97-11.98 / 11.92-12.02 | CPU-bound |
| timid | no measurable difference | no measurable difference | 10.55-10.62 / 10.68-10.80 / 10.68-10.73 | CPU-bound |
| wallachia | no measurable difference | no measurable difference | 10.67-10.73 / 10.78-10.82 / 10.81-10.87 | CPU-bound |

- Four times the pixels (S50 to S100) moves the mean frame by 0.1 ms (1%); 1% lows, worst frame, P99 and the
  frames over 25 ms stay within the run-to-run spread in every window. The setting did act: the stored value
  changed, the S50 screenshot is visibly softer, and S50 is a little faster (p50 and avg in separate ranges in
  timid and wallachia, within spread).
- Cross-check with Apple's Metal Performance HUD (`MTL_HUD_ENABLED=1 MTL_HUD_LOG_ENABLED=1`, one diagnostic run
  per window at S80 and S50, `series-hud.sh`): the per-second log lines reach the unified log with their values
  redacted (`metal-HUD: <frame>,<n>,<n><private>`), so the log cannot be read without changing the system's log
  privacy; Apple's documented performance report (`MTL_HUD_REPORT_URL`) is started from the HUD's menu only.
  Read from screenshots of the overlay instead (one moment each, HUD on): GPU time 5.6-8.8 ms against a frame
  interval of 9.3-15.2 ms, the GPU busy 45-60% of each frame, and GPU time about the same at S50 and S80. The
  overlay also shows "Game Mode On" and "Direct" (direct-to-display presentation) for the fullscreen game.
  The HUD runs themselves had worse lows (first run 0.1% low 12.5 FPS; the HUD compiles its own shaders): no
  pacing numbers from them.
Verdict: CPU-BOUND in all three fight windows at the user's settings. The heavy fight frames come from the CPU
side (game simulation and render thread under Rosetta, MoltenVK's command encoding), not from GPU load.
Consequences: render scale, FSR and other GPU-side settings cannot steady these fights (they can be raised for
image quality at no measurable cost); of the remaining safe items only those that cut CPU work per frame can
help: MoltenVK's encoding and synchronisation settings (next entries), Game Mode / scheduling, and nothing that
only reduces GPU work. This corrects the guess of 2026-11-24 ("GPU or render-thread load"): it is the CPU side.

## 2026-11-25 - Spread schedule: v passes first, then b, f and m2 only (2 offline tests, test Metal cache; 1 app rebuild) - KEEP, 199 passes instead of 278
Hypothesis (Fable 5.2 plan, item 2): the v grouping (same shaders, topology and attachment count) contains every m,
f and b group, so the v passes alone should file every entry the full schedule files.
Scenario: Invoker v4c database (`--derive`), build 6988; helper copy with the game's path lengths and the test bundle
id `local.spreadtest` (the game's cache untouched); from one snapshot after the normal replay (71,145 entries), each
schedule one process at a time; compared entry for entry (the hash of every `functions.list` / `libraries.list`
entry), not counts. Scripts: `results/spread-2026-11-25/spreadtest3.sh`, `spreadtest4.sh`.
Result:
- Full schedule (m 2-81, f 1-3, b 1-9, v 1-186; 278 passes): 82,141 entries, 2,004 s. v passes alone (186): 82,078
  entries, 1,158 s; 63 `functions.list` entries missing, none extra. So the hypothesis is wrong as stated: some
  siblings sit in different v groups (other topology or attachment count) yet share a Metal function variant.
- Which passes file the 63 (v passes first, then every other pass in turn, entries after each): b2 1, b3 1, b5 1, b6 2,
  f2 30, f3 27, m2 1; m 3-81 (79 passes) file nothing. After m2 the set equals the full schedule's, entry for entry,
  with no function2 / libraries2 files.
Change (and how to revert): `spreadPasses` in `src/launcher/Invoker.swift` runs v 1..., b 1-9, f 1-3, m 2 in that
order (199 passes for this build); the resume step is called `spreads` now, so a count from the old schedule is not
reused. `invokerVersion` unchanged: the Metal cache is the same. Revert: the order `m 2..., f 1-3, b 1-9, v 1...`
and the step name `spread`.
- App rebuild with the new schedule from an empty Metal cache (`build-inv4d.sh`): 2,591 s (43 min; spread 1,630 s, 199
  passes) instead of 3,078 s (51 min; spread 2,117 s, 278 passes; v4c entry below). Its Metal cache has the same
  82,141 entries as `invoker4c-snap`, none different; blob 355 MB as before. Saved in `invoker4d-snap` (now live).
  Steps (launcher.log): export 0.5 s (153,608 entries unchanged), derivation 82 s (1,741,379 pipelines written from
  12,904 shader modules; 1,741,378 compiled), replay 872 s, spread 1,630 s, install and prime 6 s.
Risk: after a Dota update the m 3... passes could matter again; only checking a new build's set the same way would
show it (about 50 min offline).
Verdict: KEEP (same Metal cache on this build, shorter rebuild). No game run: the caches are the same entries.

## 2026-11-25 - Invoker v4c: ice_surface_dota, ui_twotexture and grasstile_preview covered (offline scoring + 1 confirmation run) - KEEP, the app's rebuild
Hypothesis (planned with a Fable 5.2 review of the v4b data): `fresh`'s 90-144 ms first-sight frame at tick 60920
is the `ice_surface_dota` pipeline (82 ms in the v4 diagnostic, with the compute pipeline v4b already covers), and
the three families with no pair have rule gaps, not missing engine facts alone.
Findings (offline, checked one by one, nothing assumed):
- `ice_surface_dota`: no `out` row, and its vertex shader reads mesh inputs, so `vis()` took the model files' layouts
  (location 1 as RGBA8_UINT, format 41) and never the learned `eng` row; the game draws it from an engine buffer with
  R32_UINT (98) there. With the `fresh` captures' rows and the old rule the exact key was still missing (3 candidate
  pipelines, all with format 41).
- `ui_twotexture`: no `out` and no `eng` row; the fallback packing guessed stride 32, the game uses 24.
- `grasstile_preview`: rows existed; `other_pairs` requires shared dynamic settings to agree, but the game pairs vs
  `D_BAKE_GRASS=1` with ps `D_BAKE_GRASS=2` (the vs file has no 2). 34-47 ms in every diagnostic, before the window.
Change (and how to revert): `src/invoker.cpp`: a mesh reader also takes the learned `eng` rows of its family (+5
pipelines); `D_BAKE_GRASS` is a free key in `other_pairs` (+110). `src/invoker-engine.txt`: rows learned from the
`fresh` captures too (290 lines; `fresh` is no longer held out). `invokerVersion` 5. Revert: commit a96267d's parent ("Invoker v4c: ice_surface and grasstile covered").
Result:
- Coverage by exact state: blast 643/645, timid 610/614, timid2 415/418, wallachia 634/635, fresh (d24j) 837/840. Left:
  2-3 hero pipelines (1.6-1.8 ms), one or two `global_lit_simple` (9-16 ms, `S_PAINT_VERTEX_COLORS` with an engine
  stream on binding 2), one spritecard (3.7-18 ms). None reaches the 20 ms hitch line alone; not worth a rule each.
- Set 1,741,378 pipelines (graphics + compute), 0 failed libraries; app rebuild from an empty Metal cache 3,078 s (51
  min; spread passes 2,117 s); blob 355 MB, Metal 0.83 GB; `invoker4c-snap`.
- In the game (`confirm-4c.sh`; build 6988, Steam in Offline Mode, the user's settings of 2026-11-24, cold; one run of
  `fresh` with the misslog hook, which costs a little itself): 1% low 59.8, 0.1% low 37.8, worst frame 45.5 ms at tick
  68094, 8 hitches (v4b: 54.7-59.1 / 25.3-32.3 / 90-144 ms / 7-15; the union 55.0-56.6 / 26.3-30.2 / 95-110 ms / 12-16).
  Tick 60920 is 29 ms or less now. After 20 s only 2 pipelines took 15 ms or more (34 ms in all; v4 had 13, 478 ms).
  Tick 68094's 45 ms frame is in every run, second runs too (2026-11-24): not shader work.
- Staleness signal (new): `fozsynth derive` prints, and the app logs at every rebuild, the pixel-shader families that game
  materials select but the table has no output rows for. Build 6988: 94 families, 7,592 materials, mostly `stickers`
  (7,122), then `tools_sprite` 144, `spring_meteor` 76, `refract` 51. Whether a match draws them is not known.
Verdict: KEEP (one run; the long frame's cause was named before and is gone after). Not compared again with an
interleaved series: the change only adds pipelines.

## 2026-11-25 - Invoker v4b alone (built-in table, no capture) vs the union, first sight, interleaved (3 cycles, 30 measured runs + 30 first starts) - KEEP, the app's default (no capture)
Hypothesis: with compute pipelines, depth state per output row and vertex-only depth pipelines (entry below),
Invoker alone is as good at first sight as the union, so the app needs no capture.
Change (and how to revert): `src/launcher/Invoker.swift` `unionWanted` default false: Invoker alone whenever its
inputs are present (the ValveResourceFormat CLI; the engine table is built in), else Rubick. Revert: `defaults write
local.dota-2-launcher union -bool true` (union when a capture exists), or the line back to `?? true`.
Also in v4b: compute modules that declare push constants (24) or use descriptor sets other than 0, 1 and 3 (193)
are left out: the derived layouts cannot hold them, and in the first v4b rebuild they made 434 shader libraries fail
to compile (the app then refused the cache, as it should). 402 compute pipelines remain, both of the game's in the
keys among them; an offline replay of all of them gives 0 failures.
Build: `build-inv4b.sh` (app rebuild, `--invoker`, from an empty Metal cache, one build): 1,690,011 pipelines, 0 failed
libraries, 51 min (Invoker replay ~14 min, 278 spread passes 2,115 s), blob 352 MB, Metal 0.57 GB; `invoker4b-snap`.
While a rebuild's steps are kept (`caches/resume`): the set (1.6 GB), groups.tsv and the blob, about 2 GB.
Scenario: build 6988, Steam in Offline Mode, the user's settings of 2026-11-24 (1920x1080 fullscreen, FSR, render
scale 0.80), cold. `series-iv3.sh`: per window the two variants back to back (order alternating per cycle), each from its own
clone with a first start; the user's idle time logged before each run (1,100-2,500 s: nobody at the Mac).
Result (range over 3 runs; `ab-compare.py --force`, forced only because the game rewrites its `shaders.cache` index
at each first start; the blob is installed fresh every time):

| Window | 1% low UNI / IV4 | 0.1% low UNI / IV4 | worst frame UNI / IV4 | hitches UNI / IV4 | verdict |
| --- | --- | --- | --- | --- | --- |
| wallachia | 37.3-45.2 / 46.4-47.7 | 24.2-36.0 / 33.0-35.2 | 28-41 / 28-30 ms | 5-7 / 4 | no measurable difference |
| timid | 44.3-45.2 / 43.9-45.8 | 31.9-36.6 / 33.1-37.1 | 27-31 / 27-30 ms | 5-6 / 5-7 | no measurable difference |
| timid2 | 53.3-55.7 / 52.4-54.4 | 35.4-36.3 / 34.5-35.7 | 28 / 28-29 ms | 3 / 3-4 | no measurable difference |
| blast | 38.2-44.6 / 35.9-43.7 | 23.9-36.6 / 17.9-35.6 | 27-42 / 28-56 ms | 2-4 / 3-4 | no measurable difference |
| fresh (held out) | 55.0-56.6 / 54.7-59.1 | 26.3-30.2 / 25.3-32.3 | 95-110 / 90-144 ms | 12-16 / 7-15 | no measurable difference |

- An earlier, non-interleaved series (`series-iv2.sh`) was confounded: every run from 23:02 to 23:21 (just after the
  user unlocked the Mac) was about 20% faster (median frame 7.6-8.7 ms against 10.1-11.9; `fresh` drew the same
  11,701 frames in 100 s instead of 122), both variants alike, with the same recorded settings, power mode and display.
  Not explained; plausibly the machine state while someone uses the Mac. A/B series must interleave the variants.
Verdict: KEEP. Invoker v4b alone is the app's default; no capture is needed when the ValveResourceFormat CLI is
installed. Left at first sight in both: `fresh`'s long frames (90-144 ms) and blast's occasional 40-56 ms frame.

## 2026-11-24 - Invoker v4 alone (built-in table, no capture) vs the union, first sight in the game (3 cycles, 36 game starts + 3 diagnostic runs) - REJECTED as built; three gaps found and fixed (v4b, entry above when measured)
Hypothesis: with the fog rule and the built-in table (entry below; 99% of the answer keys' pipelines by exact
state), Invoker alone is as good at first sight as the union, so the app needs no capture.
Change (and how to revert): none kept from this build; `build-inv4.sh` (app rebuild with `--invoker`, from an
empty Metal cache; also the resume test, entry "Resumable rebuild" in CHANGELOG terms: stopped once in Invoker's
replay and once in the spread passes, each next run went on from the kept steps, 2,981 s in all, the kept folder
removed at the end), cloned to `invoker4-snap` (blob 352 MB, Metal 0.81 GB). `series-iv.sh`: union2-snap (UNI)
against it (IV4), as in the spread series.
Result (range over 3 runs):

| Window | 1% low UNI / IV4 | worst frame UNI / IV4 | hitches UNI / IV4 |
| --- | --- | --- | --- |
| timid | 47.9-48.3 / 27.9-30.3 | 26-27 / 88-111 ms | 4-5 / 7-11 |
| wallachia | 42.0-43.9 / 30.1-31.3 | 32-38 / 65-69 ms | 5-6 / 10-13 |
| timid2 | 44.8-56.7 / 57.5-58.2 | 25-32 / 25-26 ms | 2-7 / 2-3 |
| blast | 42.6-44.0 / 39.9-41.1 | 29-31 / 30-31 ms | 2-5 / 4-5 |
| fresh | 56.6-58.1 / 49.8-57.5 | 96-109 / 96-108 ms | 6-12 / 11-30 |

Diagnosis (`diag-j.sh`: Invoker v4 alone, misslog + MoltenVK's activity log; the worst fight frames matched to
the misslog after aligning the two clocks, ~0.4-0.5 s apart):
- timid's 94 ms frame: the compute pipeline `implicit_surface_cs` (83 ms; 112 ms in fresh). Invoker made no compute
  pipelines at all; the union has them from the capture.
- wallachia's 68 ms frame: a spritecard pipeline that is in the set by the scorer's key. MoltenVK found its library
  in the cache and then spent 65.9 ms in "Compile MTLFunctions into a pipeline". Offline with the game's bundle id
  and path length, the game's own pipeline (from the run's capture) against invoker4's caches took 117 ms, the set's
  pipeline with the same key 16 ms. The two differ only in `depthWriteEnable` (game 0, Invoker 1): Invoker wrote depth
  whenever there was a depth attachment, while blended pipelines (spritecard 311 of 311, hero, projected...) test
  depth without writing it, and some opaque ones do not write it either. timid's 49 ms frame was four such pipelines.
- 41 pipelines in the keys have no pixel shader (hero and `global_lit_simple` meshes in a depth-only pass: test on,
  write off, compare EQUAL or LESS_OR_EQUAL, depth bias on); Invoker made none, and the scorer did not count them.
Fixes (v4b): one compute pipeline per compute module of the game's compute shaders (619; layouts from the module's
reflection, checked equal to the game's for both compute pipelines the keys hold); depth test, write and compare op
as a sixth field of every `out` row (learned; the old rule only when a row lacks it); `vonly` rows (vertex family and
pass keys -> depth-only output) and one vertex-only pipeline per mesh vertex shader and layout they match (3,298). The
scorer key gained depth test/write/compare and counts pipelines without a pixel shader. Table relearned from the same
28 keys (282 lines); set 1,689,609 graphics + 619 compute (402 after the filters in the entry above); coverage 99.0-99.7% on every key, held-out fresh 832/840.
Left: `grasstile_preview` (one pipeline, 34-47 ms, before the fight window in every run), `ice_surface_dota`,
`ui_twotexture`, a few hero pipelines.
Verdict: REJECTED as built (v4); the union stays the default until v4b is measured.

## 2026-11-24 - Invoker v4: spritecard fog pairing rule and the built-in engine table (offline: 2 diagnostic game runs' captures, 30 answer keys, coverage scoring) - KEEP offline; in the game not yet as good as the union (entry above)
Hypothesis: what Invoker alone still misses at first sight (diagnostic `diag-i.sh`, Invoker v3 alone, misslog:
timid clean; wallachia 91 and 72 ms, fresh 72-90 ms on spritecard pipelines, plus `ice_surface_dota` and one
compute pipeline) is a rule gap, not missing engine facts; and the engine facts the files lack can come from a
table built once from the project's answer keys instead of the user's capture (the user's choice, 2026-11-24).
Findings:
- The missed spritecard pipelines use vertex combos 962 (`S_PARTICLE_ORIENTATION=2, S_FOG_PARTICLES,
  S_NORMAL_MAP`) and 407 (`... S_DRAW_AS_TRAIL, S_TINT_BY_FOW, S_FOG_PARTICLES`). Their 64- and 124-byte
  per-particle instance layouts were already in the conventions; Invoker's set had no pipeline with those
  vertex combos at all (`INVOKER_TRACE_VS=<file>:<static>` in `fozsynth derive`: matched by 21 and 3 particle
  bases, 0 static pairs).
- Cause: the particle rule pairs vertex and pixel combos only when every setting both files declare agrees,
  and filters the pixel combos by the same base. In every answer key (`experiments/invoker/pairkeys.py` over 28 captures),
  spritecard's only disagreement is `S_FOG_PARTICLES`, always vertex 1 / pixel 0 (7 of 213 distinct pairs): fog
  is applied in the vertex stage. Rule v4: a base with fog on also takes the pixel combos of the same base with
  fog off, and a vertex combo with fog on pairs with those. Set: 1,333,961 -> 1,397,985 pipelines (+64,024, all
  particles).
- Spritecard has no input signature in its VCS file and its SPIR-V carries no input names, so the instance
  layout (set by the engine's particle renderer; a 64-byte record carries an attribute the shader does not read)
  has no source in the files. Same for the render-target formats per pass and ~20 other engine vertex layouts.
- `fozsynth learn <export> <out> <capture.foz>...` (new, `src/invoker.cpp`): the `out` and `eng` rows the
  captures' pipelines show, keyed the way the derivation looks them up. Check: from the 11-21 capture plus the
  timid key it reproduces conventions v2's 195 rows exactly (plus 2 vertex rows the Python builder dropped).
- Built-in table `src/invoker-engine.txt` (267 lines): rows learned from 28 answer keys (every capture in
  `results/` except the 4 of the held-out `fresh` stretch; the 11-20 wide captures add nothing, their modules
  are from an older build) plus v2's `struct` and `set3` rows. With it: 1,503,758 pipelines.
- Coverage by the exact Metal-state key (vs and ps SPIR-V, vertex attributes and bindings, colour formats,
  depth format, blend per target, topology class; `experiments/invoker/score.py`). Two scorer fixes first: topology compared by
  class (strip and list give the same Metal pipeline) and the depth format read from the rendering info by its
  type (depth-only pipelines have no colour list; the first version counted every hero depth pass as a miss).

| Key | pipelines | covered |
| --- | --- | --- |
| blast | 600 | 597 |
| timid | 569 | 564 |
| timid2 | 395 | 391 |
| wallachia | 598 | 596 |
| fresh (held out, d24i capture) | 775 | 767: misses `ice_surface_dota`, `ui_twotexture`, `grasstile_preview`, one `global_lit_simple` and 4 hero pipelines |

Change (and how to revert): `src/invoker.cpp` (fog rule, `learn`, `INVOKER_TRACE_VS`, `INVOKER_LEARN_TRACE`),
`src/fozsynth.cpp` (`learn`), `src/invoker-engine.txt` (new, bundled by `src/Makefile` into the app's
Resources), `src/launcher/Invoker.swift` (the bundled table is the default; `DOTA2_LAUNCHER_INVOKER_CONVENTIONS`
overrides; `invokerVersion` 4). Revert: `git checkout` those files; the private `invoker/conventions.txt` is no
longer read unless named by the variable.
Verdict: KEEP offline (no capture needed; held-out coverage 99.0% by exact state). The default way is decided by
the game series (entry above).

## 2026-11-24 - Stock pacing knobs, warm: fps_max 144 / 120 / 72, ROSETTA_ADVERTISE_AVX=1, r_low_latency 1 (2 series, 56 game runs) - REJECTED (144 and 120 never bind; 72 binds but is not steadier; AVX and r_low_latency no measurable difference)
Hypothesis (safe roadmap, frame pacing and Rosetta items): with both caches filled the warm hitches are heavy
frames, not shader work (2026-11-21); a cap at or under the display's 144 Hz, Rosetta advertising AVX (the
game has AVX code paths, 2026-11-24) or the stock low-latency cvar could steady the frames.
Change (and how to revert): none kept. `results/pacing-2026-11-24/series-p.sh` (CTL, F144, F120, F72, AVX,
LL) and `series-p2.sh` (CTL, AVX, LL with `+fps_max 240 +r_low_latency 0` in every run except the variable).
Scenario: build 6988, Steam in Offline Mode, the user's settings of 2026-11-24 (fps_max 240), union2 caches,
warm (one warm-up run per window first), blast and timid, 3 runs per variant in rotated order.
Measured on the swap delta in the fight window (`pace.py`): sd, jitter (mean change from one frame to the
next), p99, worst frame, frames over 25 ms; and `ab-compare.py` on the bench metrics.
Result:
- **series-p.sh is invalid for AVX, LL and two of three CTL runs:** `+fps_max 72` was saved to the user's
  `machine_convars.vcfg` and every later run without its own `+fps_max` inherited it (they average 14.0 ms
  per frame, the 72 FPS cap). The user's `fps_max` was left at 120 by the last run and was set back to 240
  (only that line; the rest of the file matched the copy taken before the series). Any run that sets a
  machine convar must set it in every variant.
- Caps of 144 and 120 never bind in these fights (83-94 FPS); their runs equal the uncapped ones.
- A cap of 72 binds: sd lower (1.4 against 1.9-2.4 ms), jitter higher (1.4 against 0.85-0.9 ms), p99 higher
  (19-20 against 16-18 ms), worst frame and frames over 25 ms the same. Not steadier.
- series-p2 (fps_max 240 in every run):

| Window | Variant | swap sd ms | jitter ms | p99 ms | worst ms | 1% low | verdict (ab-compare) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| blast | CTL | 2.39-2.47 | 0.89-0.95 | 18.3-18.5 | 27-28 | 45.2-47.1 | |
| blast | AVX | 2.41-2.58 | 0.89-1.01 | 18.1-19.7 | 28-32 | 41.4-45.0 | no measurable difference |
| blast | LL | 2.43-2.45 | 0.85-0.91 | 18.1-18.3 | 27-28 | 45.6-46.0 | no measurable difference |
| timid | CTL | 1.89-1.99 | 0.84-0.90 | 17.3-17.8 | 28-30 | 45.6-49.3 | |
| timid | AVX | 1.88-1.91 | 0.87-0.88 | 16.5-17.5 | 28-29 | 48.4-49.3 | no measurable difference |
| timid | LL | 1.87-1.89 | 0.84-0.85 | 16.3-17.6 | 27-29 | 48.7-50.2 | no measurable difference |

  (ab-compare flags the LL runs because the game writes `setting.r_low_latency` into `video.txt`; that is the
  variable itself, and bench.sh restores the file after each run.) No screenshot difference was looked for:
  no variant changed the numbers.
Verdict: REJECTED, all four. The heavy fight frames are not a cap, CPU-instruction or present-latency issue
that these knobs reach; what is left is GPU or render-thread load at those moments (2026-11-21).

## 2026-11-24 - Union with and without the spread passes, first sight in the game (3 cycles, 36 game starts) - KEEP the spread passes (wallachia needs them)
Hypothesis: the spread passes (about 40 of the union rebuild's ~63 min) were never measured on their own
in the game; offline the vertex-group passes moved the count of pipelines over 5 ms only from 28 to 25
(2026-11-23), so the union might be as good without them.
Change (and how to revert): none kept. `results/invoker-app-2026-11-24/build-nos.sh`: the app's union
rebuild with `DOTA2_LAUNCHER_NO_SPREAD=1` from an empty Metal cache (1,373 s against ~3,780 s with them;
blob the same size, its bytes ordered differently; Metal cache 1.13 GB against 1.22 GB), cloned to
`nospread-snap`. `series-ns.sh`: per cycle and variant the clone installed, first start, then first
sight of wallachia, timid, timid2, blast and the held-out `fresh` stretch.
Scenario: build 6988, Steam in Offline Mode, the user's settings of 2026-11-24, cold (first sight).
UNI = union2-snap (with spread), NOS = without. Compared with `experiments/ab-compare.py`.
Result (range over 3 runs):

| Window | 1% low UNI / NOS | 0.1% low UNI / NOS | worst frame UNI / NOS | hitches UNI / NOS | verdict |
| --- | --- | --- | --- | --- | --- |
| wallachia | 43.7-49.4 / 33.3-35.8 | 30.0-34.2 / 23.7-24.3 | 29-33 / 41-42 ms | 5-6 / 10-11 | NOS worse |
| timid | 48.2-53.2 / 46.3-46.6 | 36.5-38.7 / 36.2-36.8 | 26-27 / 27-28 ms | 3-5 / 4-6 | no measurable difference |
| timid2 | 56.7-66.7 / 56.5-57.5 | 34.9-41.5 / 35.2-36.5 | 24-29 / 27-28 ms | 2-3 / 2 | no measurable difference |
| blast | 34.5-41.4 / 41.5-43.7 | 15.2-34.0 / 31.2-37.0 | 29-66 / 27-32 ms | 4-6 / 3-4 | no measurable difference |
| fresh | 54.8-56.6 / 56.2-56.9 | 24.6-29.4 / 27.4-27.7 | 105-123 / 90-104 ms | 12-13 / 9-12 | no measurable difference |

- Wallachia is worse without the spread passes on every metric, with ranges apart; the other four
  windows do not move beyond run-to-run spread (blast and fresh lean towards NOS, within the spread).
- Cycle 1 of UNI ran about 20% faster in wallachia, timid and timid2 (median frame 7.7-8.6 ms against
  10.0-10.6 ms in every other run, both variants); run.txt shows the same power mode, no thermal note and
  Dota in front. Cause unknown; the verdict does not rest on that cycle (cycles 2-3 alone give the same).
Verdict: KEEP the spread passes; the rebuild stays at ~63 min. Cutting it would need the passes that
wallachia's pipelines come from, not the whole step.

## 2026-11-24 - Spread passes in parallel (2 offline tests, test Metal cache) - REJECTED (processes of one app contend for Apple's cache)
Hypothesis: the spread passes are independent (each replays a member list against the read-only blob and
only adds to Apple's cache) and spend most of their time loading the blob (~7.6 s each), so 3 at a time
would cut the step (~40 min) by about half with the same cache entries.
Change (and how to revert): none kept; a parallel `spreadPasses` was written, not shipped, and reverted.
Scenario: offline, a test bundle id (`local.spreadtest`) so the game's cache is untouched; the union blob;
a snapshot of the test cache after Invoker's normal pass (53,933 function entries, 1,073 s); each schedule
from that snapshot, `--num-threads 8` per process; entries counted from `functions.list`.
Result:

| Schedule | Wall time | Function entries |
| --- | --- | --- |
| current: 254 passes, one at a time | 2,347 s | 62,567 |
| one pass per vertex-group place (162), 3 at a time | 1,153 s | 62,465 (102 fewer, none extra) |
| current 254, 3 at a time | stopped after 13 min | two of three processes never finished their first pass |

- In the third run two processes sat in `vkCreatePipelineCache` (MoltenVK compiling the blob's MSL
  libraries at load) for 13 minutes at ~3% CPU, waiting on the Metal compiler service. Both had opened
  `libraries2.list` / `libraries2.data`: a second library file set that Apple's cache opens when another
  process of the same app holds the first. The third slot ran the passes one by one (~7.3 s each).
- The 102 entries the v-place run lacks may be the same effect (only `functions.list` was counted), so that
  schedule is not shown to be equivalent either.
- Memory (for the audit's concurrency item): 1.45-1.9 GB resident per pass process, 3.2 GB for three,
  at least 9.5 GB free or inactive on the 24 GB Mac. Memory is not the limit; Apple's per-app cache is.
Verdict: REJECTED. The spread passes stay one at a time. Whether they are needed at all is the next test.

## 2026-11-24 - Cache robustness and coverage audit (offline tests, code read; no game runs) - KEEP (atomic install, blob hash check, repair; Rubick stamp gains the game build)
Hypothesis (from the safe roadmap's shader-system audit): the rebuild's install, invalidation and
coverage have gaps a game update or a damaged file would hit.
Change (and how to revert): `src/launcher/Core.swift`: `placeBlob` installs the blob by copy + rename(2)
(it was delete + copy); after a rebuild the app keeps the blob's hash (`caches/blob.sha`) and, when it
costs no space (same volume as the game), an APFS clone (`caches/installed.blob`); `readState` compares the
live blob's hash at every start (0.19 s for 526 MB) and, if it changed or is gone and the clone is intact,
puts the clone back in about 1 s instead of rebuilding (`Dota2Launcher --repair` does only that).
Rubick's stamp adds `build=` when predicted shaders are on. Revert: delete `caches/blob.sha` and
`caches/installed.blob` (the check is then off); the stamp change by removing `build=` in `readState`.
Result:
- Damaged blobs loaded through the game's MoltenVK (`cachetool prime`, offline copies of the union blob):
  truncated to half: `VK_ERROR_INITIALIZATION_FAILED` ("Failed to read 4 bytes") after compiling what
  came before the cut; 4 KB of random bytes in the middle: MoltenVK aborts the process (uncaught
  `std::length_error`), i.e. the game would crash at start; an empty file: rejected by `cachetool check`;
  `cachetool check` (header only) passes the other two. Repair test: random bytes in the live blob ->
  `--info` "shader cache changed since the rebuild", `--repair` put the clone back in 1 s (byte-identical);
  blob deleted -> same.
- Invalidation: the union and Invoker stamps name macOS build, MoltenVK hash, game build, export
  manifest, conventions, shader quality, capture and predicted-set version; the blob header check
  covers GPU / MoltenVK; Apple's cache is per GPU folder. Gap found: Rubick's stamp had no game build,
  so after a game update with an unchanged capture its predicted shaders (from the installed game's
  materials) were not rebuilt. Fixed (one Rubick rebuild per game update).
- Apple's function cache holds GPU machine code: of 400 sampled entries of the installed cache, 316
  carry AGX code (`agc.main`, `__TEXT`, `__GPU_METADATA`), 84 are pipeline-state records (`MTLPSBIN`
  with AIR); the library cache holds AIR bitcode only (as expected: the GPU code is in the functions).
- Coverage (misslog run `d24fb`, union, first sight of `fresh`): 909 graphics and 2 compute pipelines;
  of the graphics ones 7 took 10 ms or more (5 while loading, 2 in play: `ice_surface_dota` 85 ms and
  one 13 ms), both compute pipelines under 2 ms. None of the 1,671 shader stages uses specialization
  constants: the game's variants are all shader combos, which the sets enumerate.
Not checked: a damaged Apple Metal cache (it is the OS's; the app only reads its size).
Verdict: KEEP.

## 2026-11-24 - Static look at the game's libraries: low-latency hooks and AVX code paths (no game runs) - FACTS
Method: `strings -a`, `lipo -archs` and `otool -arch x86_64 -tv` on the installed libraries in
`game/bin/osx64` and `game/dota/bin/osx64`. Nothing was run or changed.
- `librendersystemvulkan.dylib` contains the classes `CNVReflexVulkan` and `CAMDAntiLagVulkan`,
  the extension names `VK_NV_low_latency2` and `VK_AMD_anti_lag`, the entry point
  `vkAntiLagUpdateAMD`, and the cvars `r_low_latency` and `r_low_latency_trigger_flash`. So the
  macOS renderer carries the engine side of both integrations.
- The bundled `libMoltenVK.dylib` contains neither extension name, so the game cannot find them
  on this driver. Whether `r_low_latency` does anything without them: not tested.
- `libengine2.dylib` has `engine_low_latency_sleep_after_client_tick` (help text: "When
  r_low_latency is enabled, this moves the low latency sleep on tick frames to happen after
  client simulation") and `engine_update_resource_system_during_low_latency_sleep`.
  `libclient.dylib` has the settings label `#dota_settings_low_latency_amd`.
- AVX: `libtier0.dylib` has CPU feature names (SSE4.1, SSE4.2, AVX, AVX2, AVX512) and
  `libengine2.dylib` has the cvar `engine_sse42`. Lines using ymm registers in the x86_64
  disassembly: `libengine2` 2612, `librendersystemvulkan` 2198, `libscenesystem` 2198;
  `libtier0`, `libparticles`, `libanimationsystem`, `libMoltenVK` 0. The equal counts suggest one
  statically linked component (inferred). So `ROSETTA_ADVERTISE_AVX=1` can change which code
  runs; whether it changes frame times is not measured.
- All game libraries checked are x86_64 only; `libMoltenVK.dylib` is x86_64 + arm64.
Consequence: an engine-integrated low-latency mode needs a driver that offers one of the two
extensions (a modified MoltenVK: offline only, `NEXT-UNSAFE-ROADMAP.md`). The stock cvars and the
AVX switch are safe-class experiments still to run (`NEXT-SAFE-ROADMAP.md`).

## 2026-11-24 - Invoker rules v4 attempt: outputs for shader families no capture drew (6 offline derivations) - REJECTED (4x the set, or misses the case)
Hypothesis: the held-out stretch's long first-sight frame is `ice_surface_dota` (entry below), a family
with no output-state row in the engine-conventions table (it has rows for 34 families, all learned from
captures), so Invoker derives nothing for it. A fallback (a family with no rows takes the outputs every
family uses with the same pass keys; no pass keys = the forward pass) would cover such families.
Change (and how to revert): tried in `src/invoker.cpp` `outs()` and taken out again (the derivation is
back to v3: 1,333,961 pipelines, module list identical).
Result (`fozsynth derive --modules-only`, quality 0):

| Fallback applied to | Pipelines | `ice_surface_dota` modules |
| --- | --- | --- |
| none (v3) | 1,333,961 | 0 |
| every pair class | 5,359,249 | 17 |
| mesh and particle draws only | 1,367,715 | 0 |
| plus other pairs whose vertex shader reads a mesh | 5,347,885 | 17 |
| plus other pairs of families some game material uses | 5,333,559 | 17 |
| same, opaque forward outputs only when no pass keys | 5,254,977 | 17 |

- `ice_surface_dota` comes from the "other pairs" class, not from a draw call; the growth there is the
  number of pairs times vertex inputs, not the output states, and the game ships materials for tool and
  debug shaders too, so "used by a material" does not narrow it.
Verdict: REJECTED: 4x the set (rebuild time with it) for one family, or no gain. The convention tables
still need a capture-free source (open question in `ways.md`).

## 2026-11-24 - blitwarm: the GPU driver's copy kernels compiled ahead (1 series, 3 cycles, 36 game starts) - REJECTED for the app (no measurable gain); the frame left is a set miss (ice_surface_dota)
Hypothesis: the copy kernels of the entry below cause the first-sight frames left after the union, so
compiling them ahead (blitwarm) brings first sight to its second run.
Change (and how to revert): none in the app (it was wired into the rebuild for an hour and taken out
again). `experiments/blitwarm/blitwarm.cpp` grew the copies the game's log shows (`misslog` now writes
`imagelog.tsv`: 16,734 images, 65,731 buffer-to-image copies in one first sight): source offsets aligned
to only 4, 8 or 12 bytes, 16x16 tiles at 16-texel offsets, small regions anywhere (a glyph atlas), and
batches of 2 to 1,024 copies (the driver merges consecutive copies and has a kernel per batch size: no
single slice of the game's log makes the kernels the whole log makes). Grid: 1,087 entries in 86 s;
`--replay imagelog.tsv` (the game's own copies, as an answer key) makes 12 of the 13 kernels the grid
before it left; the grid itself 3 of 13.
Scenario: `series-w.sh` (labels `s24w-*`), union (`union2-snap`) against union + blitwarm
(`union2b-snap`: the clone, then the grid from a same-length copy), alternating, per cycle clone
installed, first start, `fresh` twice; 3 cycles; Steam in Offline Mode.
Result (mean of 3):

| | 1% low (range) | 0.1% low | worst frames | hitches |
| --- | --- | --- | --- | --- |
| Union + blitwarm, first sight | 57.1 (55.7-59.3) | 28.4 | 92 / 126 / 112 ms | 11.7 |
| Union, first sight | 47.2 (26.5-58.3); without cycle 2: 57.5 | 21.2; without cycle 2: 29.8 | 115 / 2,192 / 117 ms | 11.0 |
| Union + blitwarm, second run | 59.5 | 36.5 | 63 / 44 / 45 ms | 8.7 |
| Union, second run | 60.9 | 39.3 | 44-45 ms | 7.3 |

- No gain: first sight the same with and without the kernels (union cycle 2 had one 2.2 s frame at tick
  62522, seen in no other run).
- Every first sight, in this series and the one before, has its long frame at the same tick, 60920
  (92-281 ms); no second run has it. MoltenVK's log of a diagnostic run (`d24fb`) puts 2 SPIR-V to MSL
  conversions, 2 library compiles (62 ms) and 2 pipeline compiles (19 ms) in that frame; the misslog
  names one pipeline, 84.8 ms: `ice_surface_dota` (vertex shader combos 0:5 / 1:5, pixel shader 0:2).
  Invoker's set has no `ice_surface_dota` module at all, and Rubick's capture does not have it either.
  (In one hooked diagnostic, `d24g`, the same pipeline took 5.4 ms and the frame was 11.5 ms; not
  explained, one run.)
Verdict: REJECTED for the app (no before/after gain). The copy kernels are real but not what costs the
frame. Next: why Invoker's rules leave out `ice_surface_dota` (a coverage gap the held-out stretch found).

## 2026-11-24 - First-sight frames left after the union: the GPU driver's copy kernels (held-out series + 5 diagnostic runs + offline tests) - EXPLAINED as cache entries; not the cost (entry above)
Hypothesis: on content no capture, answer key or rule has seen, the union still has first-sight
frames that a second run does not have, and they are pipeline work the sets miss.
Change (and how to revert): experiments only. `experiments/workloads.sh` gains `fresh` (timid replay,
counters 60000-72000, 11,700 measured frames, camera on hero 5; `bench.sh` reads `HERO_INDEX`);
`bench.sh` writes `context.log` (frontmost app and busiest processes every 5 s);
`experiments/misslog/` (test-only hook: every pipeline the game creates, with its Fossilize hash and
the time MoltenVK took, plus every image and buffer/image copy; `misses.py` names the pipelines);
`experiments/blitwarm/` (below). Nothing in the app.
Scenario: build 6988, user's settings, Steam in Offline Mode. `series-f.sh` (labels `s24f-*`): union
(`union2-snap`) and Rubick alternating, per cycle clone installed, first start, `fresh` twice; 3 cycles.
Result, held-out series (mean of 3):

| | 1% low (range) | 0.1% low | worst frames | hitches |
| --- | --- | --- | --- | --- |
| Union first sight | **52.9** (47.6-57.0) | **25.5** | 107 / 97 / 205 ms | 20.3 |
| Rubick first sight | 45.2 (44.2-46.1) | 15.2 | 106 / 109 / 113 ms | 27.3 |
| Union second run | 60.2 | 36.8 | 45-46 ms | 7.7 |
| Rubick second run | 61.2 | 37.8 | 43-44 ms | 10.7 |

- The union is better at first sight on unseen content too, but neither reaches its second run.
- Invalid runs found on the way: in a few runs (`probe-fresh`, `d24f-UNI-fresh-1`, `ab-bg-fresh`) the
  camera did not follow hero 5 (median frame 8.4 instead of 10.2 ms; the run created 378 pipelines
  instead of 911 and none of the hero and particle shaders): `dota_spectator_hero_index 5` does not
  always take. Every series run but one second run was the normal case. Check `seconds` (about 122)
  before trusting a `fresh` run.
- Diagnostic (`d24fb`, union, first sight, misslog + MoltenVK's activity log): during play the game
  created 305 pipelines, median 1.1 ms, slowest 13 ms, 422 ms in 100 s: no pipeline was slow.
- Apple's per-app Metal cache grew in that first sight by 197 function entries (first start: 60; the
  second run: 0). Offline, replaying the same 911 pipelines (the run's own capture, as an answer key)
  into a clean union clone added 14. Of the 197: 124 `blit_uber_buf_to_tex_uint` and 36
  `blit_uber_tex_to_tex` (the driver's compute kernels behind Metal's blit copies, one per copy
  variant, compiled at first use), 9 MoltenVK `fragClear`, 1 `accumulateOcclusionQueryResults`, about
  14 of the game's own functions. The first start adds 48 more copy kernels. Texture streaming makes
  the copies, so first sight of new textures compiles them; no pipeline replay can.
- `experiments/blitwarm/blitwarm.cpp` (x86_64, loads the game's MoltenVK; no game data): every format
  MoltenVK can sample and copy into, full mip chains in 2D (aspect 1:1 to 8:1), array, cube and 3D,
  buffer-to-image and image-to-image copies. Run from a same-length bundle copy it files the kernels
  under the game's key: 164 entries in 4 s (83 `buf_to_tex_uint`, 78 `tex_to_tex`, 3 `buf_to_buf`);
  with mutable-format and storage images, offsets of 16 and 256 bytes, padded rows and half-mip
  regions, 244 entries in 13 s (92 / 149 / 3). The game compiles about 147 `buf_to_tex_uint` variants
  in a first start plus first sight, so its copies vary in something the grid does not yet.
Limits: one stretch of one replay; diagnostic runs are single runs.
Verdict: the kernels are what Apple's cache gains at first sight, not pipelines; but compiling them ahead
did not change the frames (entry above): the long first-sight frame is a pipeline the sets miss, which
the misslog filter here (play after 50 s) cut off.

## 2026-11-24 - The app's ordered union: Rubick's rebuild, then Invoker's set and spread passes into the same blob (1 app rebuild + 3 cycles, 54 game starts) - KEEP, the app's default when Invoker's inputs are present
Hypothesis: the merged union (entry below) lost a little in blast because merging changed which library
MoltenVK picks for some pipelines; built in order (Rubick's replay first, Invoker's replay and spread
passes on top of that blob), Invoker's pipeline states are compiled against the libraries the game picks,
so the union is at least as good as Rubick in every window.
Change (and how to revert): `src/launcher/Invoker.swift` (`unionWanted`, `rebuildWithInvoker`) and
`Core.swift` (`replayCaptureSet`, `replayIntoCache(keep:)`): the Invoker rebuild first runs the capture
rebuild's replay into the output blob, then replays Invoker's set into it without clearing it, then the
spread passes; the stamp adds the capture. Now the default when Invoker's inputs are present (else Rubick).
Revert: `--rubick`, `DOTA2_LAUNCHER_INVOKER=0` or `defaults write local.dota-2-launcher invoker -bool false`;
Invoker alone: `--invoker` or `DOTA2_LAUNCHER_UNION=0`.
Build: `results/invoker-app-2026-11-24/build5.sh` (`DOTA2_LAUNCHER_UNION=1 ... --invoker --rebuild` from an
empty Metal cache): 3,779 s (export 0 s, Invoker's set 81 s, predicted set 68 s, Rubick's replay 570 s, Invoker's
replay 621 s, spread passes 2,429 s, prime 7 s; all exit 0, 0 libraries failed); blob 526 MB, Metal cache
1.2 GB (library cache +471 MB). Rubick alone: 11-20 min (its steps inside this run 638 s; a clean
Rubick rebuild 1,171 s, `rubick-clean.log`); Invoker alone: 65-72 min (3,876 and 4,310 s, two runs). One
union run, and it was not slower than Invoker alone; why is not known (spread passes 2,429 s here).
Scenario: Dota build 6988, user's settings (1920x1080 fullscreen, FSR, 80%, parallax), Steam in Offline
Mode. `series-u2.sh` (labels `s24v-*`, `series-u2.txt`, `summary-u2.tsv`): per cycle and variant the clone
installed (blob + Metal cache), first start (+quit), first sight of wallachia, timid, timid2, blast, then
each again; union and Rubick (`rubick-snap`) alternating, 3 cycles. Fight windows as in the series below.
Result (mean of 3; range of the 1% low; worst = highest of 3; hitches = mean count):

| Window | Union first sight: 1% low / 0.1% low / worst / hitches | Rubick first sight | Union second run | Rubick second run |
| --- | --- | --- | --- | --- |
| wallachia | **41.9** (40.4-44.4) / 31.4 / **34 ms** / 6.3 | 29.7 (29.4-30.1) / 22.7 / 45 ms / 11.0 | 42.9 / 49 ms | 45.5 / 30 ms |
| timid | **45.8** (44.2-48.5) / **35.5** / **30 ms** / 4.0 | 28.7 (28.6-28.9) / 13.7 / 75 ms / 9.7 | 47.7 / 29 ms | 48.4 / 29 ms |
| timid2 | 57.6 (57.1-58.0) / 38.8 / 26 ms / 2.3 | 58.1 (56.6-59.2) / 39.1 / 26 ms / 2.3 | 56.9 / 26 ms | 57.9 / 26 ms |
| blast | 44.5 (41.8-46.1) / 35.1 / 32 ms / 3.0 | 42.2 (40.8-43.6) / 35.7 / 31 ms / 4.3 | 43.8 / 31 ms | 41.0 / 50 ms |

- First sight with the union is about as good as a second run: in timid and wallachia the 1% low ranges
  do not overlap Rubick's, and timid's 72-75 ms frame is gone. timid2 and blast are equal (blast's small
  loss with the merged union is gone).
- Average FPS equal (within 2%). One second-run wallachia frame of 49 ms (union, cycle 1) and two of
  48-50 ms in blast (Rubick): single frames, not first-sight work.
- First start 18-19 s against 14-15 s (the larger blob).
Limits: 3 cycles, one app rebuild, four windows of two replays; the union needs a capture and the private
engine-conventions file, so public users still get Rubick; rebuild 3-6 times as long as Rubick's.
Verdict: KEEP. The union is the app's default when Invoker's inputs are present (`invokerUnavailable()`
nil); otherwise Rubick. The installed caches are the measured union clone with the union stamp.

## 2026-11-24 - Union: Invoker v3 and Rubick caches merged (1 merge + 3 cycles, 54 game starts + 4 diagnostic runs) - PROMISING (timid and wallachia better, blast a little worse)
Hypothesis: the two sets miss different things at first sight (entry below: Invoker the libraries of a
few runtime conversions, Rubick pipeline states), so both caches together beat Rubick.
Change (and how to revert): none in the app. `results/invoker-app-2026-11-24/union.sh`: the Invoker v3
clone's Metal cache installed, then `cachetool merge union.blob invoker.blob rubick.blob` from the
same-length cachetool copy (every MSL entry of both blobs compiled under the game's key): 335 s; blob
526 MB (315 + 284), Metal cache 745 -> 957 MB.
Scenario: as the in-game series below (`series-u.sh`, labels `s24u-*`, `series-u.txt`), Union and
Rubick alternating, 3 cycles; then `diag-u.sh` (activity log, timid2 and blast, one run each).
Result (mean of 3; range):

| Window | Union first sight: 1% low / worst frame / hitches | Rubick | Union second run | Rubick second run |
| --- | --- | --- | --- | --- |
| wallachia | **35.1** (31.1-37.8) / 43 ms (39-51) / 11.0 | 29.3 (28.5-30.0) / 44 ms / 10.7 | 46.9 / 29 ms | 45.8 / 31 ms |
| timid | **37.2** (36.6-37.7) / **38 ms** (37-38) / 6.7 | 28.5 (26.9-29.4) / 73 ms (73-74) / 10.7 | 48.7 / 28 ms | 48.7 / 28 ms |
| timid2 | 55.2 (53.4-56.1) / 28 ms / 2.7 | 57.4 (56.9-57.8) / 25 ms / 2.7 | 55.5 / 28 ms | 55.1 / 27 ms |
| blast | 39.7 (37.4-40.9) / 31 ms / 5.3 | 42.6 (40.4-44.0) / 29 ms / 4.0 | 39.8 / 37 ms | 41.1 / 45 ms |

- First start 18 s (Rubick 14-15 s): the larger blob.
- Activity log: in timid2 Union compiled fewer pipeline states than Rubick (67 / 80 ms against
  104 / 298 ms); its long frames there were GPU-side. In blast both compiled about 256 states (Union
  285 ms, Rubick 200 ms): Invoker's states did not apply there. MoltenVK takes the first compatible
  library in the blob, so merging changes which library some pipelines get, and the states compiled
  for Invoker's own blob no longer match.
Limits: one merge; 3 cycles; the merge is not how the app would build it.
Verdict: PROMISING (built in order in the app: entry above, KEEP). Next: build the union in order in the app (Rubick's replay first, then Invoker's
replay and spread passes into the same blob, so the states are compiled with the libraries the game
picks): `DOTA2_LAUNCHER_UNION=1` (`unionWanted` in `src/launcher/Invoker.swift`, opt-in).

## 2026-11-24 - Why Invoker loses in the game: MoltenVK's activity log at first sight (4 game runs, diagnostic) - EXPLAINED
Hypothesis: Invoker's 93-104 ms first-sight frame (entry below) is shader-library work that Rubick's
Metal cache already holds, not pipeline-state work.
Change (and how to revert): none (diagnostic only). `results/invoker-app-2026-11-24/diag.sh`: each clone
installed fresh, first start, then first sight of timid and wallachia with
`MVK_CONFIG_PERFORMANCE_TRACKING=1 MVK_CONFIG_ACTIVITY_PERFORMANCE_LOGGING_STYLE=1`, Steam in Offline
Mode; `experiments/mvk-hitches.py` matches the log to the hitch frames.
Result (measured window):

| | Invoker v3 timid | Rubick timid | Invoker v3 wallachia | Rubick wallachia |
| --- | --- | --- | --- | --- |
| SPIR-V to MSL conversions | 5 | 5 | 4 | 0 |
| MSL library compiles: count / total / max | 5 / 82 ms / 50 ms | 5 / 0.5 ms / 0.1 ms | 4 / 109 ms / 71 ms | 0 |
| pipeline-state compiles: count / total / max | 292 / 279 ms / 28 ms | 288 / 501 ms / 71 ms | 229 / 188 ms / 33 ms | 228 / 161 ms / 19 ms |
| worst frame | 87 ms | 75 ms | 118 ms | 41 ms |

- Invoker's worst frames are 2-3 library compiles (30-71 ms) plus a state compile in the same frame.
  Rubick converts the same 5 shaders in timid, but Apple's cache already holds the libraries for the
  MSL they produce; Invoker's does not.
- Rubick's worst frames are pipeline-state compiles (up to 71 ms) that Invoker's set holds. Neither
  set covers the other.
- The offline replay check missed this because it replays only the answer keys' pipelines from the
  variant's blob: the runtime conversions happen only in the game, where the blob has no entry for
  the shader with the game's conversion settings.
Verdict: EXPLAINED. Next: merge both caches (Union, entry above).

## 2026-11-24 - Invoker v3 vs Rubick in the game at the user's settings (3 cycles, 54 game starts) - REJECTED as the default (Rubick equal or better at first sight)
Hypothesis: Invoker v3's lower stall time in the offline replay check (entries below) shows up as a
better first-sight 1% low and worst frame in the game.
Change (and how to revert): none for the measurement. Afterwards the app's default went back to Rubick
(`invokerEnabled` in `src/launcher/Invoker.swift` returns false unless `--invoker`,
`DOTA2_LAUNCHER_INVOKER=1` or the `invoker` default is true); it had been Invoker for a few hours.
Scenario: build 6988, the user's settings of 2026-11-24, Steam in Offline Mode, `experiments/bench.sh`
timedemo windows. Clean clones as the app built them (`invoker3-snap`, `rubick-snap`), installed fresh
before each cycle and variant (blob + Metal cache), first start (+quit), first sight of wallachia,
timid, timid2, blast, then each again (`results/invoker-app-2026-11-24/series.sh`, labels `s24c-*`,
`series-c.txt`). 3 cycles, alternating Invoker and Rubick.
Result (mean of 3; range):

| Window | Invoker v3 first sight: 1% low / worst frame / hitches | Rubick | Invoker second run | Rubick second run |
| --- | --- | --- | --- | --- |
| wallachia | 30.2 (26.5-37.5) / 79 ms (49-95) / 10.3 | 29.1 (28.2-29.6) / 48 ms (45-55) / 11.7 | 41.6 / 59 ms (28-119) | 45.8 / 29 ms |
| timid | 27.9 (24.4-29.7) / 98 ms (93-104) / 8.3 | 28.9 (28.7-29.1) / 72 ms (72-73) / 9.7 | 46.8 / 28 ms | 48.3 / 28 ms |
| timid2 | 58.6 / 25 ms / 2.7 | 58.0 / 26 ms / 2.3 | 58.3 / 25 ms | 57.1 / 26 ms |
| blast | 36.5 (30.0-41.1) / 52 ms (30-95) / 6.0 | 41.0 (38.4-44.1) / 33 ms (26-41) / 5.0 | 44.2 / 32 ms | 42.2 / 31 ms |

- First start after installing either clone: 14-16 s (both primed).
- Invoker has one frame of about 93-104 ms at first sight of timid in every cycle, and of about 95 ms
  at wallachia in two of three (Rubick: 72 and 45 ms). In cycle 1 the 95-119 ms frame moved to
  wallachia's second run and blast's first.
- The offline replay check (one thread, the answer keys' pipelines only) did not predict this: it counts
  pipeline-state and library compiles, and Invoker had fewer of them.
Limits: one rebuild per variant; 3 cycles.
Verdict: REJECTED as the default. Rubick is equal or better at first sight in every window, and its
rebuild takes 11-20 min against 65-72 min. Next: find the 100 ms frame with MoltenVK's activity log in
the game (diagnostic run, not a benchmark).

## 2026-11-24 - Invoker rules v3: two relaxed pairing rules (2 app rebuilds + offline replay check) - KEEP for stalls; rebuild 1.7-1.9x longer
Hypothesis: two of the misses left after conventions v2 (entry below) come from rules that are too
strict: (a) "other" shader pairs must agree on every static combo, including pass and normal-map
statics that do not change the interface; (b) hero meshes carry their second texcoord either as
16-bit (format 78) or 32-bit floats (83), and the rules emit only one.
Change (and how to revert): `src/invoker.cpp` `other_pairs()`: `S_MODE_*`, `S_NORMAL_MAP` and
`D_NORMAL_MAP` left out of the agreement key (revert: `INVOKER_OTHER_STRICT=1`); `variants()`: a 78/83
texcoord swap (revert: `INVOKER_NO_TC16_SWAP=1`). The old file: `results/invoker-proto/invoker-before-otherfree.cpp`.
Scenario: build 6988, the user's settings of 2026-11-24, conventions v2, the app's rebuild from an
emptied Metal cache (`results/invoker-app-2026-11-24/build3.sh` with `--invoker`, `build4.sh` the
app's default rebuild), then the replay check of the entry below against the clean Rubick clone
(`replaycheck3.txt`, warm runs, Rubick and Invoker alternating).
Result:

| Window | v3: states >20 ms / >5 ms / slow libraries / ms | v2 (entry below) | Rubick |
| --- | --- | --- | --- |
| wallachia | 6 / 20 / 6 / 545 | 6 / 21-22 / 7 / 543-551 | 7 / 40 / 6 / 737 |
| timid | 5 / 24 / 5 / 447 | 5 / 23 / 10 / 505 | 12 / 48 / 7 / 1,065 |
| timid2 | 4 / 17 / 4 / 344 | 4 / 15 / 4 / 336 | 8 / 37 / 6 / 791 |
| blast | 5 / 23 / 4 / 483 | 5 / 25 / 6 / 513 | 7 / 37 / 5 / 703 |

- Set: 1,333,961 pipelines (v2 1,259,464, +6%), 12,117 modules; spread passes 254 (v2 218),
  4,941,784 pipeline replays. Metal cache 745 MB (v2 733 MB).
- Rebuild from an empty cache: 4,310 s and 3,876 s (v2 2,270 s, one run). Replay 1,617 s / 1,212 s
  (v2 751 s); spread passes 2,605 s / 2,560 s (v2 1,447 s). The time grew far more than the pipeline
  count; which of the two rules costs it is not measured yet.
- In the game (Steam in Offline Mode), after installing the v3 clone: first start 16 s; the series
  then stopped at the screen lock after two runs.
Limits: offline proxy; one replay check; rebuild time from two runs against one for v2.
Verdict: KEEP for the stalls (equal on wallachia and timid2, 6-11% lower on timid and blast), but the
rebuild is 1.7-1.9x longer (about 65-72 min); next: find which rule costs the time. (In the game it
lost to Rubick, entry above.)

## 2026-11-24 - Invoker vs Rubick at the user's new settings, both built by the app (offline replay check + 1 game cycle) - Invoker ahead offline; in the game it was not (entry above)
Hypothesis: at the user's current video settings, Invoker as the app builds it (conventions v2, spread
passes, same-length replay) stalls less on first sight than Rubick as the app builds it.
Change (and how to revert): none for the measurement. The app's default rebuild becomes Invoker when
its inputs are present (`invokerEnabled` in `src/launcher/Invoker.swift`); revert with `--rubick`,
`DOTA2_LAUNCHER_INVOKER=0` or `defaults write local.dota-2-launcher invoker -bool false`.
Scenario: build 6988, the user's settings of 2026-11-24. Each variant built by the app from an emptied
Metal cache and cloned right away (`results/invoker-app-2026-11-24/`: `build.sh` for Invoker,
`rubick-clean.sh` for Rubick, 1,171 s). The four answer keys of the entry below replayed one thread at a
time against each clone, from the replay helper copy with the game's path and file-name lengths (so
library lookups use the game's key) and the variant's blob read-only. Counted: pipeline states over
20 ms and over 5 ms, MSL library compiles over 5 ms, and the sum of both (ms).
Result (warm runs; `replaycheck.txt`, `replaycheck-order.txt`):

| Window | Invoker: states >20 ms / >5 ms / slow libraries / ms | Rubick: same |
| --- | --- | --- |
| wallachia | 6 / 21-22 / 7 / 543-551 | 7 / 38-39 / 5 / 711-756 |
| timid | 5 / 23 / 10 / 505 | 12 / 49 / 6 / 1,065 |
| timid2 | 4 / 15 / 4 / 336 | 8 / 36 / 6 / 772 |
| blast | 5 / 25 / 6 / 513 | 7 / 36 / 5 / 679 |

- A first replay right after another variant's 20-minute rebuild was much slower (Invoker wallachia
  26 / 26 / 40 / 3,345 ms); the same replay again, and after a Rubick replay, gave the warm numbers. The
  first comparison clone of Rubick had been taken after the answer-key captures ran on it (it held
  those windows' pipelines: 1-2 slow states), so it was discarded (`replaycheck-contaminated.txt`).
- In the game (Steam in Offline Mode): Invoker's first start after its rebuild took 15 s, then one
  first-sight cycle ran before the screen locked and the series stopped (`series.log`). 1% low:
  wallachia 24.5, timid 30.4, timid2 55.4, blast 41.4. Rubick was not run at these settings.
Limits: offline proxy only (the in-game series of 3 cycles per variant is pending, the screen lock
stopped it); one rebuild per variant; one Mac.
Verdict: Invoker ahead in all four windows offline (stall time 24-56% lower). Default switched to
Invoker when its inputs are present, pending the in-game series; Rubick stays the fallback. (The
series, two entries above, rejected it; the default is Rubick again.)

## 2026-11-24 - Invoker in the app: spread passes without blob or database copies (1 rebuild, no game run) - KEEP
Hypothesis: the v3 recipe's spread passes can run inside the app's rebuild without the scripts' disk
traffic (a 0.31 GB blob copied in and rewritten by every pass, a sub-database per pass; about 65 GB
per rebuild, `results/ssd-review-2026-11-24.md`).
Change (and how to revert): `patches/fossilize-readonly-pipeline-cache.patch` (applied by the
Makefile): `FOSSILIZE_PIPELINE_CACHE_READONLY=1` makes fossilize-replay read `--on-disk-pipeline-cache`
without writing it back. `fozsynth whitelist <out.foz> <hashes>` writes a database of pipeline hashes
with 1-byte payloads for `--on-disk-replay-whitelist` (fossilize-replay only asks whether a hash is
present); `experiments/bin/fozjoin whitelist` does the same. `src/launcher/Invoker.swift`
`spreadPasses()`: after the normal replay, 218 passes from `groups.tsv` (m k = 2.., f 1..3, b 1..9,
v 1..) against the new blob read-only, from the same-length replay helper copy; `invokerVersion` 2.
Revert: `DOTA2_LAUNCHER_NO_SPREAD=1`, or remove the call.
Scenario: build 6988, the user's current settings, conventions v2, Dota's Metal cache emptied first,
`Dota2Launcher --invoker --rebuild` (`results/invoker-app-2026-11-24/build.sh`, `build.log`).
Result: whole rebuild 2,270 s (37.8 min): export 0.5 s (unchanged), rules + database 65 s, replay of
1,259,464 pipelines 751 s (0 failures), spread passes 1,447 s (218 passes, 4,645,650 pipeline replays),
library check 4 s. Apple's cache 716 MiB, blob 311.8 MB. The scripted v3 recipe took about 50 min.
Not checked here: whether the result equals the scripted D7 state (the next entry's replay check and
series measure it at the new settings instead).
Verdict: KEEP. The app builds the full Invoker cache in about 38 minutes, inside the 0.5-2.5 h budget,
and the passes write nothing but Apple's cache entries.

## 2026-11-24 - Invoker: answer keys at the user's new video settings, conventions learned again (4 capture runs) - KEEP conventions v2
Hypothesis: the user's new settings (1920x1080 fullscreen, FSR upsampling, render scale 0.80,
parallax on) change the pipelines the game draws, and the engine-convention tables learned from the
11-21 capture (old settings) miss the new ones.
Change (and how to revert): `src/invoker.cpp` gains `INVOKER_DUMP_TEXT=<file>` (streams every derived
pipeline's JSON, for coverage checks through a pipe). The conventions file in the app data folder
(`invoker/conventions.txt`, private) is now v2: the 11-21 capture plus the new timid key's rows
(`results/invoker-proto/make-conventions2.py`, `EXTRA_KEYS=I2`); v1 kept as `conventions-v1.txt`
(revert: copy it back).
Scenario: build 6988; four capture-hook runs (`results/keys-2026-11-24/capture.sh`, Steam in Offline
Mode), used as answer keys only: wallachia 693, timid 668, timid2 466, blast 675 graphics pipelines
(628 / 602 / 412 / 638 with a vertex and a pixel stage). Coverage by the exact Metal-state key of the
v2 entry (vertex and pixel shader, vertex input, formats, blend and mask, topology), scored from the
C++ derivation's stream (`w/scorefifo.py`; with conventions v1 it reproduces the Python scorer exactly).
Result:

| Key (new settings) | conventions v1 (1,240,446 pipelines) | v2 (1,259,464) |
| --- | --- | --- |
| wallachia | 615 / 628 | 621 / 628 |
| timid (v2 learned from it) | 586 / 602 | 594 / 602 |
| timid2 | 400 / 412 | 406 / 412 |
| blast | 622 / 638 | 628 / 638 |

- v1 misses in every window: four FSR pipelines (`fsr_upscale` with itself and with `fxaa`, format
  43 and 50), `sky`, `composite_portrait_ui`, plus `crystal`, `cables`, `grasstile_preview` and a few
  hero, spritecard and global_lit_simple pairs. v2 adds 11 convention rows (FSR, sky, portrait, two
  spritecard pass states, two engine vertex layouts) and covers the FSR and sky pipelines on the
  three held-out keys.
- Left on the held-out keys (6-10 each): shader pairs no rule makes (spritecard with 64- and 124-byte
  instance data, crystal, cables, grasstile_preview, a few hero and global_lit_simple pairs), and
  hero vertex inputs with a binding the rules do not emit.
Verdict: KEEP conventions v2 for the app's Invoker rebuild. The tables are still learned from captures
(allowed for engine conventions, not as per-user input); whether to ship them in the app is open
(the user's decision).

## 2026-11-24 - Rubick: the rebuild fills the game's library cache (2 rebuilds + 2 game starts) - KEEP
Hypothesis: with the key found in the entry below (path length), the app's rebuild can do the game's
one-time library compile with Dota closed, so the first start after a rebuild takes seconds.
Change (and how to revert): `src/cachetool.c` gains `prime <blob>` (load, write nothing);
`src/launcher/Core.swift` gains `primeExecutable()` (the bundled `cachetool` copied into a bundle with
Dota's identifier under `<app data>/prime/`, padded to the byte length of the game executable's real
path; `/private/tmp/dota-2-launcher-prime-<uid>` when the data folder's path is too long) and
`primeGameLibraries()`, called by `installRebuiltCache` after the blob is installed, for the capture
rebuild and for `--invoker`. On success no first start is recorded as pending; on failure the old
behaviour stays (the game compiles at its first start, with the progress window). Revert: set
`DOTA2_LAUNCHER_NO_PRIME=1`, or remove the `primeGameLibraries()` call.
Scenario: build 6988, macOS 27.2.1, the user's current video settings (1920x1080 fullscreen, FSR, 80%,
parallax on). Dota's Metal cache emptied first (as after a macOS update), then
`Dota2Launcher --rebuild` (capture + predicted set, 62,515 pipelines), then one `bench.sh`
`+quit` start, Steam in Offline Mode (`results/prime-2026-11-24/e2e.sh`, `e2e.log`).
Result:
- Rebuild 1,090 s in all: replay 635 s (0 failures), prime 455 s (path length 120); Apple's library
  cache 21,434 entries, `libraries.data` 597 MB (the replay helper's own entries plus the prime's, filed under the game's key).
- The game's first start after it: **15 s**, library entries 21,434 -> 21,434 (+0)
  (`results/bench-prime-e2e-firststart-*`). Before: rebuild 636 s, then a first start of 466-475 s
  (the v3 series entry).
- The game changed `video.txt` during the start (`setting.nowindowborder` 0 -> 1); `bench.sh` put
  it back. Same as the key check's start; not caused by the prime.
- Then the key's second part: the replay helper (`rebuildshaders`, 14-byte name) and the prime
  (`prime`) at the same path length still filed separate entries (local test bundle, the capture
  replayed, then primed: +478 both times); with names of equal length (`rebld` / `prime`) the prime
  added 0 in 0 s, and a second replay 0 in 1 s. So the key takes the length of the executable's file
  name too, and the replay and a cache load share entries when both lengths match.
- Change 2: the replay runs from a copy of the helper with both lengths equal to the game's
  (`gameLengthExecutable`, file name of 5 bytes that is not "dota2", so `pgrep -x dota2` does not see
  it); the prime stays as a check. Same scenario again (`e2e2.sh`, `e2e2.log`): rebuild **640 s**
  (replay 62,515 pipelines, prime check 4 s), library cache 10,717 entries, 299 MB (half of the
  first try: no second copy under the helper's key); the game's first start **15 s**, +0 entries.
Limits: one rebuild and one start per change, one Mac; a start through Steam not checked (same binary
and path).
Verdict: KEEP. The first start after a rebuild drops from about 8 minutes to about 15 seconds, and the
rebuild takes as long as before (about 11 minutes).

## 2026-11-24 - Invoker in C++: one export file, incremental by CRC, derivation in fozsynth (no game run) - KEEP (same set as the prototype; not the app default)
Hypothesis: the Python prototype of Invoker (way D; v2/v3 set, entries below) can become app code that
reads the install once into one compact file, re-reads only what a game update changed, and derives the
same pipeline set much faster.
Change (and how to revert): `src/VcsExport.cs` gains `VCS_MODE=invoker` (one file
`invoker-export.bin` plus `invoker-export.manifest`: every package entry read with its CRC32 from the VPK
directory; unchanged entries are copied from the previous export, nothing is written when none changed;
SPIR-V facts are reflected at export time) and reads `VCS_MODULES` lists with a file column (only those
`.vcs` files are opened); its shader-file code moved into one function shared by both modes. New
`src/invoker.cpp`, built into `fozsynth` as `fozsynth derive` (the prototype's rules, the database written
directly with compression on 12 threads, `groups.tsv` with each pipeline's place in its m/f/b/v sibling
groups for the spread passes). `experiments/fozjoin.cpp` gains `compare`. App: `src/launcher/Invoker.swift`
behind a switch (`--invoker` before `--rebuild`/`--info`, `DOTA2_LAUNCHER_INVOKER=1`, or the `invoker`
default), `--prepare` (export and rules only); the stamp then names macOS, MoltenVK, game build, export
manifest digest, conventions file, shader quality and rules version; `Core.swift` split its replay and
install steps into functions both rebuilds use. The default rebuild (set version 3) and the capture path
are unchanged. The engine-convention tables (output state per shader family and pass, engine-made vertex
inputs, set 3) are still learned from the user's capture: written by `results/invoker-proto/make-conventions.py`
to `~/Library/Application Support/Dota2Launcher/invoker/conventions.txt`, never tracked. Revert:
pre-change copies of `VcsExport.cs`, `fozsynth.cpp`, `src/Makefile`, `Core.swift`, `main.swift` in
`results/invoker-proto/before/` (git-ignored); delete `src/invoker.cpp`, `src/launcher/Invoker.swift`,
the `compare` function of `fozjoin.cpp` and the app data folder `invoker/`.
Scenario: build 6988, Dota closed, nothing replayed, no cache touched. Prototype scripts copied to
`results/invoker-proto/` (git-ignored).
Result:
- Export: 153,608 entries (537 shader files, 29,406 materials, 83,776 particle systems, 18,738 models,
  21,151 map meshes), 57.6 MB (manifest 15.5 MB). First run 32 s; second run 0.5 s (listing the VPK
  directories only, nothing written); a run with 3 entries to re-read 1.6 s, file byte-identical. Every
  table equals the prototype's TSV tables row for row and in order; reflection equals `reflect.py` on
  3,000 sampled modules (`results/invoker-proto/exportcheck.py`). The outputs of these checks
  and the timings were not saved; rerun the scripts in `results/invoker-proto/` to reproduce them.
- Derivation against the game-style-layout database used for v3 (`w/full4/route2.foz`, the one
  `build3.txt`/`build4.txt` describe; not the v2 database measured in game, which has 172 layouts and
  1,321,988,728 bytes) (`fozjoin compare`): 1,240,446 / 1,240,446 graphics pipelines,
  11,911 modules, 99 set layouts, 174 pipeline layouts, application info, every payload equal after
  decompression (same file size, 1,321,988,341 bytes; record order differs). Sibling groups: the four
  member lists equal line for line and the m/f/b/v partitions equal (377,109 / 730,644 / 336,525 / 100,120
  groups; `groupcheck.py`).
- Time: C++ rules 23 s, with the database 33 s (25 s without it); the prototype took about 32 s
  (`dc2.py`) + 111 s (`skinall.py`) + `build2.py` for the rules and 302 s for the database.
- One prototype bug found: `dc2.py` rebinds `m` in its loop over a material's alternatives, so later
  bone-weight / morph passes of the same draw call start from the last alternative. The C++ code uses
  the draw call's own material: 8 more (vertex, pixel, layout) triples (tower_force_field), no new
  pipeline on this build.
Not done: the spread passes of the v3 recipe are not in the app (the member lists are written; the
recipe's sub-databases and blob copies would write tens of GB per rebuild, see the report); the app's
`--invoker --rebuild` replay itself was not run (no replays allowed during this work).
Verdict: KEEP as the implementation of Invoker, behind the switch. The default changes only after an
in-game win; the conventions file still needs a non-capture source.

---

## 2026-11-24 - Apple's Metal library cache is keyed by the length of the executable's path (1 game start) - CONFIRMED (the file name's length counts too, next entry above)
Hypothesis: the first start after a rebuild compiles every MSL entry again (entry "First start after a
rebuild", 2026-11-21) not because the game refuses outside entries (that entry's reading: Valve
signature, hardened runtime) but because some property of the requesting process is part of the cache
key that our tools never matched.
Change (and how to revert): none in the repo. Test bundles were put next to `dota2.app` in
`game/bin/osx64/` and removed afterwards; for one 19 s run `dota2.app` was moved aside and our tool put
in its place, then the original moved back (digest of every file in the bundle equal before and after).
Test tools under `results/keytest/` and the session scratchpad (git-ignored).
Scenario: build 6988, macOS 27.2.1. Dota's Metal cache held Invoker v3's rebuild entries (11,933
libraries) plus 11,587 the game wrote at a first start that was stopped before it finished. Tool: the
app's `cachetool` (x86_64, unsigned, the game's `libMoltenVK.dylib`) loading `snap7/D7.blob`
(`merge /dev/null`); a hit costs about 0.1 ms per entry, a miss about 25-36 ms, so a run that reuses the
game's entries finishes the whole blob in seconds and writes nothing.
Result:
- Format: `libraries.list` = 44-byte header + 56-byte entries (size, offset, 32-byte key, 0);
  each `libraries.data` record = 32-byte request hash, the key, then the metallib. The same request
  hash appears under up to 16 keys with byte-identical libraries, and all 11,587 entries the game wrote
  have request hashes our rebuild had already written: the request is the same, only the requester part
  of the key differs.
- The game is not code-signed at all (`codesign -dv`: "not signed at all", x86_64 under Rosetta), so
  the 2026-11-21 signature reading is wrong.
- What does not change the key (tool hit its own earlier entries): another exe name or `.app` name of
  the same path length, ad hoc signing, appended bytes, `sandbox-exec` as `bench.sh` uses it, the
  working directory, `DYLD_LIBRARY_PATH`, minOS 11.0 / SDK 13.3 patched in, a different binary
  (`mvkprime`) with the game's MoltenVK configuration, application info and extensions, the Mach-O UUID.
- What does: the length of the executable's path. Next to `dota2.app` but with another bundle name
  (other length): miss. A copy of the whole `dota2.app` bundle elsewhere: miss. Our tool at the exact
  game path: the whole blob in 19 s, 346 entries written (the ones the stopped game start had not
  reached). Our tool outside the install at a path of exactly the game's length (120 characters;
  `results/keytest/ppp.../x.app/Contents/MacOS/dota2`; 120 is this Mac's length, it depends on the
  home folder and the Steam library location): whole blob in 5 s, +0 entries; with a minimal
  Info.plist: 6 s, +0; with the tool's own UUID: 5 s, +0. One character longer: 21 s, +440 (miss).
- So the earlier "Mach-O UUID is part of the key" result was probably a path-length effect too
  (inferred: the 2026-11-21 test bundles' paths were not recorded). Logs of these runs:
  `results/keytest/log.md`.
- Prepared for the game-side check: the template blob (`results/synth-2026-11-21/A-template.blob`)
  primed by the length-matched tool: 13 entries written (the rest already existed under the game's key),
  second run +0, a tool of another length +420.
- Game side (2026-11-24 01:40, Steam in Offline Mode, `bench.sh` `+quit` start, user's current video
  settings): set version 3's blob (`snap/H.blob`, header checked with `cachetool check`: match) primed
  by the length-matched tool first: 362 s, 7,204 library entries written (second run 5 s, +0). Then the
  game's first start on it: **16 s in total, 0 entries added** (`results/bench-keycheck-H-firststart-*`;
  the same blob's first starts in the v3 series: 466-475 s). So the game reads library entries an
  outside tool wrote.
Not checked: a start through Steam (same binary, so the same path is expected); another Mac (the path
length depends on the home folder and the Steam library location, so the tool must compute it).
Verdict: CONFIRMED. The rebuild can write the library layer the game reads, and the first start after a rebuild drops from minutes to seconds; the "startup budget" limits
on set size (ranked budgets, Oracle stopped for size, Invoker's MSL entry count) need revisiting.

## 2026-11-23 - Invoker (way D) v3: spread rebuild in the game (48 measured runs + 6 first starts) - NOT YET (close to set version 3 on blast, behind elsewhere)
Hypothesis: the v2 misses come from Metal reusing an in-memory variant for code-neutral sibling
descriptors (formats, blend, unused vertex attributes) and writing no disk entry for them; replaying
each sibling in a process of its own ("spread passes") gives every descriptor its own entry.
Change (and how to revert): rebuild recipe only (`results/wayd2-2026-11-23/build4.sh`, `fspread.sh`,
`bspread.sh`, `vspread.sh`, git-ignored); nothing in the app.
Scenario: build 6988; the user's video settings of 2026-11-21 to 11-23 (from the runs' saved
`video.txt`: 1512x982 borderless window, FSR off, parallax off, `fps_max` 240); v2's 1,240,446 pipelines with the game-style layout rule. Recipe: database 302 s, normal
pass 707 s, spread over (vertex, pixel, output) groups 542 s (passes k = 2..69), then by format key
150 s, by attachment-count key 180 s, by vertex key 1,095 s (up to 138 passes): about 50 min, Apple's
cache about 698 MiB. Snapshot `snap7` (D7). H = set version 3 as in the v2 entry.
Result, offline replay of the three answer keys (pipelines over 20 ms / over 5 ms / conversions):

| Build | wallachia | timid | blast |
| --- | --- | --- | --- |
| D2 (v2) | 22 / 97 / 7 | 19 / 97 / 7 | 24 / 98 / 8 |
| D4 (+ group spread) | 18 / 74 / 7 | 13 / 72 / 7 | 18 / 77 / 8 |
| D5 (+ format spread) | 9 / 35 / 7 | 8 / 37 / 7 | 9 / 37 / 8 |
| D6 (+ attachment spread) | 7 / 28 / 7 | 6 / 33 / 7 | 7 / 33 / 8 |
| D7 (+ vertex spread) | 7 / 25 / 7 | 6 / 28 / 7 | 6 / 27 / 8 |
| H (set version 3) | 7 / 31 / 0 | 11 / 41 / 6 | 7 / 29 / 0 |

In-game series (Steam in Offline Mode, screen unlocked, `run-wayd3.sh`, per cycle the variant's
blob, the game's index and the variant's Metal snapshot installed, first start `+quit`, then first
sight and a second run of each window). First start D7 497-508 s, H 466-475 s. Median of 3 cycles of
one rebuild per variant (rebuild-to-rebuild variance not sampled) (1% low / worst frame / hitches; per-cycle 1% lows in brackets):

| Window | D7 first sight | H first sight | D7 second run | H second run |
| --- | --- | --- | --- | --- |
| wallachia | 21.5 [22.1 21.5 21.4] / 94 ms / 13 | 29.5 [29.8 28.7 29.5] / 43 ms / 11 | 44.8 / 28 ms / 4 | 45.9 / 30 ms / 4 |
| timid | 26.7 [26.7 26.3 26.8] / 87 ms / 10 | 29.1 [30.0 29.1 28.9] / 73 ms / 10 | 48.3 / 30 ms / 4 | 48.3 / 28 ms / 4 |
| timid2 | 48.3 [48.3 47.8 49.6] / 49 ms / 3 | 60.6 [60.0 60.6 61.7] / 25 ms / 2 | 59.8 / 25 ms / 2 | 59.4 / 25 ms / 2 |
| blast | 41.7 [42.6 41.7 37.2] / 31 ms / 6 | 42.4 [42.4 42.4 43.5] / 27 ms / 5 | 45.1 / 28 ms / 3 | 40.9 / 30 ms / 5 |

Average FPS within 0.0-1.7 of each other. Better than v2 on wallachia, timid and blast first sight (v2: 14.7 / 22.4 / 33.9), not on timid2
(v2 49.9, worst frame 43 ms); still behind H on wallachia, timid and timid2.
Why the offline replay looked equal: it was read by slow pipeline-state builds only, where D7 equals
H. The conversions column shows the gap: D7 misses 7-8 MoltenVK conversions per window (the conversion
itself 0.3-5.7 ms; the slow library compiles that come with them 14.7-61.6 ms, not one-to-one:
timid 6 slow compiles for 7 conversions, blast 6 for 8), where H misses 0 on wallachia and blast and 6
on timid (found by the decision review of 2026-11-24, `results/decision-review-2026-11-24.md`). Spread
passes cannot fix those: they are pipelines the key model does not cover. timid2 has no answer key.
Also from that review: the swap test of the v2 entry contradicts its "depth-stencil related" reading
of the 32 covered misses; the spread result points to MoltenVK's order-dependent library pick instead.
A logged diagnostic at the new video settings (2026-11-24) was stopped by the user before it produced
data.
Verdict: NOT YET. The spread rebuild closes the pipeline-state gap; the remaining first-sight gap is
the 7-8 uncovered conversions per window. Next: name those conversions from the answer keys, and
re-measure both variants at the user's current video settings (1920x1080 fullscreen, FSR, 80%
render scale, parallax on), which change the shaders drawn.

## 2026-11-23 - Invoker (way D) v2: more rules from two fresh answer keys, 1.24M pipelines (48 measured runs + 6 first starts) - REJECTED as built (worse than v1 on wallachia, worse than set version 3 everywhere)
Hypothesis: closing way D's misses with answer keys the rules were not tuned on (two capture-hook
runs, timid and blast, used only as answer keys) brings first sight to set version 3's level.
Change (and how to revert): prototype only, in a git-ignored scratch folder and
`results/wayd2-2026-11-23/` (scripts, snapshots, logs); nothing in the app. New rules on top of the
entry below:
- Any mesh with blend indices may be drawn with `D_BLEND_WEIGHT_COUNT` 0-4 (the file's
  `m_nBoneWeightCount` is not reliable).
- Every material of the hero and global_lit_simple families is also paired with bone weights 1-4
  and compressed normals on the 12 most common skinned (layout, morph) combinations.
- Morph meshes are also drawn with `D_MORPH` 0, keeping the morph slot bound: binding 2, stride 0,
  per vertex, nothing read (the first try, per instance, was wrong).
- Particle renderers also get single-setting neighbours (`S_SATURATE_COLOR_PRE_ALPHA_BLEND`,
  `S_TEXTURE_LAYERS` 0-2, `S_FOG_PARTICLES`, `S_MOD2X`, `S_REFRACT`, `S_PARTICLE_ORIENTATION` 0-5).
Scenario: build 6988, Steam in Offline Mode, user's video settings, screen unlocked. Answer keys:
wallachia (W, 625 pipelines, tuned on in v1), timid (I, 600) and blast (B, 636; held out, never tuned on).
Result, coverage (exact Metal state by the key of the entry below):

| Set | Pipelines | W | I | B |
| --- | --- | --- | --- | --- |
| v1 (entry below) | 311,327 | 596 | 548 | 591 |
| + any bone-weight count | 493k | 600 | 555 | 599 |
| + skinned materials on common layouts | 745k | - | 572 | 614 |
| + particle neighbours | 832k | - | 581 | 622 |
| + morph slot (chosen set, top-12 skinned layouts) | 1,240,446 | 618 | 590 | 627 |

Set version 3 on W: 619. Ablations: without the skinned-material rule 961k pipelines (I 586, B 627);
without morph-off draws I 587, B 622. With the engine vertex-struct table switched off, "other"
loses 15-18 per key, mainly projected decals (the instance stream declares fields the shader does
not read).
Rebuild, offline (Dota's Metal cache emptied first; 8 threads; database 11,911 modules, 1.32 GB):
pass 1 708 s, pass 2 160 s, 0 failures; blob 308 MiB, Apple's cache 601 MiB (v1: 537 + 69 s,
215 / 525 MiB; set version 3: 636 s, 271 / 631 MiB).
In-game series (`results/wayd2-2026-11-23/run-wayd2.sh`, 3 cycles, same procedure as the entry
below plus blast): D2 = this set, H = set version 3. First start: D2 489-500 s, H 464-468 s. Median
of 3 (1% low FPS [per cycle] / worst frame / hitches):

| Window | D2 first sight | H first sight | D2 second run | H second run |
| --- | --- | --- | --- | --- |
| wallachia | 14.7 [15.8 14.5 14.7] / 123 ms / 27 | 29.8 [30.3 29.3 29.8] / 43 ms / 11 | 45.6 / 30 ms / 4 | 45.7 / 28 ms / 4 |
| timid | 22.4 [20.6 22.4 22.8] / 93 ms / 14 | 29.2 [29.4 29.2 29.0] / 74 ms / 10 | 47.8 / 30 ms / 4 | 48.0 / 28 ms / 4 |
| timid2 | 49.9 [49.9 50.1 48.3] / 43 ms / 3 | 61.3 [62.3 60.0 61.3] / 25 ms / 2 | 58.5 / 25 ms / 3 | 57.1 / 25 ms / 3 |
| blast | 33.9 [34.0 33.9 32.0] / 43 ms / 10 | 41.8 [42.6 41.8 39.8] / 28 ms / 5 | 41.0 / 28 ms / 5 | 42.3 / 29 ms / 5 |

Average FPS within 0.1-4.9 of each other. Against v1 (entry below): timid first sight better (22.4
vs 12.5, worst 93 vs 226 ms), wallachia worse (14.7 vs 17.0, worst 123 vs 93 ms) and timid2 worse
(49.9 vs 56.7), although wallachia coverage rose from 596 to 618. Caches put back afterwards from
`results/wayd-2026-11-22/backup/` (byte-identical, checked after every offline test below too).
Why, offline (Dota closed; answer-key captures replayed one thread at a time against each variant's
Metal snapshot and blob; `replaycheck.sh`, `pass3check.sh`, `pairtest.sh`). Pipeline states built
from scratch, over 20 ms / over 5 ms, plus conversions:

| Replayed against | wallachia | timid | blast |
| --- | --- | --- | --- |
| set version 3 | 7 / 31, 0 | 11 / 41, 6 | 7 / 29, 0 |
| way D v1 | 13 / 54, 14 | 12 / 57, 21 | 14 / 57, 15 |
| way D v2 | 22 / 97, 7 | 19 / 97, 7 | 24 / 98, 8 |

- Not Apple's cache dropping states: a third pass over the whole v2 set that loads the installed
  blob built only 2 of 1,240,446 states from scratch (127 s), and the answer-key replays against the
  result did not change (22 / 19 / 24). A first reading that the cache kept only about 90% of a large
  set came from replaying slices (`--graphics-pipeline-range` from a non-zero start), which builds
  some states differently from a whole replay (on a 5,000-pipeline set: 41 slow on the first slice
  replay, 0 on a rerun, 0 on whole replays). Slice replays are not a valid retention test.
- MoltenVK takes the first cached MSL library whose used inputs and resources are a subset of the
  pipeline's (`MVKShaderModule.mm` `findShaderLibrary`, `SPIRVToMSLConverter.cpp` `matches`), so the
  Metal function a pipeline gets depends on the libraries already in the blob and their order.
- Pipeline layouts: the game's layout ends at the highest descriptor set its shaders use (set 3
  only when a shader uses it); 624 of wallachia's 625 follow this, against 525 with the set's old
  layout (always 4 sets). Derivable from the shaders; a rebuild with it (one pass, 704 s, as the app
  does) replayed no better (25 / 22 / 24 over 20 ms, 112 / 117 / 110 over 5 ms, against 22 / 19 / 24
  and 97 / 97 / 98 from the two-pass build without it), so it is not the cause.
- Per pipeline (wallachia's 618 key-covered pipelines' 588 candidates rebuilt alone, two passes, then
  each captured pipeline replayed alone): 32 covered pipelines still build a new Metal state (over
  8 ms against about 2.4 ms for a cached one; 31 over 20 ms), with no conversion.
  They differ from their candidates in depth-stencil state (the candidates always have
  depth test and write on); in the one pair of captured pipelines with the same key where one is fast
  and one slow, depth-stencil state is the only difference. But the same depth difference also occurs
  in fast pipelines, and the upstream MoltenVK source keeps depth state out of the Metal pipeline
  descriptor; the game's own MoltenVK 1.2.5 build was not read. Not explained yet.
- Engine output states (render-target formats, blend per pass) cannot come from the files: the
  pixel `.vcs` render state holds blend only for mod2x combos (translucent, additive and spritecard
  combos have blending off there) and no formats (VRF `VfxRenderStateInfoPixelShader`). The entry
  "Route 2 set built and measured" below says blend "is in the pixel shaders' render state"; it is
  not, except mod2x.
Verdict: REJECTED as built. More coverage by the key did not give fewer hitches: way D v2 is below
set version 3 in every first-sight window (1% low 14.7 vs 29.8 wallachia, 22.4 vs 29.2 timid, 49.9
vs 61.3 timid2, 33.9 vs 41.8 blast) and below v1 on wallachia; second runs equal. The key misses
part of what decides the Metal state (corrected 2026-11-23 in the v3 entry: the swap test points to
MoltenVK's order-dependent library pick, not depth-stencil) (32 of 618 on wallachia, depth-stencil related or a MoltenVK
build difference), and broader sets make a game pipeline more likely to land on a different library
than the rebuild used. Open: read the game's MoltenVK build for what enters the pipeline state
besides the upstream descriptor; the engine output-state and vertex-struct tables still have no
file source.

---

## 2026-11-23 - Invoker (way D): full-state set from draw calls, skins, maps and particle renderers (44 game starts) - NOT YET (better than route 2, worse than set version 3)
Hypothesis: the pair explosion of the entry below comes from options the engine fixes per draw
(skinning, morph, pass) and per renderer; with those rules a set holding the exact Metal state
(both shaders, vertex layout, colour formats, blend and mask) fits at a size the rebuild can take.
Change (and how to revert): `src/VcsExport.cs` writes more (revert: drop the additions):
`drawcalls.tsv` gains the mesh's bone weights per vertex (`m_skeleton.m_nBoneWeightCount`), bone
count, morphs, compressed normals and draw flags; new `matgroups.tsv` (each model's material groups,
the skins cosmetic styles switch to), `matparams.tsv` (material parameters) and
`particlemodels.tsv` (models a particle model renderer draws, with its override material). The map
packages (`game/dota/maps/*.vpk` without the old `dota_NNN` ones) are read too (world meshes, 28,037
draw calls). Prototype in `results/wayd-2026-11-22/` (git-ignored); nothing in the app yet.
Scenario: build 6988 (analysis 2026-11-22, game runs 2026-11-23); the user's capture (1,224 pipelines) used only to learn two stand-in tables
(output states per shader family and pass settings; engine-made vertex buffers per family and input
signature), wallachia (625) held out as the answer key.
Result (rules, each checked against the answer key):
- Vertex dynamic options are the mesh's: `D_BLEND_WEIGHT_COUNT` = bone weights per vertex when the
  layout has blend indices, `D_MORPH`, `D_COMPRESSED_NORMALS_AND_TANGENTS`; single-bone models are also
  drawn unskinned. The two stages agree on the dynamic options both files have (except
  `D_NORMAL_MAP`, `D_BAKE_GRASS`); pixel options (cloak, colour warp...) stay free.
- Run-time settings: forward or depth pass only, tools off, `S_SHADER_QUALITY` from the user's
  `video.txt` (`setting.shaderquality`). Depth-pass pixel shaders are drawn with the forward vertex
  shader and drop the material's feature settings (masks, detail); translucent materials also get
  `S_ALLOW_LIGHTING_ON_TRANSLUCENT`, which the engine sets.
- Layout: the pipeline declares the mesh fields before the instance index, with the mesh's stride;
  the engine may re-encode float2 texcoords to 16 bits (later fields 4 bytes back); multiblend (world)
  declares fields in semantic order (position, texcoords by index, normal). Integer inputs need
  formats of the same signedness (Metal rejects uint4 from a signed format). Overlay shaders drawn on
  any model (solidcolor) get every mesh layout that fits.
- Particles: `S_PARTICLE_ORIENTATION` from `m_nOrientationType` (trails without one: 0, 2, 3, 4),
  fog / fog-of-war tint / global light / animate-in-FPS from the renderer's fields; depth, tools,
  reverse depth, opaque, no-normal and V-clamp settings 0 (all real ones are). 244,089 pairs -> 11,000.
- Sizes: (vertex, pixel, layout) triples from draw calls 541,706 (entry below) -> 42,299.
Coverage of wallachia's 625 pipelines, exact Metal state (both shaders, full vertex input, colour
formats, depth/stencil format, blend and write mask): 596 (95.4%) with 311,327 candidate pipelines
(hero 197 of 200, global_lit_simple 109 of 122, spritecard 167 of 173, others 123 of 130). For
comparison: the route-2 set 19, set version 3 619. The 29 misses (`results/wayd-2026-11-22/coverage.txt`):
global_lit_simple 13 (10 pairs from materials nothing names, 3 layouts), spritecard 6 (particle
settings that differ from the renderer's fields), solidcolor 4 and hero 3 (layouts with the other
16-bit texcoord encoding), crystal, cables and grasstile_preview 1 each.
Rebuild, offline (Dota closed; Dota's Metal cache backed up to `results/wayd-2026-11-22/backup/`
and emptied first; the app's rebuild helper, 8 threads): the 311,327-pipeline database (10,426
modules, 376 MB) replays in **537 s** with 0 failures; blob 215 MiB, Apple's cache 495 MiB
(`results/wayd-2026-11-22/rebuild-wayd.txt`; sizes here and below in MiB as `du` prints them). A random
20,000-pipeline sample alone took 223-229 s (8 or 12 threads alike; two processes on halves 171 s,
both converting the shared modules), so throughput grows with the set's sharing (about 580
pipelines/s for the whole set). After the pass, re-replaying random samples showed 1.5% of the
pipeline states built again from scratch (over 20 ms; cached ones about 0.1-0.3 ms); a second pass
over the whole set took 69 s and left 2 of 311,327 slow, Apple's cache at 525 MiB. So a rebuild of
about 10 minutes (two passes) fills it. `AGX: exceeded compiled variants footprint limit` prints
once at every replay's exit; the cache still grows past it (no cap seen at 525 MiB).
In-game series (36 measured runs + 6 first starts, 2026-11-23, Steam in Offline Mode, user's video
settings, screen unlocked; `results/wayd-2026-11-22/run-wayd.sh`): per cycle and variant the
variant's blob and the game's own index installed and Dota's Metal cache put back as that variant's
rebuild left it (snapshots in `results/wayd-2026-11-22/snap/`), first start (`+quit` with the timid
replay loaded), then first
sight of wallachia, timid and timid2, then each again. D = way D (311,327 pipelines, rebuild 537 +
69 s, blob 215 MiB, Apple cache 525 MiB); H = set version 3 from the app's `--rebuild` (about
62,515 pipelines, 636 s, blob 271 MiB = the 284 MB of the fix-2 entry, Apple cache 631 MiB). First start: D 440-448 s, H 467 s. Median of 3
(1% low FPS / worst frame / hitches; per-cycle 1% lows in brackets):

| Window | D first sight | H first sight | D second run | H second run |
| --- | --- | --- | --- | --- |
| wallachia | 17.0 [16.9 17.0 17.1] / 93 ms / 20 | 30.0 [30.1 30.0 29.2] / 44 ms / 11 | 46.6 / 29 ms / 4 | 42.5 / 44 ms / 5 |
| timid | 12.5 [12.7 12.3 12.5] / 226 ms / 13 | 28.3 [28.6 28.3 28.0] / 74 ms / 10 | 39.6 / 50 ms / 7 | 48.2 / 29 ms / 4 |
| timid2 | 56.7 / 25 ms / 3 | 61.0 / 24 ms / 2 | 59.0 / 25 ms / 2 | 59.9 / 25 ms / 3 |

Average FPS within 0.1-4.1 of each other everywhere. Set version 3's first-sight wallachia 1% low
(29.2-30.1) is a little above the earlier series' 28.7-29.5. Caches put back afterwards from
`results/wayd-2026-11-22/backup/` (byte-identical). MoltenVK per-stage key coverage of way D (key
model of the route-2 entry): wallachia 608 of 625 with both stages, capture 1,182 of 1,224.
Logged first-sight wallachia run with D (MoltenVK activity log, `experiments/mvk-hitches.py`; 1% low
16.5 as unlogged; worst 99 ms and 19 hitches against 91-94 ms and 20-23 unlogged): in the window
229 pipeline-state builds taking 596 ms in all and 10 MoltenVK conversions (SPIR-V to MSL 29 ms,
library compiles 148 ms). For reference, one logged run of the capture plus the predicted set (P,
before fix 1, wallachia diagnosis entry): 226 builds, 325 ms; set version 3 itself was not logged.
16 of the 19 hitch frames hold pipeline builds (0.9-65 ms per frame; 4 of them also library
compiles); 3 show no logged CPU work. At load the run compiles about 15,460 cached conversions
into libraries (about 2.1 s).
Verdict: NOT YET. The derivation works far better than route 2 (wallachia first sight 17.0, median of 3, vs 6.3 from
route 2's single cycle)
and costs less to rebuild than set version 3 (606 s vs 636 s, smaller caches), but first sight is
still clearly worse than set version 3 (wallachia 17.0 vs 30.0, timid 12.5 vs 28.3): the remaining
misses (29 Metal states and 17 pipelines with a missing conversion by the key model, 10 conversions
in the logged window, of wallachia's 625; more for timid, which no rule
was checked against) each cost a hitch frame. The rules were tuned on wallachia's misses, so its
95.4% is optimistic; timid's larger gap says so too. To reach set version 3 the misses need closing
with an answer key the rules were not tuned on, and the two stand-in tables replaced (see Open).
Open before this can ship: the two stand-in tables were learned from the capture; the product needs
them as engine-convention rules (pass -> render targets and blend; engine vertex buffers) or derived
from the files. Unreferenced econ materials (cosmetics whose materials no model, skin or particle
names) are not covered.

---

## 2026-11-22 - Oracle (route 2) with the full render state: what Metal needs, and why it does not fit (no game run) - STOPPED
Hypothesis: with the user's acceptance of a 20-30 minute first start, the route-2 set can carry
the full render state Metal compiles pipelines from, predicted from the install plus engine rules.
Change (and how to revert): none in the app; prototype `fullstate.py`, `build_full.py`,
`rules_learn.py` and `rules.json` in `results/route2-2026-11-22/` (rules learned from the user's
capture only; wallachia held out).
Result:
- Which parts make Metal build a pipeline state from scratch (replay of one pipeline after a warm
  run: 2.5 ms; each variant differs in one part): blend mode 47 ms, colour write mask 48 ms, colour
  format 47 ms, one vertex attribute format 37 ms, vertex stride 37 ms; depth write and cull mode
  2.5 ms. So vertex layout, colour format, blend and mask must all be exact.
- Rules (learned from the capture, tested on wallachia): exact vertex input for 80% of wallachia's
  pipelines (28 engine structs for particle and screen-space buffers, top 3 mesh layouts otherwise),
  colour format always among the ones enumerated per shader family, blend and mask exact for 91%;
  all three for 75% (467 of 625).
- But Metal's state also names both shaders, and the route-2 selection keeps one vertex shader per
  pixel shader interface (enough for MoltenVK's conversions). A full-state set built that way
  (115,509 pipelines) has the exact Metal state of only 25 of the capture's 1,224 pipelines and 19
  of wallachia's 625 (set version 3: 1,224 and 619): 590 of wallachia's 625 vertex/pixel pairs are
  not in it at all.
- All pairs the pairing rule allows, from the predicted modules: 1,515,270 (hero 976,360,
  global_lit_simple 241,018, spritecard 240,024), and even they hold only 581 of the capture's 696
  real pairs and 350 of wallachia's 435 (83% / 80%): hero vertex and pixel dynamic combos (skinning,
  cloak, colour warp...) combine freely in the files, while the game picks one per draw.
Verdict: STOPPED. A capture-free set with the exact Metal state is out of reach at any acceptable
size: before the render state is even multiplied in, the exact shader pairs alone run to about
1.5 million candidates with 80% coverage. What a capture gives that the files do not is which
vertex and pixel combos the game actually draws together. The only file-side source of that is the
draw calls (model + material), combined with the run-time dynamic options; not attempted.
Follow-up, the same day (user: "Try draw-call pairs"; `dcpair.py`): pairs from the 34,491 draw
calls. Material -> base static combo of both stages (materials.tsv), expanded over the run-time pass
settings both files share; the vertex variant must fit the draw call's mesh layout at its slots
(slot = position in the layout, instance index right after the declared fields). `VcsExport`
`VCS_DYNAMICS=1` writes every combo's dynamic settings (599,410 rows).
- Without dynamic agreement: 541,706 (vertex, pixel, layout) triples, 251,695 pairs (hero 347,400
  triples). Every real hero pair is among them (capture 515 of 515, wallachia 200 of 200), with
  the exact layout for 486 and 197; global_lit_simple 167 of 208 and 96 of 122.
- Requiring the two stages to agree on the dynamic options both files have (D_DETAIL_2 ...):
  333,290 triples (hero 183,076, global_lit_simple 139,026); hero still 486 / 197 exact, but
  global_lit_simple drops to 65 / 36 (its real pairs disagree on shared options).
- Hero pixel shaders use the run-time options in real play (wallachia: cloak in 40 of 200, colour
  warp in 78), so they cannot be left out.
- Correction to the estimate above: the first game start compiles the converted shaders (Metal
  libraries); the route-2 set's first start took 455 s with 22,204 pipelines against set version 3's
  471-486 s with 62,515, so the cost of more pipelines lands on the rebuild (Metal pipeline states),
  not the first start. Rebuild throughput measured so far: about 110 pipelines/s (set version 3)
  to 400/s (route 2, simple states).
Estimate (not measured): with particles and colour formats added, an exact-pair full-state set is
of the order of 0.5-1 million pipelines: a rebuild of roughly 0.5-2.5 hours after each update, and
an Apple cache of several GB.

---

## 2026-11-22 - Oracle (route 2), full render state: the vertex slot question (no game run) - GO for mesh shaders
Context: the user rejected the per-user capture completely (it never covers everything: cosmetics
left 42% of pipelines unseen, entry of 2026-11-21) and ruled out any in-game warm-up as a product
feature. Route 2 needs the full render state (entry below); the riskiest part was which vertex
input slot gets which mesh attribute.
Change (and how to revert): `VcsExport` gains `VCS_MODE=meshes` (every model's vertex buffers:
stride and layout fields, in order) and reads public fields as well as properties. Nothing else.
Result:
- Slots are not fixed per semantic, not even within one shader file: in `depth_only_vulkan_50_vs`
  the instance index is at slot 2 in one variant and 3 in another with the same input signature.
  A constraint search for one slot per semantic and file has no solution for the main files.
- Slots are the attribute's position in the mesh's full vertex layout, unused attributes included
  (the real pipelines declare them too). The game's 18,738 models (read in 11 s) have 32,237 vertex
  buffers with 59 distinct layouts. 762 of the capture's 1,270 pipelines and 353 of wallachia's 642
  use exactly one of them as binding 0 (formats, offsets, stride), with slots 0..n-1 in all but one.
- Not from model files: the particle corner buffer (one float2, stride 8: 346 + 175 pipelines),
  the screen-space buffers (float4 x 3 or x 9, stride 48 or 144), and some layouts that look like a
  mesh layout with unused fields left out (position, texcoord, tangent frame at stride 24).
Verdict: GO for mesh shaders; the engine-made buffers of particles and screen space still need a
rule (they are few and fixed).
Follow-up: predicting the exact layout of a mesh vertex shader from the install alone
(`meshlay.py`): candidates are the 59 mesh layouts that feed every input the shader reads with a
matching type at its slot, with exactly as many fields as the slot of the shader's instance index
(the instance index follows the mesh fields in 759 of 763 pipelines). The real layout is among
them for 744 of 763 mesh pipelines of the capture (97.5%) and 342 of 353 of wallachia's, with 4.6
candidates on average (median 5). Linking draw calls (34,491, with material and vertex buffer;
`VCS_MODE=meshes` writes `drawcalls.tsv`) to shader files barely narrows it (4.3); linking to
static combos does not work, because materials name the base combo and pipelines use the pass
variants.
Follow-up: the rest of the pixel side, from the install alone:
- `VCS_RENDERSTATE=1` (VcsExport) writes each pixel shader combo's blend state of render target 0
  (544,501 rows). It matches the real pipeline's blend for only 434 of 935 capture pipelines (46%):
  the engine sets blending at run time (material and pass). The colour write mask is often 7 (no
  alpha) where the file says "All"; the file's sRGB-write flag is false everywhere.
- The same pixel shader combo is drawn into several colour formats (43, 97, 50: different render
  targets of the frame). Per (pixel file, static settings): 1 output state (format, depth format,
  blend, mask) for 103 of 174, 2-5 for the rest; what varies is mostly the format (62), then blend.
- Ranking a mesh vertex shader's candidate layouts by how often the game's models of that shader
  file use them: the most common is right for 53% (capture) / 57% (wallachia), the top two for
  91% / 88%, the top three for 96% / 93%.
Estimate (not measured): covering the full state this way multiplies the route-2 set by about
2 (layouts) x 2-3 (colour formats) x 1.5 (blend), about 6-9x, so roughly 130,000-200,000 pipelines
instead of 22,204, and a first game start after each rebuild of tens of minutes.

---

## 2026-11-22 - Oracle (route 2) set built and measured: conversions covered, Metal pipeline states not (8 game runs) - REJECTED as built
Hypothesis: a pipeline set derived from the install alone (rules in the entry below and its
follow-up) gives first-sight results close to set version 3, with no capture.
Change (and how to revert): none persistent; prototype in `results/route2-2026-11-22/` (Python:
`simulate.py`, `generate.py`, `build.py`, `vingen.py`; `makefoz.sh`), its blob installed by hand for
the runs and the pre-series backup put back afterwards (pair, Metal cache and app caches
byte-identical; the game had rewritten its own `shaders.cache` during the runs, also put back).
Code kept for a later attempt, not used by the app: `src/launcher/Route2.swift` (Swift port, not
compiled into the app), `fozsynth write` (database from JSON records and SPIR-V files),
`VcsExport` `VCS_INPUTS=1` (vertex input signatures), `Predict.swift` without a template (all
files' settings expanded, particle settings for every particle shader file; with a template the
output is unchanged: 17,586 modules).
Scenario / settings / build: build 6988, Steam in Offline Mode, user's video settings, screen
unlocked. Offline, with captures used only as answers:
- Further rules found: vertex input (as MoltenVK's conversion sees it) from the vertex shader's
  SPIR-V input types and its `.vcs` input signature (real key among about 7 candidates for 99.3%
  of the capture's pipelines and 99.7% of wallachia's); vertex buffer count from the signature
  (2 screen space, 3 instanced meshes and particles, +1 with morph or flags; 1,223 of 1,224);
  vertex/pixel pairing by the static settings both files share, minus settings a file's code does
  not depend on (derived: hero vs ignores S_ALPHA_TEST, S_TRANSLUCENT, S_SHADER_QUALITY); render
  context from shader kind and pass (only 3 contexts exist in the captures); set 3 read from the
  game's own `shaders.cache` (identical to the capture's).
- Replay tests of single changes (`results/route2-2026-11-22`, key test): a fourth vertex buffer,
  no colour attachment, no depth, or no stencil each make MoltenVK convert both stages again;
  blend, cull mode and the colour format (97 or 50 instead of 43) do not.
- Predictor without a template: 22,407 modules; covers 471 of the capture's 480 used modules and
  353 of wallachia's 358 (with the capture's run-time settings only: 450 and 335).
- The set as measured: 22,204 pipelines (after cutting particle variants; an earlier 78,602-pipeline
  version gave a 1.49 GB blob and 7,287 failures from mismatched vertex/pixel interfaces, fixed),
  replay 56 s, 0 failures, blob 304 MB. By MoltenVK's per-stage key it covers 1,155 of the
  capture's 1,224 pipelines (94.4%) and 589 of wallachia's 625 (94.2%); set version 3 covers all.
Result (one cycle; the series was stopped after it, warm-up start 455 s):

| Window, first sight | Route 2: 1% low / worst frame | Set version 3 (fix-2 series): 1% low / worst frame |
| --- | --- | --- |
| wallachia | 6.3 / 393 ms | 29.2 / 43 ms |
| timid (after wallachia) | 7.6 / 382 ms | 28.5 / 77 ms |

Warm runs: wallachia 45.5, timid 40.4 (version 3: 46.0, 48.4). A logged route-2 wallachia run
after a fresh warm-up: 16 conversions in the window, but 231 Metal pipeline-state builds taking
3,150 ms in all (the capture plus the predicted set, P, in the wallachia diagnosis: 226 builds, 325 ms). So MoltenVK's conversions
were found in the cache, as the key model said; what is missing is Metal's pipeline states. They
depend on the whole render state (exact vertex formats, offsets and strides, colour formats,
blending, depth format), which route 2 set to fixed defaults; with a capture, the warm-up start
builds the real states into Apple's cache.

Verdict: REJECTED as built: worse than the capture alone on first sight. Route 2 needs the full
render state as the game builds it, not only MoltenVK's key. Measured in the captures: most vertex
shaders appear with one exact vertex layout (124 of 167), most pixel shaders with one or two
output states (272 of 308), and three colour formats (43, 97, 50) cover almost all. Open, each a
derivation still to find: which input location gets which mesh attribute (the compiler assigns
locations per shader; no metadata found), the meshes' vertex formats (readable from the model
files), and the colour format and blend per pass (blend is in the pixel shaders' render state in
the `.vcs` files; corrected 2026-11-23: only for mod2x combos, see the way D v2 entry).

---

## 2026-11-22 - Oracle (route 2, no capture): what follows from the install alone (no game run) - IN PROGRESS
Hypothesis: the parts of a pipeline the synthesis takes from the user's capture (layout, vertex
input, render context, which vertex and pixel shaders go together) can be derived from the
install plus small engine tables that do not change between builds, so no capture is needed.
Change (and how to revert): none; analysis only. Scripts in `results/route2-2026-11-22/`
(`reflect.py`: descriptor bindings and vertex inputs from SPIR-V). Test data: the user's capture
(build 6988, 1,270 pipelines) and the wallachia capture-hook run (642 pipelines), used only as
answers to check against.
Result:
- **Stable across builds:** all 99 descriptor-set layouts and 151 pipeline layouts of the 6987 and
  6988 captures are identical by content.
- **Layouts follow from the shaders:** every vertex+pixel module pair has exactly one layout (715
  of 715). For each set, the layout is the smallest of the 99 set layouts that holds the bindings
  the two shaders declare (type and stage): right for 4,508 of 4,509 sets, 1,184 of 1,185
  pipelines (39 skipped: SPIR-V not extracted; 46 not vertex+pixel). The layouts themselves are
  not the shaders' bindings alone (1,071 of 1,185 have extra bindings and broader stage flags).
- **Vertex input:** the template's 47 vertex-input layouts hold every one wallachia used (632 of
  632). For each vertex shader the real one is always among the library entries that supply its
  inputs with the right type class (on average 9.4 candidates; 3.5 if the locations must match
  exactly, which misses 102 of 632).
- **Pairing vertex and pixel shaders is the hard part.** Matching static settings on the keys both
  files share, with per-family exceptions learned from the capture (alpha test, specular, normal
  map, render pass), generates 1,168 of 1,185 real pairs, but 1,482,619 pairs in all from the
  predicted modules (hero 559,200, particles 532,968, global_lit_simple 385,400), before vertex
  inputs and contexts. Pairing through materials (each material names both static combos) is
  tight (644 static pairs) but explains only 560 of 1,224 real pairs, with run-time keys aside.
- Limits: the predicted modules used are still the version from the user's capture (its run-time
  setting tuples); render contexts (attachments, blend, depth) per shader family not analysed yet.

Verdict: IN PROGRESS. Layouts and vertex inputs: solved by rule plus two small tables (99 set
layouts, 47 vertex inputs) that hold no shader code. Open: a pairing rule that is both tight and
complete, the run-time settings without a capture, render contexts, and whether such tables may
be published (they are data read from the game's pipelines).

Follow-up the same day (user's decision: ship no tables, derive everything on the Mac):
- **Sets 0 and 1 are exactly the pipeline's own shaders' bindings:** binding numbers equal in
  1,180 of 1,180 pipelines (both sets); type, count and stage flags (the stages that use the
  binding) equal for 7,723 of 7,723 bindings. Set 2 is always the empty layout; no pipeline has push
  constants.
- **Set 3 is one global layout (19 bindings) in every pipeline.** The union over all 132,257 SPIR-V
  modules of the install (all extracted in 15 s, reflected in 6 s, `allunion.py`) does not
  reproduce it: bindings 14 and 35 are declared only by shaders of other program types, and
  several stage flags differ (for example binding 2: union fragment only, layout vertex+fragment).
  Stage flags change MoltenVK's per-stage Metal indices, so set 3 must be exact.
- **The stock game's own `shaders.cache` holds the layout table** (decoded with
  `experiments/shadercache_index.py`, output `game-shaders-cache-index.txt`): 209 pipeline layouts and 101 set
  layouts, among them set 3 with exactly the capture's 19 bindings, types and stage flags. That
  file is written by the unmodified game on the user's Mac (no hook, no capture), so it is a legal
  source for set 3 and for checking derived layouts. Not checked yet: whether it exists before the
  first game start and whether the app's rebuild ever replaces it.
- **Vertex input, by MoltenVK's key** (attribute location, binding, integer class, buffer count):
  no per-location convention (location 3, for example, is binding 0 UINT8 in 852 pipelines and
  binding 1 in 855), but each vertex shader determines its key: one key for 162 of 170 vertex
  shaders, two for 8 (template and wallachia together). So the key follows from the shader; how
  to compute it without a library is open (vertex semantics in the `.vcs` files plus the meshes'
  vertex formats are the candidates).


---

## 2026-11-22 - Rubick (set version 3): Fix 2 measured: hero pixel shaders in every layout, one per MoltenVK key (30 game runs) - KEEP
Hypothesis: the deduplicated hero swaps (entry below: 31,065 pipelines, about +7 min estimated)
remove wallachia's remaining worst frames without costing timid or warm runs.
Change (and how to revert): `fozsynth --wide-swaps hero_vulkan_50_ps.vcs --wide-dedup` (dedup by
`msl_key` in `fozsynth.cpp`, the C++ form of `mslkey.py`; same 31,065 pipelines as the Python count).
Made the app's default afterwards: `predictedSetVersion` 2 -> 3; `defaults write
local.dota-2-launcher wideHeroSwaps -bool false` gives set version 2 again.
Scenario / settings / build: build 6988, Steam in Offline Mode, user's video settings, screen
unlocked, AC power. Rebuild check first: 62,515 pipelines replayed, 0 failed, 0 shader libraries
failed. Then `results/fix2-2026-11-22/run-fix2.sh`: 3 cycles, alternating H (version 2 + the swaps)
and N (version 2), same procedure as fix 1 (Metal cache emptied, `--rebuild`, warm-up start
`+quit`, wallachia first sight, timid first sight, each once more warm). 6 warm-up starts, 24
measured runs (`results/fix2-2026-11-22/summary.tsv`). During N's cycle-2 warm-up start the user
was cleaning up disk space (that warm-up: 414 s against 389 s in cycles 1 and 3; its measured runs
are in line with the other cycles).
Result:

| | H (version 3) | N (version 2) |
| --- | --- | --- |
| Pipelines replayed | 62,515 | 31,450 |
| Rebuild (Metal cache emptied) | 639 s (all three) | 520-528 s |
| Warm-up start | 471-486 s | 389 s (414 s during the cleanup) |
| MoltenVK cache | 284 MB | 204 MB |

| Window | Runs | Variant | Avg FPS | 1% low | 0.1% low | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- | --- | --- |
| wallachia | first sight (3) | **H** | 92.9 | **29.2 (28.7-29.5)** | **23.0** | **43.4 (42.8-44.1)** | 12.0 |
| wallachia | first sight (3) | N | 91.3 | 21.2 (20.9-21.6) | 7.6 | 131.3 (126.4-135.2) | 12.7 |
| timid (after wallachia) | first sight (3) | H | 93.7 | 28.5 (28.0-29.0) | 13.0 | 77.1 (76.5-77.6) | 10.0 |
| timid (after wallachia) | first sight (3) | N | 94.0 | 28.1 (27.6-28.9) | 13.7 | 73.0 (72.2-73.9) | 11.3 |
| wallachia | warm (3) | H / N | 95.0 / 94.5 | 46.0 / 45.3 | 32.9 / 31.7 | 30.7 / 31.6 | 4.0 / 4.3 |
| timid | warm (3) | H / N | 95.9 / 95.4 | 48.4 / 47.6 | 36.0 / 34.1 | 27.8 / 29.3 | 4.0 / 4.3 |

- Wallachia first sight: the worst pair is gone in every H cycle (89936: 9-10 ms against 37-39;
  89937: 10-11 ms against 126-135). The worst frames left are the pipeline-state builds of about
  40-44 ms (89702, 89741/89742, 89784, 89913), equal in both variants. 1% low +8.0, 0.1% low 7.6 -> 23.0.
- Timid first sight: 1% low unchanged (28.5 against 28.1, ranges overlap); worst frame about +4 ms
  (76.5-77.6 against 72.2-73.9) and 0.1% low 13.0 against 13.7, in all 3 cycles.
- Warm runs equal within spread.
- Cost: rebuild about +2 min (10.7 min in all), first start about +1.5 min (about 8 min).
- Limits: the gap was diagnosed on wallachia and measured on it, so the gain may be specific to
  this window; timid did not change. A third window neither fix looked at is not measured yet. No
  capture-only variant in this series. One build, one template, one Mac; timedemo numbers.

Verdict: KEEP (set version 3, app default). Large repeatable first-sight gain on wallachia; timid's
1% low and warm runs unchanged, timid's worst frame about 4 ms longer; for about 3.5 min more in rebuild plus first start. Open: a third unseen
window; the 40 ms pipeline-state frames (full-state swaps, 141,081 pipelines instead of 31,065, might cover them).

---

## 2026-11-22 - Fix 2 counted: wider pixel-shader swaps (no game run) - verdict superseded: the deduplicated hero subset was built and measured (entry above; measured cost +2 / +1.5 min, not the +7 min estimated here)
Hypothesis: wallachia's remaining worst frame (89937) comes from pipelines that pair a cached
shader with a cached context in a way no template pipeline does; a rule that makes those pairings
covers them at an acceptable size.
Change (and how to revert): `fozsynth --wide-swaps <file>[,<file>]` (experiment only, off by
default; the app does not pass it): every template pipeline whose pixel shader comes from the
listed file gets every other pixel shader of that file (template or predicted) swapped in, whatever
layout it was seen with, kept if the failure check accepts it. Nothing else changed.
Scenario / settings / build: build 6988, template `captures/dota-6988.foz`, the step-2 inputs
(`results/synth-2026-11-21/`); wallachia's pipelines from the capture-hook run (entry
"Wallachia's missing pipelines named"); the fix-1 set (set version 2) as the base.
Key used: MoltenVK reuses a converted shader when the SPIR-V and the conversion options match
(source read at MoltenVK fd418aa7, `MVKPipeline.mm` `initShaderConversionConfig`,
`SPIRVToMSLConverter.cpp` `matches`): the shaders (for the pixel shader also the paired vertex
shader's outputs), the layout, vertex attribute location / binding / integer class, the implicit
vertex buffer count, which colour attachments are present, depth / stencil present,
alpha-to-coverage, sample mask and sample shading, point topology, rasterizer discard, view mask.
Blend, depth tests, sample count and exact formats do not matter. Approximated in
`results/fix2-count-2026-11-22/mslkey.py`. Check of the approximation against the logged
wallachia runs: it predicts 6 conversions with the capture alone and 5 with set version 1, where
10 and 8 were measured; it ranks the caches correctly but undercounts.
Result:
- With this key, 4 of wallachia's pipelines still need a conversion with set version 2 (3 hero,
  1 particle). In all 4 every part is cached; only that pixel shader in that context is not.
  The existing recombination swaps a pixel shader only into layouts it was seen with, which is why
  it misses them.

| Rule (before the failure check) | Candidates | New by MoltenVK key | Covers |
| --- | --- | --- | --- |
| hero ps, layouts it is cached with | - | 8,291 | 1 of 4 |
| hero ps, any layout | 507,744 pipelines | 90,383 | 3 of 4 |
| particle ps, layouts it is cached with | - | 21,166 | 1 of 4 |
| particle ps, any layout | 2,878,248 pipelines | 337,774 | 1 of 4 |

- After the failure check (`fozsynth --wide-swaps`): hero any layout keeps 141,081 new pipelines
  (31,065 new MoltenVK keys), and covers the 3 hero conversions; particle any layout keeps 129,629
  (85,347 new keys) and covers the 1 particle conversion. Set version 2 has 30,178 synthesized
  pipelines (19,689 keys).
- Cost, extrapolated linearly from set version 2 (replay about 68 pipelines/s, first start about
  80/s; not measured): hero with all 141,081 pipelines: rebuild and first start each about
  30-35 min longer. Hero with one pipeline per new MoltenVK key (31,065): each about 7 min longer,
  but that only saves the conversion and the library compile; Metal's pipeline-state build keys on
  the whole state, so those pipelines would still be built at first sight (36-40 ms frames, as in
  the step-6 diagnosis).
- Limits: no game run; the key is approximate (it undercounts); "covers" is by that key; the
  gain on 89937 is not known.

Verdict: NOT BUILT. Hero any-layout swaps would cover the 3 hero conversions, but at 4.7x the
current set (or a key-deduplicated subset with unknown effect), for one 120-134 ms frame on one
window. Worth it only with a measured gain; the cheapest test is the deduplicated hero subset
(about +7 min per rebuild and first start), measured like fix 1.

---

## 2026-11-22 - Rubick (set version 2): Clones only into templates that pass the failure check (fix 1, 30 game runs) - KEEP
Hypothesis: a predicted shader whose closest template pipelines fail the binding / varying /
attribute check gets no pipeline at all (wallachia's hero pixel shader, entry below); cloning it
into the closest templates that pass the check instead covers it and others like it.
Change (and how to revert): `src/fozsynth.cpp` takes, per predicted shader, the N closest
templates whose clone passes the failure check (before: the N closest, then dropped if they
failed). `--closest-clones` restores the old rule; in the app `defaults write
local.dota-2-launcher closestClones -bool true` (for A/B tests). `predictedSetVersion` 1 -> 2,
so caches built with the old rule are rebuilt.
Scenario / settings / build: build 6988, Steam in Offline Mode, user's video settings, screen
unlocked, AC power. Offline check first (`fozsynth` on the step-2 inputs, no game): the old rule
gives exactly the step-4 set (24,339 pipelines; same modules as `checked.foz`). Then
`results/fix1-2026-11-22/run-fix1.sh`: 3 cycles, alternating N (new rule) and O (old rule); per
cycle: Metal cache emptied, app `--rebuild`, warm-up start (`+quit`), wallachia first sight, timid
first sight (now after wallachia), then each once more (warm). 6 warm-up starts, 24 measured runs
(`results/fix1-2026-11-22/summary.tsv`).
Result:

| | N (new rule) | O (old rule) |
| --- | --- | --- |
| Synthesized pipelines kept / dropped by the check | 30,178 / 1,600 | 24,339 / 21,853 |
| Predicted shaders with at least one pipeline (`offline-counts.txt`) | 8,281 | 5,688 |
| Rebuild (Metal cache emptied) | 518-522 s, 0 failures, blob 204 MB | 367-369 s, blob 146 MB |
| Warm-up start (first start after the rebuild) | 387-394 s | 267-272 s |

| Window | Runs | Variant | Avg FPS | 1% low | 0.1% low | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- | --- | --- |
| wallachia | first sight (3) | **N** | 91.0 | **21.6 (21.4-21.7)** | 8.0 | 125.8 (120.9-134.3) | 14.0 |
| wallachia | first sight (3) | O | 90.5 | 18.4 (18.1-18.9) | 7.5 | 133.7 (123.3-139.4) | 12.0 |
| timid (after wallachia) | first sight (3) | **N** | 94.0 | **28.1 (27.7-28.6)** | 13.8 | 72.7 (71.8-73.6) | 10.7 |
| timid (after wallachia) | first sight (3) | O | 93.3 | 24.6 (24.4-24.9) | 13.5 | 73.9 (72.4-75.0) | 10.3 |
| wallachia | warm (3) | N / O | 95.0 / 94.1 | 45.1 / 44.9 | 32.2 / 32.8 | 31.1 / 30.6 | 4.3 / 4.3 |
| timid | warm (3) | N / O | 95.7 / 95.6 | 47.2 / 46.0 | 33.1 / 34.2 | 30.3 / 29.3 | 4.3 / 5.0 |

- First sight 1% low: +3.2 (wallachia) and +3.5 (timid), ranges not overlapping, in every cycle.
- Wallachia's worst pair: 89936 went from 123-139 ms (O) to 36-38 ms (N) in all three cycles;
  89937 stays (N 121-134, O 103-110 ms), so the worst frame barely moved. The extra 40 ms frames of
  the predicted set (89784, 89913) are the same in both. Wallachia's hitch count 2 higher with N (frames over
  twice the median; timid 10.7 against 10.3; 89754 at 30-32 ms in N against 11-12 in O).
- Warm runs equal within run-to-run spread.
- Cost: rebuild about 2.5 min longer (about 8.7 min), first start about 2 min longer (about 6.5 min);
  about 4.5 min more in all. Apple's Metal cache after the last O cycle (rebuild, warm-up, 4 runs):
  508 MB (`du -sh`; the 362 MB of plan open point 3 was after the first start only); not measured for N.
- Limits: no capture-only variant in this series, so the gain is over the old set, not over
  the capture alone; timid ran after wallachia here (step 6 ran it first), so its numbers are not comparable
  with step 6's; one game build, one template, one Mac; timedemo numbers.

Verdict: KEEP (default in the app). Repeatable first-sight gain on both windows at no warm cost;
the price is a longer rebuild and first start. 89937 is still open (new pairings of cached hero
shaders, entry below: fix 2).

---

## 2026-11-22 - Wallachia's missing pipelines named (one capture-hook run) - predictor gap is pairing, not shaders
Hypothesis: the 7-8 conversions in wallachia's worst frames (entry below) are shaders the
predictor does not list; a capture of that window names them.
Change (and how to revert): none persistent. One offline run of wallachia with
`INJECT=src/capture-hook/bin/libfozcapture.dylib experiments/bench.sh` (Steam in Offline Mode);
cache pair unchanged afterwards, Metal cache put back from `results/step6-2026-11-22/backup/`.
Compared: the run's capture against the template (`captures/dota-6988.foz`) and the step-4
checked set (`results/prefilter-2026-11-22/checked.foz`, the same set P replays). Lists in
`results/wallachia-missing-2026-11-22/`.
Scenario / settings / build: build 6988, user's video settings, replay 8783006717 whole window.
Result:
- The run created 642 graphics pipelines from 358 shader modules. 3 modules are not in the
  template; 1 of them is in neither set. 8 pipelines (by Fossilize hash) are in neither set,
  matching the 8 conversions of the logged P run (A's other 2 conversions at 89846 are a
  predicted shader P covers).
- What the 8 are: 7 use the hero shader (`hero_vulkan_50_vs` statics 385/1921 with dynamic combos
  8, 9, 27, 28, 29, 49 or 69; `hero_vulkan_50_ps` statics 133505, 135553, 135617), 1 the particle
  shader (`spritecard_vulkan_50` vs static 8, ps static 497920). All render to colour format 43
  (R8G8B8A8_SRGB); all their pipeline layouts are in the template.
- 6 of the 8 use only shader modules already cached (5 from the template, 1 with a predicted
  pixel shader); what is new is the combination: in 5 the vertex and pixel shader were never
  cached together, in 3 the pair is cached but with another colour attachment format or cull mode.
  The recombinations in `fozsynth` swap one part per template pipeline, so they do not make
  these pairings.
- The 7th and 8th use one hero pixel shader the predictor DID list (static 135553, dynamic 14:
  D_DETAIL_2, D_ENABLE_CLOAK, D_COLOR_WARP). Its 2 clones were cloned into template pipelines whose
  layout lacks a binding it needs ("binding" in `dropped.tsv`; the manual chain's replay failed
  them too), so it got no pipeline. The game draws it with layouts 589f557782abcee1 and
  fdba8c13e4fee79c, both in the template.
- Limits: one capture run; that a given pipeline caused a given conversion is inferred from the
  counts (MoltenVK's log does not name shaders); MoltenVK's MSL cache key is looser than the
  Fossilize hash, so not every one of the 8 is certain to need a conversion.

Verdict: the gap on wallachia is in synthesis, not prediction. Ideas (each needs its own
measurement): (1) clone a predicted shader into template pipelines whose layout passes the
binding check instead of the closest static settings only; (2) pair hero vertex-shader dynamic
combos with every pixel shader the template draws with in the same layout and attachment format.
The size of (2) must be checked first: it multiplies pipelines, and P's replay is already 5 min.

---

## 2026-11-22 - Wallachia diagnosis: first sight without timid, logged and unlogged (16 game runs) - predicted set NEUTRAL there, cause found in part
Hypothesis: wallachia's missing first-sight gain with the predicted set (entry below) comes from
running it right after timid, and the logged MoltenVK activity of counters 89913-89937 shows what
the longest frames do.
Change (and how to revert): none persistent. Same variants as the entry below (A capture only,
P capture plus the predicted set, app `--rebuild` with Dota's Metal cache emptied first). Cache
pair, Metal cache and the app's cache folder put back from `results/step6-2026-11-22/backup/`
afterwards (all byte-identical). Driver: `results/step6-2026-11-22/run-diag2.sh`.
Scenario / settings / build: build 6988, Steam in Offline Mode, user's video settings, screen
unlocked throughout, AC power. Wallachia (replay 8783006717, counters 89700-90600) as the FIRST
window after the warm-up start (`+quit`, timid), no timid run before it. 4 cycles, alternating P and A:
cycle 0 with MoltenVK's activity log on (`MVK_CONFIG_PERFORMANCE_TRACKING=1`,
`MVK_CONFIG_ACTIVITY_PERFORMANCE_LOGGING_STYLE=1`, read with `experiments/mvk-hitches.py`),
cycles 1-3 with logging off (the numbers). 8 warm-up starts, 8 measured runs
(`results/step6-2026-11-22/summary-diag2.tsv`).
Result (first sight only, cycles 1-3, mean and range):

| Variant | Avg FPS | 1% low | 0.1% low | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- |
| A | 90.5 | 18.3 (18.3-18.4) | 8.6 | 116.3 (115.1-118.5) | 10.0 |
| P | 90.8 | 18.7 (18.2-19.0) | 7.8 | 128.9 (124.5-136.4) | 12.7 |

Frames of 30 ms or more, the same in every cycle (ms; A cycles 1-3 | P cycles 1-3):
89784: 10-11 | 42-43; 89846: 74-80 | 11-12; 89913: 11 | 39-41; 89936: 115-119 | 125-136;
89937: 107-109 | 103-110; 89702 and 89742 (about 41) equal in both (cycles 1-3).

- Without timid before it, wallachia's first sight is lower in both variants (1% low about 18.5
  against 20.5 after timid), so timid did warm part of it; the order was not what hid a gain:
  P is still neutral on the 1% low and worse on the worst frame and hitch count.
- Logged cycle (one run per variant, logging on): the worst pair 89936-89937 holds 7 MSL
  library compiles (4 + 3), and the window has 8 SPIR-V to MSL conversions for P, 10 for A (A's
  other 3: 2 at 89846, 1 elsewhere; each conversion is under 3 ms, so its frame is inferred from
  the compiles that follow it). These are shaders in neither the capture nor the predicted set; compiling them costs 60-87 ms of MSL library
  compile per frame in both variants. P covers the 2 shaders behind A's 89846 hitch (gone in P).
- P's extra frames (89784, 89913, and 89702 in the logged run only; P's 89741 matches A's
  89742) hold only "Compile
  MTLFunctions into a pipeline" (36-40 ms per frame), no conversion: the shaders are in the cache
  but Metal builds the pipeline state from scratch. Over the window both variants build about
  the same number of pipelines (A 225, P 226) but P spends 325 ms on it against 196 ms (one logged
  run per variant). Not known why; a hypothesis to test: Apple's per-app Metal cache, which the
  predicted set grows to about 360 MB (362 MB measured earlier, plan open point 3), evicts or slows
  the lookup of pipeline states the warm-up stored (A's Metal cache after the series' last run:
  33 MB, `du -sh`, recorded in `results/step6-2026-11-22/metal-size-after-diag2.txt`).
- Limits: the logged attribution is one run per variant; the clock offset between the log and
  the frames is fitted (`mvk-hitches.py`); one game build, one template, one Mac.

Verdict: wallachia NEUTRAL to slightly worse with the predicted set (1% low equal, worst frame
+13 ms, 2.7 more hitches); timid's gain (entry below) stands. Two separate causes: 7 shaders the
predictor misses (the two worst frames, in both variants), and slower pipeline builds with P (the
extra 40 ms frames). Next: which shaders the 7 are (a capture-hook run of this window would name
them; check them against the prediction rules), and Metal pipeline-build time against the size of
Apple's cache.

---

## 2026-11-22 - Rubick (set version 1): Predicted set from the app's rebuild, measured in the game (43 game runs) - KEEP for timid, INCONCLUSIVE for wallachia
Hypothesis: the predicted set the app now builds (plan step 5) removes first-sight hitches on
content the capture never saw, on two unseen windows, without costing warm runs (plan step 6).
Change (and how to revert): none persistent. Variants by the app's own `--rebuild` with Dota's
Metal cache emptied first: A = capture only (`predictedShaders` off), P = capture plus the predicted
set. Cache pair, Metal cache (170 MB) and the app's cache folder backed up to
`results/step6-2026-11-22/backup/` and put back after the series (pair byte-identical). Driver:
`results/step6-2026-11-22/run-step6.sh`.
Scenario / settings / build: build 6988, Steam in Offline Mode, user's video settings (no
video.txt warnings), screen unlocked during the series, MoltenVK logging off, AC power. Windows
outside every captured segment: timid (replay 8960991322, never captured) and wallachia (replay
8783006717, counters 89700-90600; the capture covered 79000-83000 and 97000-101000). 3 cycles,
alternating P and A; per cycle: rebuild, a warm-up start with `+quit` (pays the one-time compile),
then timid once, wallachia once (both first sight; wallachia always right after timid), then both
twice more (warm). 6 warm-up starts and 36 measured runs (`results/step6-2026-11-22/summary.tsv`),
plus one warm-up start of the stopped diagnostic below.
Result:

| Window | Runs | Variant | Avg FPS | 1% low | 0.1% low | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- | --- | --- |
| timid | first sight (3) | A | 86.0 | 10.9 (10.6-11.6) | 3.4 | 302.0 (248.5-331.4) | 21.3 |
| timid | first sight (3) | **P** | 89.9 | **22.8 (22.4-23.1)** | **13.3** | **75.3 (74.8-76.2)** | 17.7 |
| timid | warm (6) | A | 93.0 | 43.0 | 32.6 | 30.7 | 7.0 |
| timid | warm (6) | P | 93.5 | 45.7 | 33.6 | 30.0 | 5.0 |
| wallachia | first sight, after timid (3) | A | 93.2 | 20.5 (20.4-20.6) | 8.9 | 111.7 (110.2-113.2) | 7.0 |
| wallachia | first sight, after timid (3) | P | 91.6 | 20.5 (20.1-20.7) | 7.4 | 134.6 (130.2-139.7) | 9.0 |
| wallachia | warm (6) | A | 94.2 | 44.3 | 32.8 | 30.7 | 4.2 |
| wallachia | warm (6) | P | 93.9 | 43.7 | 32.0 | 31.6 | 4.5 |

- Rebuild (Metal cache emptied): P 364-368 s (replay about 319 s), A 18 s. Warm-up start (the
  first start after a rebuild, here with `+quit`): P 267-274 s (282 s in the diagnostic), A 24 s
  (wall clock of the whole run, including game start and quit).
- timid first sight: the same result in all three cycles: 1% low about doubled (1.98-2.19x),
  worst frame a quarter to a third of A's (0.23-0.30); the hitch at counter 55536 went from 249-331 ms to 74-75 ms. This repeats
  the earlier single sample of variant C (24.0 / 75 ms, logging on) with the app's own rebuild.
- wallachia first sight (run after timid in every cycle): no gain. Its worst frames are the same in
  both variants, counters 89936-89937 (A 104-113 ms, P 105-140 ms; warm 16-21 ms in both); P removes
  the 77-79 ms frame at 89846 but adds about 30 ms at 89913 (10-11 ms in A, 40-43 ms in P) and
  17-30 ms at 89936. Why is not
  known: a logged diagnostic cycle (`run-diag.sh`) stopped after its first warm-up because the screen
  locked (02:42; `caffeinate` was running, so most likely a timed or manual lock).
- Warm runs: timid a little better with P (1% low 42.3-43.4 for A, 43.7-47.3 for P, ranges not
  overlapping; hitches 6-9 against 5 in every run); wallachia equal within run-to-run spread
  (1% low 44.3 against 43.7).
- Limits: wallachia was only measured after timid, so its first sight is partly warmed by timid in
  both variants; one game build, one template, one Mac; timedemo numbers (engine throughput).
Verdict: KEEP the predicted set (timid: large, repeatable first-sight gain, warm runs slightly better).
INCONCLUSIVE for wallachia: no first-sight gain and a worst frame about 23 ms longer; open:
the logged diagnostic of that frame, and wallachia first sight without timid before it.

---

## 2026-11-22 - Predicted shaders in the app's rebuild, end to end (no game run) - KEEP
Hypothesis: the pieces of plan steps 1-4 run inside the app's rebuild and give the set tested in
step 4, in about 6 minutes, with the progress shown as planned (plan step 5).
Change (and how to revert): new `src/launcher/PredictedSet.swift`; `rebuildCaches` (`Core.swift`)
replays the predicted set when the ValveResourceFormat CLI is installed, else the capture as before;
if a replay reports a shader library that failed to compile, those pipelines are left out and the
set replayed again (twice at most), then the capture alone. The cache stamp gains
`predicted=1`, so existing caches are rebuilt once. The after-update check reads the shader
packages in place (no extraction). Window: moving bar while preparing, percentage while replaying;
`--info` shows whether predicted shaders are on. Off switch: `defaults write
local.dota-2-launcher predictedShaders -bool false`. Revert: that switch, or the previous
`Core.swift` and `main.swift` without `PredictedSet.swift`.
Scenario / settings / build: build 6988, Dota closed, screen unlocked. Cache pair, Apple's Metal cache
for Dota (170 MB, as it was) and the app's cache folder backed up to
`results/prefilter-2026-11-22/backup-step5/` and put back after the test (blob byte-identical).
Result:
- `--rebuild` into the existing Metal cache: **350 s in all**. Preparing 46 s (reading the install,
  predicting 17,586 modules: 17-18 s; extraction and synthesis: 28 s), replay 303 s: 25,611 pipelines,
  **0 failed, 0 shader libraries failed**. Installed blob 145,598,349 bytes (the same size as the
  set tested in step 4; the second rebuild below installed 145,598,483). Apple's library cache grew by 178.5 MB; the first start was recorded as
  pending. Peak memory 1.5 GB (mostly the replay output the app reads for failures). The temporary
  folder was removed.
- Window (screenshots): "Preparing shaders: reading the game's shaders, materials and effects..."
  with a moving bar, then "Processing Vulkan shaders: 10936 of about 25611 pipelines" with the
  bar filling.
- A second rebuild of the same set (stamp removed, started from the window): 91 s (preparing 46 s,
  replay 45 s with Apple's cache warm); the pending first start was kept.
- After-update check reading the packages in place: same result, 8.0 s.
- Fixed on the way: the command line repeated its "Processing" line until the first pipeline.
- Not covered: a game start with this cache (plan step 6), a run without the ValveResourceFormat
  CLI (the code path is the old one), the retry after a failed library (no failure occurred).
Verdict: KEEP. Step 5 is done.

---

## 2026-11-22 - Dropping failing pipelines before the replay: one replay, no failures (no game run) - KEEP
Hypothesis: the 21,972 pipelines the replay of the whole synthesized set failed on (entry
"Building the caches from predicted shaders...") can be found from the SPIR-V and the pipeline
state, so the rebuild needs one replay instead of two (plan step 4).
Change (and how to revert): `src/fozsynth.cpp` checks every synthesized pipeline and leaves out
those it expects to fail (on by default, `--no-check` turns it off, `--dropped` lists them with the
reason). Python prototype and data: `results/prefilter-2026-11-22/`. Revert: `--no-check`, or the
previous `fozsynth.cpp`.
Scenario / settings / build: build 6988, Dota closed. Failure causes read from the earlier replay
log: 14,629 fragment and 1,332 vertex shader libraries that do not compile ("cannot reserve
'texture' / 'buffer' / 'sampler' resource location at index 0"-4), and 6,011 render pipelines that
do not link (fragment inputs not written by the vertex shader or of another type; vertex
attributes missing or of the wrong number type).
Rules (from SPIR-V: descriptor bindings, interface locations and types, variables the code uses):
- binding: a resource the layout does not have for its stage gets the next free Metal index of its
  kind (texture, buffer, sampler) from 0; failure when that index is also given to a resource the
  layout maps (indices given per kind, in set order and binding order). Only "uses a binding the
  layout lacks" flagged 2,461 working pipelines; the collision rule 1.
- varying: every pixel-shader input location written by the vertex shader with the same type.
- attr: every vertex-shader input location present in the vertex input, integer types only from
  integer formats and the reverse.
Result:
- Against the failure list: 21,779 of 21,972 failures caught (99.12%), 74 working pipelines
  flagged (0.3% of 24,226), 21,853 dropped in all. 6 failures are template pipelines (kept as
  captured, not checked); 187 were not caught (169 link failures, 18 unclear in the interleaved
  log).
- **Replay of the checked set** (Fossilize's own replay tool with Dota's MoltenVK, its own Metal
  cache, 8 threads): **0 failures** in 302 s, 145,598,349-byte blob; loaded standalone with
  `mvkprime`: `vkCreatePipelineCache` 0 (success) in 255 s (cold for that process). The pipelines
  the check missed built: their failures in the first replay came with the failing ones (most
  likely shader libraries shared with failing pipelines; not checked one by one).
- The checked set keeps 25,609 pipelines against 25,490 in the measured clean set (C): the 193
  that failed only beside others are back, the 74 flagged working ones are gone.
- C++ port: the same 21,853 pipelines as the prototype; output database identical (modules and
  graphics pipelines) to the one replayed. `fozsynth` with the check: about 20 s.
- Limits: one template and one game build; the binding rule models MoltenVK's index assignment
  from its error messages, not from its source. A failed shader library would again make the game
  reject the whole cache, so the rebuild should still check the replay's log and, if a library
  failed, drop those pipelines and replay again.
Verdict: KEEP. One replay. Rebuild estimate for the whole set: about 14 s reading the install,
3 s predicting, the SPIR-V extraction (not timed yet), 20 s synthesis and check, about 300 s
replay: about 6 minutes, against about 18.

---

## 2026-11-22 - Pipeline synthesis helper in the app (C++ port, no game run) - KEEP
Hypothesis: `synth-pipelines.py` and the `fozjoin` steps, ported to one C++ helper linked against
Fossilize, give the same database the manual run replayed (plan step 3).
Change (and how to revert): new `src/fozsynth.cpp`, built by `src/Makefile` and bundled as
`Contents/Helpers/fozsynth` (not called by the app yet). `src/VcsExport.cs`: shader files read from
several packages are now listed in one order by name, as for an extracted folder. Revert: delete
the helper and its Makefile lines; the previous `VcsExport.cs`.
Scenario / settings / build: build 6988, Dota closed. Inputs: the capture `dota-6988.foz`, the
`VcsExport.dll` tables, the Swift predictor's 17,586 modules, the SPIR-V files of the manual run.
Result:
- **Same output as the manual run.** 16,377 recombinations, 29,211 clones, 2,407 shaders skipped
  (no template pipeline of their file and stage); the 46,192 synthesized pipelines equal the
  script's records in hash and content (hashes are FNV-1a over the same canonical JSON text).
  Whole database against `synth-full.foz`: the same records in all 8 tags in use (47,462
  graphics pipelines, 18,339 modules, layouts, samplers, links), no referenced module missing.
  With `--drop` and the manual run's failure list: the same 25,490 pipelines and 18,339 modules as
  `synth-clean.foz` (the set replayed and measured; same size, records in another order).
- 16-20 s, about 0.9 GB peak memory; about 230 MB written.
- Found on the way: (1) the first run differed in 1 of 46,192 pipelines. Identical SPIR-V occurs
  in more than one shader file, and the script files a module under the first file it meets in
  the bindings table; the package reader listed `dota` before `core`, the extracted folder `core`
  first. Fixed in `VcsExport.cs` (one order over all packages); the bindings table is now
  byte-identical to the earlier listing, not only the same rows. The predictor result did not
  change. (2) Fossilize's recorder prepares the database again when attached, which emptied the
  template records already copied into the overwritten output; the helper now writes the modules
  first.
Verdict: KEEP. Step 3 is done.

---

## 2026-11-22 - Shader predictor in the app (Swift port of predictor v2, no game run) - KEEP
Hypothesis: predictor v2 (Python, in `results/synth-2026-11-21/`) ported to Swift and fed with the
tables of the previous entry predicts the same modules (plan step 2).
Change (and how to revert): new `src/launcher/Predict.swift` (compiled into the app, not called by
it yet) and `experiments/predict-check.swift` (harness, `make -C experiments bin/predict-check`).
Revert: delete both and the two Makefile lines.
Scenario / settings / build: build 6988, Dota closed; template: the 480 modules of `dota-6988.foz`;
inputs: the `VcsExport.dll` tables of the previous entry.
Result:
- **17,586 predicted modules, the same set as predictor v2 (17,586 shared, 0 different).** Template
  450 of 480 covered (in-sample, as before); timid window 334 of its 357 modules, its 15 modules new
  to the template 15 of 15.
- 3.1 s in all (2.7 s reading the tables).
- Kept as in v2 on purpose, for parity: files matched by bare name (`dota` and `core` copies of a
  file pool their modules; settings from `dota`), settings expansion only for the 5 files v2
  expanded, the same run-time and particle rule lists. The one input difference of the previous
  entry (a mislabeled material) changes nothing: the wrongly named file has no shaders, and the
  right one is small enough to be taken whole anyway.
Verdict: KEEP. Step 2 is done. Changing the rules (more expanded files, package-aware matching) is
a separate experiment, measured against this baseline.

---

## 2026-11-22 - Reading the predictor's inputs inside the app's shader lister (no game run) - KEEP
Hypothesis: the three inputs of the predictor (plan `plan-full-predicted-set.md`, step 1) can be
read with the ValveResourceFormat CLI's own classes, through the startup hook the app already
bundles, faster and with far less disk than the manual chain (CLI text output and about 1 GB of
decompiled particle files), and give the same facts.
Change (and how to revert): `src/VcsExport.cs` gained `VCS_MODE=materials` (`materials.tsv`: the
static combo each material selects, per program), `VCS_MODE=particles` (`particles.tsv`: each
particle renderer's class, 13 settings and texture count, from the stored data, not upgraded),
`VCS_STATICS=1` (`statics.tsv`: the settings of every static combo that has a shader), and
`VCS_PACKAGES` for the shader mode (reads `.vcs` straight from the shader packages, no extraction).
The default mode with `VCS_SOURCE`, as the app's check uses it, is unchanged. Revert: the
previous `src/VcsExport.cs` from version control.
Scenario / settings / build: build 6988, Dota closed, CLI 21.1.7798 (commit `942df5b3`), run with
the app's sandbox profile (no network, writes only to the output folder). Compared with the
inputs of the manual run in `results/combo-predict-2026-11-21/`, `results/stateonly-2026-11-21/`
and `results/synth-2026-11-21/side-session-scratch/`.
Result:

| Input | Time | Peak memory | Output | Same as the manual chain |
| --- | --- | --- | --- | --- |
| Shader bindings + static settings (`dota`, `core` shader packages) | 6 s | about 1.0 GB | 88 MB | bindings: the same 599,410 rows (132,257 modules; in the same order too after a fix, see "Pipeline synthesis helper in the app"); static settings identical for the 5 expanded files |
| Material combos (`dota`, `core` `pak01`) | 4 s | about 0.85 GB | 8 MB | same 58,413 material-program rows; 694 of 695 (file, static) pairs |
| Particle renderers (`dota`, `core` `pak01`) | 3 s | about 0.3 GB | 13 MB | the 114 setting tuples the predictor uses, identical |

- Materials: 29,209 resolved, the same count as the CLI; 197 use tool shaders not in the install
  and are skipped (the CLI reports them too). The one differing pair is an error in the old text
  output: a material whose shader name ends in `.vmat` was filed under the shader printed before
  it; the new table has the real `.vcs` file name.
- Particles: 82,864 renderers in 69,692 files, against 82,804 in 69,640: the extra ones are in
  `core`, which the decompile did not include; 2 files exist in both packages. 69,638 of the
  69,640 shared files give identical renderer settings.
- Static settings: one static combo of `global_lit_simple_vulkan_50_ps` has no shader and is
  left out, as in the CLI's listing. `spritecard` exists in both `dota` and `core` with different
  combos; the manual chain used `dota`'s (matched by bare file name), so the predictor port must
  keep the package in the key.
- The app's after-update check with the new hook bundled: unchanged result, 8.7 s.
Verdict: KEEP. Step 1 is done: about 14 s and about 110 MB in a temporary folder for all three
inputs, in place of minutes and about 1 GB. Reading `.vcs` in place could also replace the
extraction in the after-update check (not changed yet).

---

## 2026-11-22 - First-start progress window with the whole predicted set (1 game run) - KEEP
Hypothesis: the progress window (entry below) also holds for a long first start: the 6,920-entry
clean set (variant C), about 4 minutes.
Change (and how to revert): none persistent. The app's capture `dota-6988.foz` (a hard link) was
moved aside and `synth-clean.foz` copied in its place; cache pair, app caches and Metal cache backed
up to `results/synth-2026-11-21/backup-bar-long/` and all put back after the run (capture link and
blob checked).
Scenario / settings / build: build 6988, Steam in Offline Mode, screen unlocked, user's video
settings. Metal cache emptied, `--rebuild` (308 s; blob 141,561,052 bytes, the same size as C's),
then `Dota2Launcher --quiet`; screenshots and `libraries.data` size every 10 s.
Result:
- The rebuild recorded 181,395,456 bytes; the starting line read "about 4 min".
- The library cache grew at a steady 7.3-7.8 MB per 10 s; the window closed after 252 s at 98 %
  (178,094,080 bytes), in line with C's 254-255 s loads.
- The remaining-time estimate was close: "49 %, about 2 min 7 s left" about 2 min in (the compile
  ended about 2 min later); "97 %, about 5 s left" about 4 min in.
- The window stayed above Steam the whole time. The game shows no window of its own until the load
  is done (the next screenshot, 250 s, is the game's black fullscreen start), so the fullscreen
  case does not arise during the compile.
Verdict: KEEP. The progress window covers the long first start that the whole predicted set
needs.

---

## 2026-11-22 - First-start progress window in a real start through Steam (3 game runs) - KEEP
Hypothesis: the app can show the one-time compile of the first start after a rebuild as a
progress bar, by recording how much `libraries.data` grew during the rebuild and following its
growth while Steam starts the game normally (no `+quit`, so Steam shows no confirmation dialog).
Change (and how to revert): `src/launcher/Core.swift` (`metalLibraryBytes`, `pendingFirstStart`,
`caches/first-start.txt` written by the rebuild) and `src/launcher/main.swift` (`watchFirstStart`).
Revert by removing both; deleting `caches/first-start.txt` turns it off for one start.
Scenario / settings / build: build 6988, Steam in Offline Mode, user's video settings. Each run:
Apple's Metal cache moved aside, `--rebuild` with the user's capture (1,272 pipelines, 7.4 MB blob),
then `Dota2Launcher --quiet` (opens `steam://rungameid/570`). Cache pair, app caches and
Metal cache backed up before and restored after.
Result:
- The rebuild recorded 9,048,064 bytes of library growth; `--info` reported the pending start.
- The bar followed the game's compile and closed the window when it was done: 16, 16 and 17 s,
  at 100 %, 99 % and 98 % of the recorded bytes. The game kept running; the pending note was cleared.
- Run 1: the window was hidden behind Steam (ordered front once, then Steam took the front).
  Fixed: while watching, the window floats above other apps on all Spaces. Runs 2 and 3 showed it
  above Steam with the bar and the remaining time ("First start: compiling shaders, 50 %, about
  6 s left", run 3; run 2's longer text was cut off and was shortened).
- Not covered here: a long first start and the game in fullscreen (both in the entry above).
Verdict: KEEP.

---

## 2026-11-21 - Warm-up start: the stock game pays the one-time compile itself (6 game runs) - KEEP
Hypothesis: the game reuses the Metal libraries it compiled itself (priming entry below), so one
start of the stock game right after a rebuild, quitting as soon as it has loaded, moves the whole
first-start cost out of the way, and the large cache (C, 6,920 entries) then costs nothing at the
real start.
Change (and how to revert): none persistent. Caches backed up to
`results/synth-2026-11-21/backup-warmup/`; Dota's Metal cache emptied; the whole clean set rebuilt
into it (307 s, 0 failures) and its blob installed. The warm-up is `bench.sh` with the extra game
argument `+quit` (the timedemo arguments follow it and never run). Restore: see the end of the test.
Scenario / settings / build: build 6988, Steam in Offline Mode, **screen locked** for these three
starts (they measure only cache loading, no frames), logging on.
Result:
- Warm-up start (`+quit`): MoltenVK read all 6,920 entries, the load finished 254 s after the
  game's first output, and the game quit by itself at 261 s (exit 0, no frame data, as expected).
- Second `+quit` start: the load finished **3 s** after the first output.
- A second rebuild of the same capture with Dota closed: 41 s (Apple's pipeline cache warm), blob of
  the same size but different byte order; then a third `+quit` start: **3 s** again. A rebuild
  whose cache entries are unchanged does not bring the cost back; changed entries, a macOS update or
  a game update that changes the game binary (its UUID) presumably do (not tested).
- Re-analysis of the first-sight logs of A, G, I and C (`mvk-hitches.py`, clock fits clear:
  498-1,079 ms of logged work inside hitch frames): the SPIR-V to MSL conversion itself is cheap in
  hitch frames (1-6 ms per frame). The cost is "Compile MSL source code into a MTLLibrary"
  (25-50 ms each; A about 30 inside hitch frames, C 2) and "Compile MTLFunctions into a pipeline"
  (pipeline states, up to 100 ms per frame; most of what is left in C: pipelines its set does not
  contain exactly). Per-frame attribution is approximate.
- Then, screen unlocked (checked before and after), timid three times on the warmed cache
  (`results/bench-warmed-timid-{1,2,3}-*`; run 1 is the first time the game shows that window):

| Timid | First-start load | Run 1: avg / 1% low / 0.1% low / max ms / hitches | Runs 2-3: 1% low | Conversions |
| --- | --- | --- | --- | --- |
| C, whole clean set, no warm-up (entry further below) | 255 s | 94.35 / 24.00 / 13.35 / 74.92 / 16 | 48.72, 49.11 | 45-46 |
| **C after the warm-up start** | **3 s** | 93.23 / 23.59 / 14.01 / 71.39 / 18 | 45.89, 48.54 | 46-49 |
| I, ranked top 2,000 (entry below) | 81 s | 92.35 / 20.17 / 10.45 / 95.73 / 17 | 46.15, 45.55 | 43-44 |

- After the warm-up the whole clean set gives C's first-sight result with a 3 s load.
- The test was then followed by the pre-warm test (next entry) and the restore: the installed pair
  and the 105 MB Metal cache were put back from `results/synth-2026-11-21/backup-warmup/`
  (byte-identical); the test Metal cache was deleted.
- Limits: one first-sight sample; the warm-up starts ran with the screen locked (they produce no
  frames; the measured runs did not); the cost after a game update was not measured.
Verdict: KEEP as the way to use a large cache. A rebuild followed by one `+quit` start of the
stock game (about 4 minutes for 6,920 entries on the reference Mac, once per changed cache) removes
the first-start cost; no hook, no game file changed. For players this is a visible game start;
whether the app does it (and online or only with Steam offline) is a product decision.

## 2026-11-21 - Tinker: The game's pre-warm fed the large synthesized database: no first-sight gain (2 game runs) - REJECT
Hypothesis: the game's built-in Fossilize pre-warm (entry of 2026-11-20) compiles pipelines as the
game registers their shaders, on worker threads, so a 25,490-pipeline database costs only what a
match loads and covers first sight like the large blob, without its load cost.
Change (and how to revert): `experiments/prewarm.sh enable` (one line in `game/dota/gameinfo.gi`,
original backed up as `results/gameinfo-backup/gameinfo-841d0765567f.gi`), the two
`STEAM_FOSSILIZE_*` variables pointing at `synth-clean.foz` (read-only) and a dump folder in
`results/`; Dota's Metal cache emptied; template blob (587 entries) installed. AFTER THE TEST
`prewarm.sh disable` (gameinfo.gi byte-identical to the backup), dump folder removed, caches
restored as in the entry above.
Scenario / settings / build: build 6988, Steam in Offline Mode, screen unlocked, timid window,
logging on (`results/bench-prewarmbig-timid-{1,2}-*`).
Result:
- The game took the database: "Loaded fossilize database in 0.24 seconds total (serial: 0.18s
  parallel: 0.06s)", then "pre-warmed registered shaders, total time: 0.41s (pre-warm time:
  0.16s)" (run 2: 0.02 s).
- Run 1 (first sight): 88.97 FPS, 1% low 11.70, 0.1% low 4.00, max 250.13 ms, 17 hitches; 57
  conversions, 681 library compiles, 2,555 pipeline compiles. Run 2: 1% low 44.48, max 30.05 ms.
  That is the template-only level (A: 11.01 / 323.31 ms, 56-60 conversions).
- Reading (inferred): the pre-warm compiles only pipelines whose shaders the game has registered at
  that point of loading; the timid window's new content is not among them, so the large database
  adds nothing for it. (On 2026-11-20 the pre-warm of a capture helped because those shaders were
  registered at load.)
Verdict: REJECT for first-sight coverage. The warm-up start (entry above) is the route that works.

## 2026-11-21 - Larger ranked budget: top 2,000 predicted shaders (variant I, 3 game runs)
Hypothesis: doubling the ranked budget (G: 1,000 new shaders) closes most of the remaining
first-sight gap to the whole clean set (C) at about a third of C's first-start time.
Change (and how to revert): none new (`synth-budget.py --budget 2000 --only-kind clone --rank`).
Caches backed up to `results/synth-2026-11-21/backup-I/`, Dota's Metal cache emptied and I
rebuilt into it (90 s, 38 MB blob, 2,587 MSL entries, 0 failures); AFTER THE TEST the pair and the
105 MB Metal cache were put back (pair byte-identical); the test Metal cache was deleted.
Scenario / settings / build: as the entries below (build 6988, Steam in Offline Mode, screen
unlocked, timid window, logging on, run 1 = first sight).
Result: I holds 12 of timid's 15 and 19 of the cosmetics session's 37 new shaders (G: 8 and 12;
hero 470, spritecard 838, global_lit_simple 612, others 80).

| Timid | MSL entries | First-start load | Run 1: avg / 1% low / 0.1% low / max ms / hitches | Runs 2-3: 1% low | Conversions |
| --- | --- | --- | --- | --- | --- |
| A, template only | 587 | about 15 s | 90.88 / 11.01 / 3.09 / 323.31 / 21 | 44.94, 44.50 | 56-60 |
| G, ranked top 1,000 | 1,587 | 48 s | 93.13 / 16.66 / 6.59 / 151.72 / 19 | 43.31, 45.73 | 47-49 |
| **I, ranked top 2,000** | 2,587 | 81 s | 92.35 / 20.17 / 10.45 / 95.73 / 17 | 46.15, 45.55 | 43-44 |
| C, whole clean set | 6,920 | 255 s | 94.35 / 24.00 / 13.35 / 74.92 / 16 | 48.72, 49.11 | 45-46 |

- I converts as few shaders as C (43-44 against 45-46) with 37% of its entries; first sight is
  between G and C on every column (1% low 20.2, worst frame 96 ms).
- First-start cost per entry stays at about 32-36 ms (81 s for 2,587 entries).
- Limits: one first-sight sample per variant; one holdout window; C still leads on the lows and
  the worst frame although it does not convert fewer shaders, i.e. part of C's lead comes from
  something other than conversions (not looked into; C's blob holds the libraries of 4,333 more
  shaders, compiled at load).
Verdict: KEEP as the best trade-off measured: about 80 s once after each rebuild for most of the
first-sight gain. The size of the budget is now a choice between first-start time and first-sight
smoothness (about 36 ms per entry).

## 2026-11-21 - Ranked blob on top of the whole synthesized Apple cache (variant H, 3 game runs)
Hypothesis: the rest of the gap between the ranked blob (G) and the whole clean set (C) on first
sight comes from Apple's pipeline-state cache, which C's rebuild fills with 25,490 pipelines and
which costs nothing at the game's start; so G's blob over C's Apple cache gets close to C at G's
48 s first start.
Change (and how to revert): none new. Caches backed up to `results/synth-2026-11-21/backup-H/`;
Dota's Metal cache emptied, the whole clean set rebuilt into it (306 s, 0 failures; its blob
discarded), G's 1,587-entry blob installed; AFTER THE TEST the pair and the 105 MB Metal cache were
put back (pair byte-identical); the test Metal cache was deleted.
Scenario / settings / build: as the entries below (build 6988, Steam in Offline Mode, screen
unlocked, timid window, logging on, run 1 = first sight).
Result:

| Timid | MSL entries | First-start load | Run 1: avg / 1% low / 0.1% low / max ms / hitches | Runs 2-3: 1% low | Conversions |
| --- | --- | --- | --- | --- | --- |
| G, ranked blob, Apple cache from G only | 1,587 | 48 s | 93.13 / 16.66 / 6.59 / 151.72 / 19 | 43.31, 45.73 | 47-49 |
| **H, ranked blob, Apple cache from the whole clean set** | 1,587 | 49 s | 92.05 / 17.70 / 6.51 / 153.55 / 17 | 45.01, 41.72 | 50 |
| C, whole clean set | 6,920 | 255 s | 94.35 / 24.00 / 13.35 / 74.92 / 16 | 48.72, 49.11 | 45-46 |

- H equals G within one sample: the larger Apple cache adds nothing visible on top of the ranked
  blob. (In the template-only case, D against A, it had moved the 1% low from 11 to 14; with the
  ranked blob that part seems already covered.)
- Limits: one first-sight sample per variant; conversions vary between 47 and 50 with the same blob.
Verdict: REJECT the extra 306 s rebuild. The remaining gap to C is in the blob's coverage (C's
5,333 further entries), not in Apple's pipeline cache. Next lever: a larger ranked budget (the
first-start cost grows by about 36 ms per entry) or a better ranking.

## 2026-11-21 - Ranking predicted shaders by likelihood: same budget, more of the gain (3 game runs)
Hypothesis: ordering the predictor's 17,136 new-shader candidates by evidence puts the shaders the
game later draws near the top, so a 1,000-shader budget keeps much more of the full set's
first-sight gain than the family-share budget (F in the entry below).
Change (and how to revert): new `experiments/combo-rank.py` (re-derives predictor v2's candidates
and sorts them by fixed keys: 1. the template used that dynamic combo id in the same shader file,
2. fewer guessed particle settings, 3. more materials / particle renderers select the static
combo, 4. the template used that run-time settings combination more often; keys chosen before
looking at a holdout); `synth-budget.py` gained `--rank`. Inputs copied out of the side session's
scratch folder to `results/synth-2026-11-21/side-session-scratch/` (renderers.json, the five big
shader listings). Caches backed up to `results/synth-2026-11-21/backup-ranked/` and put back
after the runs (pair byte-identical, Metal cache 105 MB); test Metal cache deleted.
Scenario / settings / build: as in the entry below (build 6988, Steam in Offline Mode, screen
unlocked, timid window, logging on, Metal cache emptied and the variant rebuilt into it).
Result:
- Recall without a game run (new modules = not in the template; random choice of 1,000 of 17,136
  would hold about 6%): timid 15 new, ranked top 250 / 500 / 1,000 / 2,000 / 4,000 hold 1 / 2 / 8
  / 10 / 15; cosmetics 37 new (32 predicted at all) 3 / 5 / 17 / 24 / 31. 7,454 of the 17,136 have
  a dynamic combo id the template used.
- Variant G: template + one built clone for each of the top-ranked shaders up to 1,000 new
  shaders (hero 393, global_lit_simple 426, spritecard 145, others 36); it holds 8 of timid's 15
  and 12 of the cosmetics session's 37 new shaders. Rebuild 52 s, 20 MB blob, 1,587 MSL entries,
  0 failures.

| Timid | MSL entries | First-start load | Run 1: avg / 1% low / 0.1% low / max ms / hitches | Runs 2-3: 1% low | Conversions |
| --- | --- | --- | --- | --- | --- |
| A, template only | 587 | about 15 s | 90.88 / 11.01 / 3.09 / 323.31 / 21 | 44.94, 44.50 | 56-60 |
| F, family share (entry below) | 1,533 | 54 s | 91.41 / 13.83 / 3.92 / 255.09 / 23 | 43.12, 47.77 | 51-52 |
| **G, ranked** | 1,587 | 48 s | 93.13 / 16.66 / 6.59 / 151.72 / 19 | 43.31, 45.73 | 47-49 |
| C, whole clean set | 6,920 | 255 s | 94.35 / 24.00 / 13.35 / 74.92 / 16 | 48.72, 49.11 | 45-46 |

- G removes 10 of the 12 conversions C removes, at 23% of C's entries and a 48 s instead of a 255 s
  first start. Its run 1 is better than F's and A's on every column, but still behind C's.
- Limits: one first-sight sample per variant; the ranking was scored on two holdouts that also
  shaped earlier choices (families), though its keys use only the template and the game files;
  warm runs of G (43.3, 45.7) are within the spread of the others.
Verdict: KEEP the ranking. At equal size it is the best budget measured, and recall at 1,000-2,000
is about 8-9 times a random choice. Still open: closing the rest of the gap to C (C also fills
Apple's pipeline cache with 25,490 pipelines; D in the entry below shows that part alone moves the
first-sight 1% low from 11 to 14), and replicating first-sight runs.

## 2026-11-21 - Budgeting synthesized cache entries: which part pays off (9 game runs) - INCONCLUSIVE
Hypothesis: most of the clean synthesized cache's first-sight gain (entry two below) can be kept at
a small fraction of its 6,920 MSL entries, so the first start after a rebuild stays short.
Change (and how to revert): new `experiments/synth-budget.py` (scores the built synthesized
pipelines against holdout captures by kind and shader file, and writes `fozjoin drop` lists for a
subset: one kind, or a budget of new shader modules split by family). For each variant Dota's
Metal cache was emptied and the clean set (D) or the variant (E, F) rebuilt into it; the installed
pair and the 105 MB Metal cache were backed up to `results/synth-2026-11-21/backup-budget/` and
AFTER THE TEST put back (pair byte-identical, 105 MB); the test Metal caches were deleted.
Scenario / settings / build: build 6988, Steam in Offline Mode, screen unlocked (checked before
each variant), user's video settings, "timid" window, MoltenVK activity logging on in every run
(as in A and C). Holdouts for the scoring: the timid ground-truth capture (screen probably locked,
see the entry on synthesized caches) and the manual cosmetics capture.
Result:
- Scoring (no game run): of the 22,962 built synthesized pipelines that are not template
  duplicates, timid holds 49 of its 98 missing pipelines exactly (48 recombinations, 1 clone) and
  the cosmetics session 163 of 313 (158 recombinations, 5 clones). By the pixel shader's file the
  gap is mostly `hero` (timid 60 of 98, cosmetics 195 of 313) and `spritecard` (25, 66).
- Variants (each run 1 is the first start after its rebuild, i.e. first sight; runs 2-3 warm):

| Variant | MSL entries | First-start cache load | Run 1: 1% low / max ms / hitches | Runs 2-3: 1% low | Conversions |
| --- | --- | --- | --- | --- | --- |
| A, template only | 587 | about 15 s | 11.01 / 323.31 / 21 | 44.94, 44.50 | 56-60 |
| D, Apple's cache from the whole clean set, template blob | 587 | 16 s | 14.08 / 204.28 / 24 | 47.64, 38.20 | 56-58 |
| E, template + 14,833 recombinations | 990 | 17 s | 10.90 / 318.58 / 26 | 47.04, 46.97 | 52-53 |
| F, template + 946 clones (one per new shader, budget split by family share of the template: spritecard 442, hero 249, global_lit_simple 178, others 77) | 1,533 | 54 s | 13.83 / 255.09 / 23 | 43.12, 47.77 | 51-52 |
| C, whole clean set (entry two below) | 6,920 | 255 s | 24.00 / 74.92 / 16 | 48.72, 49.11 | 45-46 |

- Rebuilds: E 22 s (14 MB blob), F 62 s (24 MB), 0 failures each.
- Exact pipeline matches (recombinations) do not help on first sight (E equals A). The first-sight
  gain of C comes with new shaders' MSL entries: C converts 12 shaders fewer than A, F about 5
  fewer. A random fifth of the predicted new shaders gives about a fifth of the saved conversions.
- Warm runs: every variant with more pipelines is at or above A (E 47.0, C 48.7-49.1); D run 3
  (38.20) is an outlier not looked into.
- Limits: one first-sight sample per variant; A, D, E and F (10.9-14.1) are not separable with
  that; the holdout is one replay window; the family split uses the template's shares, the order
  inside a family is the synthesizer's (not a likelihood).
Verdict: INCONCLUSIVE. No small subset found that keeps C's first-sight gain: the gain scales with
how many of the shaders that later appear are in the blob, and the predictor proposes 17,586 for
about 15 needed in this window. The lever is a likelihood ranking of predicted shaders (for
example combos that existing materials select before combos from run-time setting expansion),
or accepting a long one-time first start after each rebuild.

## 2026-11-21 - First start after a rebuild: why it compiles every cache entry again (7 game runs) - REJECT priming
Hypothesis: the 255 s first start of the entry below comes from Apple's Metal cache dropping
(evicting) what the rebuild compiled, and a priming load after the rebuild removes it.
Change (and how to revert): new `experiments/mvkprime.c` (`make -C experiments bin/mvkprime`):
loads a blob into a VkPipelineCache like a game start, optionally with the game's MoltenVK
configuration (`MVKPRIME_APPLY=1`, the 160 bytes the capture hook logs as `mvk_config_set`) and
the game's application info (`MVKPRIME_GAME_APP=1`). Test bundles with Dota's bundle identifier
(and copies relinked as SDK 13.3 with `vtool -set-build-version`) lived only in the scratch folder.
For every cycle Dota's Metal cache was emptied first; the installed pair and the 105 MB Metal
cache were backed up to `results/synth-2026-11-21/backup-first-start/` and AFTER THE TEST put
back (pair byte-identical, 105 MB). The test Metal caches are in
`results/synth-2026-11-21/metal-after-*` (about 2.6 GB, can be deleted).
Scenario / settings / build: build 6988, Dota closed for all priming loads; game runs with Steam
in Offline Mode, screen unlocked (checked before each), "timid" window, logging on, each the first
start after a fresh rebuild of `synth-clean.foz` (6,920 MSL entries).
Result:

| Before the game's first start | Priming load(s) | Game: cache load | 1% low | Max ms |
| --- | --- | --- | --- | --- |
| rebuild only (entry below) | none | 255 s | 24.00 | 74.92 |
| rebuild, then load as Dota's id (`cachetool`) | 248 s, then 3 s | 252 s | 23.85 | 71.59 |
| rebuild, then load with the game's MoltenVK configuration | 257 s, then 2.4 s | 251 s | 23.27 | 75.30 |
| rebuild with the replay helper relinked as SDK 13.3 (the game's) | none | 251 s | 24.14 | 73.25 |

- **Not eviction.** After a rebuild, Apple's cache holds `functions.data` 146 MB and
  `libraries.data` 181 MB; a priming load leaves `functions.data` as it is and adds about 181 MB
  to `libraries.data`. Nothing is dropped: a cache load compiles each MSL entry into a library
  under a different key than the rebuild's pipeline creation does, and every process type gets
  its own key.
- A load is fast (2-3 s) only when the same kind of process loaded the same blob before. The game
  never hits the keys of the rebuild or of any priming load tried, so its first start always
  compiles all entries itself (about 36 ms each, one after another).
- Decoded game configuration (MoltenVK `fd418aa7`, `mvkconfig-offsets.c` with that revision's
  `mvk_config.h`): apart from compression (the rebuild sets 3 as the game does), only
  `synchronousQueueSubmits` (game 0, default 1) and `metalCompileTimeout` (game all bits set,
  default maximum signed value) differ from a plain process's defaults. `fastMathEnabled` is 1 in
  both.
- Key tests without a game run (the Metal cache then held only the rebuild's and the game's own
  load entries): a load from an SDK-13.3 build with the game's configuration took 249.7 s, so not
  the game's key. Adding the game's application info (Vulkan 1.2, "dota" / "Source2") then took
  2.2 s, but a check run with only the application info (SDK 27.2, default configuration) took
  248.1 s, so the 2.2 s came from the previous priming entries, not from matching the game.
- Key hunt, second round (template blob, 587 entries, so a miss costs about 15 s and a hit 0.1 s;
  Dota's Metal cache emptied, then seeded by one game start, `results/bench-keyhunt-seed*`, so it
  held only the game's own load entries):
  - The game's 12 device and 6 instance extensions (from MoltenVK's log of a game start) with all
    their supported features, plus the game's application info and configuration: 14.7 s when
    run first after a fresh seed, so not the game's key (an earlier 0.1 s with these settings
    had reused the entries of a previous priming run).
  - Corrected 2026-11-24 (applies to this bullet and the reading and verdict below): the game is not
    signed at all, and the key follows the length of the executable's path, not the UUID or a
    signature (entry "Apple's Metal library cache is keyed by the length of the executable's path").
  - **The main executable's Mach-O UUID is part of the key:** the same priming binary again
    0.1 s; a byte-different build of it (`-O1`) with the same settings 14.3 s; that build with
    the original's UUID written into its `LC_UUID` (and re-signed, so a different signature)
    0.1 s.
  - **With the game binary's UUID (x86_64 slice), a priming load reads the game's own entries:**
    0.1 s, with default settings; nothing but the game had written entries under that UUID.
  - **The reverse does not work.** Rebuild with the replay helper carrying the game's UUID, then a
    game-UUID load: 249.5 s, then 2.2 s; the game's first start after that: 250 s (1% low 24.68,
    `results/bench-synthuuid-timid-1-*`). Emptied cache, template blob primed by the game-UUID
    tool with all the game's settings (14.3 s), then a game start: the game compiled all 587
    entries again (24 ms each, `results/bench-keyhunt-primed-*`).
  - Reading of this (inferred, not verified): Apple's library cache is keyed by the main
    executable's UUID, and the game, which is signed by Valve with the hardened runtime, does not
    take library entries written by another, ad hoc signed process, while that process can read
    the game's. Apple's pipeline-state cache (`functions.data`) from the rebuild is reused by the
    game (2026-11-20 entries), so this applies to the library layer only.
- Not tested: a signature with the game's team identifier (not possible for us), how Steam starts
  the game.
- The current app has the same effect at small scale: the template blob has 587 entries, so the
  first start after each rebuild spends about 15-20 s compiling them (Variant A: about 15 s).
Verdict (superseded 2026-11-24, see the correction above; confirmed in game): REJECT priming from outside the game. The first start after a rebuild costs about 36 ms per
MSL entry; the game reuses only library entries it compiled itself, so no helper can save it. Until the game's key is found, the number of
MSL entries in the blob is a startup budget: about 600 costs 15-20 s once, 6,920 costs about 250 s
once.

## 2026-11-21 - Synthesized cache without its failed pipelines: loads, and helps on first sight (3 runs)
Hypothesis: the synthesized cache of the entry below did not load because of its broken
entries, not its size: MoltenVK stores the MSL of pipelines whose Metal compile fails, recompiles
it at every start (Apple's cache keeps no failures), and the load then fails as a whole.
Change (and how to revert): `fozjoin drop <in> <out> <hashes>` (copies a database without the
listed graphics pipelines). For the game runs the installed cache pair was backed up and Dota's
Metal cache (105 MB) moved aside to `results/synth-2026-11-21/backup-clean/`; AFTER THE TEST
both were put back (pair byte-identical, Metal cache 105 MB) and the test Metal cache moved to
`results/synth-2026-11-21/metal-after-clean-test/` (486 MB, can be deleted).
Scenario / settings / build: build 6988, Steam in Offline Mode, screen unlocked (checked with
`CGSessionCopyCurrentDictionary` before the runs), user's video settings, "timid" window, MoltenVK
activity logging on (as in Variant A). Runs: `results/bench-synthclean-timid-{1,2,3}-*`.
Result:
- Loading the 407 MB blob outside the game (`cachetool merge`, Dota closed): cold 701 s, a second
  time 356 s, and both end with `vkCreatePipelineCache` -3. Its 22,125 MSL entries split into
  10,839 that compile (2.7 s in total the second time) and 11,287 that fail every time (351.5 s),
  the same 11,287 as the rebuild's "Shader library compile failed" lines. So a longer wait in
  the game would most likely have ended with the whole cache rejected (inferred: not run).
- Clean capture: `synth-full.foz` without the 21,972 pipelines the rebuild failed on, 25,490 +
  2 pipelines, 5,591 modules used. Rebuild (empty Metal cache) 303 s, 0 failures, 141,561,052-byte
  blob with 6,920 MSL entries; standalone load 3 s, twice, exit 0.

| Timid window | Avg FPS | 1% low | 0.1% low | Max ms | Hitches | Conversions | Cache load |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A, template only, run 1 (first sight) | 90.88 | 11.01 | 3.09 | 323.31 | 21 | 56-60 | about 15 s |
| clean synthesized, run 1 (first sight) | 94.35 | 24.00 | 13.35 | 74.92 | 16 | 45 | 255 s |
| A, runs 2-3 | 97.49-97.55 | 44.50-44.94 | 32.66-36.56 | 27.35-30.61 | 8, 7 | | about 1 s |
| clean synthesized, runs 2-3 | 98.03-98.38 | 48.72-49.11 | 35.18-37.77 | 26.48-28.42 | 5, 4 | 45, 46 | 3-4 s |

- First sight: 1% low about doubled, worst frame 323 to 75 ms. Warm: 1% low about 4 FPS higher,
  hitches 7-8 to 4-5. 45 conversions remain in every run: timid pipelines the set does not cover.
- **The first start loaded for 255 s.** Inside the game the MSL-to-library compiles at load
  took 36 ms each on average (warm runs: 0.3 ms), so Dota's Metal cache did not hold what the
  rebuild had compiled under Dota's bundle identifier, although the standalone tool's own cache
  did. Why is not known: Apple's cache filled to 313 MB during the rebuild (25,490 pipelines);
  an eviction limit is a guess, not checked. From the second start on, loading took 3-4 s.
- Cache load time is the span from the game's first output line to its last "Read MSL from
  pipeline cache" event (approximate).
- Limits: one first-sight sample per variant (each needs an emptied Metal cache and a rebuild);
  2 warm runs per variant; logging on in all runs; the holdout window is one replay.
Verdict: KEEP the direction, not ready as built. Removing failed entries makes a synthesized
cache loadable and it beats the template on unseen content, warm and first-sight. Blocking for
users: the 255 s first start, and 141 MB / 303 s per rebuild. Next: find why the rebuild's
library compiles are missing from Dota's Metal cache at the first start (eviction, or a key the
rebuild does not match), and shrink the set to the pipelines that matter.

## 2026-11-21 - Cosmetics by hand in Demo Hero mode: how much the template and the predictor cover (1 capture run)
Hypothesis: cosmetic content (arcanas, personas, items) needs shaders and pipelines the
replay-based template lacks, and the predictor (entries below) finds most of the shaders.
Change (and how to revert): one capture run with the hook, nothing installed. The game itself
rewrote the installed pipeline cache (7,789,992 bytes before, 8,345,785 after, written at the
end of this run); no backup of the 7,789,992-byte version was taken.
Scenario / settings / build: build 6988, Steam in Offline Mode, screen unlocked, user's video
settings. `SCENARIO=herodemo HERO_START=npc_dota_hero_pudge TIMEOUT=1500` with the capture hook
(`results/bench-arcana-manual-*`, 1,092 s). The user played by hand: Pudge, Juggernaut, Faceless
Void, Crystal Maiden, Axe and Anti-Mage, with many arcanas, personas and items from the mode's
cosmetics panel (the console log shows 11 re-registrations of the mode's 48 UI listeners, read as
cosmetics-panel loads; inferred), casting abilities. No frame data.
Result:
- Capture: 748 graphics + 2 compute pipelines, 324 modules used.
- Modules: 287 already in the template (`dota-6988.foz`), **37 new**. The predictor's 17,586-module
  set holds **32 of the 37**: all 17 new `hero_ps`, all 8 + 3 new `spritecard` ps / vs, 2 of 4
  `global_lit_simple_ps`, the `projected_dota` and `panorama` ones; missed 3 `cables_ps` and 2
  `global_lit_simple_ps`.
- Pipelines: **313 of 748 (42%) are not in the template.** The synthesized set of the entry below
  holds 163 of them exactly. Against the nearest template pipeline, 220 differ in one field (pixel
  shader 106, vertex shader 32, dynamic-rendering formats `pNext` 29, vertex input 20, blend 20,
  rasterization 10), 76 in two, 17 in three.
Verdict: cosmetics are the largest source of unseen pipelines measured so far (42% of the
session, against 16% for the timid replay window, whose ground-truth capture probably ran with
the screen locked). The predictor covers their shaders well (86%),
so the open problem stays the same: producing the right pipelines at a cache size the game can
load.

## 2026-11-21 - Scripted arcana effects in Demo Hero mode: console Lua is not available (2 short runs)
Hypothesis: a script in the game's "Demo Hero" mode can spawn every arcana particle effect (7,929
`.vpcf` files under `*arcana*`), so a capture of unseen cosmetic content needs no owned items.
Change (and how to revert): `experiments/bench.sh` gained `DEMO_SCRIPT` (which Lua file the demo
scenario loads; default `herodemo.lua`) and passes `ARC_LIST` / `ARC_BATCH` / `ARC_LIFE`; new
`experiments/arcanademo.lua`. The demo scenario's temporary `game/dota/cfg/sdl_herodemo.cfg`, left
in the install by an interrupted run at 01:47 (identical to the copy in that run's folder), was
removed. Revert: delete the script, drop the two variables. The game rewrote the installed
pipeline cache during these runs (7,371,689 bytes before the smoke run, 7,789,992 before the
probe run).
Scenario / settings / build: build 6988, Steam in Offline Mode; `results/bench-arcana-smoke-*`
(200 effects) and `results/bench-arcana-probe-*` (`HERO_PROBE=1`).
Result: Demo Hero mode loads and spawns Axe, but every `script ...` line is answered with
"Unknown command: script", so no Lua runs; `find script` printed nothing to the log. The same
happens to `herodemo.lua` (its earlier trial runs left no Lua output either). The mode's own
script registers a `ChangeCosmeticsButtonPressed` event among 48 UI listeners, i.e. cosmetics
(including arcanas) can be previewed from its panel by hand.
Verdict: console scripting route blocked in this build. Open: another way to run Lua offline
(not found yet), or a manual Demo Hero session with the capture hook.

## 2026-11-21 - Building the caches from predicted shaders and synthesized pipelines - REJECT as built (3 runs A, 2 runs B)
Hypothesis: shaders predicted from the game's files, put into pipelines cloned from a template
capture, remove first-sight hitches on content the template never saw, so no capture is needed per
user or per build.
Change (and how to revert): new `experiments/synth-pipelines.py`; `fozjoin` gained `dump`,
`load` and `modules @list`. For the game runs, Dota's Metal cache was moved aside and the
installed cache pair backed up to `results/synth-2026-11-21/backup/`; AFTER THE TEST both were
put back (live blob byte-identical to the backup, Metal cache 104 MB as before).
Scenario / settings / build: build 6988, Steam in Offline Mode, user's video settings. Template:
`dota-6988.foz`. Holdout: the "timid" window, in no template capture. All Variant A runs had
`MVK_CONFIG_PERFORMANCE_TRACKING=1 MVK_CONFIG_ACTIVITY_PERFORMANCE_LOGGING_STYLE=1` set.
Result:
- Ground truth (1 offline capture run of the timid window, `results/bench-gt-timid-*`; the screen
  was probably locked during it, inferred from loginwindow events, so repeat it unlocked before
  relying on it): 620
  graphics pipelines, 357 modules. 342 of the modules and 522 of the pipelines are already in
  the template, so the gap is 15 modules and 98 pipelines.
- Of the 98: 72 use only shader modules the template has (only the combination is new), and 72
  differ from their nearest template pipeline in a single field: pixel shader 39, vertex shader
  16, vertex input 11.
- Predictor v2 (in the scratch script behind `synth-pipelines.py`'s inputs; rules in the entry
  below plus particle renderer rules from `libparticles`' `F_` feature names, and the run-time
  setting combinations the template used; the script is kept in `results/synth-2026-11-21/`,
  its inputs in `results/synth-2026-11-21/side-session-scratch/`): template 450 of 480 modules
  (in-sample: the predictor uses the template's own setting combinations), timid's 15 new modules
  15 of 15, predicting 17,586 modules (13% of the build). Particle renderer options: 82,804
  renderers from the 69,640 `.vpcf` files that have one.
- Synthesis: 16,377 recombinations plus 29,211 clones (2 per predicted shader, 28,545 distinct;
  they cover 14,731 of the 17,138 predicted shaders the template does not use, 2,407 got none),
  46,192 pipelines including the template's 1,270; 49 of timid's 98 missing pipelines are
  produced exactly. The replayed file `synth-full.foz` held 47,462 graphics + 2 compute pipelines
  (the template's 1,270 once more under their own hashes).
- Variant A, template only (rebuild 17 s with an empty Metal cache): timid run 1 (first
  sight) 90.88 FPS, 1% low 11.01, 0.1% low 3.09, max 323.31 ms, 21 hitches; runs 2-3 1% low
  44.94 / 44.50, max 27.35 / 30.61 ms, 8 / 7 hitches. About 57 SPIR-V to MSL conversions in
  every run (56-60).
- Variant B, synthesized (rebuild 805 s; 407,001,363-byte blob holding 22,125 MSL entries,
  against 587 for the template): of 47,462 graphics pipelines **25,490 were built and 21,972
  failed**: 11,287 "Shader library compile failed" ("cannot reserve 'texture' / 'buffer' resource
  location": the template's layout does not fit the swapped shader) and 6,011 "Render pipeline
  compile failed" (from recombinations: fragment inputs the vertex shader does not write, missing
  or mismatched vertex attributes). 31,503 is the number of pipeline compile attempts. **No run
  reached the replay**: `bench.sh` stopped the game at 300 s while it was still loading the
  pipeline cache (run 1: 9,304 "Read MSL from pipeline cache" events, run 2: 13,882); run 3 was
  stopped by hand after 3.7 s and does not count. 0 conversions. At run 2's rate the full
  22,125 entries would take about 8 minutes (estimate).
Verdict: REJECT as built. Prediction finds the right shaders, but MoltenVK reads (and compiles)
every entry of the pipeline cache at game start, so a cache sized for 13% of the build is unusable.
What would have to change before trying again: a much smaller prediction (the template's own
1,272 pipelines cost 17 s and 7.4 MB), one pipeline per shader instead of recombinations, and
layouts taken from shaders' own resource use instead of the template's. Not tested: putting
predicted pipelines into Apple's Metal cache only (it is read lazily) while the pipeline cache
stays small.

## 2026-11-21 - Predicting the captured shaders from materials (no game run)
Hypothesis: the part only a capture gives, which shader combos are drawn, can be predicted from
the game's own files: a material fixes its shader's static combo.
Change (and how to revert): new `experiments/combo-predict.py`. Inputs and outputs in
`results/combo-predict-2026-11-21/` and `results/stateonly-2026-11-21/listing/`; nothing in the
install or the app's data changed. Revert: delete those folders.
Scenario / settings / build: build 6988, capture `dota-6988.foz` (480 modules used), Dota
closed. The stock ValveResourceFormat CLI (sandboxed, no network) already has
`--shader_list_combos`, which for a material lists the static combos of its shader it selects.
Result:
- The install has 599,410 combo rows, 132,257 distinct modules in 340 shader files. All 480
  captured modules were found in the listing; they come from 90 shader files (88 file names,
  counting `dota/` and `core/` separately). 68 of those have 1-8 static combos and are trivial; nearly all the work is in 6: `spritecard` (particles),
  `hero`, `global_lit_simple`, `projected_dota`, `multiblend`, `water`.
- All 29,209 materials of `dota` and `core` resolved in 11 s. Materials alone cover **128 of 480**
  captured modules while predicting 4,072 modules (3% of the build).
- Hero: the captured combos carry settings the material does not: `S_MODE_FORWARD=1` (35 of 37
  captured pixel-shader statics), `S_MODE_DEPTH=1` (2), `S_ENABLE_CLOAK=1` (4). The CLI leaves
  these at 0, so no material prediction matched. Trying every material combo also with these
  three on: `hero_vulkan_50_ps` **81 of 81** captured modules covered, 1,467 predicted. Total with
  that one file expanded: **252 of 480**, 6,885 predicted.
- Particles (`spritecard`, 188 captured modules, 4 covered): the settings come from the particle
  renderer, not the material: `S_BLENDFRAMES_SEQ0` (in 508 of 562 captured pixel statics),
  `S_SATURATE_COLOR_PRE_ALPHA_BLEND`, `S_DRAW_AS_TRAIL`, `S_MAXLUMINANCE_BLENDING`,
  `S_TEXTURE_LAYERS`, `S_HSV_SHIFT`, `S_REFRACT`, plus `S_SHADER_QUALITY` (video settings),
  `S_REVERSE_DEPTH` and `S_TOOLS_ENABLED`.
- Not done: the vertex-shader listing for `hero` (not expanded: 18 of 25), the particle
  definitions (`.vpcf`), and the other pipeline state (vertex formats, target formats, layouts),
  which a predictor would still need to build a pipeline; reusing it from an earlier capture is
  the likely route.
Verdict: promising, inconclusive as a whole. Materials plus a small set of run-time pass settings
predict whole shader families exactly at a few percent of the build; particles need the
`.vpcf` renderer settings mapped to their static combos, which is the next tool.

## 2026-11-21 - What the remaining warm hitches are, with both caches filled (6 runs)
Hypothesis: the few hitches left in the warm fight window with the rebuilt caches are not shader
work (the 2026-11-20 attribution ran on the stock game and left 3 hitch frames unexplained).
Change (and how to revert): none persistent. Runs 4-6 add `MVK_CONFIG_PERFORMANCE_TRACKING=1
MVK_CONFIG_ACTIVITY_PERFORMANCE_LOGGING_STYLE=1` for that run only.
Scenario / settings / build: build 6988, Steam in Offline Mode, user's video settings, "blast"
window (`workload blast`), warm. Pipeline cache as built by the app's rebuild from
`dota-6988.foz` (a 7,371,689-byte blob), Metal cache filled. Runs: `results/bench-resid-plain-{1,2,3}-*`,
`results/bench-resid-mvk-{1,2,3}-*`; analysis `experiments/mvk-hitches.py`.
Result:

| Runs | Avg FPS | 1% low | 0.1% low | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- |
| plain 1-3 | 87.47-87.83 | 45.76-46.12 | 33.79-38.02 | 26.30-29.59 | 3, 3, 3 |
| logged 1-3 | 87.72-88.16 | 45.03-46.26 | 30.78-38.66 | 25.87-32.49 | 3, 2, 4 |

- Logging does not change the result (ranges overlap).
- **No shader conversion is left.** MoltenVK logs 0 "Convert SPIR-V to MSL" events in each whole
  run (the stock game had 777) and 587 "Read MSL from pipeline cache". Inside the window the
  remaining shader-related work is "Compile MTLFunctions into a pipeline": 261 and 300 calls,
  58 and 74 ms in total, at most 1.8 ms each, served from Apple's cache (logged runs 1-2; run 3
  is left out, see Limits).
- **Where the hitches fall** (from `frames.csv`, frames over 2x the run's median of
  11.10-11.35 ms): frame 97684 in all six runs (it was also one of the 3 unexplained frames of
  the stock-game attribution), and one or two frames in 97301-97321 in five of the six runs
  (97301/97302, 97306/97307, 97310, 97312, 97320/97321). Once each: 97503 (plain 1) and 97528
  (logged 3). They are 22.3-32.5 ms frames, not stalls of 100 ms or more.
- In the hitch frames of logged runs 1-2 MoltenVK logs little CPU-side work: waits for a
  drawable (17.7 ms in run 2's 97310; 8.2 ms plus one 0.6 ms pipeline compile in run 1's 97684),
  which is waiting on the GPU or the display, and nothing in the others. The GPU completion
  time of their command buffers is about 2.5x the window's usual (for example 6 buffers, 38 ms,
  against about 2 per frame and 15 ms on average). The engine's profile of logged run 3
  (`timedemo_profile.csv`, copied into that run's folder; whole timedemo, not per frame): worst
  CPU frame total 26 ms, "Client Rendering" up to 18 ms, "Frame Boundary" up to 15 ms,
  "Present_RenderDevice" up to 14 ms (118 ms in the stock baseline).
- Limits: the log-to-frame clock fit failed for logged run 3 (offset +3.0 s, 0 ms matched; its
  window holds 706 of 898 frame intervals), so its MoltenVK numbers are not used; the hitch
  frame numbers come from `frames.csv` and do not depend on the fit. The profile has no
  per-frame breakdown, so GPU load and render-thread CPU cannot be separated for single frames.
Verdict: hypothesis supported. With both caches filled the fight window has no shader
compilation left. The remaining hitches sit at the same moments of the replay (97684 every
time, the 97301-97321 stretch nearly every time): heavier frames from what happens there (more
GPU work, probably also render-thread CPU), not cache misses. No
hook into the pipeline-creation path can remove them. Shader work remains a lever only for
content the captures have not seen (first sight), i.e. capture coverage.

## 2026-11-21 - State-only capture joined with the install's SPIR-V (no game run)
Hypothesis: a capture with its shader modules removed, joined on the Mac with SPIR-V extracted
from that Mac's own install, replays to the same pipeline cache as the full capture. (Next step
(1) of "State-only captures" in `ROADMAP.md`.)
Change (and how to revert): new `experiments/fozjoin.cpp` (`make -C experiments bin/fozjoin`).
Everything was written to `results/stateonly-2026-11-21/`; the installed caches, the capture and
the app's data were not changed. Revert: delete that folder.
Scenario / settings / build: game build 6988, capture `dota-6988.foz` (1,270 graphics + 2
compute pipelines), Dota closed, Steam online (no game run).
Steps and result:
1. `fozjoin strip`: 7,606 records kept, 4,537 shader modules left out. State file 2,141,618
   bytes (1,230,623 with `gzip -9`), against 25,084,807 bytes for the capture. Its pipelines
   reference 480 modules, none present (`fozjoin needed`; `fossilize-list` shows 0 modules and
   1,270 + 2 pipelines).
2. The 480 modules' SHA-256 (from `fozmodules` on the capture; a shipped state file would
   carry this list) were extracted from the install's `dota` and `core` `shaders_vulkan_dir.vpk`
   with the ValveResourceFormat CLI and `VcsExport.dll`, sandboxed as in the app's check:
   480 of 480 found, 10,196,284 bytes of SPIR-V, 6 s (wall clock printed by the shell run, not
   kept in a file).
3. `fozjoin modules` built one record per file (flags 0). All 480 Fossilize hashes equal the
   hashes the pipelines reference. `fossilize-merge-db` joined state and modules: 5,611,777
   bytes, 480 modules, 1,270 + 2 pipelines, nothing missing (it holds 2 application-info
   records, one from each input; no effect seen).
4. Replay with Dota's MoltenVK through `RebuildShaders.app` (as the app's rebuild): joined and
   original both exit 0 (printed by the shell run; logs are kept for the 8-thread runs only),
   1,272 pipelines compiled, 7,371,689-byte blob, same header. With 8
   threads the bytes differ between two runs of the same file (order is not deterministic);
   with `--num-threads 1` the joined file's blob is byte-identical to the original's
   (SHA-256 `4928a4d2c82f2eaa...`, and two original runs agree with each other).
Not covered: Apple's Metal cache was not compared separately (both replays compile the same MSL
into the same per-app cache, so it is expected to match; inferred); no game run with a blob built
this way (it is byte-identical, so nothing new to measure); video settings other than the
user's.
Verdict: KEEP as the route to capture-free users. A 1.2 MB state file plus each Mac's own
install gives exactly the cache a full capture gives. Remaining open points are in
`ROADMAP.md`: how many state files a build needs (video settings) and whether to publish them.

## 2026-11-21 - Research: can a capture be produced without opening the game? (no game run)
Question: is there a way to get the pipeline list without a game run, ideally inside the
rebuild step. Read-only research in a separate analysis pass; small throwaway experiments on a
copy of the capture; nothing in the repo, the install or the app's data was changed.
Result:
- **No route needs no game run at all.** Nothing in the Steam folder or the install holds
  pipeline state (no `.foz` file, no `steamapps/shadercache`). The renderer contains Fossilize's
  reader classes but no recorder, so the game cannot record pipelines itself (on Linux, Steam's
  own layer does that). No precompile or headless shader-enumeration option was found.
- **Rebuilding pipelines from game files: dead end as the main route.** The `.vcs` files hold
  static/dynamic combos, packed raster / blend / depth-stencil state and vertex input semantics,
  but not vertex formats and bindings, render-target formats, descriptor layouts, or which
  combos are actually drawn. The capture uses 480 of the build's 132,257 modules (0.36%);
  enumerating blindly would mean tens of minutes of replay and a cache of the order of 1 GB
  (estimate, not measured).
- **A "state-only" capture works** (verified on a copy): a Fossilize module hash is FNV-1a 64
  over the SPIR-V words plus flags, so it can be computed from the shader code alone
  (recomputed for all 4,537 modules of `dota-6987.foz`: all match). The capture was split into
  a database without shader modules (2.1 MB, 1.2 MB gzipped) and the 480 used modules were
  appended again; `fossilize-list` reports the same 480 modules and 1,270 + 2 pipelines. So one
  capture per build could be shipped without Valve's shader code and joined on each Mac with
  SPIR-V from that Mac's own install. Not done yet: building the module records from the VPKs
  (instead of from the capture) and replaying the joined file.
- **Shaders are the same across platforms:** all 537 `.vcs` entries of the Mac shader packages
  match SteamDatabase's public listing for the Windows build by name, CRC32 and size. Linux is
  probably identical (not checked). That suggests the pipeline set depends on game build, video
  settings and content seen, not on the machine (inferred).
- **Steam's Linux shader pre-cache:** plausible in theory, weakest route. It is fetched per GPU
  and driver through an authenticated Steam session, there is no public download, and Linux
  databases probably contain pipeline-library pipelines and other formats that would need
  converting (inferred).
- Statistics of the current capture: 1,270 pipelines use 715 module sets, 64 layouts, 47
  vertex-input layouts, 10 attachment-format combinations, all 1x MSAA.
Open points: whether video settings change the pipeline set (decides how many state files a
build needs); whether the in-game pre-warm accepts a state-only database; and the publishing
question: a state-only file has no Valve code but is still data derived from the game (hashes of
their shaders, entry-point names, layouts).
Verdict: capture-free for users is feasible through a shared state-only capture; someone still
has to capture once per game build. Research only; nothing implemented.


## 2026-11-21 - Window rework after user feedback (no game run)
Change: no "Dota 2" title text; auto-start is a setting, off by default ("Start Dota 2
automatically after 5 seconds"), with the countdown shown on the text line and on the Play
button; the "show this window" setting is gone (the window always appears, `--quiet` skips it);
"Rebuild now" is "Rebuild shaders"; the main button always says Play; more space above and
between the buttons; the window re-checks every 2 seconds whether Dota 2 is running and again
when Play is pressed.
Checked with screenshots, dry-run: auto-start off waits at "Ready."; auto-start on shows
"Starting Dota 2 in 3 s..." and "Play (3)" and then logs the Steam URL; with a stand-in process
named `dota2` running, the line reads "Dota 2 is already running." and all three buttons are
disabled.
Not checked: the same with the real game running.


## 2026-11-21 - First real start from the standalone app (user's own start, Steam online)
Not an experiment: the user opened the installed app (by then renamed Dota2Launcher) and
pressed Play during normal use.
Result (from `launcher.log` and Steam's `gameprocess_log.txt`): launcher started 00:44:16 with no
game command, logged `launch: open steam://rungameid/570` at 00:44:20, and Steam started Dota at
00:44:22 with its usual arguments. So the standalone start through Steam works on this Mac.
Opening the app again while the game was running showed the "Dota 2 is running" state and did
not start anything.
Not covered: starting when Steam itself is not running; any frame-time measurement.
Side note: a maintenance `--rebuild` was run by hand within about two seconds of that game
start and reported success. The rebuild refuses to run when it sees the game process, but a
start that close can slip past the check; the blob it wrote was byte-size identical. Do not run
rebuilds while starting the game.


## 2026-11-21 - Standalone start and install discovery (no game run)
Hypothesis: the app does not need the Steam launch option: it can find the install itself and
have Steam start the game.
Change (and how to revert): `findGame` in `Core.swift` (library folders from Steam's
`libraryfolders.vdf`, install folder from `appmanifest_570.acf`); opened without a game command
the app's Play asks Steam with `open steam://rungameid/570`. The launch-option mode still works.
Scenario: Steam online, so the real start was not triggered; `DOTA_LAUNCHER_DRY_RUN=1` logs the
URL instead of opening it.
Result:
- Real records: finds `.../Steam/steamapps/common/dota 2 beta/game`, build 6987.
- Fake Steam folder with a second library whose path contains a space and whose manifest names
  another install folder: found there. Empty Steam folder: reports "not found" and names the
  default path it looked at.
- Standalone window: "Play (n)" countdown, then the log shows "dry run: would open
  steam://rungameid/570" (screenshot taken).
- NOT tested: that Steam really starts Dota from that URL on this Mac, and what happens when
  Steam is not running at that moment.
Verdict: keep; the real start is on the pre-release list.


## 2026-11-21 - Everything moved into the app (no game run)
Hypothesis: the scripts' jobs (state check, rebuild, after-update check, capture) can live in
one self-contained app without changing behaviour.
Change (and how to revert): `tools/launcher/Core.swift` and `Capture.swift` added, `main.swift`
rewritten; the production scripts were deleted; helpers are bundled inside `DotaLauncher.app`;
data moved to `~/Library/Application Support/DotaLauncher/`. Revert: git history.
Scenario: Steam online, so no game run. Tested through the app's no-window flags and its window
with a stand-in command.
Result:
- `--info`: reads game build 6987, the capture, a valid cache.
- `--rebuild`: 1,272 pipelines replayed, 7,371,689 bytes installed, previous pair kept.
- `--check`: "valid for build 6987: all 480 shaders the capture uses are unchanged" in 8.8 s
  (same answer as the script version). One bug found and fixed on the way: Foundation's symlink
  resolver drops the `/private` prefix of temporary folders, so the sandboxed shader listing
  could not write; the app now uses `realpath`.
- `--plan`: reads the replay lengths (125,541 and 138,108 ticks, matching the known totals)
  and plans 7 runs per replay from frame 8,000 to 115,000 / 128,000; with Steam online it
  reports "capture blocked: Steam is not in Offline Mode".
- Window: status rows, settings, "Capture shaders...", "Rebuild now"; opened without a game
  command the main button copies the launch option (screenshots taken).
- NOT tested: a real capture pass from the app (needs Steam offline and about 15 minutes), a
  game start through the app from Steam, the capture-blocked dialogs, cancelling a capture.
  The capture code is a port of the tested shell path (`bench.sh` + `precompile.sh capture`),
  not the same code.
Verdict: keep; the capture pass must be run once before release.


## 2026-11-21 - Launcher app (Swift) and repo restructure checks
Hypothesis: the launcher window can replace the shell wrapper without changing what it does.
Change (and how to revert): `tools/launcher/main.swift` built into `tools/bin/DotaLauncher.app`;
`scripts/dota-launch.sh` is now a thin entry that hands over to it. The rebuild helper bundle
lives inside the app (`Contents/Helpers/RebuildShaders.app`). Revert: clear the Steam launch option.
Scenario: started with a stand-in command (`/usr/bin/true`) in place of the game, Steam online,
so no game run and no frame data. Screenshots of the window were taken.
Result:
- Normal start: window with three green status rows, progress bar, three settings, "Play (n)"
  countdown; the command was started after 3 s (seen in a screenshot and in `launch.log`).
- `--rebuild`: the bar filled and the window showed "Shaders rebuilt in 1 s." with everything
  already warm; a later rebuild with the nested helper took 16 s and wrote Dota's Metal cache
  files. The user also opened the app directly and used "Rebuild now" once; it completed.
- `--quiet` with valid caches: no window, command started at once.
- After-update check: `scripts/capture-check.sh` now lists the game's shaders through
  `scripts/list-shaders.sh` (9 s instead of about a minute) and stores its outcome per game
  build; the launcher runs it once per build.
- `scripts/capture.sh --merge` merged the 14 existing capture runs into one file with 1,265
  pipelines (the 15-capture file used for the measurements has 1,272).
- NOT tested: the Swift launcher started from Steam's Play button, a game run through it, the
  after-update check running inside the window, and `scripts/capture.sh` end to end since the
  restructure (all need a session with the game; the capture needs Steam offline).
Verdict: keep. The measured effect of the rebuild is the earlier "Steam launch wrapper" entry;
this entry only covers the new window and the moved files.

## 2026-11-21 - Facts read from binaries and source (no experiment)
Recorded here so the documentation has something to point at. None of these is a measurement.
- **No Vulkan loader in the game.** `game/bin/osx64/` contains `libMoltenVK.dylib` and no
  `libvulkan*`. `librendersystemvulkan.dylib` imports `dlopen`/`dlsym` and contains the strings
  `libMoltenVK.dylib`, `vkGetInstanceProcAddr`, `vkGetDeviceProcAddr`; `libSDL3.dylib` contains
  `libMoltenVK.dylib` and `vk_icdGetInstanceProcAddr`.
- **How the hooks had to attach (seen in runs).** An interposer on `vkGetInstanceProcAddr`,
  `vkGetDeviceProcAddr` and the individual `vk*` symbols alone saw no calls from the game. After
  adding `vk_icdGetInstanceProcAddr` it saw every pipeline-cache call. So the game obtains its
  function table starting from `vk_icdGetInstanceProcAddr`.
- **Messages in the renderer** (`strings`): `Device ID mismatch in pipeline cache blob`,
  `UUID mismatch in pipeline cache blob.`, `Vendor ID mismatch in pipeline cache blob`,
  `Vulkan shader pipeline cache file version is %d instead of %d for %s. Deleting.` Only the
  device-id one was seen in a real log.
- **Fossilize on macOS** (read in its source at commit 556da9f, separate analysis pass):
  `cli/CMakeLists.txt` sets `NO_ROBUST_REPLAYER` on Apple, so the crash-isolating multi-process
  replay is not built; the replay tool writes the pipeline cache once, at exit.
- **MoltenVK configuration set by the game** (from the capture hook's log of
  `vkSetMoltenVKConfigurationMVK`): `synchronousQueueSubmits` 0, `metalCompileTimeout` set to the
  maximum value, `shaderSourceCompressionAlgorithm` 3. That the environment cannot override
  these is inferred from the game making this call; only the effect of other environment
  settings was tested.


## 2026-11-20 - Does a capture survive a Dota update? Checked with the game closed (6986 -> 6987)
Hypothesis: after a Dota update most shaders are unchanged, so the pipelines in an older
capture still match and no new capture run (game open) is needed.
Change (and how to revert): none to the game. New `tools/fozmodules` (lists the SPIR-V of
every shader module in a capture with its SHA-256 and how many pipeline stages use it; written
in a separate analysis pass) and `scripts/capture-check.sh` (lists the installed build's shaders with
`metal/pilot.sh batch`, compares, and registers the capture for the build if all match).
Scenario: capture `captures/dota-6986.foz` (build 6986) against the game files of build 6987,
no game launch, Steam state irrelevant.
Result:
- The capture holds 4,537 shader modules; 480 of them are used by its 1,270 graphics and 2
  compute pipelines (2,496 pipeline stages).
- All 480 used modules are present byte-identical in build 6987's shader packages: 2,496 of
  2,496 stages. Of all 4,537 captured modules, 4,528 are still present.
- Build 6987 as a whole: 132,257 distinct modules in 340 shader files (build 6971 had 132,916
  in 331); 130,235 are common to both, 2,022 are new, including new files (`outline_*`,
  `jfa_*`).
- So the 6986 capture is fully valid for 6987 and was registered as `captures/dota-6987.foz`;
  the wrapper accepts it without a notice.
- Limits: this proves the captured pipelines can still be rebuilt; it was not re-measured in
  the game on 6987 (Steam is online, benchmarks need it offline). Pipelines that only exist
  in 6987 (new shaders) are in no capture and will compile on first sight. One update only.
Verdict: KEEP. A capture run is not needed after every update: check first with the game
closed, re-capture only when used shaders changed or to widen coverage.

## 2026-11-20 - Wrapper started from Steam's Play button (user test)
Hypothesis: Steam on macOS runs `<script> %command%` from the launch options, and environment
variables can be put in front of it.
Change (and how to revert): launch option set by the user in Steam. Revert: clear the field.
Result (from `results/launch.log` and Steam's `gameprocess_log.txt`):
- `<repo>/scripts/dota-launch.sh %command%` works. Steam passed
  4 arguments: `.../game/dota.sh +@panorama_min_comp_layer_dimension 0 -prewarm_panorama`. The
  wrapper found the caches valid and started the game at 23:28:46; Steam tracked it until
  23:31:01.
- `DOTA_REBUILD=1 <repo>/scripts/dota-launch.sh %command%` does NOT work: Steam shows "Failed to
  start process for this game: OS Error 260" and the wrapper is never started. So the
  `VAR=value %command%` form from the backlog (P0, P2) is not usable on macOS Steam; variables
  have to be set by a wrapper. The wrapper's options are now arguments (`--rebuild`,
  `--no-caches`).
- This launch was with Steam ONLINE (the user's own normal start; `WantsOfflineMode` is 0 now)
  and Dota had updated to build 6987 (buildid 26821183). The wrapper noticed the build change
  and logged the "capture is from an older build" notice.
- After that session the game had rewritten its cache pair itself: blob 7,371,689 ->
  7,376,355 bytes, index 149,614 -> 118,857 bytes. Not investigated.
Verdict: the wrapper works from Steam. Benchmarks need Steam offline again, and build 6987
needs a new baseline before any further comparison. (Corrected the same day: the capture does
not need redoing, see "Does a capture survive a Dota update?".)

## 2026-11-20 - Prefill visual check: BLACK SCREEN - REJECT `MVK_CONFIG_PREFILL_METAL_COMMAND_BUFFERS=1`
Hypothesis: the +9 average FPS from prefilled Metal command buffers (entry "MoltenVK settings
A/B") comes with a correct picture.
Change (and how to revert): env var for one run only. Screen Recording permission was granted
to the shell these runs are started from, so `screencapture` works now.
Scenario / settings / build: "blast" window, wide cache, Steam offline, Dota 6986; one run
without and one with the variable, a screenshot every second during playback
(`results/prefill-shots/`).
Result:
- Without the variable: normal picture; the shots show a dense team fight at game clock 38:16
  with HUD, effects and minimap. This is also the first visual confirmation here that the
  "blast" window (counters 97250-98150) really is a team fight.
- With the variable: every one of the 17 screenshots is completely black, from loading to the
  end of the run. The run still reported 95.98 average FPS and 1% low 49.25.
- So the earlier "+9 FPS" was measured while nothing visible was drawn. The frame-time numbers
  alone could not show this.
- Limits: 1 run per variant; values 2 and 3 of the setting were not tried.
Verdict: REJECT. The option was removed from `scripts/dota-launch.sh`. Lesson for the method:
any setting that changes rendering needs a screenshot check before its numbers count.

## 2026-11-20 - Steam launch wrapper `scripts/dota-launch.sh` (2 runs through the wrapper)
Hypothesis: a wrapper in the Steam launch options can keep both shader caches valid without
any in-game step: check before each launch, rebuild with the game closed when needed, then
start the game unchanged.
Change (and how to revert): `scripts/dota-launch.sh` (set as `<path> %command%` in Steam),
`tools/shaderprogress` (the "Processing Vulkan shaders" window), `tools/cachetool check`.
It replaces only `shaders.cache.blob` when it rebuilds (previous pair kept in
`caches/previous/`) and fills Apple's Metal cache for Dota. Revert: remove the launch option;
`scripts/cache.sh use stock-6986` for the cache.
Rebuild triggers: no stamp or a changed macOS build / MoltenVK binary / capture file; the
installed blob under 1 MB; the blob header not matching this Mac's GPU and MoltenVK (the same
fields the game checks); Dota's Metal cache folder missing.
Scenario / settings / build: started the way Steam does ("wrapper game-binary args"), via
`LAUNCHER=` in `bench.sh` (offline guards as usual), "blast" window, Dota 6986.
Result:

| Case | Wrapper time before the game starts | Avg FPS | 1% low | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- |
| Dota's Metal cache moved aside (the after-macOS-update case) | 18 s rebuild from `captures/dota-6986.foz` | 85.88 | 40.94 | 30.36 | 6 |
| caches valid | 0.15 s check (measured with a dummy command) | 84.60 | 43.28 | 27.78 | 3 |
| for comparison: Metal cache emptied, no rebuild (earlier entry) | - | 68.53 | 6.64 | 397.98 | 57 |

- In the first row the game's pipeline compiles took 0.53 s in total (8.5 s without the
  rebuild), so the rebuild filled Apple's cache although its executable is named `rebuildshaders`:
  the folder is chosen by the bundle identifier, not the executable name.
- The progress window ran without errors; whether it looks right was not seen (this shell
  cannot take screenshots).
- Not tested: a launch through Steam's own Play button (the launch option itself), and
  whether Steam passes `%command%` as the binary or as `game/dota.sh`; the wrapper logs what
  it receives in `results/launch.log`.
- The prefill option the wrapper first had was removed after the visual check (black screen).
Verdict: KEEP as the everyday setup (no game-file edit, no hook during play).

## 2026-11-20 - Tinker: The game's built-in Fossilize pre-warm works on macOS - KEEP (not the default)
Hypothesis: the renderer ships Valve's Fossilize reader and a pre-warm path (strings in
`librendersystemvulkan.dylib`: `steam_pipeline_cache.foz`, `STEAM_FOSSILIZE_DUMP_PATH`,
"pre-warmed registered shaders"). If it can be switched on under macOS and given our capture,
the stock game compiles every captured pipeline while it loads.
Change (and how to revert): `scripts/prewarm.sh enable` adds one line to
`game/dota/gameinfo.gi` (`"VulkanSteamDownloadedShaderCache" "1"` in the `RenderSystem` block;
`VulkanSteamAppShaderCache` works equally; either one alone is enough). Plus two environment
variables: `STEAM_FOSSILIZE_DUMP_PATH=<dir>/steamapprun_pipeline_cache` and
`STEAM_FOSSILIZE_DUMP_PATH_READ_ONLY=<capture.foz>` (several files separated by `;` work).
No hook, no replaced cache file. Revert: `scripts/prewarm.sh disable` (verified byte-identical
to the original, sha256 `841d0765...`; backup in `results/gameinfo-backup/`). REVERTED after
the tests: gameinfo.gi is the original again.
What does NOT work: the variables alone without the gameinfo line (1 run: no log line, 18
hitches); `VulkanAdditionalShaderCache` with an absolute path (the game prefixes it with
`game/dota/`; loaded nothing).
Scenario / settings / build: as the baseline, Steam offline, Dota 6986.
Result A, first run with the true stock cache (23 KB) and the "blast" capture, logged: the game
printed `Loaded fossilize database in 0.08 seconds` and `Successfully loaded Steam Shader
Pre-cache database and pre-warmed registered shaders`; fight window 86.35 FPS, 1% low 44.88,
max 27.08 ms, 4 hitches (stock without pre-warm: 82.6-83.4 / 20.8-22.0 / 112-131 ms / 15-19).
545 SPIR-V to MSL conversions still happened, but while loading, none inside hitch frames.
Result B, all 15 captures (1,270 unique graphics pipelines when merged), 3 runs per replay:

| Replay | Avg FPS | 1% low | 0.1% low | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- |
| blast | 85.9-86.5 | 45.3-45.6 | 35.5-38.2 | 26.2-28.2 | 3 |
| wallachia | 94.3-94.9 | 45.6-46.8 | 30.9-33.7 | 29.7-32.4 | 4 |
| timid (never captured) | 96.0-96.4 | 44.9-45.9 | 32.0-35.1 | 28.5-31.3 | 5 |
| blast, Apple's Metal cache emptied first (1 run) | 87.40 | 46.58 | 37.46 | 26.70 | 3 |

- With the pre-warm on, the stock game also SAVES its own pipeline cache, without any hook:
  the installed blob went from 23,707 bytes to 5,032,124 after the first pre-warm runs and to
  7,335,207 after the 15-capture runs (saved as `caches/selfsaved-prewarm-6986`). So in result
  B the cache was no longer the stock one; only result A is "stock cache + pre-warm".
- The emptied-Metal-cache row is the important one: the first launch on an empty Apple cache
  was smooth in the fight (3 hitches, worst 26.7 ms; without pre-warm 57 hitches, 398 ms).
  The cost moved into loading: 49.9 s to demo start instead of about 19 s, with 14.5 s of
  library compiles and 11.9 s of pipeline compiles (2,916) before the window. So this route
  covers both cache layers, and it needs no standalone build step.
- Limits: 1 run for result A and for the Metal-cold row; timid's first-sight behaviour was not
  isolated here (Apple's cache already knew its pipelines); timedemo. Pipelines not in the
  capture are still compiled on first sight. gameinfo.gi is a game file: Steam's file
  verification or an update restores it, and how the anti-cheat treats the edit is unknown.
  No launch option was found that sets the switch without editing the file.
- `captures/dota-6986.foz` is the 15 captures merged with `fossilize-merge-db` (25 MB,
  1,270 graphics pipelines, 480 shader modules in use).
Verdict: KEEP. Simplest route found: one capture file, one line in gameinfo.gi, two
environment variables. It replaces both the hook training and the standalone build, at the
price of an edited game file and a longer first load. (Later the same day the launch wrapper,
which needs no game-file edit, became the everyday setup; this stays as a working alternative.)

## 2026-11-20 - MoltenVK settings A/B on the wide-cache baseline (3 runs each)
Hypothesis: some MoltenVK runtime settings change frame times in the fight window.
Change (and how to revert): one environment variable per variant, for the run only
(`scripts/ab-mvk.sh`). Nothing persistent.
Scenario / settings / build: "blast" window, `trained-6986-wide` installed, Steam offline,
Dota 6986. Control runs at the start and at the end of the series.
Result:

| Variant | Avg FPS | 1% low | 0.1% low | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- |
| control (start) | 85.9-86.3 | 45.3-46.0 | 36.4-38.2 | 26.2-27.4 | 2-3 |
| `MVK_CONFIG_SHOULD_MAXIMIZE_CONCURRENT_COMPILATION=1` | 85.7-86.6 | 45.3-45.6 | 37.0-37.6 | 26.6-27.1 | 2-3 |
| `MVK_CONFIG_PREFILL_METAL_COMMAND_BUFFERS=1` | 94.7-95.5 | 47.5-48.9 | 38.8-40.5 | 24.7-25.8 | 3-5 |
| `MVK_CONFIG_USE_MTLHEAP=1` | 86.2-86.6 | 45.1-45.6 | 34.4-37.5 | 26.7-29.0 | 2-3 |
| `MVK_CONFIG_PRESENT_WITH_COMMAND_BUFFER=0` | 86.1-86.2 | 44.7-45.8 | 37.2-37.7 | 26.6-26.9 | 2-3 |
| control (end) | 85.6-86.2 | 44.0-46.0 | 27.6-37.1 | 26.9-36.3 | 2-3 |

- Prefilled Metal command buffers (value 1, deferred encoding) give about +9 average FPS
  (+10%) and about +2.5 on the 1% low, far outside the control spread. The other three
  settings show no effect.
- The game's own MoltenVK configuration was read with the capture hook (it calls
  `vkSetMoltenVKConfigurationMVK`): compared with MoltenVK's defaults it changes only
  `synchronousQueueSubmits` 1 -> 0, `metalCompileTimeout` to the maximum, and
  `shaderSourceCompressionAlgorithm` 0 -> 3 (LZ4). So the queue-submit setting is expected not to be
  changeable from the environment (inferred from that call, not tested), and the other environment variables
  do take effect, as the prefill result shows.
- Limits: 3 runs, one replay window, timedemo. Rendering correctness with prefill was NOT
  checked by eye (no screenshots); MoltenVK documents restrictions for prefilled command
  buffers. Values 2 and 3 of the setting and the other two replays are not tested yet. In real
  play the variable would have to go into the Steam launch options.
Verdict (corrected the same day): prefill = 1 is REJECTED; the visual check showed a black
screen (see the entry "Prefill visual check"). The other three: REJECT (no effect).

## 2026-11-20 - Small facts found on the way
- Cache blob size: the game compresses cached MSL with LZ4. The standalone replay without that
  setting wrote 12,028,461 bytes; with `MVK_CONFIG_SHADER_COMPRESSION_ALGORITHM=3` it wrote
  5,035,264 bytes (game-written blob for the same window: 5,035,590). `precompile.sh build`
  now sets it. Other algorithms: 1 -> 4,020,501; 2 -> 3,969,365; 4 -> 3,697,897 bytes.
- The game's `shaders.cache` index (binary KV3, version 10; decoded in a separate analysis pass,
  `tools/shadercache_index.py`) holds only the pipeline-layout table: 144 / 198 / 200 layouts in
  the stock / blast-trained / wide files. It has no pipeline entries, no shader identities and
  no render state, so it cannot be used to rebuild pipelines.
- Game start (engine clock at demo start, from existing logs, uncontrolled): 16.6-18.8 s
  stock; 18.1-23.5 s with the 5.0 MB cache; 17.4-24.9 s with the 7.4 MB cache; 19.1-24.8 s with
  the 12 MB one; 18.4-31.1 s with the 17.7 MB one (31.1 s was the first launch after the Metal
  cache was emptied). Too noisy to show an effect of cache size.

## 2026-11-20 - Rubick: Full offline rebuild from wide captures, both caches emptied first
Hypothesis: starting with no pipeline cache from the game and an empty Metal cache (the state
after a macOS update), `scripts/precompile.sh build` alone, with Dota closed, brings the game
to the same state as in-game wide training.
Change (and how to revert): `scripts/capture-wide.sh` made 14 captures over the segments
`train-wide.sh` uses (each 141-802 graphics pipelines, 0 record failures; 323 MB with the
"blast" capture, `captures/`). Dota's Metal cache folder was moved aside, then
`scripts/precompile.sh build captures/blast-6986.foz captures/wide-*.foz` rebuilt both caches
in about 25 s with Dota closed (17,740,629-byte blob, 17 MB Metal cache). AFTER THE TEST the
original Metal cache folder (34 MB) was moved back and `trained-6986-wide` reinstalled; the
rebuilt blob is kept as `caches/precompiled-6986-wide`.
Scenario / settings / build: as the baseline; three replays, 3 consecutive runs each, in the
order blast, wallachia, timid. Run 1 of each replay is the first time the game shows that
window after the rebuild.
Result:

| Replay | Run | Avg FPS | 1% low | 0.1% low | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- | --- |
| blast (window captured) | 1 | 84.09 | 38.96 | 20.02 | 49.95 | 2 |
| blast | 2-3 | 86.1-86.9 | 45.0-45.2 | 36.6-37.4 | 26.7-27.3 | 3 |
| wallachia (replay captured, this window not) | 1 | 92.12 | 19.80 | 8.95 | 111.78 | 7 |
| wallachia | 2-3 | 94.5-95.2 | 46.4-46.9 | 33.0-35.8 | 28.0-30.3 | 4 |
| timid (never captured) | 1 | 88.85 | 10.69 | 3.00 | 332.90 | 18 |
| timid | 2-3 | 95.0-95.8 | 46.0-46.1 | 35.2-36.2 | 27.6-28.4 | 5 |

For comparison: in-game wide training, warm: 1% low 44.3-45.8 / 46.1-46.8 / 43.7-46.3. Stock
cache, first run on new content: wallachia 7.08 / 334.75 ms / 28 hitches, timid 9.79 /
162.47 ms / 30 hitches. Emptied Metal cache with full MSL cache, blast: 6.64 / 397.98 ms / 57.
- Steady state (runs 2-3) equals in-game wide training on all three replays, including the
  replay that was never captured. The offline build fully replaces in-game training.
- First run after the rebuild: the captured window is nearly warm at once (2 hitches, worst
  50 ms, instead of 57 hitches and 398 ms). Windows that were not captured still hitch on first
  sight (7 and 18 hitches), then never again: Apple's cache is per pipeline, so only captured
  pipelines can be pre-filled, while the MSL cache is per shader and generalizes.
- Limits: 1 first-run sample per replay; timedemo; game start time not measured; the blob is
  17.7 MB against 7.4 MB for the hook-trained wide cache (not investigated; MoltenVK compiles
  every entry at game start, so size may cost load time).
Verdict: KEEP as the way to rebuild after a macOS update. First-sight hitches now depend on
capture coverage, so wider captures are the lever.

## 2026-11-20 - Rubick: Offline precompilation: decision gate PASSED (standalone process, Dota closed)
Hypothesis (the project brief, phase 2): a process that is not
Dota can produce compilation artifacts that the stock game then reuses, with a measurable
benefit. Two layers were tested separately: MoltenVK's pipeline cache (translated MSL) and
Apple's system Metal cache (compiled libraries and pipeline functions).
Change (and how to revert): new tools, nothing installed permanently by these tests.
- `hook/fozcapture.cpp`: records the game's Vulkan create calls with Fossilize's StateRecorder
  (offline run, bench.sh guards). One capture of the "blast" window: 20 samplers, 763 set
  layouts, 211 pipeline layouts, 4,316 shader modules, 687 graphics + 1 compute pipelines,
  0 render passes (the game uses dynamic rendering), 0 record failures; 22.8 MB,
  `captures/blast-6986.foz`.
- `vendor/Fossilize` (commit 556da9f, x86_64 build, one macOS compile fix saved as
  `vendor/fossilize-macos-prctl.patch`): `fossilize-replay` loads the game's `libMoltenVK.dylib`
  directly and replays the capture with Dota closed: 651 graphics + 1 compute pipelines in
  about 12 s (6 threads; 651 rather than the 687 recorded calls, presumably because Fossilize
  stores identical pipelines once - not checked), writes a 12,028,461-byte pipeline cache with the game's exact header
  (vendor, device id, UUID). Why this blob is larger than the hook-trained one for the same
  window (5.0 MB, same 426 entries read by the game) was not investigated.
- `scripts/precompile.sh capture|build` wraps both steps; `tools/cachetool` inspects / merges
  cache blobs outside the game.
- During the Metal-cache tests Dota's cache folder
  `$DARWIN_USER_CACHE_DIR/com.valvesoftware.dota2/com.apple.metal` was moved aside and has
  been moved back (34 MB, original); the experimental copies were deleted.
Scenario / settings / build: as the baseline (Steam offline, Dota 6986, user settings, "blast"
window, fresh process per run).
Result, layer 1 - pipeline cache built by the standalone replay, installed next to the stock
index file:

| Cache | Runs | Avg FPS | 1% low | 0.1% low | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- | --- |
| built by standalone replay | 3 | 84.7-85.1 | 43.7-45.3 | 33.7-37.7 | 26.5-29.7 | 2-3 |
| trained in-game with the hook (`trained-6986-replay9036234584`, re-run in the same hour) | 2 | 85.0-85.1 | 45.5-45.7 | 36.3-37.0 | 27.0-27.6 | 2-3 |
| stock (baseline, earlier) | 4 | 82.6-83.4 | 20.8-22.0 | 7.6-9.0 | 112-131 | 15-19 |

The hook-trained cache is the same one that gave 86.6-87.3 average FPS about an hour earlier
(own-1..4); the roughly 2 FPS lower average here affects both rows alike and is unexplained
session drift. A logged run with the standalone-built cache: 426 MSL entries read, 0 SPIR-V to
MSL conversions. The game accepts a cache written by another process and it is as good as the
hook-trained one.
Result, layer 2 - Apple's Metal cache (1 logged run each; compile columns are MoltenVK's
whole-run totals. Rows 1 and 2 used `trained-6986-wide`, 587 entries; row 3 is the single run
`bench-own-diag` with `trained-6986-replay9036234584`, 426 entries):

| State of Dota's Metal cache folder | Avg FPS | 1% low | Max ms | Hitches | Library compile | Pipeline compile |
| --- | --- | --- | --- | --- | --- | --- |
| emptied (moved aside) | 68.53 | 6.64 | 397.98 | 57 | 14.8 s | 8.5 s |
| emptied, then filled by the standalone replay run from a bundle with Dota's identifier | 86.35 | 44.51 | 26.42 | 4 | 14.6 s | 0.39 s |
| normal warm state (earlier runs) | 86.6 | 44.6 | 28.8 | 2 | 0.05 s | 0.28 s |

- Apple's cache is per app: `fossilize-replay` run as a plain tool did NOT help Dota (the
  "emptied" row was measured after such a run). Run from a minimal `.app` bundle whose
  `Info.plist` carries `com.valvesoftware.dota2`, it writes into Dota's cache folder and
  Dota's pipeline compiles drop from 8.5 s to 0.39 s; fight-window hitches go from 57 to 4.
- Library compiles (14.6 s, at game start when the cache blob is loaded) were not helped in
  that test. Not investigated; the capture covered 426 entries and the installed blob 587.
- Without a warm Metal cache the MSL cache alone does not prevent stutter (first row).
- MoltenVK facts read from source in a separate analysis pass (revision fd418aa7; the old project's
  source tree has local patches, so the clean `git show HEAD:` files were used): the blob holds
  only MSL source plus the conversion settings, keyed by SPIR-V size + hash; a cached entry is
  reused when its MSL options are equal and every resource it uses is present in the request;
  specialization constants are not part of the key; no MTLBinaryArchive in this revision; the
  UUID contains the MoltenVK revision, macOS major.minor and GPU family, so a macOS minor
  update invalidates every blob.
- Limits: one capture of one replay window; 1 run per Metal-cache row; timedemo. The capture
  embeds this build's SPIR-V, so after a Dota update only unchanged shaders still match.
  Pipeline state cannot yet be produced without one game run (capture). Whether Valve's
  anti-cheat cares about files produced this way is unknown.
Verdict: decision gate passed for both layers. Building the caches with Dota closed works and
gives the same in-game result as in-game training. A one-time capture run per game build is
still required.

## 2026-11-20 - Alchemist: Wider training and holdout re-test (3 runs per replay)
Hypothesis: training over more content closes the coverage gap seen in the holdout test.
Change (and how to revert): `scripts/train-wide.sh`: 14 hook-loaded training runs of 4,000
frames each over replays 9036234584 and 8783006717 (7 segments each), added to the cache
trained on the "blast" window. Blob 5,035,590 -> 7,371,048 bytes; growth flattened in the last
runs. Saved as `caches/trained-6986-wide` and LEFT INSTALLED. Replay 8960991322 ("timid") was
not used for training. Revert: `scripts/cache.sh use stock-6986`.
Result:

| Replay | Stock cache (warm) | Cache trained on "blast" only | Wide cache |
| --- | --- | --- | --- |
| blast: 1% low / max ms / hitches | 20.8-22.0 / 112-131 / 15-19 | 43.2-45.5 / 27-30 / 3-5 | 44.3-45.8 / 27.0-27.7 / 2-3 |
| wallachia (in wide training) | 21.4-25.0 / 80-87 / 16-19 | 33.1-36.2 / 42-45 / 9-11 | 46.1-46.8 / 28.6-29.0 / 4 |
| timid (never trained on) | 16.9-18.1 / 105-125 / 20-24 | 37.9-39.0 / 34-39 / 10 | 43.7-46.3 / 28.8-35.8 / 5-6 |

Average FPS with the wide cache: blast 85.6-86.4, wallachia 94.9-95.3, timid 94.1-95.4.
- Correction to earlier entries: the timedemo is not uncapped. Quiet training segments ran at
  about 119 FPS, so the user's 120 FPS cap applies. Fight windows are below the cap, so the
  comparisons stand, but averages are understated wherever the cap is reached.
- Limits: 3 runs each; three replays; timedemo; windows other than "blast" not verified by eye.
Verdict: KEEP the wide cache. The never-trained replay improved from a 1% low of about 38 to
about 45 FPS, close to the trained ones.

## 2026-11-20 - Alchemist: Training at low resolution (1 training run + 1 check run)
Hypothesis: a training run does not need full resolution; the cache it produces is as complete.
Change (and how to revert): `scripts/cache.sh train smallwin -windowed -w 640 -h 360` from the
stock cache. The game wrote 640 x 360 into the user's `video.txt`; restored from backup.
`bench.sh` now restores `video.txt` automatically when a run changes it.
Result: the run did not open a small window; the game stayed fullscreen and rendered at the
lower resolution (swapchain 2294 x 1432), because `video.txt` says fullscreen. The cache it
saved (5,034,250 bytes) is complete for the window: a normal fullscreen run then read 426
entries, did 0 conversions, 86.03 FPS, 1% low 45.99, 2 hitches.
Verdict: resolution does not matter for training. A real small window was not achieved; it
would need the fullscreen setting changed for the run (not tested).

## 2026-11-20 - Alchemist: Holdout test: cache trained on one replay, measured on two others
Hypothesis: a cache trained on the fight window of replay 9036234584 also helps in replays it
was not trained on, because much of the shader set (map, UI, common effects) is shared.
Change (and how to revert): cache pair only. `scripts/cache.sh use stock-6986` vs
`scripts/cache.sh use trained-6986-replay9036234584`.
Scenario / settings / build: as the baseline, with two other replays from the old project
(`scripts/workloads.sh`): "wallachia" 8783006717 counters 89700-90600 and "timid" 8960991322
counters 55250-56150. Fight positions come from the old project's replay metadata (death ticks)
and were not checked by eye. Stock: 4 runs each, first one cold (new content) and listed
separately. Trained: 3 runs each.
Result:

| Replay | Cache | Avg FPS | 1% low | 0.1% low | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- | --- |
| wallachia | stock, first run (cold) | 81.10 | 7.08 | 2.99 | 334.75 | 28 |
| wallachia | stock, warm x3 | 90.2-91.0 | 21.4-25.0 | 11.4-12.5 | 80-87 | 16-19 |
| wallachia | trained on other replay x3 | 92.7-93.6 | 33.1-36.2 | 22.0-23.7 | 42-45 | 9-11 |
| timid | stock, first run (cold) | 85.35 | 9.79 | 6.15 | 162.47 | 30 |
| timid | stock, warm x3 | 90.6-92.0 | 16.9-18.1 | 8.0-9.5 | 105-125 | 20-24 |
| timid | trained on other replay x3 | 95.3-95.5 | 37.9-39.0 | 25.8-29.3 | 34-39 | 10 |

- A logged wallachia run with the trained cache still shows 136 SPIR-V to MSL conversions
  (400 ms): the shaders this replay needs that the training replay did not show.
- Limits: 3 runs per variant, timedemo, fresh processes; windows not verified to be fights.
Verdict: hypothesis supported. The cache generalizes well beyond its training replay (1% low
about +12 FPS on wallachia, +20 on timid; worst frame roughly halved or better), but coverage is
not complete. Wider training should close part of the gap.

## 2026-11-20 - Alchemist (merge hook): Self-trained pipeline cache via merge hook (A/B, 4 warm runs each) - KEEP
Hypothesis: the game loses the shaders its compile threads converted because they sit in
per-thread pipeline caches that are never merged into the main cache it saves. If they are
merged before the game's own save, the saved cache is complete, and later stock processes skip
SPIR-V to MSL conversion and the hitches that come with it.
Change (and how to revert):
- `hook/cachemerge.c` -> `hook/bin/libcachemerge.dylib` (x86_64). Loaded only by
  `scripts/bench.sh` with `INJECT=...` (via `scripts/cache.sh train`), i.e. only offline,
  network-blocked, `-insecure`. On the game's size query of its main `VkPipelineCache` it first
  calls `vkMergePipelineCaches` with the other live caches. It is not installed anywhere.
- One training run replaced `game/dota/shadercache/vulkan/shaders.cache` (147,833 bytes) and
  `shaders.cache.blob` (5,035,590 bytes, sha256 `83150336ac80...`); the game wrote both itself.
  This pair is LEFT INSTALLED. Copies: `caches/trained-6986-replay9036234584/` (trained) and
  `caches/stock-6986/` (what the stock game had written). Revert:
  `scripts/cache.sh use stock-6986`.
Scenario / settings / build: same as the baseline (Steam offline, Dota 6986, user settings,
replay 9036234584, counters 97250-98150, warm, fresh process per run). The A/B runs have no
hook and no logging; the only variable is the cache pair.
Result:

| Variant | Avg FPS | 1% low | 0.1% low | 99th pct ms | Max ms | Hitches | Frames > 16.7 / 25 / 50 ms |
| --- | --- | --- | --- | --- | --- | --- | --- |
| stock cache, base-1..4 | 82.6-83.4 | 20.8-22.0 | 7.6-9.0 | 25.1-27.3 | 112-131 | 15-19 | 45-53 / 10-16 / 1-3 |
| own-1 | 86.63 | 45.34 | 35.93 | 17.93 | 27.83 | 3 | 16 / 2 / 0 |
| own-2 | 87.09 | 45.26 | 36.39 | 18.30 | 27.48 | 3 | 20 / 2 / 0 |
| own-3 | 87.25 | 43.20 | 36.20 | 18.81 | 27.62 | 5 | 21 / 2 / 0 |
| own-4 | 87.10 | 45.47 | 33.85 | 17.98 | 29.54 | 3 | 17 / 1 / 0 |

- What the hook saw in the training run (`results/bench-train-hook-1-20261120-200035/
  cachemerge.log`): main cache created from the 23,707-byte blob, 6 more caches created empty,
  only 4 size queries on the main cache in the whole run. At exit the 6 other caches held
  9,175,043 bytes; after the merge the main cache was 5,035,590 bytes and the game read and
  saved it. This confirms the old project's diagnosis independently.
- A stock process with the new pair and MoltenVK logging (`bench-own-diag`, 86.62 FPS, 2
  hitches): 0 SPIR-V to MSL conversions in the whole run (stock cache: 777), 426 MSL entries
  read from the cache (stock: 17).
- The stock game left the trained pair byte-identical over 5 runs.
- Training run itself: 82.59 FPS, 17 hitches, so the hook does not disturb a run noticeably.
- Limits: the cache was trained on the exact replay window that is measured, which is the best
  case. A real match shows heroes, items and effects that are not in this cache, and those
  still convert on first sight. Timedemo, one replay, fresh process per run. Not tested: a
  different replay (holdout), a real-time (non-timedemo) run, behaviour after a Dota or macOS
  update. Whether Valve's anti-cheat cares about a cache file produced this way is unknown.
Verdict: KEEP. Largest effect found so far: 1% low about 21 -> 45 FPS, worst frame about
120 -> 28 ms, average +4 FPS. Next: widen what the training run covers and test on a holdout
replay.

## 2026-11-20 - Filled pipeline cache vs stock cache (A/B, 3 warm runs each)
Hypothesis: if the game's pipeline cache holds the MSL for the shaders a scene needs, a new
process reads them instead of converting SPIR-V to MSL, and the repeatable hitches shrink.
Change (and how to revert): replaced `game/dota/shadercache/vulkan/shaders.cache` and
`shaders.cache.blob` with a pair the old project trained on 2026-11-19 for the current GPU
device id (blob 7,278,050 bytes, sha256 `864721b7...`; index 196,689 bytes, `b2b8c851...`; from
an earlier private project's backup folder; files `01.original`,
`02.original`). It was trained on the same replay, on Dota 6971, without the user's video
settings. REVERTED after the test: the stock pair (backup in
`results/shadercache-stock-before-trained/`) is back in place and verified by hash.
Scenario / settings / build: same as the baseline (Steam offline, build 6986, user settings,
warm). Variable: the cache pair only.
Result:

| Variant | Avg FPS | 1% low | 0.1% low | 99th pct ms | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- | --- |
| stock cache, base-1..4 | 82.6-83.4 | 20.8-22.0 | 7.6-9.0 | 25.1-27.3 | 112-131 | 15-19 |
| trained cache, run 1 | 83.91 | 25.47 | 9.77 | 24.66 | 102.33 | 14 |
| trained cache, run 2 | 84.34 | 25.08 | 10.12 | 23.88 | 98.84 | 13 |
| trained cache, run 3 | 83.90 | 26.66 | 10.03 | 23.34 | 99.71 | 10 |

A fourth trained-cache run with MoltenVK logging (83.89 / 24.78 / 11 hitches) shows the mechanism:

| Whole run | Stock cache | Trained cache |
| --- | --- | --- |
| MSL entries read from the game's cache | 17 | 604 |
| SPIR-V to MSL conversions | 777 (1,770 ms) | 486 (1,119 ms) |
| conversions inside the measured window | 274 (840 ms) | 183 (534 ms) |

- The trained cache was loaded and cut conversions by about 37%. 1% low rose by about 4 FPS
  (outside the baseline spread of 1.2), hitches fell from 15-19 to 10-14, the worst frame from
  112-131 ms to 99-102 ms. Average FPS gain (about +1) is at the edge of the spread.
- Coverage is partial: 486 conversions remain, and the worst frame (97441) still has 11 of them
  (73 ms). Expected, since the cache was trained on another build and other video settings.
- The stock game never updated either cache pair in any run today (file times unchanged), with
  or without the trained pair.
- Negative result: the stock launch option `-disable_async_shaders` (1 run, with logging) changed
  nothing: 767 conversions, 17 cache reads, cache files not written, 82.71 FPS, 18 hitches.
- Limits: one replay, timedemo, 3 runs. The trained pair is an old-project artifact made with
  its hook library; only its effect was measured here, not how it was produced.
Verdict: hypothesis supported, effect modest with partial coverage. Keep the idea; a cache
trained for the current build and settings is needed to see the full effect. The stock game
cannot produce one by itself as far as tested.

## 2026-11-20 - Hitch attribution with MoltenVK activity logging (diagnostic, 1 run)
Hypothesis: the repeatable warm hitches in the baseline are caused by shader / pipeline work in
MoltenVK when a fresh process first needs a pipeline.
Change (and how to revert): env vars for one run only, `MVK_CONFIG_PERFORMANCE_TRACKING=1
MVK_CONFIG_ACTIVITY_PERFORMANCE_LOGGING_STYLE=1` (logs every MoltenVK activity with its
duration). Nothing persistent. `bench.sh` now timestamps the game's output lines.
Scenario / settings / build: same as the baseline (warm, Steam offline, build 6986). 1 run:
82.67 average FPS, 1% low 22.07, 18 hitches, i.e. inside the baseline spread, so the logging did
not visibly disturb the run. Results: `results/bench-diag-mvk-20261120-194713/`;
analysis: `scripts/mvk-hitches.py`.
Result:
- The env vars reach MoltenVK and take effect (52,709 activity lines).
- Even warm, the fresh process converts SPIR-V to MSL 777 times (1,770 ms in total, up to
  18 ms each). 274 of those conversions (840 ms) fall inside the 10.9 s measured window.
- The game's own pipeline cache supplies almost nothing: 17 "Read MSL from pipeline cache"
  events in the whole run. `game/dota/shadercache/vulkan/shaders.cache.blob` is 23 KB, was last
  written by the no-Steam smoke run and is not updated by the Steam-offline runs, although
  MoltenVK logs 35,405 cache-size calculations (all caches together; the hook later showed
  only 4 size queries on the main cache per run, the rest are the per-thread caches).
- The steps after conversion are cheap when warm: MSL -> MTLLibrary 155 ms in total (832
  calls), pipeline state 153 ms (709 calls). The system Metal cache covers those.
- 15 of the 18 hitch frames contain SPIR-V to MSL conversions. Worst frame 97441 (108 ms):
  14 conversions, 70 ms. 97395 (54 ms): 7 conversions, 35 ms. 97351 (52 ms): 11 conversions,
  30 ms. About 336 ms of conversion time sits inside the 18 hitch frames (2% of the frames,
  40% of the window's conversion time).
- Not explained: 3 hitch frames with no conversion (97271, 97684, 97442; 23-34 ms), and the
  part of each hitch beyond the conversion time (for 97441 about 38 ms).
- Limits: 1 run. Log lines carry wall-clock time and frames carry engine time; the offset
  (+0.455 s) is fitted by maximizing overlap. The fit has a clear peak (336 ms at the best
  offset, 71 ms at the median offset, 118 ms at the 90th percentile), so the match is not
  chance, but per-frame numbers are approximate. The engine's own profile for the baseline
  shows the worst frame inside "Present_RenderDevice" (118 ms of 131), consistent with the
  render backend rather than game simulation (max 10 ms).
Verdict: hypothesis supported for most hitches. The dominant repeatable cost is MoltenVK
re-converting SPIR-V to MSL in every new process because the game's pipeline cache holds
only 17 shaders. Next question: why the game's cache is not filled or saved, and whether a
filled cache removes these conversions (this is probably what the earlier "shader warmup" did).

## 2026-11-20 - BASELINE: timedemo fight window, stock game, user settings (4 runs)
Hypothesis: none; this is the reference every later experiment is compared against.
Change (and how to revert): none (stock game, stock MoltenVK, no experimental env vars or
launch options beyond the benchmark arguments in `scripts/bench.sh`).
Scenario / settings / build: `scripts/bench.sh --i-am-offline base-N`, 4 consecutive fresh
processes, 5 s apart. Replay 9036234584, timedemo counters 97000-98200 played, 97250-98150
measured (901 frames). Steam in Offline Mode, game network-blocked, `-insecure`. Dota 6986,
MoltenVK 1.2.5, macOS 27.2.1, AC power, High Power mode, no thermal warning before or after.
User video settings (see Baseline facts), render 1512 x 982, exclusive fullscreen, vsync off.
All runs warm: the same scenario had run once just before (the cold run is the entry below).
Result (frame-start deltas; hitch = frame longer than 2x the run's median):

| Run | Avg FPS | 1% low | 0.1% low | Median ms | 99th pct ms | Max ms | Hitches |
| --- | --- | --- | --- | --- | --- | --- | --- |
| base-1 | 83.36 | 20.82 | 8.05 | 11.35 | 27.29 | 124.19 | 18 |
| base-2 | 83.12 | 21.98 | 8.95 | 11.51 | 26.47 | 111.75 | 19 |
| base-3 | 82.59 | 20.83 | 8.00 | 11.49 | 25.58 | 124.99 | 19 |
| base-4 | 82.84 | 21.37 | 7.62 | 11.47 | 25.06 | 131.27 | 15 |
| cold run (entry below) | 65.48 | 5.16 | 3.29 | 11.38 | 124.53 | 304.40 | 54 |

- Run-to-run spread is small: average FPS within 0.8, 1% low within 1.2, median within 0.16 ms.
  An experiment must move a number by clearly more than that to count.
- The long frames are the same frames in every run. 9 counters are hitches in all 4 runs
  (97351, 97395, 97441, 97486, 97511, 97519, 97594, 97684, 97726) and 6 more in 3 of 4. The
  worst is always 97441 (112-131 ms warm, 304 ms cold). Hitch frames add up to about 0.6-0.7 s
  of the 10.9 s window. So the remaining warm hitches are tied to replay content in a fresh
  process, not random. Their cause (pipeline creation, asset loading, something else) is not
  known yet.
- Cold vs warm on the same build and settings: average 65.5 -> 83, hitches 54 -> 15-19. This
  matches "shader warmup helps", but only 1 cold run exists and no compile events were captured.
- Limits: a timedemo renders as fast as it can, so this is engine throughput, not real-match
  FPS or on-screen pacing. Every run is a fresh process. The 0.1% low is a single frame per run.
  The fight window (game clock 37:59-38:59) is the old project's calibration, not re-checked.
Verdict: baseline accepted for timedemo comparisons on build 6986. Re-run it after any Dota or
macOS update.

## 2026-11-20 - Benchmark with Steam in Offline Mode: first run (not a baseline)
Hypothesis: launching the game binary directly while Steam runs in Offline Mode makes the game
load the user's own video settings, and the timedemo still runs and exits by itself.
Change (and how to revert): `bench.sh` default mode is now "Steam offline" (no `-nosteam`;
sandbox allows only connections to this Mac). Side effects of the launches, all backed up:
- The first launch (19:36, interrupted when the controlling app quit) reset the user's `video.txt`:
  `Graphics Device changed, resetting video config`. The game kept the original as
  `video.txt.bak`. I restored it as `video.txt` with only `DeviceID` changed from 452985840 to
  453116912 (0x1B0203F0, the id the game now reports), so it is not reset again. The reset file
  and the other userdata config are saved in
  `results/userdata-backup-20261120-after-first-steam-launch/`. To revert the restore: copy
  `local-cfg/video.txt` from there back to Steam `userdata/<account id>/570/local/cfg/`.
- The game rewrites `machine_convars.vcfg`, `user_convars*.vcfg`, `user_keys*.vcfg` in userdata
  on launch. Benchmark convars (`sv_cheats`, `dota_spectator_mode`) were not saved into them.
  `bench.sh` now copies `local/cfg` into each run folder first and warns if `video.txt` changes.
Scenario / settings / build: Steam running, Offline Mode saved in its config, outbound network
denied except to this Mac. Dota build 6986 (Nov 19 2026): Steam updated the game from 6971
when it was started, before going offline. User video settings: 1512 x 982 render size,
exclusive fullscreen (swapchain 3024 x 1964), vsync off. 1 complete run, exit code 0.
Result: 901 frames, 65.48 average FPS, 1% low 5.16, 0.1% low 3.29, median 11.38 ms,
99th percentile 124.53 ms, max 304.40 ms, 54 hitches (28 frames over 50 ms, spread over the
whole window). Results: `results/bench-steam-smoke-20261120-193921/`.
- Steam API connected (`SteamAPI_Init succeeded`, `logged on = 0`), settings loaded from
  userdata, `video.txt` unchanged after the run.
- This was the first run on a new game build with settings that had not run since the device
  id changed, so the many long frames are most likely first-time pipeline compiles (not
  proven: no compile events were captured). The system Metal cache
  (`$DARWIN_USER_CACHE_DIR/com.valvesoftware.dota2/com.apple.metal`) was written during the
  run; the game's own `game/dota/shadercache/vulkan/` files were not touched this time.
- Median frame time is lower than in the no-Steam run (11.4 vs 14.3 ms) with different
  settings and build, so the two runs are not comparable.
Verdict: the launch method works and uses the real settings. Not a baseline: needs 3+ runs to
separate cold from warm.

## 2026-11-20 - Benchmark harness smoke run without Steam (not a baseline)
Hypothesis: `scripts/bench.sh` can play the fight window of replay 9036234584 offline, exit by
itself, and produce frame times comparable to the old project's.
Change (and how to revert): none intended. The engine rewrote
`game/dota/shadercache/vulkan/shaders.cache` and `shaders.cache.blob` (see below); the previous
files were NOT backed up and cannot be restored. It also wrote `console.log`,
`Source2BenchV2.csv`, `timedemo_profile.csv`, `rich_presence_persistent_data.txt`,
`cfg/boot.vcfg` and `steam_appid.txt` in the install. `bench.sh` now backs up the shader cache
before each run.
Scenario / settings / build: direct launch, `-nosteam -insecure`, outbound network denied by
sandbox (check passed), Steam not running. Timedemo counters 97000-98200, measured 97250-98150.
Dota 6971, macOS 27.2.1, AC power, High Power mode. 1 run, 40 s, exit code 0.
Result: 901 frames, 66.07 average FPS, 1% low 18.03, 0.1% low 8.61, median 14.30 ms,
99th percentile 32.97 ms, max 116.13 ms, 14 hitches. Results: `results/bench-smoke-20261120-193109/`.
- MoltenVK 1.2.5 confirmed from our own log. Swapchain 1512 x 982, scale 1.0.
- The run started with a cold pipeline cache: `Device ID mismatch in pipeline cache blob (Got:
  1b0003f0 Expected: 1b0203f0) ... will start fresh`. The old project's logs from Nov 5-7 show
  device id 0x1B0003F0 with the same launch method, so the id the game sees has changed since
  then (cause not established; a macOS update is a guess). Any launch would have hit this. It
  explains worse lows than the old warm runs (1% low about 25-27, 4-7 hitches) at the same average.
- The user's video settings were not used. Without Steam the game cannot reach the userdata
  folder (`Requested non-existent write path USRLOCAL`, `Failed to save video settings config`),
  so it ran on its own defaults. Which settings those are is not known yet.
- The fight window (37:59-38:59) is still the old project's calibration, not re-checked.
Verdict: harness works. Numbers are not a baseline until the video settings question is solved
and there are 3+ warm runs.

## 2026-11-20 - Metal batch: largest module of every shader file (331 modules)
Hypothesis: the offline chain from the pilot below holds across the whole shader set, not just
4 hand-picked shaders. Toolchain check only; not a performance experiment.
Change (and how to revert): none to the game or system. `metal/pilot.sh batch`; output in
`results/metal-batch-20261120-192218/` (git-ignored). Revert: delete it.
Scenario / settings / build: same tools and flags as the pilot. Input: every `.vcs` in
`game/dota` and `game/core` `shaders_vulkan_dir.vpk` (523 files; 331 contain modules). From each
of the 331, the largest SPIR-V module was taken (ties: lowest static, then dynamic id). 1 run.
Result:

| File type | Files | Translate + compile + link + load |
| --- | --- | --- |
| vertex (`_vs`) | 137 | 137 pass |
| fragment (`_ps`) | 137 | 137 pass |
| compute (`_cs`) | 40 | 40 pass |
| geometry (`_gs`) | 8 | 0 pass: stage not supported by `translate` (Metal has no geometry shaders) |
| ray tracing (`_rtx`) | 9 | 0 pass: 3 unsupported stage, 1 has two entry points, 5 SPIRV-Cross error "Currently no block to insert opcode" |

- 314 of 314 vertex/fragment/compute modules pass every step. All 17 failures are at the
  translate step, in geometry and ray-tracing files (16 in core, 1 in dota:
  `visualize_physics_gs`). Whether the game ever uses those 17 on macOS was not checked.
- Corpus size, counted here: 600,784 combo rows, 132,916 distinct modules (128,803 in dota,
  4,125 in core, 12 shared), 2.85 GB of SPIR-V. The distinct count equals the earlier project's 132,916.
- Cost for the 314 passing modules, one process per step, serial: translate 3.6 s, compile
  15.2 s (median 42 ms, 95th percentile 85 ms, max 246 ms), link 7.6 s. Largest module:
  590,876 bytes (`rtx_generate_scrambled_halton_samples_cs`).
- Load (library + function lookup, no pipeline state): max 0.278 ms.
- Compiler warnings in 85 modules, mostly unused constants; 3 "used uninitialized" warnings
  (not investigated).
- Limits: one module per file, chosen by size, is not a random sample. `hero_ps` alone has
  47,017 modules and only 1 was tested. Still not checked: the earlier project's 7,907/7,916 runtime match
  and its timings.
Verdict: the chain works for every vertex/fragment/compute shader file; geometry and
ray-tracing files do not translate with this tool. No FPS or frame-pacing claim (same reasons
as the pilot).

## 2026-11-20 - Metal pilot: extract -> translate -> compile -> load (4 shaders)
Hypothesis: real Dota 2 Vulkan shaders can be taken from the installed game and turned into
loadable Metal libraries offline, as an earlier private project claimed. This is a
toolchain check only; it is not a performance experiment.
Change (and how to revert): none to the game or system. New code in `metal/`; output in
`results/metal-pilot-20261120-191500/` (git-ignored). Revert: delete both.
Scenario / settings / build: `metal/pilot.sh`, no game launch, no network. Installed
`game/dota/shaders_vulkan_dir.vpk` -> `.vcs` (stock VRF CLI 21.1) -> SPIR-V (startup hook
`VcsExport.cs`) -> MSL 3.0 (SPIRV-Cross, MoltenVK-pinned source fd418aa7, default options) ->
`xcrun metal -std=metal3.0 -target air64-apple-macosx15.0 -O2 -c` -> `xcrun metallib` -> loaded
in a new process on "Apple M4 Pro". macOS 27.2.1, Xcode 27.2, metal 32023.922.
Result (2 runs, same outcome; times from run 2, single measurement each, not a benchmark):

| Sample | static / dynamic | SPIR-V bytes | MSL bytes | metallib bytes | translate ms | compile ms | link ms | load ms |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| hero fragment (trivial alpha-test) | 66 / 0 | 1,900 | 1,314 | 4,892 | 13 | 832 (first call, cold) | 220 (cold) | 0.107 |
| particle vertex | 0 / 0 | 6,896 | 5,163 | 7,236 | 13 | 71 | 25 | 0.100 |
| bloom compute | 1 / 1 | 6,444 | 5,123 | 6,668 | 11 | 68 | 26 | 0.109 |
| hero fragment, largest module | 440753 / 14 | 35,176 | 24,800 | 19,436 | 14 | 132 | 24 | 0.095 |

- All 4 translate, compile, link and load; the entry (MainPs / MainVs / MainCs) is found with the
  right function type. Only compiler output: unused-constant warnings.
- The three SPIR-V sha256 values the earlier project recorded reproduce exactly from a fresh extraction.
- The three sampled `.vcs` files hold 68,782 combo rows and 47,017 distinct modules (47k of
  them in `hero_vulkan_50_ps.vcs`, 1.0 GB as loose `.spv`). Largest hero module is 35,176 bytes.
- "load ms" is `newLibraryWithURL:` + `newFunctionWithName:` only. No pipeline state is
  created, so no GPU back-end compile happens; this number says nothing about in-game hitches.
- Not checked: the earlier project's 132,916-module total, its 7,907/7,916 runtime match, any of its timings.
Verdict: the offline chain works (keep `metal/` as a tool). No FPS or frame-pacing claim: stock
Dota does not load these `.metallib` files, and standalone MSL is not the MSL MoltenVK generates
per pipeline.

## Carried over - shader warmup
Source: the earlier project. Its numbers were never copied here and it is not relied on. This
project's own measurements of the same idea are the entries "Self-trained pipeline cache via
merge hook" and later.
Verdict: superseded by those entries.

## Carried over - alternative libVulkan / MoltenVK build
Source: earlier project.
Result: no improvement; impression was that it got slower (not quantified).
Verdict: REJECT for now. Reopen only with a concrete reason (for example a
specific MoltenVK fix that maps to a measured bottleneck).

## Baseline facts (read 2026-11-20)
- Machine: MacBook Pro, M4 Pro (12 CPU cores: 8 performance + 4 efficiency; 16 GPU
  cores), 24 GB. On AC power, `pmset` powermode 2 (High Power), Low Power Mode off.
- macOS version: 27.2.1 (26B131).
- Dota 2 build / date: ClientVersion 6986, Nov 19 2026, Steam buildid 26799465 (updated by
  Steam on 2026-11-20 about 19:35). Before that: 6971, Nov 03 2026, buildid 26414235; the Metal
  entries below and the no-Steam smoke run used 6971.
- Binary architecture: x86_64 only (`dota2`, `libengine2.dylib`, `librendersystemvulkan.dylib`),
  so the game runs under Rosetta 2. `libMoltenVK.dylib` is universal (x86_64 + arm64).
- Bundled MoltenVK: sha256 `071956ff...582827` (same in builds 6971 and 6986), built from commit
  `fd418aa7`, version 1.2.5 (`MoltenVK version 1.2.5, supporting Vulkan version 1.2.261` in our
  own run logs).
- GPU device id reported to the game: 0x1B0203F0. It was 0x1B0003F0 in the user's `video.txt`
  and in old-project logs from Nov 5-7. Cause of the change not established.
- Display: built-in Liquid Retina XDR, 3024 x 1964. The game's `video.txt` requests
  120 Hz; the display's actual refresh rate was not read.
- Video settings (`video.txt`, the user's own, restored after the game reset them on
  2026-11-20): 1512 x 982, fullscreen, vsync off, high-DPI off,
  render scale 1, FSR off, FXAA on, normal maps on, shader quality 0, shadows / SSAO / specular /
  bloom / grass / tree wind / ambient creatures off.
- Launch options: none found in Steam's `localconfig.vdf` (to confirm in Steam).
- Baseline numbers: see "BASELINE" entry (about 83 average FPS, 1% low about 21, 15-19 hitches
  per 901-frame window, warm). Harness: `scripts/bench.sh` (timedemo of replay
  9036234584, fight window counters 97250-98150) and `scripts/frames-summary.py`.
- Parser check: `frames-summary.py` on the old project's 5 stock frame CSVs (same Dota build,
  windowed 1512 x 982) gives 66.3-66.7 average FPS, median frame 14.6-14.7 ms, one 83-96 ms
  frame per run. Average, median, 99th percentile and maximum equal the old project's own
  numbers for run 01. These are old-project measurements, not a baseline for this project.
