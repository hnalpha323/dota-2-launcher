# Third-party notices

Dota 2 Launcher Intel.app contains programs built from these projects. Their licence texts are in the
app under `Contents/Resources/licenses/`.

| Component | Where it is used | Licence | Source |
| --- | --- | --- | --- |
| Fossilize (Valve) | The replay tool inside the cache helper (`RebuildShaders.app`) and the database library in `fozsynth` | MIT | https://github.com/ValveSoftware/Fossilize |
| miniz | Compression inside Fossilize | MIT | https://github.com/richgel999/miniz |
| RapidJSON | JSON handling inside Fossilize | MIT (with the notices in its licence file) | https://github.com/Tencent/rapidjson |
| volk | Vulkan function loading inside Fossilize's replay tool | MIT | https://github.com/zeux/volk |
| ValveResourceFormat CLI 21.1 (Source2Viewer-CLI) | Reads the game files for the rebuild (`Contents/Helpers/vrf/`, osx-x64 build from the 21.1 source tag); its own third-party notices are in the licences folder | MIT | https://github.com/ValveResourceFormat/ValveResourceFormat |
| Vulkan headers (Khronos) | Compile-time only (the copy inside Fossilize, `khronos/`) | Apache-2.0 OR MIT, used under MIT (`Vulkan-Headers-LICENSE.txt`, made by `make dist` from the headers' copyright line, as they carry no licence file) | https://github.com/KhronosGroup/Vulkan-Headers |
| SPIRV-Headers (Khronos) | Compile-time only (headers inside Fossilize's replay tool) | MIT | https://github.com/KhronosGroup/SPIRV-Headers |

## Historical upstream options excluded from the Intel package

Only in an app built with `make kosmickrisp` (the experimental KosmicKrisp option, `Contents/Helpers/kosmickrisp/`;
their licence texts are added to `Contents/Resources/licenses/` by `make dist` when the app carries them):

| Component | Where it is used | Licence | Source |
| --- | --- | --- | --- |
| Mesa, KosmicKrisp Vulkan driver (commit `674c54fd`) | `libvulkan_kosmickrisp.dylib`, built with the patches in `patches/kosmickrisp/` | MIT (`Mesa-license.rst`; the files the driver is built from are MIT) | https://gitlab.freedesktop.org/mesa/mesa |
| 17 KosmicKrisp patches from steamac (FX Steam Launcher), ported to that Mesa commit | `patches/kosmickrisp/0001`-`0017`, built into the driver | Copyright 2026 FX GAMES FZ LLC and the patch authors as recorded in each patch (JDot for 0004). steamac's NOTICE: "FX GAMES FZ LLC's own changes in a patch are licensed under the license of the project the patch applies to", here Mesa's MIT for the files they change | https://github.com/fxgl/steamac (`host/kosmickrisp/patches/`) |
| Vulkan-Loader (Khronos) | `libvulkan.1.dylib`, the loader the shim hands Vulkan to | Apache-2.0 (`Vulkan-Loader-LICENSE.txt`) | https://github.com/KhronosGroup/Vulkan-Loader |
| SPIRV-Tools (Khronos) | Linked into the driver | Apache-2.0 (`SPIRV-Tools-LICENSE.txt`) | https://github.com/KhronosGroup/SPIRV-Tools |
| SPIRV-Headers (Khronos) | Headers SPIRV-Tools is built with (nothing of them is linked beyond constants) | MIT (the text is in `SPIRV-Headers-LICENSE.txt`, the Fossilize copy's) | https://github.com/KhronosGroup/SPIRV-Headers |
| zstd (Meta) | Linked into the driver (its shader cache) | BSD-3-Clause, dual-licensed with GPLv2, used under BSD (`zstd-LICENSE.txt`) | https://github.com/facebook/zstd |

The shim (`libMoltenVK.dylib`) in that folder and `Contents/Helpers/game-launch` are this project's own code
(`src/kosmickrisp/`, `src/launch/`, MIT);
the three last patches (`0018`, `0019`, `0020`) are this project's own changes to Mesa, under Mesa's MIT licence.

Only in an app built with `make textlibs` (the experimental text libraries: HarfBuzz, Fontconfig, FreeType and Pango
as the game ships them, rebuilt with optimisation; their licence texts are added to `Contents/Resources/licenses/` by
`make dist` when the app carries them):

| Component | Where it is used | Licence | Source |
| --- | --- | --- | --- |
| HarfBuzz 0.9.35 | `libharfbuzz.dylib`, built unchanged | "Old MIT" (`HarfBuzz-COPYING.txt`) | https://www.freedesktop.org/software/harfbuzz/release/ |
| Fontconfig 2.11.1 | `libfontconfig.dylib`, built with `patches/textlibs/fontconfig-*` | MIT-style (`Fontconfig-COPYING.txt`; `src/fcmatrix.c` under its own notice of the same kind, `Fontconfig-fcmatrix-notice.txt`) | https://www.freedesktop.org/software/fontconfig/release/ |
| FreeType 2.5.3 | `libfreetype.dylib`, built with the Infinality patch set and `patches/textlibs/freetype-*` | The FreeType License (FTL), chosen from its FTL / GPLv2 dual licence (`FreeType-LICENSE.TXT`, `FreeType-FTL.TXT`); the BDF and PCF drivers under their X11-style licences (`FreeType-BDF-README.txt`, `FreeType-PCF-README.txt`). Portions of this software are copyright © 2014 The FreeType Project (www.freetype.org). All rights reserved. | https://download.savannah.gnu.org/releases/freetype/ |
| Infinality patch set for FreeType 2.5.3 (bohoomil's revision of 2014-11-29) | `infinality-2.5.3-2014.11.29.patch`, built into `libfreetype.dylib` | MIT, Copyright (c) 2014 bohoomil, as stated in the repository's README (the patch itself carries no notice; `Infinality-patch-LICENSE.txt`) | https://github.com/bohoomil/fontconfig-ultimate (commit `1186f7aef4`, `freetype/`) |
| Pango 1.36.8 | `libpango-1.0.dylib` and `libpangoft2-1.0.dylib`, built with `patches/textlibs/pango-*` | LGPL-2.0-or-later (GNU Library General Public License version 2 or later; `Pango-COPYING.txt`); `pango/pango-script.c`'s script iterator is derived from ICU and carries ICU's X-style notice as well (`Pango-pango-script-ICU-notice.txt`) | https://download.gnome.org/sources/pango/1.36/ |
| GLib 2.42.0 headers | Compile-time only (the GLib, GObject and GModule interfaces of HarfBuzz and Pango; no GLib code is in the libraries, which use the game's own GLib libraries); `src/textlibs/glibconfig.h` is written from GLib's template | LGPL-2.0-or-later (`GLib-COPYING.txt`) | https://download.gnome.org/sources/glib/2.42/ |

The patches in `patches/textlibs/` reproduce Valve's changes to these libraries, written for this project, and fix
three build problems; they are under the licence of the library each one changes. `src/textlibs/` and
`experiments/textlibs/` are this project's own code (MIT), except `glibconfig.h` (LGPL, as above); the `.tbd` stubs
there list GLib's function names only.

Pango is under the LGPL. The two Pango libraries are separate dynamic libraries, built from Pango's unmodified release
tarball (`pango-1.36.8.tar.xz`, SHA-256 `18dbb51b8ae12bae0ab7a958e7cf3317c9acfc8a1e1103ec2f147164a0fc2d07`) with the
patches in `patches/textlibs/pango-*`, by `src/textlibs/build.sh`; `Contents/Resources/textlibs/build.txt` names
the exact inputs. What the LGPL asks of this distribution: the licence text goes with the libraries
(`Pango-COPYING.txt`); every changed file says so and when (the patches' `Dota 2 Launcher (textlibs), changed
2026-12-01` comments); the changed library stays under the LGPL; and the complete corresponding source goes with the
object code, or, when the object code is offered for download, the source is offered from the same place. The
patches, the build script and every other build input are in this repository, and a release that carries the
libraries must also offer Pango's release tarball from the same place (for example attached to the same release),
not only as a link to GNOME's server.

Not included, and not part of this repository: Dota 2 and its shaders (Valve), MoltenVK (the
game's own copy is used at run time; the helpers link against `src/capture-hook/libMoltenVK.tbd`, a text stub of
this project's that only lists the Vulkan function names they call, so no MoltenVK code is in the app). ValveResourceFormat is not part of this repository; the build downloads
its release.
