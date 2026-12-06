#!/bin/bash
# smoke-test.sh — post-deployment smoke test for the nest-cam-local-nvr stack.
#
# Checks (aborts non-zero on first failure):
#   1. `docker compose config -q` validates the compose file.
#   2. All 5 containers are running: go2rtc, nest-keepalive, frigate,
#      mosquitto, homeassistant.
#   3. go2rtc API (http://localhost:1985/api/streams) responds.
#   4. frigate API (http://localhost:5000/api/version) responds.
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

CONTAINERS=(go2rtc nest-keepalive frigate mosquitto homeassistant)

fail() { echo "smoke-test: ERROR: $*" >&2; exit 1; }
ok()   { echo "smoke-test: OK: $*"; }

cd "$REPO_DIR"

# 1. Validate compose file.
if ! docker compose config -q >/dev/null 2>&1; then
  fail "docker compose config -q failed (compose file invalid)"
fi
ok "docker compose config -q passed"

# 2. Verify all 5 containers are running.
for c in "${CONTAINERS[@]}"; do
  running="$(docker inspect --format='{{.State.Running}}' "$c" 2>/dev/null || echo "")"
  if [[ "$running" != "true" ]]; then
    fail "container '$c' is not running (state: ${running:-not found})"
  fi
  ok "container '$c' is running"
done

# 3. go2rtc API.
if ! curl -fsS http://localhost:1985/api/streams >/dev/null 2>&1; then
  fail "go2rtc API http://localhost:1985/api/streams not reachable"
fi
ok "go2rtc API http://localhost:1985/api/streams reachable"

# 4. frigate API.
if ! curl -fsS http://localhost:5000/api/version >/dev/null 2>&1; then
  fail "frigate API http://localhost:5000/api/version not reachable"
fi
ok "frigate API http://localhost:5000/api/version reachable"

echo "smoke-test: all checks passed"
