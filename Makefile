# A yolo plugin using CPU-only (should run anywhere)

# Give this service a name, version number, and pattern name
DOCKER_HUB_ID ?= "ibmosquito"
SERVICE_NAME:="cpu-only"
SERVICE_VERSION:="1.1.0"
PATTERN_NAME:="pattern-cpu-only"

# NOTE: `check-dockerhubid` and architecture detection used to come from
# external files outside this repo that do not exist here (nor in the
# sibling yolo repos), so every `make` invocation failed before running
# any target (issue #9). They are inlined below, following the
# self-contained pattern of open-horizon-services/service-mqtt: ARCH from
# `hzn architecture`, with a `uname -m` fallback so this Makefile still
# parses without the Horizon CLI installed.

# Default ARCH to this machine's architecture (as `hzn architecture`
# reports it; fall back to `uname -m` when `hzn` is not installed).
ARCH ?= $(shell hzn architecture 2>/dev/null || uname -m | sed -e 's/x86_64/amd64/' -e 's/aarch64/arm64/' -e 's/armv7l/arm/' -e 's/armv6l/arm/')

# Fail early if DOCKER_HUB_ID is unset/empty.
check-dockerhubid:
	@docker_hub_id=$$(printf '%s' "$(DOCKER_HUB_ID)" | tr -d '"'); \
	if [ -z "$$docker_hub_id" ]; then \
	  echo "ERROR: DOCKER_HUB_ID is not set; export DOCKER_HUB_ID=<your Docker Hub id> and retry." >&2; \
	  exit 1; \
	fi

# Leave blank for open DockerHub containers
# CONTAINER_CREDS:=-r "registry.wherever.com:myid:mypw"
CONTAINER_CREDS:=

build: check-dockerhubid
	@echo "Building the CPU-only plugin (NOTE: should run anywhere)"
	docker build -t $(DOCKER_HUB_ID)/$(SERVICE_NAME)_$(ARCH):$(SERVICE_VERSION) -f ./Dockerfile.$(ARCH) .

run: check-dockerhubid
	-docker network create mqtt-net 2>/dev/null || :
	-docker network create cam-net 2>/dev/null || :
	-docker rm -f $(SERVICE_NAME) 2>/dev/null || :
	docker create --rm \
          -p 127.0.0.1:5252:80 \
          --name $(SERVICE_NAME) \
          --network mqtt-net --network-alias $(SERVICE_NAME) \
          $(DOCKER_HUB_ID)/$(SERVICE_NAME)_$(ARCH):$(SERVICE_VERSION)
	docker network connect cam-net $(SERVICE_NAME) --alias $(SERVICE_NAME)
	docker start $(SERVICE_NAME)

dev: check-dockerhubid build
	-docker network create mqtt-net 2>/dev/null || :
	-docker network create cam-net 2>/dev/null || :
	-docker rm -f $(SERVICE_NAME) 2>/dev/null || :
	docker create -it -v `pwd`:/outside \
          -p 127.0.0.1:5252:80 \
          --name $(SERVICE_NAME) \
          --network mqtt-net --network-alias $(SERVICE_NAME) \
          $(DOCKER_HUB_ID)/$(SERVICE_NAME)_$(ARCH):$(SERVICE_VERSION) /bin/bash
	docker network connect cam-net $(SERVICE_NAME) --alias $(SERVICE_NAME)
	docker start -ia $(SERVICE_NAME)

stop: check-dockerhubid
	-docker rm -f ${SERVICE_NAME} 2>/dev/null || :

clean: check-dockerhubid
	-docker rm -f ${SERVICE_NAME} 2>/dev/null || :
	-docker rmi $(DOCKER_HUB_ID)/$(SERVICE_NAME)_$(ARCH):$(SERVICE_VERSION) 2>/dev/null || :

publish-service:
	@ARCH=$(ARCH) \
	    SERVICE_NAME="$(SERVICE_NAME)" \
	    SERVICE_VERSION="$(SERVICE_VERSION)"\
	    SERVICE_CONTAINER="$(DOCKER_HUB_ID)/$(SERVICE_NAME)_$(ARCH):$(SERVICE_VERSION)" \
	    hzn exchange service publish -O $(CONTAINER_CREDS) -P -f service.json --public=true

publish-pattern:
	@ARCH=$(ARCH) \
	    SERVICE_NAME="$(SERVICE_NAME)" \
	    SERVICE_VERSION="$(SERVICE_VERSION)"\
	    PATTERN_NAME="$(PATTERN_NAME)" \
	    hzn exchange pattern publish -f pattern.json

agent-run:
	hzn register --pattern "${HZN_ORG_ID}/$(PATTERN_NAME)"

agent-stop:
	hzn unregister -f

.PHONY: build run dev stop clean publish-service publish-pattern agent-run agent-stop check-dockerhubid

