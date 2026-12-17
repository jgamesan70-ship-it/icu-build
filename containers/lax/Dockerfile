FROM intel/oneapi:2026.2.0-devel-ubuntu22.04

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY entrypoint.sh /usr/local/bin/oneapi-entrypoint
RUN chmod +x /usr/local/bin/oneapi-entrypoint

ENTRYPOINT ["/usr/local/bin/oneapi-entrypoint"]
