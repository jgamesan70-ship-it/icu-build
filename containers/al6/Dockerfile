FROM gcc:12-bookworm

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        make \
    && rm -rf /var/lib/apt/lists/*
