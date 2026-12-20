# Incremental rebuild (design; levels 1-2 built, level 3 built and off)

> Upstream reference at `facfe92`. See the [Intel README](../README.md) for this fork’s build and test instructions. Upstream timings refer to Apple Silicon. The Intel app omits the experimental options and self-updates.

Status (2026-11-25): levels 1 and 2, the failure memory, the lock, the invalidation gaps and the staleness signal are
in the app (`src/launcher/Incremental.swift`, `Update.swift`); level 3 (the delta replay) is in the app behind
the constant `deltaEnabled` (`Update.swift`), **off**; test V1 passed ("V1 result" below), and it stays off until a real Dota
update has been checked as V5; until then new pipelines mean a full rebuild. See
"Implementation" at the end for what was built, where it differs from the text below and what is not verified. The
measurements behind the design are in `FINDINGS.md`, 2026-11-25, "How much a Dota update changes of what the
rebuild reads". Parts that are reasoned and not measured are marked **(unverified)**; "Before it becomes the default"
lists the tests. Since 2026-11-26 a full rebuild installs a first tier before the rest; what that adds to the state is
in "The first tier in the incremental state" at the end.

## The problem

The rebuild's stamp names the game's build number, so every Dota patch forces the whole rebuild: about 43 minutes for the full set in one step (since 2026-11-26 the default rebuild is
the first tier, about 12 minutes), several times a week. In the one update that can still be examined on this Mac (6987 -> 6988) no shader file
changed and at most 0.52% of the derived pipelines were new. A rebuild that fails with a failed shader library
writes no stamp, so it starts again at every launch. And a stale engine table shows only as a line in
`launcher.log`.

## The idea in three levels

```mermaid
flowchart TD
    start(["Launch"]) --> env{"Environment key<br/>unchanged?"}
    env -->|no| full["Full rebuild<br/>(about 43 min, as today)"]
    env -->|yes| trig{"Build number or package<br/>directories changed?"}
    trig -->|no| play(["Play"])
    trig -->|yes| list["Level 1: list the package directories<br/>(export manifest, about 1 s)"]
    list --> same1{"Manifest and<br/>set inputs unchanged?"}
    same1 -->|yes| stamp["Write the new stamp"] --> play
    same1 -->|no| derive["Level 2: export the changed entries,<br/>derive the pipeline list (about 1 min)"]
    derive --> diff{"New pipelines?"}
    diff -->|none| stamp
    diff -->|"more than 20% of the set"| full
    diff -->|some| delta["Level 3: replay only the new pipelines<br/>into a copy of the installed cache,<br/>spread passes over the new ones"]
    delta --> install["Install, write list and stamp"] --> play
    full --> play
```

1. **Fingerprint.** The export's manifest (every entry the derivation reads, with the CRC32 the package directory
   stores for it) is already a content fingerprint of the game files. If it and the other set inputs are unchanged,
   the caches are valid whatever the build number says: write the new stamp, done.
2. **Pipeline list.** If entries changed, export them, derive the pipeline list and compare it with the list the
   installed caches were built from. Many changed files change no pipeline (a texture, a particle's numbers). No new
   pipeline: write the new list and stamp, done.
3. **Delta.** Replay only the new pipelines into a copy of the installed cache file and run spread passes over the
   new pipelines only.

## What a rebuild depends on

| Layer | What identifies it | A change invalidates | A change provably does not touch |
| --- | --- | --- | --- |
| Game build number (`steam.inf`) | `ClientVersion` | nothing by itself; it is only a hint that files may have changed | everything, when the manifest below is unchanged |
| Game files the export reads: `.vcs` in `dota` and `core` `shaders_vulkan_dir.vpk`; `.vmat_c`, `.vpcf_c`, `.vmdl_c`, `.vmesh_c` in `dota` and `core` `pak01_dir.vpk`; `.vmdl_c`, `.vmesh_c` in the map packages | per entry: the CRC32 in the package directory (no content read); all together: the SHA-256 of the export manifest | the export sections of the changed entries; a material also when its shader's files changed (already in its version) | every other entry's section (copied, not re-read); the caches, until the pipeline list changes |
| Export (`invoker-export.bin`) | the manifest | the derived list | - |
| Engine table (`invoker-engine.txt`) | SHA-256 of the file | the derived list (rows added: new pipelines; rows changed: new and gone) | the export; cache entries of pipelines that stay |
| Rules (`invokerVersion`, the `fozsynth` in the app) | the version number | the derived list | the export |
| Shader quality (`video.txt`, `setting.shaderquality`) | the number | the derived list | the export |
| Derived pipeline list | per pipeline: FNV-64 of its text (all render state; shader modules named by the SHA-256 of their SPIR-V); all together: a digest of the sorted hashes | the new pipelines need a replay; gone ones need nothing | cache entries of every pipeline whose hash is in both lists |
| MoltenVK in the game (`libMoltenVK.dylib`) | SHA-256 (in the stamp today) | the whole cache file (translation and file format can change) and with it Apple's entries | the export and the list |
| macOS build (Metal compiler, GPU driver) | `sw_vers -buildVersion` (in the stamp today) | Apple's Metal cache; the cache file only if its header check fails (`cachetool check`) | the export and the list |
| GPU | the cache file's header (vendor, device, cache UUID); Apple's cache has a folder per GPU | both caches | the export and the list |
| Length of the game's executable path and file name | two numbers (`gameLengthExecutable`) | Apple's library entries (filed under these lengths, FINDINGS 2026-11-24) | the cache file. In the stamp as `pathlen` (see "Implementation"), so a moved Steam library is noticed |
| Other video settings (resolution, FSR, render scale, parallax, ...) | - | nothing: the list does not read them. They change which of the derived pipelines the game draws, and possibly formats the table was not learned with (coverage, not validity) | both caches |
| MoltenVK cache file (`shaders.cache.blob`) | SHA-256, first 8 bytes (`blob.sha`) | - | - |
| Apple's Metal cache for Dota | no content identity the app can read; its size (`libraries.data`) only tells whether macOS emptied it | if it shrank: every Metal entry may be gone, replay and spread passes are due | the cache file |

Engine libraries (`librendersystemvulkan.dylib`, `libscenesystem.dylib`) are not an input of the caches. A change
there can make the engine table stale; that is the staleness signal's business (below), not a reason to rebuild.

Steam's own records were considered as the fingerprint and rejected: `appmanifest_570.acf` names a manifest id per
depot and `depotcache/*.manifest` holds a SHA-1 per file, but per package file, not per entry; the format is
Steam's private one and the files may be absent. The package directories give a finer answer in about the same
time. The depot records remain useful to maintainers for looking back one update (`.local/results/incremental-2026-11-25/`).

## What was measured

All from FINDINGS 2026-11-25 (one update pair on disk, upper bounds; no replay was run):

| Between 6987 and 6988 | Changed or new |
| --- | --- |
| Shader files | 0 of 537 |
| Exported entries | at most 3,049 of 153,608 (2.0%) |
| Derived pipelines | at most 8,992 of 1,740,977 (0.52%), none gone |
| Shader modules used by the set | 0 of 12,904 |
| MoltenVK, renderer libraries | unchanged |

A stand-in for a content patch (one hero added): 1,832 new pipelines (0.105%), 5 new modules. Over 17 days and
several builds (6971 -> 6987) 1.5% of all shader modules were new, so larger patches do change shaders.

How often a build changes nothing the rebuild reads cannot be said from one pair. The app should collect it (see
"Evidence over time").

## Formats

### Stamp (`caches/stamp.txt`), version 2 (implemented; parts as in Decisions 3 and 8)

One line, as today, in three parts:

    env: macos=<build> moltenvk=<sha16> pathlen=<path bytes>,<name bytes> layout=<cache layout version>
    set: export=<sha16 of the manifest> conventions=<sha16> quality=<n> invoker=<rules version> list=<sha16 of the installed list>
    hint: build=<ClientVersion> dirs=<sha16 over size and modification time of the package directory files and the map package names>

- `env` differs: full rebuild.
- `hint` differs, `env` equal: run level 1. The hint is never proof, only the trigger, so a file changed without a
  new build number is also noticed.
- `set` is compared after level 1 (manifest) and level 2 (list).
- `layout` is a new constant for how the caches are built (spread schedule, replay settings such as compression).
  Changing it forces a full rebuild. `invokerVersion` no longer does: a rules or table change goes through the diff.
- A version 1 stamp (today's) is read as: same `macos`, `moltenvk`, `export`, `conventions`, `quality`, `invoker`
  means the installed caches are those of the current derivation; the list is then written by one derivation
  (about 1 min, no replay) the first time the new app runs.

### Installed list (`caches/installed-set.txt`) (implemented)

What the installed caches were built from. Text, written by `fozsynth`, replaced by rename:

    # dota-2-launcher installed set 1
    # pipelines=1741379 modules=12904 full=2026-11-25 full_blob_bytes=355309286 added_since_full=0 dead_modules=0 metal_bytes=<n> quarantined=0
    g 0003a1c4e5b7d912
    g ...
    c 51d0...

- One line per pipeline, sorted: `g` graphics, `c` compute, then the 16-digit hash. The graphics hash is the one in
  the first column of `groups.tsv`. The compute hash must be made the same way (FNV-64 over the text with the
  module named by its SHA-256); today's compute hash uses Fossilize's module hash, which needs the SPIR-V.
- About 32 MB for 1.74 million pipelines. A binary form (8 bytes each, 14 MB) is an implementation choice.
- `caches/installed-modules.txt`: the SHA-256 of every module the set uses (today's `modules.txt`), for counting new
  and dead modules.
- Collisions: 64 bits over 1.74 million pipelines, about 1 in 10 million for any pair. A collision would hide one
  new pipeline, which then compiles in the game.

### Failure memory (`caches/failures.txt`) and quarantine (`caches/quarantine.txt`) (implemented; key differs, see Implementation)

    failures.txt:   <key> <kind> <count> <first time> <last time> <next automatic try> <note>
    quarantine.txt: <pipeline hash> <vertex module sha256> <pixel module sha256> <key> <date>

`key` = SHA-256 (first 8 bytes) of the `env` part, the app version and, for `failures.txt`, the digest of the list
that was being built. Both files are plain text and safe to delete (everything is then tried again).

### Evidence over time (`caches/updates.tsv`) (implemented)

One line per handled update, local only, never sent anywhere: date, build from -> to, level reached (1, 2, 3 or
full), entries changed per kind (the export prints `read=` and `reused=`), shader files changed, pipelines new and
gone, modules new and gone, passes run, seconds per step, cache file bytes before and after. This is the data that
answers "how often does a build change nothing", and that tunes the thresholds below.

## The algorithm (steps 1-10 implemented; step 11 behind the switch)

At launch (`readState`), in this order:

1. Read the stamp. No stamp, or the `env` part differs, or the cache file's header does not match
   (`cachetool check`): full rebuild, as today.
2. Cache file hash differs from `blob.sha`: put back the kept copy, as today.
3. Apple's Metal cache is missing, or its `libraries.data` total is under 90% of `metal_bytes`: full rebuild (macOS
   emptied it). The game only ever adds to it.
4. `hint` equal: valid, play.
5. `hint` differs: an update check is due. It runs on the rebuild's thread with the status "Checking what the Dota
   update changed..." and does steps 6-8. Play is offered at once ("Skip and play" as today).

The update check:

6. Run the export (`updateInvokerExport`). It lists the directories, re-reads only changed entries and prints
   "unchanged" when none are. Compute the `set` part.
7. `set` equal to the stamp's (apart from `list`): write the stamp with the new `hint`. Log
   `update <a> -> <b>: nothing the rebuild reads changed`. Done.
8. Otherwise derive the list without a database: `fozsynth derive <export> <table> <work> --quality <q>
   --installed <installed-set.txt> --quarantine <quarantine.txt>` (new options; design, built differently: these
   options do not exist, `fozsynth derive --set` writes the full list and the diff is in Swift, `diffSets` /
   `installList`, see "Implementation"). It writes:
   - `set.txt`: the full new list in the installed-list format;
   - `new.txt`: hashes in the new list, not in the installed one and not quarantined for the current key;
   - `gone.txt`: hashes only in the installed one;
   - `delta-groups.tsv`: for each new pipeline its place in the four sibling groupings, counted among the new
     pipelines of its group only;
   - `modules.txt` for the new pipelines only;
   - the count of new shader families without engine rows (staleness signal).
9. `new.txt` empty: install `set.txt` as the installed list, write the stamp. Done (no replay).
10. `new.txt` larger than 20% of the new list, or a compaction rule holds (below): full rebuild.
11. Otherwise the incremental rebuild:
    1. Work folder `caches/resume/`, steps file keyed by the target stamp and `blob.sha` (the base).
    2. Extract the SPIR-V of the modules in the delta's `modules.txt` and write `delta.foz` (`fozsynth derive ...
       --only new.txt --spv <dir>`; design, not built: `--only` does not exist, the built version is the first
       version below): the new pipelines, their modules and layouts. Step `delta-set <count>`.
       (First version, no new database code: write the full database as today and replay with
       `--on-disk-replay-whitelist` made from `new.txt`, the mechanism the spread passes use. About 55 s more.)
    3. Copy the base cache file to the work folder: `caches/installed.blob` if its hash equals `blob.sha`, else the
       live file if its hash does; neither: full rebuild. On APFS the copy is a clone.
    4. Replay `delta.foz` into the work copy from the same-length helper (`runReplay`, writable). MoltenVK loads the
       file, finds every earlier entry, appends only the Metal source of new module and setting combinations, and
       the replay writes the file back. Exit code not 0: failure rules. Failed libraries above 0: discard the work
       copy, go to "Failed libraries". Step `delta-replay`.
    5. Spread passes over the new pipelines: the schedule of today (v 1..., b 1-9, f 1-3, m 2) with the places from
       `delta-groups.tsv`, each pass read-only against the work copy. Step `delta-spreads <passes done>`.
    6. Install: `placeBlob` (copy and rename), `blob.sha`, the kept clone, the installed list and modules (by
       rename), `updates.tsv`, and the stamp last. The stamp is the commit: a crash before it leaves the old stamp,
       and the next launch finds the same delta again and replays it against entries that already exist.
    7. `cachetool prime` as today (it loads the whole file; 4 s when every library is already filed).

### Why the cache file can be extended (reasoning; tested by V1)

Read from MoltenVK 1.2.5 (`fd418aa`, the version in the game): the file is a header and a flat list of entries, each
a shader module key (SPIR-V size and hash), the conversion settings, and the compressed Metal source. There are no
per-pipeline entries. In memory there is one list per module, in file order; a lookup takes the first entry whose
settings match; a miss appends at the end; nothing is removed. So after a replay into an existing file every
earlier entry is still there in the same order, and a pipeline that matched an entry before matches the same one
after. The ordered union of 2026-11-24 was exactly this (a second set replayed into the first set's file) and was
kept after an in-game series. The variant that merged two finished files (`cachetool merge`) was a little worse in
one window because merging changes which entry some pipelines get; the incremental path never merges files.

Apple's Metal cache is appended to by every process that compiles; the game does it during play. The replay and the
passes add entries the same way as today.

### Pipelines that no longer exist (compaction rules implemented)

- In the cache file a gone pipeline costs nothing by itself (no per-pipeline entries). Entries of a shader module
  the game no longer has stay as dead bytes: about 27 KB per module on average (355 MB / 12,904), loaded at every
  game start. With 5 new modules for a new hero and none in the measured update, growth is far from the game's
  4,096 MB limit (FINDINGS 2026-11-25) and from the size where start time moves (a 526 MB file started 4 s slower than
  a 284 MB one, FINDINGS 2026-11-24).
- In Apple's cache dead entries stay until macOS clears it.
- Compaction is a full rebuild. Do one when any of these holds:
  - the work copy after the delta replay would exceed 1.25 x `full_blob_bytes`, or 2,048 MB;
  - `added_since_full` exceeds 20% of the list;
  - `dead_modules` exceeds 10% of the modules.
  The thresholds are proposals; `updates.tsv` will show whether they are ever reached.

### Spread passes for the delta (implemented behind the switch; verified by V1)

Why the passes exist: inside one process Metal reuses a program it compiled for a sibling pipeline (same shaders,
state the shader code cannot see differs) and files no cache entry for the second one; a game process that never
compiled the first then misses. Entries already on disk do not suppress filing: every spread pass runs against a
cache that already holds the main replay's entries, and the passes still add their own (71,145 -> 82,141 entries,
FINDINGS 2026-11-25).
What matters is which pipelines were compiled earlier in the same process.

In a delta process only new pipelines are compiled. So:

- An old pipeline needs nothing: its entries were filed when it was built.
- A new pipeline needs a process in which none of its siblings was compiled before it. Its old siblings are not
  compiled in a delta process at all; only new siblings count. Places are therefore counted among the new members of
  each group, and the pass count is the largest number of new members in a group, not the group's size: at most 35
  passes for the measured update (v 22, b 9, f 3, m 1) against 199.
- No group with two new members: no spread pass at all.

**(verified by V1, "V1 result" below; the fallback was not needed)** The full schedule is known to file every entry only by an entry-for-entry test on build 6988, and
63 of its entries come from siblings in different v groups. Whether the schedule over new places files every entry
a full rebuild of the new set would is test V1 below. If it does not, the fallback is the full schedule's places
restricted to the new pipelines (every pass of the 199 that contains a new pipeline, with only the new ones): the
same co-membership guarantee as today, more passes.

The passes still cannot run in parallel (FINDINGS 2026-11-24).

### Resume and install (implemented)

- The steps file works as today, with the new step names and keyed by target stamp and base hash. A new update
  during an unfinished one changes the key: the work folder is dropped, the installed list still describes the
  installed file, and Metal entries the unfinished run added are valid entries nobody asks for.
- Install stays atomic for the cache file (`placeBlob`). The installed list is written before the stamp. A crash
  between the cache file and `blob.sha` makes the next launch put the old clone back, which matches the old list.
- "Skip and play" and "Dota 2 is running" stop between steps as today; nothing is installed while the game runs.

## Failures (implemented; rule 5 behind the level 3 switch)

Today a replay with failed libraries discards the work and writes no stamp, so the same 15-45 minutes repeat at
every launch.

Rules:

1. **Remember.** Every failed rebuild or update writes a line to `failures.txt` under its key. Before starting
   automatic work the app looks the key up. Stopping (Skip, Quit, game started) is not a failure.
2. **Deterministic failures** (failed shader libraries, a derivation that fails, a database that cannot be written,
   shader files the extraction cannot read): no automatic retry while the key
   is the same. The key changes with new game files, a new macOS, MoltenVK or app version.
3. **Other failures** (replay exit code, a helper that crashed, no disk space: a failed write with less free space than
   a rebuild needs, `rebuildDiskNeed`, about 2 GB at level 0 and an assumed 8 GB at level 1): one automatic retry at the next
   launch, then not before 1 day, then not before 7 days.
4. **The caches from before stay installed and count as valid for play.** The window says so and offers
   "Try again", which ignores the back-off once.
5. **Failed libraries in a delta: leave them out, install the rest.** A cache file that holds a library that does
   not compile must never be installed (the game rejects the whole file, FINDINGS 2026-11-22). The delta replay
   that reported failures is discarded. Then the new pipelines are split by shader pair into halves, each half
   replayed into a fresh clone of the base (a clone costs nothing, a small replay about 10-20 s **(unverified)**),
   until the failing pairs are found or 6 rounds are spent; what still fails is quarantined whole. Quarantined
   pipelines go to `quarantine.txt` and are left out of `new.txt` while their key holds. One clean delta replay
   without them follows, then the normal install.
6. A full rebuild with failed libraries cannot be split cheaply: it is remembered (rule 2) and reported; it is not
   repeated.

Texts:

- Level 1 or 2, nothing to do: status line as today ("valid, 355 MB"); `--info` adds "Dota update 6988 -> 6990: no
  shader changes".
- Level 3 running: "Updating shaders for the Dota update: 8,992 new of 1,741,379 (about 6 min)".
- Quarantine: "Shaders are ready. 12 new shaders could not be prepared; the game will compile them the first time
  they appear."
- Remembered failure: "The last shader rebuild failed (4 shaders did not compile). The earlier caches stay in
  place. The app will not try again until Dota, macOS or the app changes." with "Try again".

## The staleness signal (implemented, text only; baseline in its own file)

Today `fozsynth derive` logs the shader families that materials use but the engine table has no rows for: 94
families in 7,592 materials on build 6988, the build the table was learned on. Most of that is known and harmless
(7,122 are stickers), so the raw count cannot be a warning.

- The table records its own baseline. `fozsynth learn` writes, next to the rows, `# learned build=<n>` and one
  `known <family>` line for every family that has materials and no rows at that time (94 today), plus the SHA-256
  of the two renderer libraries of that build.
- The derivation reports only **new** families: used by materials, without rows, and not `known`. On the build the
  table was learned on this is 0 by construction.
- Shown in "System Info" always: "Engine table: learned on Dota 6988; this Dota is 6990; 0 new shader families".
  If the renderer libraries differ from the recorded ones, add "the renderer changed since": a hint only, most
  renderer updates do not change how things are drawn.
- A warning line in the window when new families >= 3, or their materials >= 20, or >= 0.5% of all materials:
  "This Dota update uses 3 kinds of shaders that this version of the app does not know (412 materials). New effects
  may stutter the first time they appear. A newer Dota 2 Launcher may cover them." No button (decision 6
  below: text only); the app makes no network request.
- The thresholds are proposals: there is no data for them yet (the only table is the current one). `updates.tsv`
  records the count per update.
- What it cannot see: a family that still has rows but is now drawn with other formats or blend state. Only a
  maintainer's answer key shows that (`MAINTAINING.md`, "After a Dota update").

## Expected time

| Case | Steps | Time | Against today |
| --- | --- | --- | --- |
| Build changed, nothing the rebuild reads changed | directory listing, stamp | about 1 s (listing 0.35-0.58 s measured, plus the tool's start) | 43 min |
| Entries changed, no new pipeline | export of the changed entries (1.6 s for 3 entries, 32 s for all; a few seconds for 3,049 **(unverified)**), derivation of the list (25-45 s **(unverified)** at normal priority) | about 1 min | 43 min |
| An update like 6987 -> 6988 (at most 8,992 new pipelines, 0 new modules) | the above; SPIR-V and delta database (10-60 s); delta replay (cache load 8 s + compile, about 15-20 s **(unverified)**); at most 35 passes x 8.2 s = 290 s; install and prime 6 s | 5-8 min | 43 min |
| A hero or cosmetic set (1,832 new pipelines, 5 new modules) | the same with about the same pass count | 5-7 min | 43 min |
| A large patch (new shader files; over 20% new) | full rebuild | 43 min | 43 min |

Reasoning for the pass time: a spread pass costs 8.2 s (1,630 s / 199), of which about 7.6 s is loading the cache
file, so a pass over a handful of pipelines costs about the same as one over 27,000. The delta replay's compile
part is taken from the full replay's average (872 s / 1.74 million = 0.5 ms per pipeline), which is not a
measurement of new pipelines alone. The pass count is the largest uncertainty: 35 comes from group keys rebuilt
outside `fozsynth`, on one update.

## Before it becomes the default

Offline unless said otherwise; game runs with Steam in Offline Mode and the existing harness
(`experiments/bench.sh`, `frames-summary.py`, `ab-compare.py`). Each gets a FINDINGS entry.

- **V1, entry equivalence (offline, test bundle id `local.spreadtest`, the game's cache untouched; about 1.5-2 h of
  full CPU).** Recipe of `.local/results/spread-2026-11-25/spreadtest3.sh`. Old set = the export without the 3,049
  possibly changed entries (`.local/results/incremental-2026-11-25/exfilter.py`), new set = the current export.
  (a) Full rebuild of the old set, snapshot. (b) From the snapshot: delta replay and delta spread passes.
  (c) Full rebuild of the new set from empty. Pass when every `functions.list` / `libraries.list` entry of (c) is
  in (b), and a read-only replay of the whole new set against (b)'s cache file converts no shader (MoltenVK
  activity log) and grows `libraries.data` by 0 bytes. If entries are missing, repeat (b) with the fallback
  schedule.
  **Result (2026-11-25): PASSED**, see "V1 result" below.
- **V2, times (offline).** Each row of the table above, 3 runs, at normal priority with nothing else running.
- **V3, failure path (offline).** A delta with a pipeline known not to compile (one from the 2026-11-22 list,
  `fozsynth --no-check`, an option of the design that was not built): the bad file is not installed, the pair is quarantined, the rest installs, the next launch
  does nothing; delete `quarantine.txt` and it is tried again. A helper killed in each step: the next launch goes
  on from the step.
- **V4, in the game.** Caches from (b) against caches from (c), first sight of wallachia, timid, timid2, blast and
  `fresh`, variants interleaved run by run, 3 cycles, plus the first start time. Pass: no measurable difference.
- **V5, a real update.** At the next Dota update: keep a copy of the old export and installed list first, let the
  incremental path run, then run a full rebuild into a test cache and compare as in V1; score both against a fresh
  answer key. Record the true change fractions (not upper bounds) in FINDINGS.
- **V6, level 1 soundness.** Change one byte of a material inside a copy of the packages (never the install):
  the listing must report the entry. Confirm the directory CRC32 changes when the content does (Valve's tools write
  it; the app does not recompute it).

Order of building: level 1 and the failure memory first (small, no cache risk, and it removes the most common
45 minutes); then the installed list and level 2; then level 3 behind a switch until V1 and V4 pass.

## What could make it wrong

- Level 1 trusts the CRC32 in the package directories. A changed entry with the same CRC32 (1 in 4 billion per
  entry) or a directory that does not match its archives would be missed; the result is a pipeline that compiles
  in the game, never a broken cache.
- Level 1 sees only what the export reads. A new kind of game file that should feed the derivation needs a new
  rules version, which changes `set`.
- The engine table and rules decide coverage, not validity. An incremental update cannot make coverage worse than
  a full rebuild of the same inputs, as V1 showed for one delta.
- The Metal cache has no identity the app can read. If macOS drops part of it without the size falling under 90%,
  neither today's check nor this one notices; the game then compiles those entries once.
- Path length: `pathlen` is in the stamp (see "Implementation"); a moved Steam library changes it and the caches are rebuilt.

## Decisions (2026-11-25)

The user accepted the design; these settle the questions below and override the text above where they differ.

1. **Failed shaders:** install the rest, quarantine the failing ones and leave them to the game (Failures, rule 5).
2. **Asking:** an incremental update runs without asking; "Skip and play" as today.
3. **App updates:** a new engine table or rules version keeps forcing a full rebuild until V1 passes. So for now
   `conventions` and `invoker` belong to the `env` part of the stamp, not to `set`.
4. **Thresholds:** the starting values stand (20% new pipelines, 1.25 x cache file growth, 10% dead modules; warning
   at 3 new shader families or 20 materials).
5. **History file:** `updates.tsv` is kept, local only, with no personal paths in it (no file paths at all: builds,
   counts, seconds and bytes only).
6. **No "Project page" button:** the staleness message is text only.
7. **V1** runs as soon as no game run overlaps it; its result is logged here and in FINDINGS.
8. **Renderer libraries in the fingerprint (added by the coordinator):** the stamp's `hint` part gains
   `renderer=<sha16 over librendersystemvulkan.dylib and libscenesystem.dylib>`. It is a change signal for the engine
   table, not a reason to rebuild: when it differs from the hash the table recorded at learning, "System Info" says
   the renderer changed since, and the update check runs (level 1) like for any other hint.

## V1 result (2026-11-25)

PASSED (FINDINGS 2026-11-25, "Incremental rebuild, test V1"), with the design session's own scripts
(`.local/results/incremental-2026-11-25/v1/`), not the app's `--delta-run`.

- Old set: the stand-in (the export without the 3,049 possibly changed entries), rebuilt in full. Delta: 8,992 new
  pipelines, 0 new modules. New set rebuilt in full from empty for comparison.
- Old set + delta replay + 35 delta spread passes: **82,141 entries, the same as the full rebuild, 0 missing and 0
  extra.** The whole new set replayed read-only against the incremental cache file converts 0 shaders and adds 0
  entries.
- Time: delta replay 6 s, 35 passes 179 s (5.1 s each): 185 s, against 2,387 s for the full replay and passes. With
  the export and derivation the "update like 6987 -> 6988" row of "Expected time" comes to about 4-5 min.
- All 36 new entries came from the delta replay; the passes added none in this delta. They stay until more deltas
  show the same.
- Compute pipelines: a whitelisted replay plays none (`fozsynth whitelist` writes graphics hashes; the mask
  `pipeline` filters compute too). The rule as built, a new compute pipeline forces a full rebuild, is therefore
  required, not only cautious.
- Not covered: a delta with new shader modules in graphics pipelines (only the compute step appended new modules,
  and that held), gone pipelines, a real update (V5), the game (V4), the app's own delta code.

- The app's own code (`Dota2Launcher --delta-run`, built from the merged source, run from the same snapshot):
  8,992 pipelines, 35 passes, 217 s, **the same 82,141 entries, 0 missing and 0 extra**; the base file untouched.
  The list derivation without a database took 38.8 s at normal priority.

What it means: the fallback schedule is not needed, and the test gives no reason to keep the delta off: it can
become the default (`deltaEnabled`). The first real Dota update should still be checked as V5 describes.
Decision 3 (a new engine table or rules version through the diff)
can then be taken up again; it needs its own delta test first, because such a change also removes pipelines and
can add shader modules.

## Open questions for the user (answered above)

1. **Failed shaders.** When a few new shaders do not compile: install everything else and leave those to the game
   (proposed), or keep all-or-nothing as today?
2. **Asking.** An incremental update takes 1 s to about 8 min. Run it without asking and keep "Skip and play", as
   the full rebuild does today?
3. **App updates.** A new engine table or rules version through the diff (minutes) instead of a full rebuild, once
   V1 passes?
4. **Thresholds.** Full rebuild above 20% new pipelines, 1.25 x cache file growth, 10% dead modules; warning at 3
   new shader families or 20 materials. Accept as starting values?
5. **History file.** May the app keep `updates.tsv` (local only) so the real change per update is known?
6. **"Project page" button** in the staleness warning (opens the browser; the app itself stays offline)?
7. **V1 needs 1.5-2 h of full CPU with no benchmark running.** When may it run?

## Implementation (2026-11-25)

What is where, and what differs from the text above (each difference
agreed with the design session by message the same day).

| Part | Where | State |
| --- | --- | --- |
| Stamp v2, one line `v2 env: ... set: ... hint: ...` | `Incremental.swift` `Stamp`, `Update.swift` `currentStamp` | built, tested |
| Level 1 (manifest and quality unchanged: stamp only) | `Update.swift` `findUpdate`, `runUpdateCheck` | built, checked on scratch copies |
| Level 2 (derivation, diff, list only) | `fozsynth derive --set`, `diffSets`, `installList` | built, checked on scratch copies |
| Level 3 (delta replay, delta spread passes, quarantine, compaction) | `Update.swift` `deltaBuild`, `runDelta` | built, passed V1 (also the app's `--delta-run`), **off** until V5 |
| Failure memory, back-off, "Try again" | `FailureMemory`, `runDueWork`, the window | built, tested (logic) |
| Single-instance lock | `RebuildLock` (flock, close-on-exec) | built, tested (incl. a killed holder) |
| `pathlen` in env, Metal cache under 90%, the changed field in the log | `readState` | built |
| Staleness signal | `fozsynth derive --families`, `src/invoker-engine-known.txt`, System Info, the window's text line | built |
| No-window flags | `--fingerprint`, `--plan [--no-export]`, `--update`, `--diff`, `--delta-run` | built |
| Tests | `make -C src test` (`src/tests/main.swift`), also in the build workflow | built |

Differences from the text above:

- **Stamp parts.** As in Decision 3, `conventions` and `invoker` are in `env`, next to `macos`, `moltenvk`, `pathlen`
  and `layout`; `set` is `export`, `quality`, `list`; `hint` is `build`, `dirs` (size and modification time of the four
  `_dir.vpk` files and of the map packages, with their names) and `renderer` (size and modification time of the two
  renderer libraries; the full SHA-256 is compared with the table's baseline in the update check only). A version 1
  stamp is read by field name; the fields it lacks are not compared.
- **Per shader quality level** (since 2026-11-25, `docs/shader-cache.md` "Shader quality levels"): `conventions` is
  the digest of the table as the installed level reads it (lines with `q1:` in front only count at level 1) and
  `invoker` the rules version of that level (5 at level 0, 6 at level 1). A different `quality` is checked before
  `env`: it either puts back the caches kept for that level (`caches/quality<n>/`) or is a full rebuild with its own
  reason; it never goes through the update check.
- **Baseline file.** The table's baseline (learned build, renderer SHA-256, `known` families) is in its own bundled
  file, `src/invoker-engine-known.txt`, not inside `invoker-engine.txt`: since the table's hash is in `env`, a line
  added to the table would force a full rebuild for every user. The known file is not part of the stamp. It is made
  with the new `fozsynth derive --families <file>` after `fozsynth learn`.
- **Compute pipelines in the list** are hashed as FNV-64 over the text with the module named by its SHA-256 (list
  only; the database keeps Fossilize's form). Without the SPIR-V the derivation cannot tell which compute modules
  declare push constants, so the list holds every compute pipeline (a superset of the replayed ones). In this first
  version a new `c` line forces a full rebuild (the delta whitelist holds graphics pipelines only); `updates.tsv` has
  a `compute_new` column to show how often that happens.
- **Delta places** need the group identity, which `groups.tsv` did not have: it gained five trailing columns (the
  group id of the m, f, b, v column, numbered in key order, and a shader-pair id; `spreadPasses` reads only the first
  five columns, so older files still work). Places among the new members are counted in ascending pipeline hash, the
  order test V1 uses. `fozsynth derive --set` also writes `pairs.tsv` (pair id, vertex and pixel SHA-256) for the
  quarantine. The quarantine search halves the new pipelines by shader pair (`findFailingPairs`).
- **Failure key.** SHA-256 (8 bytes) of the `env` part, the app version and the inputs (export manifest, quality,
  build, package directories) instead of the digest of the list being built: equal inputs derive the same list, and
  the inputs are known at launch without a derivation.
- **`metal_bytes`** is written into the installed list's header at install; on the first run after a version 1 stamp
  it is the total at that moment.
- **The first version of level 3** writes the full database as the design allows (about 55 s more) and replays with a
  whitelist made from `new.txt`.
- **The list diff is in Swift**, not in `fozsynth`: the options `--installed`, `--quarantine` and `--only` of step 8
  and step 11.2, and `--no-check` of test V3, were never built; `fozsynth derive --set` writes the full list,
  `diffSets` / `installList` (`Incremental.swift`, `Update.swift`) compare and install it, and the delta replays the
  full database with `--on-disk-replay-whitelist`.
- **A check-only mode** (an environment variable, for checks against scratch copies) existed until 2026-11-28 and was
  removed with every other environment switch; `--plan` shows what would run without installing anything.

Measured on scratch copies of this Mac's export and caches (build 6988, nothing in the game, 2026-11-25; numbers in
FINDINGS):

- The stamp of now at launch (`--fingerprint`): 0.12 s inside the app; the whole `--info` including `cachetool check`
  about 1.1 s wall clock.
- Level 1 as a whole (`--update` after the stamp's build was set back by hand): 2.06 s wall clock, most of it the
  export listing (1.6-2.8 s in these runs, against 0.35-0.58 s in the design's measurements; other sessions were
  loading the CPU).
- The delta's places for the design's 6987 -> 6988 pair (8,992 new pipelines): `--diff` wrote a `delta-groups.tsv`
  byte-identical to the one of `.local/results/incremental-2026-11-25/v1/`; 35 spread passes (v 22, b 9, f 3, m 1).
- The derivation without a database (level 2), at background priority (`taskpolicy -b`) while two other sessions used
  the CPU: 139 s for the whole `--update`, 156 s for the derivation in another run, 196 s for `fozsynth derive --set`
  alone. At normal priority (later): 38.8 s for the derivation of the list (FINDINGS 2026-11-25, V1 entry) and 39.3 s
  for a whole first level-2 check in the app (FINDINGS 2026-11-26), against the design's 25-45 s.

Not verified: anything in the game; level 3 as a whole (V3, V4; V1 passed, "V1 result"); the time rows of "Expected time" (V2); a real
Dota update (V5).

## The first tier in the incremental state (2026-11-26)

A full rebuild now runs in two steps when the tier table (`src/invoker-tier.txt`) gives a first tier
(`docs/shader-cache.md`, "The first tier"; FINDINGS 2026-11-26, "The first tier in the app"): the first tier is built
and installed, then the rest is built as a delta on the tier's cache file and the full set is installed. Since the
evening of 2026-11-26 the first tier alone is the default build (in the game it was as good as the full set at first
sight, FINDINGS 2026-11-26): the rest is built only when it is wanted (the window's "Build
the full set", which writes `rest=wanted` into `tier-state.txt`). What that changes here:

- **Two installed states.** After step 1 the stamp's `list` is the tier's list (`installed-set.txt` holds the tier's
  graphics pipelines and every compute pipeline; its header has `first_tier=1`), and `caches/tier-state.txt` says
  `stage=tier` with that list's digest. After step 2 the stamp, list and file are those a one-step rebuild of the same
  stamp installs, and the state says `stage=full`. No file is the same as `stage=full` (caches built before this).
- **The table is not in the stamp.** Its digest is only in `tier-state.txt` ("tier built with table X"), so a new
  table in an app update never makes installed caches invalid; the next rebuild uses it.
- **A first tier is a finished install** (`tierOnlyInstalled`): the state says `stage=tier` and the stamp still names
  the tier's list. Without the rest wanted the rebuild ends after the tier's install and removes its kept steps
  (`caches/resume`, about 2 GB; `rebuildWantsRest` is false); `--info` says "valid; first part installed (n of m
  pipelines); the full set is optional", `--plan` says nothing is due. A forced rebuild over it builds the tier anew
  (`rebuildWantsRest`), and a rest wanted at one shader quality level is not carried into a rebuild for the other.
- **The update check over a first tier** (`findUpdate`, `updateCompareTier`): when only the tier is installed the
  derivation of level 2 also selects the new first tier (`fozsynth derive ... --tier`), and the installed list is
  compared with that tier, not with the full set (otherwise the full set's pipelines that are simply not installed,
  about 80% of it, would be "new" on every check and force a full rebuild). Level 2 writes the new tier's list and a
  tier state with it (`tierStateAfterUpdate`), so the install stays a first tier; level 3 (off) installs the tier's
  delta the same way. A derivation without a usable tier (a stale table after a Dota update) is compared with the
  full set, which then means a full rebuild (in one step, since the table is stale). A new tier table in an app update
  is noticed only at the next update check: its new tier pipelines are new work then.
- **The rest is due** (`readState`, after every other check; `restDue` in `Incremental.swift`) when only the tier is
  installed and the rest is wanted (`rest=wanted` in the state). It runs as a rebuild (not
  as the update check): with the kept steps of the same stamp it goes on where it stopped
  (`tier-replay`, `tier-spreads n`, `tier-installed`, `tier-metal`, `rest-replay`, `rest-spreads n` in
  `caches/resume/steps.txt`); without them, from the installed tier when its stamp is this one's apart from the list,
  its list is part of the new set and the kept copy of its cache file is intact; otherwise as a new two-step rebuild.
  A Dota update while only the tier is installed is taken in by that rebuild (it re-derives the set).
- **Step 2 is a delta without quarantine** (`deltaBuild` with `searchFailures: false`): a failing shader library fails
  it like a full rebuild (remembered as deterministic); the tier stays installed and usable, and `rest=wanted` is taken
  back (`tierStateAfterFailedRest`), so it is a finished install again.
- **Levels kept aside** (`caches/quality<n>/`): a first tier is kept like a whole set, with its tier state
  (`caches/quality<n>/tier-state.txt`, `keptTierState`), which the put-back restores (until 2026-11-26 a level whose
  rest was never built was not kept; with the tier as the default that would make every settings flip a rebuild).
  Since 2026-11-26 each kept level also has `metal/`, a copy of Apple's Metal cache folder, taken into
  `caches/quality-metal/` before the rebuild's first replay (the kept step `metal-staged` keeps a resumed rebuild from
  copying it again) and moved in when the level is kept (`docs/shader-cache.md`, "Shader quality levels").
- **Fallback.** No table, a stale one (more than a fifth of a kind of rows unresolved, an empty tier or one over half
  the set: `invoker_rules::tier_stale`, checked again in `tierSplit`), no same-length helper copy, or a one-step replay
  already kept for the stamp: one step, as before.
- The delta path (`deltaEnabled`, level 3 after a Dota update) is unchanged and still off; only its function
  gained the two parameters above, with the old behaviour as default.

Measured since: the app's own two-step rebuild at both levels and the tier alone in the game (FINDINGS 2026-11-26).
Checked in the app (FINDINGS 2026-11-26, "The first tier as the default build..."): the tier-only default (the rebuild
ends after the tier, 12.3 min with one interruption and resume) and the put-back of a kept first tier with its tier
state (level 0 in 8 s). Not run yet (tests of the decisions only, `make -C src test`): "Build the full set" going on
from an installed tier to its end (started and interrupted twice; the button not clicked), and the update check with
changed entries over a first tier (level 2 with `--tier`; only a stamp-only check ran).

