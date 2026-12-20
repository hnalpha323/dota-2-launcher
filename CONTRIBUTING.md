# Contributing

> Upstream reference at `facfe92`. See the [Intel README](README.md) for this fork’s build and test instructions. Upstream timings refer to Apple Silicon. The Intel app omits the experimental options and self-updates.

Thanks for looking. This is a small project with one maintainer; the notes below keep changes easy to review.

## Before you start

- Read the [README](README.md) for what the app does and [docs/MAINTAINING.md](docs/MAINTAINING.md) for how it is
  built and why things are the way they are. [docs/FINDINGS.md](docs/FINDINGS.md) is the experiment log: check it
  before proposing an optimisation, since many ideas have been measured already (the list "Settled, parked and
  rejected" in MAINTAINING names them).
- For anything larger than a fix, open an issue first and say what you want to change and why.

## Building and testing

```bash
make                 # the app (fetches and builds Fossilize, downloads the ValveResourceFormat CLI)
make -C src test     # the unit tests: no game needed, a few seconds
make kosmickrisp     # optional: the experimental KosmicKrisp driver, then the app with it
make textlibs        # optional: the experimental text libraries, then the app with them
```

Needs a Mac with Apple Silicon, Xcode's command line tools, CMake and Ninja; `make vcsexport` also needs the .NET SDK.
The window can be looked at without side effects: `src/bin/Dota2Launcher.app/Contents/MacOS/Dota2Launcher --preview`.

## Rules for changes

- **Measure, don't guess.** A change is an optimisation only with before and after numbers from the same benchmark
  scenario: one variable per experiment, at least three runs per variant, variants interleaved, cold and warm runs
  reported apart. Every experiment gets an entry in `docs/FINDINGS.md`, negative results included.
- **Offline only.** Every run of the game for a test or benchmark is with Steam in Offline Mode
  ([docs/offline-testing.md](docs/offline-testing.md)). Nothing here is ever tested in matchmaking.
- **The game stays as Valve ships it.** The app writes only the game's own shader cache file (with a kept copy) and
  never changes a file of the install otherwise. The two experimental options are the only code of this project
  loaded into the game; new ones need the maintainer's decision first.
- **Everything is reversible.** Say how to revert next to how to apply.
- **No environment variable is a switch** in the app or its helpers; what tests need is a command-line flag.
- **Tests.** Decisions and texts live in pure functions (`Help.swift`, `Incremental.swift`) with checks in
  `src/tests/main.swift`; add checks for what you add.

## What must not be committed

Tracked files are public. No personal paths, account ids or machine identifiers; nothing derived from Valve's game
files beyond what the repository already holds (tables of names, the patches in `patches/textlibs/`, digests): no
captures, caches, extracted shaders or decompiled files. `.claude/hooks/publish-scan.sh --all` checks the tracked
files; run it before sending a change.

## Pull requests

- One change per pull request, with a short description of what and why, and how it was checked.
- Keep the docs in step: the README for users, `docs/MAINTAINING.md` for how it works, `CHANGELOG.md` for what changed.
- The build workflow must pass. It builds the app with both experimental options; a change to the text libraries or
  their patches produces new library bytes that the maintainer has to put through the identity gate on a Mac with the
  game before a release (MAINTAINING, "Text libraries (experimental)").

## Licence

By contributing you agree that your contribution is under the project's [MIT licence](LICENSE). Changes to the
patched third-party libraries stay under those libraries' licences ([THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)).
