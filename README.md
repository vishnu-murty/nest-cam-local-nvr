# nest-cam-local-nvr

Local NVR bridge for Google Nest cameras using Google SDM API, go2rtc, Frigate NVR, and NFS storage on Raspberry Pi.

## Project Overview & Objectives

- **Bypass cloud subscriptions**: Full local control of Google Nest cameras without requiring paid cloud services
- **Low-latency edge AI**: Frigate NVR runs TFLite CPU detector at 5fps for local person/vehicle detection
- **SD-card protection**: Uses `tmpfs` for Frigate ring buffer to eliminate write wear on SD cards
- **240s WebRTC keep-alive**: Sustained WebRTC connection via go2rtc bridge with 300s TTL and periodic keep-alive

## Quick-Start Setup & Prerequisites

1. **Google Cloud SDM API**: Enable Smart Device Manager API in your Google Cloud project
2. **Docker Compose**: For containerized deployment of all services
3. **QNAP NFSv4.1**: Network filesystem for recording storage (`/recordings` 7-day, `/clips` 30-day)
4. **MQTT / Home Assistant**: Mosquitto MQTT broker for status/events, integration with Home Assistant
5. **Google Nest Camera**: Camera(s) registered and accessible via SDM API

## Architecture & Data Flow

See `docs/architecture.md` for full Mermaid diagrams.

## Architecture Diagrams

![End-to-End Component Flowchart](./docs/images/flowchart.mmd)
![WebRTC Keep-Alive Sequence](./docs/images/keepalive.mmd)

## Configuration Templates

See `docs/config/` for sanitized configuration examples:
- `docker-compose.yml` - Full service orchestration
- `frigate.yml` - Frigate NVR camera and detector configuration
- `go2rtc.yaml` - Google SDM to WebRTC bridge configuration