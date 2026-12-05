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

- Frigate `frigate.yml`: `recordings.path: /tmp/frigate-cache` (or mapped `tmpfs`)
- `/tmp` on Raspberry Pi is backed by RAM (`tmpfs`), so high-frequency ring buffer writes do not touch the SD card
- Retained clips are periodically flushed from `tmpfs` to QNAP NFSv4.1 (`/recordings`, `/clips`) for long-term storage

## QNAP NAS NFSv4.1 Mount Layout

| Mount Point | Purpose | Retention |
|---|---|---|
| `/recordings` | Continuous recording segments | 7 days |
| `/clips` | Event clips (10s fMP4 segments) | 30 days |

### Retention Policy

- Frigate segments older than 7 days are purged from `/recordings`
- Event clips older than 30 days are purged from `/clips`
- Purge is handled by Frigate's built-in retention configuration (`frigate.yml`)