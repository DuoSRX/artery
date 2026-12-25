# Everything lands in OUT. Nothing here installs the driver or talks to coreaudiod.
BLOOD ?= $(or $(shell command -v blood),$(HOME)/.blood/bin/blood)
OUT ?= .build
BUNDLE := $(OUT)/ArteryVirtualOutput.driver

.PHONY: all test bundle rehearse bench drift clean
all: test rehearse

test:
	$(BLOOD) check
	$(BLOOD) test
	$(BLOOD) test --release

bundle:
	mkdir -p "$(BUNDLE)/Contents/MacOS"
	cp driver/Info.plist "$(BUNDLE)/Contents/Info.plist"
	$(BLOOD) build driver --release --emit cdylib -o "$(BUNDLE)/Contents/MacOS/ArteryVirtualOutput"

rehearse bench drift: bundle
	$(BLOOD) build rehearsal.main --release -o "$(OUT)/rehearsal"
	"$(OUT)/rehearsal" "$(BUNDLE)" $(if $(filter bench drift,$@),--$@)

clean:
	rm -rf .build .blood
