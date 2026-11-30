#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

export RCSS_SERVER_HOST="${RCSS_SERVER_HOST:-localhost}"
export RCSS_SERVER_PORT="${RCSS_SERVER_PORT:-6000}"
export VNC_PORT="${VNC_PORT:-5900}"

if ! command -v docker >/dev/null 2>&1; then
    echo "Error: docker no está instalado."
    exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
    echo "Error: docker compose no está disponible."
    exit 1
fi

if ! docker info >/dev/null 2>&1; then
    echo "Error: Docker no está corriendo. Inicia Docker Desktop e inténtalo de nuevo."
    exit 1
fi

cleanup() {
    echo ""
    echo "Deteniendo el simulador..."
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

echo "Iniciando RoboCup Soccer Simulator (servidor + monitor)..."

if [[ "${REBUILD_IMAGES:-0}" == "1" ]]; then
    docker compose build --no-cache
fi

docker compose up -d --build rcssserver rcssmonitor

echo "Esperando a que rcssserver esté listo..."
for _ in $(seq 1 60); do
    server_id="$(docker compose ps -q rcssserver)"
    if [[ -n "$server_id" ]] && [[ "$(docker inspect -f '{{.State.Running}}' "$server_id")" != "true" ]]; then
        echo "Error: rcssserver se detuvo al iniciar."
        echo "Revisa los logs con: docker compose logs rcssserver"
        exit 1
    fi
    if server_ready; then
        break
    fi
    sleep 1
done

if ! server_ready; then
    echo "Error: rcssserver no respondió en ${RCSS_SERVER_HOST}:${RCSS_SERVER_PORT}/udp."
    echo "Revisa los logs con: docker compose logs rcssserver"
    exit 1
fi

echo "Monitor disponible en vnc://localhost:${VNC_PORT}"
echo "Iniciando 11 jugadores..."
echo "Presiona Ctrl+C para detener todo."
echo ""

docker compose up --abort-on-container-exit --exit-code-from players players
