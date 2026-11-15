SHELL := /bin/bash

DEVICE ?= fr735xt
KEY ?= $(HOME)/.garmin/developer_key.der
CIQ ?= $(HOME)/git_tree/connectiq-sdk-manager-container/ciq
CIQ_ENGINE ?= docker
SIM_TIMEOUT ?= 120

# Each font to generate, as name:size:variant, where variant is regular, segment, segment-regular, icon, outline or solid.
# Override to try others: make fonts FONT_SPECS="time:52:segment date:22:regular"
FONT_SPECS ?= time:48:segment date:24:regular icons:18:icon notification:14:outline steps:18:solid heart:24:solid stepcount:19:regular
FONT_REGULAR ?= fonts/dejavu-sans-latin-400-normal.ttf
FONT_SEGMENT ?= fonts/DSEG7Classic-Bold.ttf
FONT_SEGMENT_REGULAR ?= fonts/DSEG7Classic-Regular.ttf
FONT_ICON ?= fonts/fa-brands-400.ttf
FONT_OUTLINE ?= fonts/fa-regular-400.ttf
FONT_SOLID ?= fonts/fa-solid-900.ttf
CHARS_TIME := 48-58
CHARS_DATE := 32,48-57,65-90,97-122
CHARS_STEP_COUNT := 48-57
# U+F294, the Bluetooth rune
CHARS_ICONS := 62100
# U+F0E0, an envelope
CHARS_NOTIFICATION := 61664
# U+F54B, shoe prints. They face right in the font, so `make fonts` turns them to face up.
CHARS_STEPS := 62795
# U+F004, a heart
CHARS_HEART := 61444
# Icon glyphs are renumbered to this ASCII code ("A"), since the 735XT shows
# private-use code points as boxes, though the simulator shows them fine.
ICON_CHAR_ID := 65

SDK := $(patsubst %/,%,$(shell cat $(HOME)/.Garmin/ConnectIQ/current-sdk.cfg 2>/dev/null))
PRG := bin/$(notdir $(CURDIR))-$(DEVICE).prg
SIM_SETTINGS := $(PRG:.prg=-settings.json)
# The store won't take a beta under the same app ID as the public app, so
# `make package BETA=1` swaps in this one
APP_ID := $(shell sed -nE 's/.*<iq:application id="([^"]+)".*/\1/p' manifest.xml)
BETA_APP_ID := 2c199848-dba3-4290-829c-958cb7863153
BETA_DIR := bin/beta
ifeq ($(BETA),1)
PACKAGE := bin/$(notdir $(CURDIR))-beta.iq
PACKAGE_JUNGLE := $(BETA_DIR)/monkey.jungle
else
PACKAGE := bin/$(notdir $(CURDIR)).iq
PACKAGE_JUNGLE := monkey.jungle
endif
# `make run THEME=n LEFT_EDGE=n` overrides those settings' defaults for one run,
# with the values from resources/settings/settings.xml. The simulator files every
# build of this app under the same name, so both share one stored settings file.
OVERRIDE_DIR := bin/override
# Marks that the stored settings came from an override run
OVERRIDE_MARK := bin/override-active
ifneq ($(THEME)$(LEFT_EDGE),)
RUN_PRG := $(OVERRIDE_DIR)/$(notdir $(CURDIR))-$(DEVICE)-override.prg
else
RUN_PRG := $(PRG)
endif
SIM_NAME = $$(basename $(PRG) .prg | tr a-z A-Z)
SIM_IMAGE ?= connectiq-sdk-manager:u$(shell id -u)
SIM_APPS := /tmp/com.garmin.connectiq/GARMIN/APPS
# `make install` sideloads a dev build: a release build named DEV_APP_NAME, under the
# real app ID, so it sits beside the store beta as a separate face. It also takes
# THEME and LEFT_EDGE, since a sideloaded face gets no settings screen on the phone.
DEV_DIR := bin/dev
DEV_PRG := $(DEV_DIR)/$(notdir $(CURDIR))-$(DEVICE)-dev.prg
DEV_APP_NAME ?= MinimalPlus Dev
WATCH_DISK ?= /dev/disk/by-label/GARMIN
WATCH_APP ?= GARMIN/APPS/WATCHFC.PRG
WATCH_SETTINGS ?= GARMIN/APPS/SETTINGS/WATCHFC.SET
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

.PHONY: build sim run fonts install package $(OVERRIDE_DIR)/monkey.jungle $(DEV_DIR)/monkey.jungle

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
# It also sends the settings definition that monkeyc writes beside the .prg, which
# the simulator's settings editor needs. The simulator files it under the app's
# name in capitals, taken from the plain build even for an override build.
# With THEME or LEFT_EDGE, the stored settings are deleted first, so the overridden
# defaults apply. The next plain run deletes them again, so the overrides don't
# linger; otherwise a plain run keeps what was set in the settings editor.
run: $(RUN_PRG) sim
	$(call require,java tr "$(SDK)/bin/monkeydo" $(CIQ_ENGINE))
	@if [ -n "$(THEME)$(LEFT_EDGE)" ] || [ -e $(OVERRIDE_MARK) ]; then \
		container=$$($(CIQ_ENGINE) ps -q --filter ancestor=$(SIM_IMAGE) | head -1); \
		[ -n "$$container" ] || { echo "no simulator container from $(SIM_IMAGE); set SIM_IMAGE" >&2; exit 1; }; \
		$(CIQ_ENGINE) exec "$$container" rm -f "$(SIM_APPS)/SETTINGS/$(SIM_NAME).SET"; \
		echo "cleared the simulator's stored settings"; \
	fi
	@if [ -n "$(THEME)$(LEFT_EDGE)" ]; then touch $(OVERRIDE_MARK); else rm -f $(OVERRIDE_MARK); fi
	"$(SDK)/bin/monkeydo" $(RUN_PRG) $(DEVICE) -a "$(RUN_PRG:.prg=-settings.json):GARMIN/Settings/$(SIM_NAME)-settings.json"

# Writes a copy of the resources into $(1), with THEME and LEFT_EDGE as the default
# settings and, if given, $(2) as the app's name, plus a jungle pointing back at the
# real manifest and source. The copies are rebuilt every time, since the values can
# change between runs.
define make_variant
@[[ "$(THEME)" =~ ^[0-9]*$$ && "$(LEFT_EDGE)" =~ ^[0-9]*$$ ]] \
	|| { echo "THEME and LEFT_EDGE must be numbers, as in resources/settings/settings.xml" >&2; exit 1; }
rm -rf $(1)
mkdir -p $(1)
cp -r resources $(1)/resources
$(if $(THEME),sed -i -E 's|(<property id="Theme"[^>]*>)[^<]*<|\1$(THEME)<|' $(1)/resources/settings/properties.xml)
$(if $(LEFT_EDGE),sed -i -E 's|(<property id="LeftEdge"[^>]*>)[^<]*<|\1$(LEFT_EDGE)<|' $(1)/resources/settings/properties.xml)
$(if $(2),sed -i -E 's|(<string id="AppName">)[^<]*<|\1$(2)<|' $(1)/resources/strings/strings.xml)
@grep -h 'property id\|id="AppName"' $(1)/resources/settings/properties.xml $(1)/resources/strings/strings.xml
printf '%s\n' 'project.manifest = ../../manifest.xml' 'base.sourcePath = ../../source' \
	'base.resourcePath = resources' > $(1)/monkey.jungle
endef

$(OVERRIDE_DIR)/monkey.jungle:
	$(call make_variant,$(OVERRIDE_DIR),)

$(OVERRIDE_DIR)/%-override.prg: $(OVERRIDE_DIR)/monkey.jungle
	$(call require,java "$(SDK)/bin/monkeyc")
	"$(SDK)/bin/monkeyc" -d $(DEVICE) -f $< -o $@ -y "$(KEY)" -w

$(DEV_DIR)/monkey.jungle:
	$(call make_variant,$(DEV_DIR),$(DEV_APP_NAME))

$(DEV_PRG): $(DEV_DIR)/monkey.jungle
	$(call require,java "$(SDK)/bin/monkeyc")
	"$(SDK)/bin/monkeyc" -d $(DEVICE) -f $< -o $@ -y "$(KEY)" -w -r

# Copies the dev build to a watch connected over USB, then unmounts it so it's safe
# to unplug. A mount left over from before is redone, in case it's read-only. Its
# stored settings are deleted, so the build's defaults always apply: without a
# settings screen, nothing else could have set them.
install: $(DEV_PRG)
	$(call require,udisksctl findmnt readlink cmp sync)
	@set -e; \
	[ -e "$(WATCH_DISK)" ] || { echo "watch not found at $(WATCH_DISK); is it connected?" >&2; exit 1; }; \
	disk=$$(readlink -f "$(WATCH_DISK)"); \
	if findmnt -rn --source "$$disk" >/dev/null; then udisksctl unmount -b "$$disk" >/dev/null; fi; \
	udisksctl mount -b "$$disk" >/dev/null; \
	target="$$(findmnt -rno TARGET --source "$$disk")/$(WATCH_APP)"; \
	cp $< "$$target"; \
	rm -f "$$(findmnt -rno TARGET --source "$$disk")/$(WATCH_SETTINGS)"; \
	sync; \
	cmp $< "$$target"; \
	udisksctl unmount -b "$$disk" >/dev/null; \
	echo "installed $< as $(WATCH_APP); safe to unplug"

# The .iq file to upload to the Connect IQ store, as a beta or public app. It holds
# a release build for every product in manifest.xml, so it ignores DEVICE.
# BETA=1 builds bin/<name>-beta.iq instead, under BETA_APP_ID.
package: $(PACKAGE)

$(PACKAGE): $(SOURCES) $(if $(filter 1,$(BETA)),$(PACKAGE_JUNGLE))
	$(call require,java "$(SDK)/bin/monkeyc")
	"$(SDK)/bin/monkeyc" -e -f $(PACKAGE_JUNGLE) -o $@ -y "$(KEY)" -w -r

# A jungle can't override another's manifest, so the beta gets its own jungle
# and a copy of the manifest, pointing back at the same source and resources
$(BETA_DIR)/monkey.jungle: manifest.xml Makefile
	@[ -n "$(APP_ID)" ] || { echo "no app ID found in manifest.xml" >&2; exit 1; }
	mkdir -p $(BETA_DIR)
	sed 's/id="$(APP_ID)"/id="$(BETA_APP_ID)"/' manifest.xml > $(BETA_DIR)/manifest.xml
	grep -q 'id="$(BETA_APP_ID)"' $(BETA_DIR)/manifest.xml
	printf '%s\n' 'project.manifest = manifest.xml' 'base.sourcePath = ../../source' \
		'base.resourcePath = ../../resources' > $@

# Regenerates the bitmap fonts in resources/fonts. The output is committed, so a
# plain build doesn't need fontbm. A new name also needs an entry in fonts.xml.
fonts:
	$(call require,fontbm magick)
	@for spec in $(FONT_SPECS); do \
		IFS=: read -r name size variant <<< "$$spec"; \
		case "$$variant" in \
			regular) file="$(FONT_REGULAR)" ;; \
			segment) file="$(FONT_SEGMENT)" ;; \
			segment-regular) file="$(FONT_SEGMENT_REGULAR)" ;; \
			icon) file="$(FONT_ICON)" ;; \
			outline) file="$(FONT_OUTLINE)" ;; \
			solid) file="$(FONT_SOLID)" ;; \
			*) echo "$$spec: variant must be regular, segment, segment-regular, icon, outline or solid" >&2; exit 1 ;; \
		esac; \
		case "$$name" in \
			time) chars="$(CHARS_TIME)" ;; \
			date) chars="$(CHARS_DATE)" ;; \
			icons) chars="$(CHARS_ICONS)" ;; \
			notification) chars="$(CHARS_NOTIFICATION)" ;; \
			steps) chars="$(CHARS_STEPS)" ;; \
			heart) chars="$(CHARS_HEART)" ;; \
			stepcount) chars="$(CHARS_STEP_COUNT)" ;; \
			*) echo "$$spec: no characters defined for '$$name'" >&2; exit 1 ;; \
		esac; \
		[[ "$$size" =~ ^[0-9]+$$ ]] || { echo "$$spec: size must be a number" >&2; exit 1; }; \
		echo "$$name: $$file at $$size"; \
		fontbm --font-file "$$file" --font-size "$$size" --chars "$$chars" \
			--output "resources/fonts/$$name" --data-format txt --texture-size 256x256 \
			--texture-crop-width --texture-crop-height || exit 1; \
		case "$$variant" in \
			icon|outline|solid) sed -i -E 's/^char id=[0-9]+/char id=$(ICON_CHAR_ID)/' "resources/fonts/$$name.fnt" ;; \
		esac; \
		if [ "$$name" = steps ]; then \
			fnt="resources/fonts/$$name.fnt"; \
			w=$$(sed -nE 's/^char .* width=([0-9]+).*/\1/p' "$$fnt"); \
			h=$$(sed -nE 's/^char .* height=([0-9]+).*/\1/p' "$$fnt"); \
			magick "resources/fonts/$${name}_0.png" -rotate -90 -strip "resources/fonts/$${name}_0.png"; \
			sed -i -E "s/lineHeight=[0-9]+ base=[0-9]+/lineHeight=$$w base=$$w/; s/scaleW=[0-9]+ scaleH=[0-9]+/scaleW=$$h scaleH=$$w/; s/ width=[0-9]+/ width=$$h/; s/ height=[0-9]+/ height=$$w/; s/xadvance=[0-9]+/xadvance=$$h/; s/xoffset=-?[0-9]+/xoffset=0/; s/yoffset=-?[0-9]+/yoffset=0/" "$$fnt"; \
		fi; \
	done
