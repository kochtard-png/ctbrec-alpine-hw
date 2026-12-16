ARG CTBREC_VERSION=26.12.8
FROM jafea7/ctbrec-alpine:${CTBREC_VERSION}

RUN apk update && apk add --no-cache intel-media-driver libva-utils

# Preserve the upstream health check and add a configurable CPU watchdog.
RUN mv /app/healthcheck.sh /app/healthcheck-upstream.sh
COPY watchdog/healthcheck.sh /app/healthcheck.sh
COPY watchdog/cpu-watchdog.awk /app/cpu-watchdog.awk
RUN chmod 755 /app/healthcheck.sh && chmod 644 /app/cpu-watchdog.awk

ENV CPU_WATCHDOG_ENABLED=true \
    CPU_WATCHDOG_THRESHOLD=66 \
    CPU_WATCHDOG_DURATION=300

LABEL org.opencontainers.image.source="https://github.com/kochtard-png/ctbrec-alpine-hw" \
      org.opencontainers.image.description="CTBRec Alpine with Intel VA-API hardware encoding packages"
