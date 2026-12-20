# Dota 2 Launcher Intel. Run make dist from a git clone with CMake, Ninja and .NET 11.
FOZ := vendor/Fossilize
PATCHES := patches/fossilize-macos-prctl.patch patches/fossilize-readonly-pipeline-cache.patch patches/fossilize-radeon.patch

all: deps vrf vcsexport
	$(MAKE) -C src VRF_VERSION=$(VRF_VERSION)

# Tag 21.1, pinned to the peeled commit and the SHA-256 of its source archive.
VRF_VERSION := 21.1
VRF_COMMIT := 942df5b37ebbde6153f6c488880b91d4bed003e6
VRF_SHA256 := 282de42edb6aab674d8b0db46081b6e1c457e36e7f3f19822d5a475011ca089c
VRF_LICENSE_SHA256 := 19549e9b3203eaf3938f35f98e63fc6b166a16af29936affa3df6ec7e2ae7f8d
VRF_ARCHIVE := vendor/vrf/$(VRF_COMMIT).tar.gz
$(VRF_ARCHIVE):
	mkdir -p vendor/vrf
	curl -fsSL --retry 3 -o $@.tmp https://codeload.github.com/ValveResourceFormat/ValveResourceFormat/tar.gz/$(VRF_COMMIT)
	echo "$(VRF_SHA256)  $@.tmp" | shasum -a 256 -c -
	mv $@.tmp $@

vrf: vendor/vrf/Source2Viewer-CLI
	echo "$(VRF_LICENSE_SHA256)  vendor/vrf/LICENSE" | shasum -a 256 -c -
	cd vendor/vrf && shasum -a 256 -c SHA256SUMS

vendor/vrf/Source2Viewer-CLI: $(VRF_ARCHIVE) Makefile
	echo "$(VRF_SHA256)  $<" | shasum -a 256 -c -
	rm -rf vendor/vrf/source vendor/vrf/publish
	mkdir -p vendor/vrf/source
	tar -xzf $< --strip-components=1 -C vendor/vrf/source
	# As in the tag workflow, publish a ReadyToRun, self-contained single file plus native libraries.
	cd vendor/vrf/source && GITHUB_REF_TYPE=tag GITHUB_RUN_NUMBER=0 dotnet publish CLI/CLI.csproj \
		--configuration Release --runtime osx-x64 --self-contained -o ../publish \
		-p:RunAnalyzersDuringBuild=false -p:PublishReadyToRun=true -p:PublishSingleFile=true \
		-p:PublishTrimmed=false -p:PublishAot=false -p:StartupHookSupport=true \
		-p:EnableSourceControlManagerQueries=false
	cd vendor/vrf && rm -f ./*.dylib && cp source/LICENSE publish/THIRD_PARTY_NOTICES.txt publish/*.dylib publish/Source2Viewer-CLI . && \
		for f in Source2Viewer-CLI *.dylib; do lipo "$$f" -verify_arch x86_64 || exit 1; done
	cd vendor/vrf && shasum -a 256 Source2Viewer-CLI *.dylib > SHA256SUMS && cat SHA256SUMS

# Fossilize is a git submodule pinned to the commit this was developed against. It is built for
# x86_64 on purpose: Dota 2 for macOS is an x86_64 program and these pieces have to
# match the game's MoltenVK. The patches (a one-line macOS build fix; FOSSILIZE_PIPELINE_CACHE_READONLY=1
# for replays that must not rewrite the cache file) are applied to the working tree only (the submodule
# is marked "ignore = dirty"). After moving the submodule to another commit, run `make distclean` first.
# The binaries must not carry the checkout's path (Fossilize's asserts print __FILE__): it is mapped to "." here and in
# src/Makefile, and `make dist` refuses a package with the checkout's or the home folder's path in it. A Fossilize
# build from before this flag still has the path: `make distclean` once.
PREFIX_MAP := -ffile-prefix-map=$(CURDIR)=.
deps: $(FOZ)/build-x86_64/cli/fossilize-replay
$(FOZ)/build-x86_64/cli/fossilize-replay: $(PATCHES)
	git submodule update --init $(FOZ)
	git -C $(FOZ) submodule update --init --depth 1 rapidjson cli/volk cli/SPIRV-Headers cli/SPIRV-Tools cli/SPIRV-Cross
	@for p in $(PATCHES); do \
		if git -C $(FOZ) apply --check ../../$$p 2>/dev/null; then git -C $(FOZ) apply ../../$$p; \
		elif ! git -C $(FOZ) apply --reverse --check ../../$$p 2>/dev/null; then \
			echo "$$p neither applies nor is already applied (Fossilize moved?)" >&2; exit 1; fi; done
	cmake -S $(FOZ) -B $(FOZ)/build-x86_64 -G Ninja \
		-DCMAKE_C_FLAGS="$(PREFIX_MAP)" -DCMAKE_CXX_FLAGS="$(PREFIX_MAP)" \
		-DCMAKE_OSX_ARCHITECTURES=x86_64 -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0 -DCMAKE_BUILD_TYPE=Release \
		-DFOSSILIZE_VULKAN_LAYER=OFF -DFOSSILIZE_TESTS=OFF -DFOSSILIZE_CLI=ON -DFOSSILIZE_REPLAYER_SPIRV_VAL=OFF \
		-DSPIRV_SKIP_TESTS=ON -DSPIRV_SKIP_EXECUTABLES=ON
	cmake --build $(FOZ)/build-x86_64 --target fossilize fossilize-replay fossilize-merge-db

# The app is built as src/bin/Dota2LauncherIntel.app (no spaces, so make can handle the path)
# and installed and shipped under its display name.
APP_NAME := Dota 2 Launcher Intel.app
BUILT := src/bin/Dota2LauncherIntel.app

# PREFIX: another folder to install into (tests, a fresh-clone check), for example `make install PREFIX=/tmp/apps`.
PREFIX ?= /Applications
install: all
	@mkdir -p "$(PREFIX)"
	rm -rf "$(PREFIX)/$(APP_NAME)"
	cp -R $(BUILT) "$(PREFIX)/$(APP_NAME)"
	@# the whole bundle signed ad hoc, as `make dist` signs it (the build leaves only the linker's signature on each
	@# binary, which `codesign --verify` reports as unsealed); no Apple developer identity
	codesign --force --deep --sign - "$(PREFIX)/$(APP_NAME)"
	codesign --verify --deep --strict "$(PREFIX)/$(APP_NAME)"
	@echo "Installed $(PREFIX)/$(APP_NAME). Open it instead of pressing Play in Steam."

# Release file: just the app, zipped (a .app is a folder, so it has to be zipped to be attached
# to a release). It is signed ad hoc (no Apple developer identity), so it is not notarized:
# after downloading, macOS asks the user to confirm opening it (README, "Install").
VERSION := $(shell sed -n 's/^let appVersion = "\(.*\)"/\1/p' src/launcher/Core.swift)
STAGE := dist/stage
LICENSES = "$(STAGE)/$(APP_NAME)/Contents/Resources/licenses"
dist: all
	rm -rf dist && mkdir -p $(STAGE)
	cp -R $(BUILT) "$(STAGE)/$(APP_NAME)"
	mkdir -p $(LICENSES)
	cp LICENSE $(LICENSES)/Dota2Launcher-LICENSE.txt
	cp THIRD_PARTY_NOTICES.md $(LICENSES)/
	cp $(FOZ)/LICENSE $(LICENSES)/Fossilize-LICENSE.txt
	cp $(FOZ)/miniz/LICENSE $(LICENSES)/miniz-LICENSE.txt
	cp $(FOZ)/rapidjson/license.txt $(LICENSES)/rapidjson-license.txt
	cp $(FOZ)/cli/volk/LICENSE.md $(LICENSES)/volk-LICENSE.md
	cp $(FOZ)/cli/SPIRV-Headers/LICENSE $(LICENSES)/SPIRV-Headers-LICENSE.txt
	@# The Vulkan headers in Fossilize carry no licence file, only "SPDX-License-Identifier: Apache-2.0 OR MIT"; they
	@# are used under MIT: their copyright line, then the MIT text (Fossilize's, without its own copyright line).
	{ grep -m1 'Copyright' $(FOZ)/khronos/vulkan/vulkan_core.h | sed 's/^\*\* *//'; \
		echo "SPDX-License-Identifier: Apache-2.0 OR MIT (used here under the MIT licence below)"; \
		sed '1{/Copyright/d;}' $(FOZ)/LICENSE; } > $(LICENSES)/Vulkan-Headers-LICENSE.txt
	cp vendor/vrf/LICENSE $(LICENSES)/ValveResourceFormat-LICENSE.txt
	cp vendor/vrf/THIRD_PARTY_NOTICES.txt $(LICENSES)/ValveResourceFormat-THIRD_PARTY_NOTICES.txt
	@bad="$$(find "$(STAGE)/$(APP_NAME)" -type f ! -path '*/Helpers/vrf/*' -exec grep -lF -e "$(CURDIR)" -e "$(HOME)/" {} +)"; \
		test -z "$$bad" || { echo "dist: the build path or home folder is in: $$bad (make distclean, then make dist)" >&2; exit 1; }
	codesign --force --deep --sign - "$(STAGE)/$(APP_NAME)"
	codesign --verify --deep --strict "$(STAGE)/$(APP_NAME)"
	ditto -c -k --norsrc --noextattr --keepParent "$(STAGE)/$(APP_NAME)" dist/Dota2LauncherIntel-$(VERSION).zip
	rm -rf $(STAGE)
	@ls -l dist

vcsexport:
	$(MAKE) -C src vcsexport
experiments: deps
	$(MAKE) -C src/capture-hook
	$(MAKE) -C src bin/fozmodules
	$(MAKE) -C experiments
clean:
	rm -rf dist
	$(MAKE) -C src/capture-hook clean
	$(MAKE) -C src clean
	$(MAKE) -C experiments clean
	$(MAKE) -C experiments/misslog clean
	find experiments -name __pycache__ -type d -prune -exec rm -r {} +
distclean: clean
	rm -rf vendor/Fossilize/build-x86_64
	rm -rf vendor/vrf
	git -C vendor/Fossilize checkout -- .
.PHONY: all deps vrf install dist vcsexport experiments clean distclean
