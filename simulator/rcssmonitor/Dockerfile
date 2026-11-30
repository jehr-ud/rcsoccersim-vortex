FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV DISPLAY=:0

RUN apt update && apt install -y \
    build-essential \
    cmake \
    qtbase5-dev \
    qttools5-dev \
    qt5-qmake \
    libqt5svg5-dev \
    zlib1g-dev \
    git \
    xvfb \
    x11vnc \
    fluxbox \
    xauth && \
    apt clean

WORKDIR /opt

# Descargar rcssmonitor
RUN git clone https://github.com/rcsoccersim/rcssmonitor.git

WORKDIR /opt/rcssmonitor

# Compilar
RUN mkdir build && cd build && \
    cmake .. && \
    make -j$(nproc) && \
    cp rcssmonitor /usr/local/bin/rcssmonitor

# Script de inicio
RUN printf '%s\n' \
    '#!/bin/bash' \
    'set -e' \
    'Xvfb :0 -screen 0 1024x768x16 &' \
    'sleep 2' \
    'fluxbox &' \
    'x11vnc -forever -shared -nopw -display :0 -rfbport ${VNC_PORT:-5900} &' \
    'exec rcssmonitor --connect --server-host ${RCSS_SERVER_HOST:-127.0.0.1} --server-port ${RCSS_SERVER_PORT:-6000} --auto-reconnect-mode on --auto-reconnect-wait 3 -platform xcb' \
    > /start.sh && chmod +x /start.sh

EXPOSE 5900

CMD ["/start.sh"]

