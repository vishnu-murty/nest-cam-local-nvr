# Nest Cam Local NVR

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
6. **go2rtc keep-alive**: `scripts/keepalive.sh` runs as a sidecar, pinging the go2rtc stream API every 240s to bypass the 300s WebRTC TTL

## Cloudsetup Cluster Deployment

The stack is integrated into the 4-node Raspberry Pi `Cloudsetup` cluster workspace.

| Item | Value |
|---|---|
| Drive Workspace Path | `Projects/Cloudsetup/Workspace/Nest Camera NVR Project/` (synced via `rclone-gdrive`) |
| Target Compute Node | Node 1 (`pi4-256-8gb`) |
| Node 1 LAN | `http://192.168.86.79` |
| Node 1 Tailscale | `http://100.74.159.69` |
| Persistent Storage | QNAP TS-231P (`192.168.86.29`) via NFSv4.1 at `/mnt/nas/frigate` |
| tmpfs ring buffer | 256 MB at `/tmp/cache` (RAM-backed, SD-card wear protection) |

Service URLs (Node 1):

| Service | LAN URL | Tailscale URL |
|---|---|---|
| Frigate NVR | `http://192.168.86.79:5000` | `http://100.74.159.69:5000` |
| go2rtc API/UI | `http://192.168.86.79:1985` | `http://100.74.159.69:1985` |
| go2rtc RTSP | `rtsp://192.168.86.79:8554` | `rtsp://100.74.159.69:8554` |
| go2rtc WebRTC | `http://192.168.86.79:8555` | `http://100.74.159.69:8555` |
| Mosquitto MQTT | `mqtt://192.168.86.79:1883` | `mqtt://100.74.159.69:1883` |
| Home Assistant | `http://192.168.86.79:8123` | `http://100.74.159.69:8123` |

Cluster orchestration is handled by `docker-compose.cluster.yml` (Dokploy override), which attaches all services to `dokploy-network` with `json-file` log rotation (`max-size: 10m`, `max-file: 3`).

Deploy with:

```
docker compose -f docker-compose.yml -f docker-compose.cluster.yml up -d
```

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

## Troubleshooting

### WebRTC 300s TTL (keep-alive / stream drops)

go2rtc bridges the Nest camera SDM stream using WebRTC with a 300s TTL, and periodic keep-alives must be enabled to sustain the connection.

- Camera stream drops after ~5 minutes: confirm `go2rtc.yaml` has the `nest_cam` stream outputting to `rtsp://:8554/nest_cam`, the WebRTC source points at the SDM-provided URL (not the Nest camera IP directly), and the `keepalive` sidecar service is running (pings every 240s).
- `ERR_WEBRTC_TIMEOUT` or `stream_closed` errors: increase or enable keep-alive interval in `go2rtc.yaml`, and verify the SDM API credentials are valid and not expired (rotate refresh tokens via Google Cloud console).
- High latency or black frames: confirm the Raspberry Pi has enough CPU headroom for WebRTC transcoding; consider limiting Frigate's detector to 5fps as documented.

### NFS mount permission checks

Recordings are stored over NFSv4.1 at `/recordings` and `/clips`.

- `Permission denied` writing recordings: verify the NFS export allows the Pi's IP with `rw,sync,no_root_squash`, and that `/recordings` and `/clips` are writable by the UID/GID running the Frigate container.
- Mount not appearing: run `showmount -e <nas-ip>` on the Pi to list exports, then `mount -t nfs -o nfsvers=4.1 <nas-ip>:/recordings /recordings` to test manually.
- Stale mounts after reboot: add an `/etc/fstab` entry with `_netdev` and `nofail`, or mount via the Docker Compose service dependencies so Frigate starts only after the NFS share is available.