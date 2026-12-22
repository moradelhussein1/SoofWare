FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        bash \
        coreutils \
        gawk \
        jq && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY brain/ /app/brain/
COPY config/thresholds.json /app/config/thresholds.json

RUN chmod +x /app/brain/*.sh && \
    mkdir -p /app/data && \
    chown 1000:1000 /app/data

ENV SOOFWARE_DATA_DIR=/app/data
ENV BRAIN_REFRESH_INTERVAL=30
ENV BRAIN_STALE_SECONDS=15
ENV BRAIN_COLLECTION_INTERVAL=5

USER 1000:1000

ENTRYPOINT ["bash", "/app/brain/run.sh"]
