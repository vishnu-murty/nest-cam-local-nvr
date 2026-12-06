#!/bin/bash
# deploy-node1.sh — preflight checks & deployment for Node 1 (192.168.86.79).
#
# Preflight (aborts on failure):
#   1. .env exists and required vars are set.
#   2. /dev/video11 device present.
#   3. QNAP NFS server reachable (showmount or NFS/rpcbind port probe).
#   4. No host port conflicts (1985, 8554, 8555, 5000, 1883, 8123).
#
# On success: runs `docker compose -f docker-compose.yml -f docker-compose.cluster.yml up -d`
#             and prints service status.
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ENV_FILE="$REPO_DIR/.env"

COMPOSE=(docker compose -f docker-compose.yml -f docker-compose.cluster.yml)

# Required env vars (see .env.example)
REQUIRED_VARS=(
  QNAP_NFS_ADDR
  NEST_CLIENT_ID
  NEST_CLIENT_SECRET
  NEST_REFRESH_TOKEN
  NEST_PROJECT_ID
  TZ
)

# Host ports bound by the stack (from docker-compose.yml)
PORTS=(1985 8554 8555 5000 1883 8123)
VIDEO_DEVICE="/dev/video11"

fail() { echo "deploy-node1: ERROR: $*" >&2; exit 1; }
info() { echo "deploy-node1: $*"; }

cd "$REPO_DIR"

# 1. .env exists and required vars are set.
if [[ ! -f "$ENV_FILE" ]]; then
  fail ".env not found at $ENV_FILE (copy .env.example and fill in your values)"
fi

# shellcheck disable=SC1090
set -a
# shellcheck disable=SC1091
. "$ENV_FILE"
set +a

missing=()
for var in "${REQUIRED_VARS[@]}"; do
  if [[ -z "${!var:-}" ]]; then
    missing+=("$var")
  fi
done
if [[ ${#missing[@]} -gt 0 ]]; then
  fail "missing required env vars in .env: ${missing[*]}"
fi
info ".env OK — required vars set: ${REQUIRED_VARS[*]}"

# 2. /dev/video11 present.
if [[ ! -c "$VIDEO_DEVICE" ]]; then
  fail "video device $VIDEO_DEVICE not found (Frigate requires /dev/video11)"
fi
info "$VIDEO_DEVICE present"

# 3. QNAP NFS reachability.
NFS_ADDR="${QNAP_NFS_ADDR:-}"
if [[ -z "$NFS_ADDR" ]]; then
  fail "QNAP_NFS_ADDR is empty in .env"
fi
if command -v showmount >/dev/null 2>&1 && showmount -e "$NFS_ADDR" >/dev/null 2>&1; then
  info "QNAP NFS $NFS_ADDR reachable (showmount OK)"
elif (echo > /dev/tcp/"$NFS_ADDR"/2049) >/dev/null 2>&1; then
  info "QNAP NFS $NFS_ADDR reachable (NFS port 2049 open)"
else
  fail "QNAP NFS $NFS_ADDR not reachable (run: showmount -e $NFS_ADDR)"
fi

# 4. Port conflict checks.
conflicts=()
for port in "${PORTS[@]}"; do
  if (echo > /dev/tcp/127.0.0.1/"$port") >/dev/null 2>&1; then
    conflicts+=("$port")
  fi
done
if [[ ${#conflicts[@]} -gt 0 ]]; then
  fail "port conflicts detected: ${conflicts[*]} (free these ports before deploying)"
fi
info "no port conflicts on ${PORTS[*]}"

# Deploy.
info "starting stack with docker compose..."
"${COMPOSE[@]}" up -d
info "stack started. service status:"
"${COMPOSE[@]}" ps
