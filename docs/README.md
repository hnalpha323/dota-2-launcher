# Documentation

> Upstream reference at `facfe92`. See the [Intel README](../README.md) for this fork’s build and test instructions. Upstream timings refer to Apple Silicon. The Intel app omits the experimental options and self-updates.

What each file in `docs/` is and who it is for, in a sensible reading order. Installing and using the app is in
the main [README](../README.md).

For players and anyone curious how it works:

- [shader-cache.md](shader-cache.md): how the shader cache feature works, why the stock game hitches and how the
  app rebuilds both caches with the game closed, with diagrams and the key numbers.
- [results.md](results.md): the detailed and historical measurements moved out of the README.
- [ways.md](ways.md): the hero names (Alchemist, Rubick, Tinker, Oracle, Invoker) for the ways of building the
  cache that were tried, which one the app uses, and their old names. Read it before `FINDINGS.md`.

For contributors running experiments:

- [offline-testing.md](offline-testing.md): the rule that every test, benchmark and experiment runs with Steam in
  Offline Mode, and the checklist. Read it before anything that launches the game.
- [FINDINGS.md](FINDINGS.md): the experiment log behind every number, newest first, negative results included;
  starts with a table of contents.

For maintainers:

- [MAINTAINING.md](MAINTAINING.md): how the pieces fit, building and packaging, routine jobs after a Dota, macOS
  or MoltenVK update, testing without the game, the release checklist, what counts as safe, open items and what
  not to re-propose.
- [incremental-rebuild.md](incremental-rebuild.md): the design of rebuilding only what a Dota update changed
  (levels 1-2 in the app, level 3 built and off by default), with what was built and what is not verified.

MAINTAINING's "Open items" are the maintainer's working notes, which is why they address "the owner".

Also here:

- [images/](images/): the app and helper icons in each macOS appearance, drawn at build time; previews for the
  README.
