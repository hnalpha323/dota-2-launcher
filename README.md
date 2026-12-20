# Dota 2 Launcher Intel

An unofficial Intel Mac fork of [vprodan’s Dota 2 Launcher](https://github.com/vprodan/dota-2-launcher/tree/facfe92319fd4cfe2e1a022c8d5fcb6f08380031).
Credit for the original launcher, Invoker rules, engine tables, experiments and documentation goes to vprodan and the Dota 2 Launcher authors. [MIT license](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md)

This build targets macOS 15 or later on Intel and the **Radeon Pro 5500M** (Vulkan IDs 1002:7340).
It reads an installed Steam copy of Dota 2 and prepares shader caches with the game closed.
It ships no game assets, hooks, replacement driver or text libraries. Play uses Steam. There is no self-updater.

**VAC risk is unknown.** Valve has not established how it treats externally generated pipeline caches. An offline test cannot establish online safety. Keep Steam offline for tests and use only local replays and bots with `-insecure`.

## Install and use

1. Get the Dota2LauncherIntel artifact from a successful [build](https://github.com/hnalpha323/dota-2-launcher/actions/workflows/build.yml). Unpack both ZIPs and move Dota 2 Launcher Intel.app into Applications.
   Unpack in Downloads or another local folder. A synced folder can add Finder metadata that fails strict signature verification.
2. The build is signed ad hoc and has no Apple notarization. Verify the source and ZIP first. Control-click the app and choose Open. On Sequoia, if blocked, close the warning and go to System Settings → Privacy & Security → Open Anyway and confirm.
3. Quit Dota. Back up both `game/dota/shadercache` and `$(getconf DARWIN_USER_CACHE_DIR)com.valvesoftware.dota2/com.apple.metal`. Keep the display attached and connect power.
4. Open the app separately. Leave Steam launch options unchanged. Click **Rebuild shaders** and wait for the first tier. Keep automatic start off while testing. The optional full set is slower. Times based on the upstream M4 Pro are reference values only.
5. Check `~/Library/Application Support/Dota2LauncherIntel/launcher.log` for the selected device. Test offline before deciding whether to keep the caches. Play asks Steam to start Dota normally and does not add test flags.

## Undo

Quit Dota, choose Advanced settings → Remove the shader caches → Restore the game's file if available. This removes the app’s cache state and Dota’s Metal cache. Restore the external copies for an exact rollback of both directories. Quit the app and move it and `~/Library/Application Support/Dota2LauncherIntel` to the Trash.

[Port notes and rationale](docs/intel.md)

## Build and test

From a git clone, use the macOS command-line tools, CMake, Ninja and .NET SDK 11.0.101. Run `make -C src test` and `make dist ICON_STYLE=flat`. The CI runner uses Rosetta for x86_64 smoke tests only. Intel Macs run natively.

VRF 21.1 is published from a SHA-256-pinned source archive with ReadyToRun and a self-contained osx-x64 runtime. Both the CLI and its native libraries are checked against [the pre-signing SHA-256 manifest](src/vrf-osx-x64.sha256). The app uses them with the VcsExport startup hook. Fossilize uses the existing x86_64 build, with a second GPU check in the replay process. Every installed blob is checked against the game library and the Radeon IDs and UUID.

The [engine table](src/invoker-engine.txt) describes Vulkan state, layouts and bindings. It contains no GPU cache or machine identity. Its coverage on newer game versions and AMD is unproven. The same-length replay and priming helpers retain Dota's Metal cache identity as described in [shader-cache.md](docs/shader-cache.md). Historical results in docs/ are upstream measurements. The Intel edition excludes the optional builds and changes the benchmark launch arguments.

For the original 901-frame blast window, put the public replay in `.local/replays/9036234584.dem`, follow [offline-testing.md](docs/offline-testing.md), then run `experiments/bench.sh --i-am-offline stock` and repeat after rebuilding with label `rebuilt`. The Intel script uses the stock libraries, the profile's video settings and the fixed launch options `-vulkan -high -novid +map_enable_background_maps 0` with offline benchmark controls. [Method and reference machine](docs/results.md).
