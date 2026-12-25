BLOOD ?= $(or $(shell command -v blood),$(HOME)/.blood/bin/blood)
SIGN_IDENTITY ?= -
APP := dist/Artery.app
BIN := $(APP)/Contents/MacOS
SOURCES := $(shell find app packages tools -name '*.blood') workspace.blood package.lock

.PHONY: all build run test check clean verify-source verify-tap devices
all: build
build: $(APP)/Contents/_CodeSignature/CodeResources

.build/Artery: $(SOURCES)
	mkdir -p .build
	$(BLOOD) build artery.main --release -o $@

.build/ArteryProbe: $(wildcard tools/silence/*.blood) workspace.blood package.lock
	mkdir -p .build
	$(BLOOD) build silence.main --release -o $@

$(APP)/Contents/_CodeSignature/CodeResources: .build/Artery .build/ArteryProbe resources/Info.plist Makefile
	mkdir -p $(BIN) $(APP)/Contents/Resources
	plutil -lint resources/Info.plist
	cp resources/Info.plist $(APP)/Contents/Info.plist
	install -m 755 .build/ArteryProbe $(BIN)/ArteryProbe
	install -m 755 .build/Artery $(BIN)/Artery
	codesign --force --sign "$(SIGN_IDENTITY)" --identifier com.duosrx.artery.probe $(BIN)/ArteryProbe
	codesign --force --sign "$(SIGN_IDENTITY)" $(APP)
	codesign --verify --strict --deep $(APP)

run: build
	open $(APP)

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
