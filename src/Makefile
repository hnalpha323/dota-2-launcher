# Builds Dota2LauncherIntel.app and the helper programs bundled inside it. The helpers are x86_64 like
# the game; they link against the x86_64 Fossilize build and against capture-hook/libMoltenVK.tbd, a
# text stub for the game's MoltenVK, so the build needs no Dota install. The launcher itself is
# native x86_64.
GAMEBIN ?= $(HOME)/Library/Application Support/Steam/steamapps/common/dota 2 beta/game/bin/osx64
FOZ ?= ../vendor/Fossilize
LAUNCHER := bin/Dota2LauncherIntel.app
X86 := -arch x86_64 -mmacosx-version-min=12.0 -O2 -Wall -ffile-prefix-map=$(abspath ..)=.

all: bin/cachetool bin/fozsynth launcher

# Fossilize's static libraries (built by the top-level `make`).
FOZLIBS := $(FOZ)/build-x86_64/libfossilize.a $(FOZ)/build-x86_64/libminiz.a

# Inspect, check and prime MoltenVK pipeline-cache blobs.
bin/cachetool: cachetool.c radeon.h capture-hook/libMoltenVK.tbd
	@mkdir -p bin
	xcrun --sdk macosx clang $(X86) -Wextra -I$(FOZ)/khronos $< capture-hook/libMoltenVK.tbd -o $@

# List the shader modules of a Fossilize capture with their SHA-256 (experiments only: `make experiments`).
bin/fozmodules: fozmodules.cpp $(FOZLIBS)
	@mkdir -p bin
	xcrun --sdk macosx clang++ $(X86) -std=gnu++14 -fno-exceptions -pthread -I$(FOZ) -I$(FOZ)/khronos -I$(FOZ)/rapidjson/include \
		$< $(FOZLIBS) -o $@

# fozsynth: derive (the Invoker set from the install), learn (the engine table, maintainers) and whitelist
# (hash lists for the spread passes); invoker.cpp.
bin/fozsynth: fozsynth.cpp invoker.cpp invoker-rules.h $(FOZLIBS)
	@mkdir -p bin
	xcrun --sdk macosx clang++ $(X86) -std=gnu++14 -fno-exceptions -pthread -I$(FOZ) -I$(FOZ)/khronos -I$(FOZ)/rapidjson/include \
		$< $(FOZLIBS) -o $@

# The launcher app (opened on its own, or as a Steam launch option). It contains a helper bundle, RebuildShaders.app:
# a copy of Fossilize's replay tool (x86_64) whose Info.plist carries Dota's bundle identifier.
# Apple keeps its Metal shader cache per bundle identifier, so shaders compiled by the helper
# land in Dota's cache. The launcher itself cannot carry that identifier.
HELPER := $(LAUNCHER)/Contents/Helpers/RebuildShaders.app
DOTA_ID := $(shell plutil -extract CFBundleIdentifier raw "$(GAMEBIN)/dota2.app/Contents/Info.plist" 2>/dev/null || echo com.valvesoftware.dota2)
$(HELPER)/Contents/MacOS/rebuildshaders: $(FOZ)/build-x86_64/cli/fossilize-replay
	@mkdir -p $(HELPER)/Contents/MacOS
	cp $< $@
	@printf '%s\n' '<?xml version="1.0" encoding="UTF-8"?>' '<plist version="1.0"><dict>' \
		'<key>CFBundleIdentifier</key><string>$(DOTA_ID)</string>' \
		'<key>CFBundleExecutable</key><string>rebuildshaders</string><key>CFBundleName</key><string>rebuildshaders</string>' \
		'<key>CFBundleIconFile</key><string>AppIcon</string><key>CFBundleIconName</key><string>AppIcon</string>' \
		'<key>CFBundlePackageType</key><string>APPL</string>' '</dict></plist>' > $(HELPER)/Contents/Info.plist
launcher: $(LAUNCHER)/Contents/MacOS/Dota2Launcher $(HELPER)/Contents/MacOS/rebuildshaders \
	$(LAUNCHER)/Contents/Resources/AppIcon.icns $(HELPER)/Contents/Resources/AppIcon.icns bundled

# Everything else the app needs at run time is copied into it, so the app can be moved anywhere: the cache
# tool, the pipeline-database helper (fozsynth), Invoker's built-in engine table and tier table, and the shader lister that
# reads the game files (VcsExport.dll, built by `make vcsexport`; without it the app cannot rebuild, so the
# build warns). fozmodules and the capture hook are built by `make experiments`, not bundled.
TEMP_SOURCES := temperature/Monitor.m temperature/Report.m
bin/TemperatureMonitor: $(TEMP_SOURCES) temperature/Report.h
	@mkdir -p bin
	xcrun --sdk macosx clang $(filter-out -mmacosx-version-min=%,$(X86)) -mmacosx-version-min=15.0 -fobjc-arc -framework Cocoa -framework IOKit $(TEMP_SOURCES) -o $@
$(LAUNCHER)/Contents/Helpers/TemperatureMonitor: bin/TemperatureMonitor
	@mkdir -p $(dir $@) && cp $< $@

BUNDLED := $(LAUNCHER)/Contents/Helpers/TemperatureMonitor $(LAUNCHER)/Contents/Helpers/cachetool $(LAUNCHER)/Contents/Helpers/fozsynth \
	$(LAUNCHER)/Contents/Resources/invoker-engine.txt $(LAUNCHER)/Contents/Resources/invoker-engine-known.txt \
	$(LAUNCHER)/Contents/Resources/invoker-tier.txt $(LAUNCHER)/Contents/Helpers/vrf/Source2Viewer-CLI
bundled: $(BUNDLED)
	@if [ -f bin/VcsExport.dll ]; then cp bin/VcsExport.dll $(LAUNCHER)/Contents/Resources/; \
	else echo "warning: bin/VcsExport.dll not built (make vcsexport): this app cannot rebuild the caches" >&2; fi
$(LAUNCHER)/Contents/Resources/invoker-engine.txt: invoker-engine.txt
	@mkdir -p $(dir $@) && cp $< $@
# The engine table's baseline for the staleness signal (docs/incremental-rebuild.md); not part of the stamp.
$(LAUNCHER)/Contents/Resources/invoker-engine-known.txt: invoker-engine-known.txt
	@mkdir -p $(dir $@) && cp $< $@
# The first tier's table (which pipelines are built and installed first; docs/shader-cache.md, "The first tier"): it
# decides the build order only and is not part of the stamp.
$(LAUNCHER)/Contents/Resources/invoker-tier.txt: invoker-tier.txt
	@mkdir -p $(dir $@) && cp $< $@
# The ValveResourceFormat CLI with its native libraries (fetched by the top-level make into vendor/vrf), in a folder
# of its own; only code goes here (a text file in Helpers breaks the signature after zipping), its licence and notices
# go into Resources/licenses with `make dist`. Its version is checked, so a stale vendor/vrf is not shipped.
VRF_VERSION ?= 21.1
$(LAUNCHER)/Contents/Helpers/vrf/Source2Viewer-CLI: ../vendor/vrf/Source2Viewer-CLI ../vendor/vrf/LICENSE
	@mkdir -p bin/vrf-home
	@v="$$(env -i PATH=/usr/bin:/bin HOME="$(abspath bin/vrf-home)" DOTNET_BUNDLE_EXTRACT_BASE_DIR="$(abspath bin/vrf-home)" \
		../vendor/vrf/Source2Viewer-CLI --version 2>/dev/null | sed -n 's/^Version: //p')"; \
		case "$$v" in $(VRF_VERSION).*) ;; *) echo "src: vendor/vrf is ValveResourceFormat '$$v', want $(VRF_VERSION) (delete vendor/vrf and run make)" >&2; exit 1;; esac
	rm -rf $(LAUNCHER)/Contents/Helpers/vrf
	mkdir -p $(LAUNCHER)/Contents/Helpers/vrf
	cp ../vendor/vrf/Source2Viewer-CLI ../vendor/vrf/*.dylib $(LAUNCHER)/Contents/Helpers/vrf/
	chmod 644 $(LAUNCHER)/Contents/Helpers/vrf/*
	chmod 755 $(LAUNCHER)/Contents/Helpers/vrf/Source2Viewer-CLI
	touch $@
$(LAUNCHER)/Contents/Helpers/cachetool: bin/cachetool
	@mkdir -p $(dir $@) && cp $< $@
$(LAUNCHER)/Contents/Helpers/fozsynth: bin/fozsynth
	@mkdir -p $(dir $@) && cp $< $@

# Icons are layered Liquid Glass icons: launcher/icon.swift draws the layers, launcher/icon.json
# describes how they stack, and actool compiles both into each bundle (Assets.car, plus a flat
# AppIcon.icns for systems without Liquid Glass). macOS then renders the glass and its icon
# appearances (default, dark, clear, tinted) itself. The only image files in git are the README
# previews in docs/images, made by `readme-icons`.
# ICON_STYLE=flat is a fallback for build machines whose Xcode cannot compile layered icons: the
# same drawing flattened into a plain .icns (no glass, no appearances). It is the default when actool is missing
# (the Command Line Tools alone have no actool; it comes with Xcode).
ICON_STYLE ?= $(if $(shell xcrun -f actool 2>/dev/null),liquid,flat)
# $(1) = app bundle, $(2) = launcher|helper. Work folder: bin/icon-work-<app>/.
ifeq ($(ICON_STYLE),flat)
define LIQUID_ICON
	@mkdir -p bin/icon-work-$(2)/AppIcon.iconset $(1)/Contents/Resources
	xcrun swift launcher/icon.swift $(2) bin/icon-work-$(2)/AppIcon.iconset flat
	iconutil -c icns -o $(1)/Contents/Resources/AppIcon.icns bin/icon-work-$(2)/AppIcon.iconset
	@rm -f $(1)/Contents/Resources/Assets.car && touch $(1)
endef
else
define LIQUID_ICON
	@mkdir -p bin/icon-work-$(2)/AppIcon.icon/Assets $(1)/Contents/Resources
	xcrun swift launcher/icon.swift $(2) bin/icon-work-$(2)/AppIcon.icon/Assets
	@cp launcher/icon.json bin/icon-work-$(2)/AppIcon.icon/icon.json
	xcrun actool bin/icon-work-$(2)/AppIcon.icon --compile $(1)/Contents/Resources --app-icon AppIcon --platform macosx \
		--minimum-deployment-target 12.0 --output-partial-info-plist bin/icon-work-$(2)/partial.plist >/dev/null
	@touch $(1)
endef
endif
$(LAUNCHER)/Contents/Resources/AppIcon.icns: launcher/icon.swift launcher/icon.json
	$(call LIQUID_ICON,$(LAUNCHER),launcher)
$(HELPER)/Contents/Resources/AppIcon.icns: launcher/icon.swift launcher/icon.json
	$(call LIQUID_ICON,$(HELPER),helper)

# The icon pictures shown in README.md (docs/images/): each icon in four appearances, rendered by
# the ictool that ships inside Xcode's Icon Composer.
readme-icons: launcher/icon.swift launcher/icon.json
	@ic="$$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool"; \
	[ -x "$$ic" ] || { echo "readme-icons: Icon Composer's ictool not found in Xcode" >&2; exit 1; }; \
	mkdir -p ../docs/images; \
	for app in launcher helper; do \
		mkdir -p bin/icon-work-$$app/Preview.icon/Assets && \
		xcrun swift $< $$app bin/icon-work-$$app/Preview.icon/Assets && cp launcher/icon.json bin/icon-work-$$app/Preview.icon/ && \
		for look in Default Dark ClearLight TintedDark; do \
			"$$ic" bin/icon-work-$$app/Preview.icon --export-preview macOS $$look 256 256 1 "$(abspath ../docs/images)/$$app-icon-$$look.png" >/dev/null || exit 1; \
		done; \
	done; ls ../docs/images
# The launcher's sources. Window rows come from their own files (Sections.swift); a new one is added here.
# The version in Info.plist comes from appVersion in launcher/Core.swift (one place).
APP_VERSION := $(shell sed -n 's/^let appVersion = "\(.*\)"/\1/p' launcher/Core.swift)
# The app's Swift sources.
LAUNCHER_SOURCES := main.swift Core.swift Temperature.swift CacheMerge.swift MergeStore.swift Invoker.swift Incremental.swift Update.swift SystemInfo.swift Sections.swift FullSet.swift CleanCache.swift Help.swift DockProgress.swift WorkAlert.swift
# $(1) = app bundle, $(2) = bundle identifier, $(3) = name.
define LAUNCHER_PLIST
	@printf '%s\n' '<?xml version="1.0" encoding="UTF-8"?>' '<plist version="1.0"><dict>' \
		'<key>CFBundleIdentifier</key><string>$(2)</string>' \
		'<key>CFBundleExecutable</key><string>Dota2Launcher</string><key>CFBundleName</key><string>$(3)</string>' \
		'<key>CFBundleIconFile</key><string>AppIcon</string><key>CFBundleIconName</key><string>AppIcon</string>' \
		'<key>CFBundleShortVersionString</key><string>$(APP_VERSION)</string><key>CFBundleVersion</key><string>$(APP_VERSION)</string>' \
		'<key>LSMinimumSystemVersion</key><string>15.0</string>' \
		'<key>CFBundlePackageType</key><string>APPL</string><key>NSHighResolutionCapable</key><true/>' '</dict></plist>' > $(1)/Contents/Info.plist
endef
$(LAUNCHER)/Contents/MacOS/Dota2Launcher: $(addprefix launcher/,$(LAUNCHER_SOURCES))
	@mkdir -p $(LAUNCHER)/Contents/MacOS
	xcrun --sdk macosx swiftc -O -target x86_64-apple-macos15.0 $^ -o $@
	$(call LAUNCHER_PLIST,$(LAUNCHER),io.github.hnalpha323.dota-2-launcher-intel,Dota 2 Launcher Intel)

# Required: VcsExport.dll, a .NET startup hook for the ValveResourceFormat CLI that reads the game's
# shaders, materials, models and particle effects for the rebuild (the Invoker export and module extraction).
# Compiled with the installed .NET 11 SDK's C# compiler (the newest 11.x when several are installed); no project
# file, no NuGet. The top-level `make` builds it before the app.
DOTNET ?= $(shell dotnet --list-sdks | awk '/^11\./{print $$2}' | tail -1 | tr -d '[]' | sed 's,/sdk$$,,')
CSC ?= $(lastword $(sort $(wildcard $(DOTNET)/sdk/11.*/Roslyn/bincore/csc.dll)))
NETREF ?= $(lastword $(sort $(wildcard $(DOTNET)/packs/Microsoft.NETCore.App.Ref/11.*/ref/net11.0)))
vcsexport: bin/VcsExport.dll
bin/VcsExport.dll: VcsExport.cs
	@mkdir -p bin
	@test -n "$(CSC)" && test -n "$(NETREF)" || { echo "src: .NET 11 SDK not found under $(DOTNET)" >&2; exit 1; }
	DOTNET_CLI_HOME="$(abspath bin)" DOTNET_NOLOGO=1 DOTNET_CLI_TELEMETRY_OPTOUT=1 $(DOTNET)/dotnet $(CSC) \
		-nologo -noconfig -nostdlib+ -target:library -langversion:13 -nullable:enable -optimize+ -deterministic+ \
		$(addprefix -r:,$(wildcard $(NETREF)/*.dll)) -out:$@ $<

# The tests of the incremental rebuild's logic (launcher/Incremental.swift): fingerprints, list diff, thresholds, the
# delta schedule, failure memory and back-off, the quarantine search, the staleness signal, the lock, the shader
# quality levels, the first tier's two-step state, the conditions of the window's instructions (launcher/Help.swift); and Invoker's quality rules and tier table rules (tests/rules.cpp). No game, no
# network, a few seconds; fixtures are written by the tests into a temporary folder.
test: bin/tests/incremental-tests bin/tests/rules-tests bin/tests/radeon-tests bin/TemperatureMonitor
	bin/TemperatureMonitor --test
	bin/tests/radeon-tests
	bin/tests/incremental-tests
	bin/tests/rules-tests
bin/tests/radeon-tests: tests/radeon.c radeon.h
	@mkdir -p bin/tests
	xcrun --sdk macosx clang $(X86) -Wextra -Werror $< -o $@
bin/tests/incremental-tests: launcher/Incremental.swift launcher/Help.swift launcher/MergeStore.swift tests/main.swift
	@mkdir -p bin/tests
	xcrun --sdk macosx swiftc -O -target x86_64-apple-macos15.0 $^ -o $@
# Invoker's shader-quality and tier table rules (invoker-rules.h) on fixtures; C++ only (no Swift): `make -C src bin/tests/rules-tests`.
bin/tests/rules-tests: tests/rules.cpp invoker-rules.h
	@mkdir -p bin/tests
	xcrun --sdk macosx clang++ -std=gnu++14 -O1 $< -o $@

clean:
	rm -rf bin
.PHONY: all launcher bundled vcsexport test clean
.PHONY: readme-icons
