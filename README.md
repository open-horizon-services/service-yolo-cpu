# service-yolo-cpu

![license](https://img.shields.io/github/license/open-horizon-services/service-yolo-cpu)
![architecture](https://img.shields.io/badge/architecture-arm64,_amd64,_arm-green)
![Contributors](https://img.shields.io/github/contributors/open-horizon-services/service-yolo-cpu)
![version](https://img.shields.io/badge/version-1.1.0-blue.svg)

## Description

A CPU-only YOLO object-detection plugin (should run anywhere; see
[service-yolo-cuda](https://github.com/open-horizon-services/service-yolo-cuda)
for the NVIDIA GPU variant). The container builds
[pjreddie/darknet](https://github.com/pjreddie/darknet) and runs
`darknet.py`, which exposes darknet's `detect()` function through a
Flask REST API on port 80. Declared in `service.json` as a singleton
service (`cpu-only`, no userInput) requiring the `restcam` service.

## Prerequisites

- Docker. `make run` additionally needs the `mqtt-net` and `cam-net`
  bridge networks (the Makefile creates them) and, for real detections,
  a running `restcam` container reachable as `restcam` on `cam-net`.
- Optional, to publish/run through Open Horizon: a management hub, the
  `hzn` CLI, and `HZN_ORG_ID` set (see `publish-service`,
  `publish-pattern`, `agent-run` below). Local build/run does not require
  them.

## Installation

```shell
git clone https://github.com/open-horizon-services/service-yolo-cpu.git
cd service-yolo-cpu
export DOCKER_HUB_ID=<your Docker Hub id>   # defaults to "ibmosquito" in the Makefile
make build                                  # builds Dockerfile.$(ARCH) for amd64, arm, or arm64
```

Each `Dockerfile.*` downloads/builds darknet and fetches the
`yolov2-tiny` cfg/weights at image-build time.

## Usage

```shell
make run      # create+start container `cpu-only`, host loopback 127.0.0.1:5252 -> container :80
make dev      # same, interactively with this directory mounted at /outside
make stop     # remove the running container
make clean    # remove container and image
make publish-service   # hzn exchange service publish (service.json)
make publish-pattern   # hzn exchange pattern publish (pattern.json)
make agent-run         # hzn register --pattern "$HZN_ORG_ID/pattern-cpu-only"
make agent-stop        # hzn unregister -f
```

Detection example (from `darknet.py`), once `restcam` is running:

```shell
curl "http://localhost:5252/detect?kind=json&url=http%3A%2F%2Frestcam"
```

## Advanced Details

`GET /detect` URL parameters (`darknet.py`):

| Parameter | Meaning |
| --- | --- |
| `url` (required) | URL of the source image to fetch |
| `kind` | response kind; default is `jpg` (use `json` for detections as JSON) |
| `user` / `password` | HTTP basic-auth credentials for `url`, if needed |
| `thresh`, `hierthresh`, `nms` | detection confidence / hierarchical / NMS thresholds |

The container joins both `mqtt-net` (alias `cpu-only`) and `cam-net`.
The Makefile is self-contained: architecture comes from
`hzn architecture` (falling back to `uname -m`), with no external
check/helper files; `check-dockerhubid` is inlined
and fails early if `DOCKER_HUB_ID` is unset. Leave `CONTAINER_CREDS`
blank for open Docker Hub containers.

## License

Apache-2.0 — see [LICENSE](LICENSE).

## Authors

Repository maintainers (see [MAINTAINERS.md](MAINTAINERS.md)):

| Name | GitHub | email |
| --- | --- | --- |
| Troy Fine | t-fine | <troy.fine@ibm.com> |
| John Walicki | johnwalicki | <walicki@us.ibm.com> |
