# Robot Soccer -- Multi-Agent Python Simulation + RoboCup Simulator

## Descripción

Este proyecto simula **11 jugadores de fútbol robot**, cada uno como un proceso
Python independiente:

- **1 arquero**
- **4 defensas**
- **6 atacantes**

`manager.py` lanza y vigila todos los procesos. Cada jugador ejecuta su
comportamiento definido en la carpeta `players/`.

`run_all.sh` además levanta el entorno completo de **RoboCup Soccer Simulator**
usando los Dockerfiles de `simulator/`:

- `rcssserver`: servidor de simulación (UDP 6000/6001).
- `rcssmonitor`: monitor con Xvfb + x11vnc para ver el partido.
- `players`: contenedor Python que ejecuta `manager.py`.

Los contenedores `rcssmonitor` y `players` comparten el namespace de red de
`rcssserver`. Esto es necesario porque el servidor responde a cada cliente
desde un **puerto UDP dinámico** distinto del 6000; al compartir red no hay
problemas de NAT con Docker Desktop en macOS.

## Estructura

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

## Requisitos

- Docker + Docker Compose v2 (`docker compose version`).
- Docker Desktop corriendo.
- Python 3 en el host (usado por el chequeo de readiness de `run_all.sh`;
  los jugadores corren dentro de la imagen `python:3.11-slim`).

La primera ejecución compila `rcssserver` y `rcssmonitor` desde sus fuentes,
por lo que puede tardar varios minutos. Las ejecuciones siguientes usan la
caché de Docker.

## Ejecución

```bash
chmod +x run_all.sh
./run_all.sh
```

El script:

1. Construye (si hace falta) y arranca servidor y monitor.
2. Espera a que el servidor responda en UDP 6000.
3. Ejecuta los 11 jugadores con `python3 manager.py`.
4. Con `Ctrl+C` detiene y elimina todos los contenedores.

Para ver el partido, abre en tu máquina:

```
vnc://localhost:5900
```

(Screen Sharing en macOS o cualquier cliente VNC. x11vnc se inicia sin
contraseña.)

También puedes levantar todo manualmente:

```bash
docker compose up -d --build rcssserver rcssmonitor
docker compose up --abort-on-container-exit --exit-code-from players players
docker compose down
```

### Variables de entorno

| Variable | Default | Descripción |
|---|---|---|
| `VNC_PORT` | `5900` | Puerto VNC publicado en el host. |
| `RCSS_SERVER_HOST` | `localhost` | Host del servidor (jugadores y monitor). |
| `RCSS_SERVER_PORT` | `6000` | Puerto UDP del servidor. |
| `REBUILD_IMAGES` | `0` | Poner `1` para reconstruir las imágenes sin caché. |

Ejemplo:

```bash
REBUILD_IMAGES=1 VNC_PORT=5901 ./run_all.sh
```

## Logs

Cada jugador imprime mensajes como:

```
[DEFENDER-2] -> (dash 60) (puerto=34122)
[ATTACKER-5] -> (kick 80 0) (puerto=34125)
[GOALKEEPER-1] <- INIT OK
```

Logs de los contenedores:

```bash
docker compose logs -f rcssserver
docker compose logs -f rcssmonitor
```

## Customización

Edita `manager.py` para cambiar la cantidad de jugadores por rol:

```python
ROLES = {
    "goalkeeper": 1,
    "defender": 4,
    "attacker": 6
}
```

`BasePlayer` detecta automáticamente el puerto asignado por el servidor a
partir del primer mensaje recibido, por lo que los comandos `(dash)`,
`(turn)`, `(kick)` y `(move)` se envían siempre al puerto correcto.
