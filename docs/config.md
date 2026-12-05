# Configuration Templates

This directory contains sanitized configuration examples for the
nest-cam-local-nvr stack. Replace placeholder values with your own
configuration before deploying.

## Files

- [`../docker-compose.yml`](../docker-compose.yml) — Full service orchestration (go2rtc, Frigate, Mosquitto, Home Assistant)
- [`../frigate.yml`](../frigate.yml) — Frigate NVR camera & detector configuration
- [`../go2rtc.yaml`](../go2rtc.yaml) — Google SDM to WebRTC bridge configuration

## Security Notes

- All secrets (SDM access tokens, API keys, MQTT passwords) are intentionally omitted from these templates.
- Do not commit real credentials to version control. Use environment variables or a `.env` file instead.