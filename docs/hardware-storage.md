# Hardware & Storage Topology

## Raspberry Pi 4 Compute Node

| Specification | Value |
|---|---|
| Model | Raspberry Pi 4 Model B |
| RAM | 2GB / 4GB / 8GB |
| Storage | MicroSD card (OS + container overlay) |
| External storage | QNAP NAS via NFSv4.1 |

### tmpfs Write-Wear Mitigation

Frigate's ring buffer writes continuously to storage. Writing to the SD card would rapidly wear out the flash media. The topology redirects Frigate's buffer to a `tmpfs` mount:

- `docker-compose.yml`: `tmpfs: /tmp/cache:rw,size=512m,uid=1000,gid=1000` mounts a RAM-backed tmpfs at `/tmp/cache` inside the Frigate container, so high-frequency ring buffer writes never touch the SD card.
- `frigate.yml`: `recordings.path: /tmp/cache` directs the continuous ring buffer to the tmpfs mount.
- Retained clips are flushed from the ring buffer to QNAP NFSv4.1 (`/recordings`, `/clips`) for long-term storage.

## QNAP NAS NFSv4.1 Mount Layout

NFS shares are mounted directly into the Frigate container via Docker Compose named volumes (nfs driver), parameterized by `QNAP_NFS_ADDR` in `.env`. No host-side fstab entry is required.

| Mount Point | Purpose | Retention | Backing |
|---|---|---|---|
| `/tmp/cache` | Frigate ring buffer (continuous segments) | volatile (RAM) | tmpfs (512 MB) |
| `/media/frigate/recordings` | Continuous recording segments | 7 days | QNAP NFSv4.1 `/recordings` |
| `/media/frigate/clips` | Event clips (10s fMP4 segments) | 30 days | QNAP NFSv4.1 `/clips` |

### Retention Policy

- Frigate segments older than 7 days are purged from `/recordings` (`recordings.retain.days: 0` ring buffer; long-term retention enforced at QNAP NFS level).
- Event clips older than 30 days are purged from `/clips` (`clips.retain.days: 30`).
- Purge is handled by Frigate's built-in retention configuration (`frigate.yml`).

### Required Environment

Create a `.env` (gitignored) with:

```
QNAP_NFS_ADDR=<qnap-nas-ip>
```

Mount options use `nfsvers=4.1`, `hard`, `intr`, and `_netdev` for resilience across reboots and network interruptions.

## Cloudsetup Cluster (Node 1) — SD-Card Longevity Guardrails

Target compute node: Node 1 (`pi4-256-8gb`, LAN `192.168.86.79`, Tailscale `100.74.159.69`), 8 GB RAM.

### QNAP NFSv4.1 mount

Persistent recordings live on QNAP TS-231P (`NAS135355`, `192.168.86.29`) exported as `/mnt/nas/frigate` and mounted via NFSv4.1. Offloading all long-term recording/clip writes to the NAS keeps continuous write churn off the Pi's microSD card.

Verification (run on Node 1):
- `showmount -e 192.168.86.29` lists the `/mnt/nas/frigate` export.
- `mount | grep /mnt/nas/frigate` confirms the NFSv4.1 mount is active.
- `touch /mnt/nas/frigate/.write-test` confirms the export is writable by the Frigate UID/GID.

### tmpfs ring buffer

Frigate's continuous ring buffer targets a RAM-backed `tmpfs` at `/tmp/cache` (256 MB on Node 1), sized via the container `tmpfs` mount, so high-frequency segment writes never wear the SD card. Retained clips and recordings are flushed from the ring buffer to the QNAP NFS share for long-term storage.

Guardrail confirmation:
- `/tmp/cache` is tmpfs (RAM-backed), not SD-backed storage.
- Frigate `recordings.path` points to `/tmp/cache` (ring buffer, `retain.days: 0`).
- Long-term retention (7-day recordings, 30-day clips) is enforced on the QNAP NFS share, not the SD card.

### Monitoring Kiosk Telemetry Hook

Health-check endpoints exposed on Node 1 for integration with the Homelab Kiosk API (`:3050`):

| Service | Endpoint | Purpose |
|---|---|---|
| Frigate | `http://192.168.86.79:5000/api/version` | Frigate version/health |
| go2rtc | `http://192.168.86.79:1985/api/streams` | Active stream status |

These endpoints are reachable over both the LAN (`192.168.86.79`) and Tailscale (`100.74.159.69`) interfaces. The Kiosk API (`:3050`) can poll them to surface NVR stream health on the homelab dashboard.