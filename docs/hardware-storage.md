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