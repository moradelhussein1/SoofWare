FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        bash \
        coreutils \
        gawk \
        jq \
        procps \
        iproute2 \
        util-linux && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY collector/collector.sh \
     collector/metrics.sh \
     collector/processes.sh \
     collector/alerts.sh \
     /app/collector/

COPY config/thresholds.json /app/config/thresholds.json

RUN mkdir -p /app/data

ENV SOOFWARE_DATA_DIR=/app/data
ENV SOOFWARE_COLLECTION_INTERVAL=5

USER 1000:1000

ENTRYPOINT ["bash", "/app/collector/collector.sh"]
