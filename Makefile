BLOOD ?= $(or $(shell command -v blood),$(HOME)/.blood/bin/blood)
SIGN_IDENTITY ?= -
APP := dist/Artery.app
BIN := $(APP)/Contents/MacOS
SOURCES := $(shell find app packages -name '*.blood') workspace.blood package.lock

.PHONY: all build package run demo test check cover media clean verify-source verify-tap verify-sustained devices shots showcase smoke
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

$(APP)/Contents/_CodeSignature/CodeResources: .build/Artery .build/ArteryProbe .build/Artery.icns resources/Info.plist Makefile
	mkdir -p $(BIN) $(APP)/Contents/Resources
	plutil -lint resources/Info.plist
	cp resources/Info.plist $(APP)/Contents/Info.plist
	cp .build/Artery.icns $(APP)/Contents/Resources/Artery.icns
	install -m 755 .build/ArteryProbe $(BIN)/ArteryProbe
	install -m 755 .build/Artery $(BIN)/Artery
	codesign --force --sign "$(SIGN_IDENTITY)" --identifier com.duosrx.artery.probe $(BIN)/ArteryProbe
	codesign --force --sign "$(SIGN_IDENTITY)" $(APP)
	codesign --verify --strict --deep $(APP)

package: build
	codesign --verify --deep --strict $(APP)
	ditto -c -k --keepParent $(APP) dist/Artery-macOS-arm64.zip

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
	@set -e; for name in outputs keys record warning; do \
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
	@set -e; for name in outputs keys record warning; do \
		ffmpeg -nostdin -v error -y -i .build/shots/$$name.png -frames:v 1 -c:v libwebp -quality 92 docs/$$name.webp; \
	done

smoke: build
	$(BIN)/Artery --smoke

check:
	$(BLOOD) check

test: check
	$(BLOOD) test --release

devices: build
	$(BIN)/Artery --devices

verify-source: build
	$(BIN)/Artery --verify-source

# Explicitly opt in. This can cause the macOS audio-capture permission prompt.
verify-tap verify-sustained: build
	: > .build/tap-check.log
	open -n -g -W --stderr "$(CURDIR)/.build/tap-check.log" "$(CURDIR)/$(APP)" --args --verify-tap $(if $(filter verify-sustained,$@),--soak)
	cat .build/tap-check.log
	grep -q "^Artery diagnostic passed$$" .build/tap-check.log

clean:
	rm -rf .build dist/Artery.app dist/Artery-demo.mp4 dist/Artery-macOS-arm64.zip
