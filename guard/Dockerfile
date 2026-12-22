FROM debian:bookworm-slim

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        bash \
        jq \
        iproute2 \
        procps \
        coreutils \
        util-linux \
        systemd && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY guard/checks.sh guard/guard.sh /app/guard/

COPY config/guard_watchlist.txt \
     config/guard_integrity_files.txt /app/config/

ENV GUARD_DATA_DIR=/app/data
ENV GUARD_STATE_DIR=/app/state
ENV GUARD_HOST_ROOT=/host
ENV GUARD_JOURNAL_DIRECTORY=/host-journal
ENV GUARD_INTERVAL=5

CMD ["bash", "/app/guard/guard.sh"]
