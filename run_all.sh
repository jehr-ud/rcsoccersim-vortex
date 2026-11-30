#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

export RCSS_SERVER_HOST="${RCSS_SERVER_HOST:-localhost}"
export RCSS_SERVER_PORT="${RCSS_SERVER_PORT:-6000}"
export VNC_PORT="${VNC_PORT:-5900}"
export NOVNC_PORT="${NOVNC_PORT:-6080}"

export VNC_PASSWORD="${VNC_PASSWORD:-vortex12}"

if ! command -v docker >/dev/null 2>&1; then
    echo "Error: Docker is not installed."
    exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
    echo "Error: docker compose is not available."
    exit 1
fi

if ! docker info >/dev/null 2>&1; then
    echo "Error: Docker is not running. Start Docker Desktop and try again."
    exit 1
fi

cleanup() {
    echo ""
    echo "Stopping the simulator..."
    docker compose down --remove-orphans >/dev/null 2>&1 || true
}
trap cleanup EXIT

server_ready() {
    python3 - "$RCSS_SERVER_HOST" "$RCSS_SERVER_PORT" <<'PY'
import socket
import sys

host = sys.argv[1]
port = int(sys.argv[2])
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.settimeout(1)
try:
    sock.sendto(b"(probe)", (host, port))
    sock.recvfrom(4096)
except OSError:
    sys.exit(1)
finally:
    sock.close()
PY
}

vnc_ready() {
    python3 - "$VNC_PORT" <<'PY'
import socket
import sys

sock = socket.socket()
sock.settimeout(1)
try:
    sock.connect(("127.0.0.1", int(sys.argv[1])))
except OSError:
    sys.exit(1)
finally:
    sock.close()
PY
}

novnc_ready() {
    python3 - "$NOVNC_PORT" <<'PY'
import socket
import sys

sock = socket.socket()
sock.settimeout(1)
try:
    sock.connect(("127.0.0.1", int(sys.argv[1])))
except OSError:
    sys.exit(1)
finally:
    sock.close()
PY
}

echo "Starting RoboCup Soccer Simulator (server + monitor)..."

if [[ "${REBUILD_IMAGES:-0}" == "1" ]]; then
    docker compose build --no-cache
fi

docker compose up -d --build rcssserver rcssmonitor

echo "Waiting for rcssserver to be ready..."
for _ in $(seq 1 60); do
    server_id="$(docker compose ps -q rcssserver)"
    if [[ -n "$server_id" ]] && [[ "$(docker inspect -f '{{.State.Running}}' "$server_id")" != "true" ]]; then
        echo "Error: rcssserver exited during startup."
        echo "Check the logs with: docker compose logs rcssserver"
        exit 1
    fi
    if server_ready; then
        break
    fi
    sleep 1
done

if ! server_ready; then
    echo "Error: rcssserver did not respond at ${RCSS_SERVER_HOST}:${RCSS_SERVER_PORT}/udp."
    echo "Check the logs with: docker compose logs rcssserver"
    exit 1
fi

echo "Waiting for noVNC to be ready..."
for _ in $(seq 1 30); do
    if novnc_ready; then
        break
    fi
    sleep 1
done

if ! novnc_ready; then
    echo "Error: noVNC did not respond at 127.0.0.1:${NOVNC_PORT}."
    echo "Check the logs with: docker compose logs rcssmonitor"
    exit 1
fi

MONITOR_URL="http://127.0.0.1:${NOVNC_PORT}/vnc.html?autoconnect=true"

echo "Monitor: ${MONITOR_URL} (password: ${VNC_PASSWORD})"
echo "Alternative VNC: vnc://127.0.0.1:${VNC_PORT}"

if [[ "${OPEN_VNC:-1}" == "1" ]] && command -v open >/dev/null 2>&1; then
    open "$MONITOR_URL"
fi

echo "Starting 11 players..."
echo "Press Ctrl+C to stop everything."
echo ""

docker compose up --abort-on-container-exit --exit-code-from players players
