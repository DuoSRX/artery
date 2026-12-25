BLOOD ?= $(or $(shell command -v blood),$(HOME)/.blood/bin/blood)
SIGN_IDENTITY ?= -
APP := dist/Artery.app
BIN := $(APP)/Contents/MacOS
SOURCES := $(shell find app packages tools -name '*.blood') workspace.blood package.lock

.PHONY: all build run demo test check clean verify-source verify-tap devices shots smoke
all: build
build: $(APP)/Contents/_CodeSignature/CodeResources

.build/Artery: $(SOURCES)
	mkdir -p .build
	$(BLOOD) build artery.main --release -o $@

.build/ArteryProbe: $(wildcard tools/silence/*.blood) workspace.blood package.lock
	mkdir -p .build
	$(BLOOD) build silence.main --release -o $@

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

run: build
	open $(APP)

demo: build
	open -n $(APP) --args --demo

shots: .build/Artery
	mkdir -p .build/shots
	.build/Artery --render panel .build/shots/mixer.png
	.build/Artery --render tilt .build/shots/balance.png
	.build/Artery --render patch .build/shots/patchbay.png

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
verify-tap: build
	: > .build/tap-check.log
	open -n -g -W --stderr "$(CURDIR)/.build/tap-check.log" "$(CURDIR)/$(APP)" --args --verify-tap
	cat .build/tap-check.log
	grep -q "^Artery diagnostic passed$$" .build/tap-check.log

clean:
	rm -rf .build dist/Artery.app
