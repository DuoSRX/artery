BLOOD ?= $(or $(shell command -v blood),$(HOME)/.blood/bin/blood)
SIGN_IDENTITY ?= -
APP := dist/Artery.app
BIN := $(APP)/Contents/MacOS
SOURCES := $(shell find app packages -name '*.blood') workspace.blood package.lock

.PHONY: FORCE all build package run demo test check cover media clean verify-source verify-tap verify-sustained verify-offline devices check-catalog shots showcase smoke
all: build
build: $(APP)/Contents/_CodeSignature/CodeResources

.build/Artery: $(SOURCES)
	mkdir -p .build
	$(BLOOD) build artery.main --release -o $@
	@# Blood can reuse an unchanged executable after test-only edits.
	@touch -c $@

.build/ArteryProbe: $(wildcard tools/silence/*.blood) workspace.blood package.lock
	mkdir -p .build
	$(BLOOD) build silence.main --release -o $@
	@touch -c $@

.build/Artery.icns: .build/Artery Makefile
	mkdir -p .build/Artery.iconset
	.build/Artery --icon .build/drop.png
	@set -e; for n in 16 32 128 256 512; do \
		sips -z $$n $$n .build/drop.png --out .build/Artery.iconset/icon_$${n}x$${n}.png >/dev/null; \
		double=$$((n*2)); \
		sips -z $$double $$double .build/drop.png --out .build/Artery.iconset/icon_$${n}x$${n}@2x.png >/dev/null; \
	done
	iconutil -c icns .build/Artery.iconset -o $@

# Build from a fresh bundle so an obsolete helper, stray resource or private
# experiment can never be signed and packaged by mistake.
.build/sign-identity: FORCE
	@mkdir -p .build
	@printf '%s\n' "$(SIGN_IDENTITY)" > "$@.tmp"; \
	if cmp -s "$@.tmp" "$@"; then rm "$@.tmp"; else mv "$@.tmp" "$@"; fi

$(APP)/Contents/_CodeSignature/CodeResources: .build/Artery .build/ArteryProbe .build/Artery.icns resources/Info.plist Makefile .build/sign-identity
	@set -eu; mkdir -p "$(dir $(APP))"; stage=$$(mktemp -d "$(dir $(APP)).artery.XXXXXX"); \
	trap 'rm -rf "$$stage"' EXIT; \
	app="$$stage/Artery.app"; bin="$$app/Contents/MacOS"; \
	mkdir -p "$$bin" "$$app/Contents/Resources"; \
	plutil -lint resources/Info.plist; \
	cp resources/Info.plist "$$app/Contents/Info.plist"; \
	cp .build/Artery.icns "$$app/Contents/Resources/Artery.icns"; \
	install -m 755 .build/ArteryProbe "$$bin/ArteryProbe"; \
	install -m 755 .build/Artery "$$bin/Artery"; \
	codesign --force --sign "$(SIGN_IDENTITY)" --identifier com.duosrx.artery.probe "$$bin/ArteryProbe"; \
	codesign --force --sign "$(SIGN_IDENTITY)" "$$app"; \
	codesign --verify --strict --deep "$$app"; \
	if test -e "$(APP)" || test -L "$(APP)"; then mv "$(APP)" "$$stage/previous.app"; fi; \
	if ! mv "$$app" "$(APP)"; then \
		if test -e "$$stage/previous.app" || test -L "$$stage/previous.app"; then mv "$$stage/previous.app" "$(APP)" || { trap - EXIT; exit 1; }; fi; exit 1; \
	fi
	@echo "Built $(APP)"

# Verify an expanded copy of the ZIP and use that exact bundle for the DMG.
# Neither step mounts a volume, opens Finder or installs anything.
package: build
	@set -eu; mkdir -p dist; tmp=$$(mktemp -d dist/.pack.XXXXXX); \
	trap 'rm -rf "$$tmp"' EXIT; base=Artery-macOS-arm64; \
	ditto -c -k --norsrc --noextattr --noacl --keepParent "$(APP)" "$$tmp/$$base.zip"; \
	ditto -x -k "$$tmp/$$base.zip" "$$tmp/image"; \
	app="$$tmp/image/Artery.app"; bin="$$app/Contents/MacOS"; \
	plutil -lint "$$app/Contents/Info.plist"; \
	codesign --verify --deep --strict "$$app"; \
	for name in Artery ArteryProbe; do \
		test "$$(lipo -archs "$$bin/$$name")" = arm64; \
		cmp "$(BIN)/$$name" "$$bin/$$name"; \
	done; \
	"$$bin/Artery" --smoke; \
	ln -s /Applications "$$tmp/image/Applications"; \
	if diskutil image create from --help >/dev/null 2>&1; then \
		diskutil image create from --format UDZO --volumeName Artery "$$tmp/image" "$$tmp/$$base.dmg"; \
	else \
		hdiutil create -quiet -srcfolder "$$tmp/image" -volname Artery -format UDZO "$$tmp/$$base.dmg"; \
	fi; \
	codesign --force --sign "$(SIGN_IDENTITY)" --identifier com.duosrx.artery.disk "$$tmp/$$base.dmg"; \
	codesign --verify --strict "$$tmp/$$base.dmg"; \
	hdiutil verify -quiet "$$tmp/$$base.dmg"; \
	(cd "$$tmp"; shasum -a 256 "$$base.zip" "$$base.dmg" > SHA256SUMS); \
	mv "$$tmp/$$base.zip" "$$tmp/$$base.dmg" "$$tmp/SHA256SUMS" dist/; \
	(cd dist; shasum -a 256 -c SHA256SUMS)

run: build
	open $(APP)

demo: build
	open -n $(APP) --args --demo

cover: .build/Artery
	.build/Artery --render cover docs/cover.png

shots: .build/Artery
	mkdir -p .build/shots
	.build/Artery --render panel .build/shots/mixer.png
	.build/Artery --render tilt .build/shots/balance.png
	.build/Artery --render patch .build/shots/patchbay.png
	@set -e; for name in outputs keys key-guide record access warning duck duck-settings; do \
		.build/Artery --render $$name .build/shots/$$name.png; \
	done

# Only this optional documentation target needs FFmpeg.
showcase: .build/Artery
	@command -v ffmpeg >/dev/null || { echo "Install FFmpeg to encode the preview."; exit 1; }
	@set -eu; mkdir -p dist; frames=$$(mktemp -d .build/motion.XXXXXX); \
	trap 'rm -rf "$$frames"' EXIT; \
	.build/Artery --render motion "$$frames"; \
	ffmpeg -nostdin -v error -y -framerate 24 -i "$$frames/mixer-%d.png" -framerate 24 -i "$$frames/patch-%d.png" \
		-filter_complex "[0:v]pad=2368:1412:48:48:color=0x0d090b[bg];[bg][1:v]overlay=888:122:format=auto,format=yuv420p" \
		-an -c:v libx264 -crf 16 -movflags +faststart -metadata title="Artery · Mixer and patchbay" dist/Artery-demo.mp4
	@echo "Wrote dist/Artery-demo.mp4"

.build/preview.webp: showcase
	ffmpeg -nostdin -v error -y -i dist/Artery-demo.mp4 -an -vf 'fps=15,scale=1184:706:flags=lanczos' \
		-c:v libwebp_anim -quality 86 -loop 0 $@

media: cover shots .build/preview.webp
	cp .build/preview.webp docs/preview.webp
	ffmpeg -nostdin -v error -y -ss 1.25 -i dist/Artery-demo.mp4 -frames:v 1 -vf 'scale=1184:706:flags=lanczos' \
		-c:v libwebp -quality 92 docs/overview.webp
	@set -e; for name in outputs keys key-guide record access warning duck duck-settings; do \
		ffmpeg -nostdin -v error -y -i .build/shots/$$name.png -frames:v 1 -c:v libwebp -quality 92 docs/$$name.webp; \
	done

smoke: build
	$(BIN)/Artery --smoke

check:
	$(BLOOD) check

test: check
	$(BLOOD) test --release

# Local regression suite. The app's smoke path uses synthetic inventory, no
# windows and no audio session. Never replace a user's running app to test it.
verify-offline: check
	$(BLOOD) lint
	$(BLOOD) test
	$(BLOOD) test --release
	@set -eu; mkdir -p .build; work=$$(mktemp -d .build/offline.XXXXXX); \
	trap 'rm -rf "$$work"' EXIT; \
	for sanitizer in asan ubsan tsan; do \
		echo "Testing $$sanitizer"; \
		$(BLOOD) test --release --$$sanitizer; \
		$(BLOOD) build artery.main --release --$$sanitizer -o "$$work/Artery-$$sanitizer"; \
		ASAN_OPTIONS=halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 TSAN_OPTIONS=halt_on_error=1 \
			"$$work/Artery-$$sanitizer" --smoke; \
	done

devices: build
	$(BIN)/Artery --devices

check-catalog: .build/Artery
	.build/Artery --check-catalog

verify-source: build
	$(BIN)/Artery --verify-source

# Explicitly opt in. This can cause the macOS audio-capture permission prompt.
verify-tap verify-sustained: build
	: > .build/tap-check.log
	open -n -g -W --stderr "$(CURDIR)/.build/tap-check.log" "$(CURDIR)/$(APP)" --args --verify-tap $(if $(filter verify-sustained,$@),--soak)
	cat .build/tap-check.log
	grep -q "^Artery diagnostic passed$$" .build/tap-check.log

clean:
	rm -rf .build dist/Artery.app dist/Artery-demo.mp4 dist/Artery-macOS-arm64.zip dist/Artery-macOS-arm64.dmg dist/SHA256SUMS
