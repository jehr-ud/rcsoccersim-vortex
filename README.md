# Robot Soccer -- Multi-Agent Python Simulation + RoboCup Simulator

## Description

This project simulates **11 robot soccer players**, each running as an
independent Python process:

- **1 goalkeeper**
- **4 defenders**
- **6 attackers**

`manager.py` launches and monitors all processes. Each player runs the behavior
defined in the `players/` directory.

`run_all.sh` also starts the full **RoboCup Soccer Simulator** environment using
the Dockerfiles in `simulator/`:

- `rcssserver`: simulation server (UDP 6000/6001).
- `rcssmonitor`: monitor with Xvfb + x11vnc + noVNC to watch the match.
- `players`: Python container that runs `manager.py`.

The `rcssmonitor` and `players` containers share the network namespace of
`rcssserver`. This is required because the server replies to each client from a
**dynamic UDP port** different from 6000; sharing the network avoids NAT issues
with Docker Desktop on macOS.

## Structure

```
.
├── docker-compose.yml
├── run_all.sh
├── manager.py
├── requirements.txt
├── players/
│   ├── base_player.py
│   ├── defender.py
│   ├── attacker.py
│   └── goalkeeper.py
└── simulator/
    ├── rcssserver/Dockerfile
    └── rcssmonitor/Dockerfile
```

## Requirements

- Docker + Docker Compose v2 (`docker compose version`).
- Docker Desktop running.
- Python 3 on the host (used by the `run_all.sh` readiness check;
  the players run inside the `python:3.11-slim` image).

The first run builds `rcssserver` and `rcssmonitor` from source, so it may take
several minutes. Later runs use the Docker cache.

## Running

```bash
chmod +x run_all.sh
./run_all.sh
```

The script:

1. Builds (if needed) and starts the server and monitor.
2. Waits for the server to respond on UDP 6000 and for noVNC to be listening.
3. Prints the VNC password and opens the monitor in the browser with `open`
   (macOS).
4. Starts the 11 players with `python3 manager.py`.
5. Stops and removes all containers on `Ctrl+C`.

To watch the match, open the URL printed by the script:

```
http://127.0.0.1:6080/vnc.html?autoconnect=true
```

Use `vortex12` for the password (fixed by default; override with `VNC_PASSWORD`,
maximum 8 characters). macOS Screen Sharing does not work reliably with this
VNC server, so noVNC is included and accessed from the browser.
`vnc://127.0.0.1:5900` is also available for external VNC clients. Ports are
published on loopback only.

You can also start everything manually:

```bash
docker compose up -d --build rcssserver rcssmonitor
docker compose up --abort-on-container-exit --exit-code-from players players
docker compose down
```

### Environment variables

| Variable | Default | Description |
|---|---|---|
| `VNC_PORT` | `5900` | VNC port published on `127.0.0.1`. |
| `NOVNC_PORT` | `6080` | noVNC HTTP port published on `127.0.0.1`. |
| `VNC_PASSWORD` | `vortex12` | Fixed VNC password (maximum 8 characters). |
| `OPEN_VNC` | `1` | Set to `0` to skip opening the browser automatically. |
| `RCSS_SERVER_HOST` | `localhost` | Server host (players and monitor). |
| `RCSS_SERVER_PORT` | `6000` | Server UDP port. |
| `REBUILD_IMAGES` | `0` | Set to `1` to rebuild images without cache. |

Example:

```bash
REBUILD_IMAGES=1 VNC_PORT=5901 ./run_all.sh
```

## Logs

Each player prints messages like:

```
[DEFENDER-2] -> (dash 60) (port=34122)
[ATTACKER-5] -> (kick 80 0) (port=34125)
[GOALKEEPER-1] <- INIT OK
```

Container logs:

```bash
docker compose logs -f rcssserver
docker compose logs -f rcssmonitor
```

## Customization

Edit `manager.py` to change the number of players per role:

```python
ROLES = {
    "goalkeeper": 1,
    "defender": 4,
    "attacker": 6
}
```

`BasePlayer` automatically detects the port assigned by the server from the
first received message, so `(dash)`, `(turn)`, `(kick)`, and `(move)` commands
are always sent to the correct port.
