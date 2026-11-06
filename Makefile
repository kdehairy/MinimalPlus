SHELL := /bin/bash

DEVICE ?= fr735xt
KEY ?= $(HOME)/.garmin/developer_key.der
CIQ ?= $(HOME)/git_tree/connectiq-sdk-manager-container/ciq
CIQ_ENGINE ?= docker
SIM_TIMEOUT ?= 120

SDK := $(patsubst %/,%,$(shell cat $(HOME)/.Garmin/ConnectIQ/current-sdk.cfg))
PRG := bin/$(notdir $(CURDIR))-$(DEVICE).prg
SOURCES := manifest.xml monkey.jungle $(shell find source resources -type f)

# The simulator greets each connection with a banner once it can accept an app;
# an open port alone is not enough.
SIM_READY = ( for port in 1234 1235 1236 1237 1238; do \
		(exec 3<>/dev/tcp/127.0.0.1/$$port; timeout 1 dd bs=128 count=1 status=none <&3) 2>/dev/null \
			| grep -aq 'A garmin device' && exit 0; \
	done; exit 1 )

.PHONY: build sim run

build: $(PRG)

$(PRG): $(SOURCES)
	"$(SDK)/bin/monkeyc" -d $(DEVICE) -f monkey.jungle -o $@ -y "$(KEY)" -w

# The simulator can't run on the host (it needs WebKit 4.0), so it runs in a
# container. It stays open after `make run` exits, ready for the next run.
sim:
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
	"$(SDK)/bin/monkeydo" $(PRG) $(DEVICE)
