#!/bin/sh
# keepalive.sh — automated 240s keep-alive pings for the go2rtc WebRTC stream.
#
# The Nest cam WebRTC session (via Google SDM API) carries a 300s TTL.
# This sidecar pings the go2rtc stream API every 240s so the WebRTC session
# stays alive and never hits the TTL expiry, keeping the RTSP loopback
# (rtsp://127.0.0.1:8554/nest_cam) continuously available to Frigate.
#
# Env overrides:
#   GO2RTC_URL        go2rtc API base URL        (default: http://go2rtc:1985)
#   STREAM            go2rtc stream name         (default: nest_cam)
#   KEEPALIVE_INTERVAL ping interval in seconds  (default: 240)

set -u

GO2RTC_URL="${GO2RTC_URL:-http://go2rtc:1985}"
STREAM="${STREAM:-nest_cam}"
INTERVAL="${KEEPALIVE_INTERVAL:-240}"

echo "keepalive: starting keep-alive for stream '$STREAM' every ${INTERVAL}s -> $GO2RTC_URL"

while true; do
  if wget -qO- "$GO2RTC_URL/api/streams/$STREAM" >/dev/null 2>&1; then
    echo "keepalive: ping ok for $STREAM"
  else
    echo "keepalive: ping failed for $STREAM (stream may be down)"
  fi
  sleep "$INTERVAL"
done
