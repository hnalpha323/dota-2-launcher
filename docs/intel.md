# Intel port notes

The target is a MacBookPro16,1 on Sequoia with an external display connected to its Radeon Pro 5500M. See the [README](../README.md) for installation and rollback.

| Area | Change and reason |
| --- | --- |
| Launcher | Build Swift and the launcher tests for x86_64 on macOS 15. Keep the x86_64 Fossilize build and the game's MoltenVK text stub. |
| Mac details | Report physical cores and the Radeon Metal device. Skip the Apple GPU registry key and macOS 26 frame interpolator. Query MetalFX spatial and temporal support with the availability check. |
| GPU selection | Enumerate MoltenVK devices, require exactly one 1002:7340, log its name and index, and pass that index to every replay. Fossilize checks the IDs again before creating the device. |
| Cache integrity | Block installation, priming and merging if the header version, size, vendor, device or pipeline UUID differs. Keep the game’s bundle identifier on the replay and same-length helper copies only. |
| Shader reader | Build [VRF 21.1](https://github.com/ValveResourceFormat/ValveResourceFormat/tree/942df5b37ebbde6153f6c488880b91d4bed003e6) with the release settings for osx-x64. Include native libraries and hook support. No trimming or NativeAOT. |
| Engine table | Preserve the learned Vulkan state and tier tables, their digests and staleness checks. Their coverage may vary by game version and GPU. |
| Temperature monitor | The launcher starts a bundled accessory when it sees Dota. Quiet and Steam hand-off mode wait up to 180 seconds. The helper follows one user-owned game PID and start time, holds a per-game lock, reads the CPU power limit and SMC sensors every three seconds, and saves a local report on exit. No game hooks, fan writes or network access. |
| Steam | Remove the driver switch, text libraries, game-launch and launch settings. Avoid the first-run launch option prompt. Play forwards Steam's command unchanged. |
| Isolation | Use a distinct name, application identifier, data folder and temporary directory. Remove upstream release lookup, installation code and menu. |
| Benchmark | Use the fixed Steam flags and disable wrappers and injected libraries in bench.sh. Keep the offline, LAN, network sandbox and insecure-mode checks. |
| Distribution | Actions builds the ad hoc signed ZIP, verifies nested signatures and architectures and exercises the bundled startup hook. It publishes no release. |
| Tests | Keep the cache and Invoker tests, retire tests for removed features, and add positive and negative device and cache checks. |
