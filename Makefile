SHELL := /bin/bash

DEVICE ?= fr735xt
KEY ?= $(HOME)/.garmin/developer_key.der
CIQ ?= $(HOME)/git_tree/connectiq-sdk-manager-container/ciq
CIQ_ENGINE ?= docker
SIM_TIMEOUT ?= 120

# Each font to generate, as name:size:variant, where variant is regular, bold, icon or outline.
# Override to try others: make fonts FONT_SPECS="time:52:bold date:22:regular"
FONT_SPECS ?= time:48:regular date:20:regular icons:18:icon notification:14:outline
FONT_REGULAR ?= fonts/dejavu-sans-latin-400-normal.ttf
FONT_BOLD ?= fonts/dejavu-sans-latin-700-normal.ttf
FONT_ICON ?= fonts/fa-brands-400.ttf
FONT_OUTLINE ?= fonts/fa-regular-400.ttf
CHARS_TIME := 48-58
CHARS_DATE := 32,48-57,65-90,97-122
# U+F294, the Bluetooth rune
CHARS_ICONS := 62100
# U+F0E0, an envelope
CHARS_NOTIFICATION := 61664

SDK := $(patsubst %/,%,$(shell cat $(HOME)/.Garmin/ConnectIQ/current-sdk.cfg 2>/dev/null))
PRG := bin/$(notdir $(CURDIR))-$(DEVICE).prg
SOURCES := manifest.xml monkey.jungle $(shell find source resources -type f)

# The simulator greets each connection with a banner once it can accept an app;
# an open port alone is not enough.
SIM_READY = ( for port in 1234 1235 1236 1237 1238; do \
		(exec 3<>/dev/tcp/127.0.0.1/$$port; timeout 1 dd bs=128 count=1 status=none <&3) 2>/dev/null \
			| grep -aq 'A garmin device' && exit 0; \
	done; exit 1 )

# Fails unless every program given is installed.
require = @for tool in $(1); do \
		command -v "$$tool" >/dev/null || { echo "missing required program: $$tool" >&2; exit 1; }; \
	done

.PHONY: build sim run fonts

build: $(PRG)

$(PRG): $(SOURCES)
	$(call require,java "$(SDK)/bin/monkeyc")
	"$(SDK)/bin/monkeyc" -d $(DEVICE) -f monkey.jungle -o $@ -y "$(KEY)" -w

# The simulator can't run on the host (it needs WebKit 4.0), so it runs in a
# container. It stays open after `make run` exits, ready for the next run.
sim:
	$(call require,timeout dd grep tail setsid nohup $(CIQ_ENGINE) "$(CIQ)")
	@if $(SIM_READY); then exit 0; fi; \
	$(CIQ_ENGINE) info >/dev/null 2>&1 \
		|| { echo "$(CIQ_ENGINE) is not running; try: sudo systemctl start $(CIQ_ENGINE)" >&2; exit 1; }; \
	mkdir -p bin; \
	echo "starting simulator (log: bin/simulator.log)"; \
	CIQ_ENGINE=$(CIQ_ENGINE) setsid nohup "$(CIQ)" simulator >bin/simulator.log 2>&1 </dev/null & \
	pid=$$!; \
	for ((i = 0; i < $(SIM_TIMEOUT); i++)); do \
		if $(SIM_READY); then exit 0; fi; \
		kill -0 $$pid 2>/dev/null || { echo "simulator exited:" >&2; tail bin/simulator.log >&2; exit 1; }; \
		read -r -t 1 < <(tail -f /dev/null); \
	done; \
	echo "simulator not ready after $(SIM_TIMEOUT)s; see bin/simulator.log" >&2; \
	exit 1

# monkeydo stays attached while the app runs, printing its System.println output.
run: build sim
	$(call require,java "$(SDK)/bin/monkeydo")
	"$(SDK)/bin/monkeydo" $(PRG) $(DEVICE)

# Regenerates the bitmap fonts in resources/fonts. The output is committed, so a
# plain build doesn't need fontbm. A new name also needs an entry in fonts.xml.
fonts:
	$(call require,fontbm)
	@for spec in $(FONT_SPECS); do \
		IFS=: read -r name size variant <<< "$$spec"; \
		case "$$variant" in \
			regular) file="$(FONT_REGULAR)" ;; \
			bold) file="$(FONT_BOLD)" ;; \
			icon) file="$(FONT_ICON)" ;; \
			outline) file="$(FONT_OUTLINE)" ;; \
			*) echo "$$spec: variant must be regular, bold, icon or outline" >&2; exit 1 ;; \
		esac; \
		case "$$name" in \
			time) chars="$(CHARS_TIME)" ;; \
			date) chars="$(CHARS_DATE)" ;; \
			icons) chars="$(CHARS_ICONS)" ;; \
			notification) chars="$(CHARS_NOTIFICATION)" ;; \
			*) echo "$$spec: no characters defined for '$$name'" >&2; exit 1 ;; \
		esac; \
		[[ "$$size" =~ ^[0-9]+$$ ]] || { echo "$$spec: size must be a number" >&2; exit 1; }; \
		echo "$$name: $$file at $$size"; \
		fontbm --font-file "$$file" --font-size "$$size" --chars "$$chars" \
			--output "resources/fonts/$$name" --data-format txt --texture-size 256x256 \
			--texture-crop-width --texture-crop-height || exit 1; \
	done
