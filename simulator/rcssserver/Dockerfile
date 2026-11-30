FROM ubuntu:20.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    build-essential \
    cmake \
    git \
    bison \
    flex \
    zlib1g-dev \
    libboost-all-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt

# Clonar rcssserver
RUN git clone https://github.com/rcsoccersim/rcssserver.git

WORKDIR /opt/rcssserver

# Compilar
RUN mkdir build \
    && cd build \
    && cmake .. \
    && make -j4 \
    && make install

# ---- FIX: agregar /usr/local/lib al buscador de bibliotecas ----
RUN echo "/usr/local/lib" >> /etc/ld.so.conf.d/rcssserver.conf \
    && ldconfig

EXPOSE 6000/udp
EXPOSE 6001/udp

CMD ["rcssserver"]

