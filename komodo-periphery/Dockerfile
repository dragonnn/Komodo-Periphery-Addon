FROM ghcr.io/moghtech/komodo-periphery:2.4.0

RUN apt-get update \
    && apt-get install -y --no-install-recommends jq \
    && rm -rf /var/lib/apt/lists/*

COPY --chmod=755 rootfs/run.sh /run.sh

# Keep upstream's CA setup, connection health check and komodo.skip label.
CMD ["/run.sh"]
