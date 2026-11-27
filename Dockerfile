ARG CTBREC_VERSION=26.11.14
FROM jafea7/ctbrec-alpine:${CTBREC_VERSION}

RUN apk update && apk add --no-cache intel-media-driver libva-utils

LABEL org.opencontainers.image.source="https://github.com/kochtard-png/ctbrec-alpine-hw" \
      org.opencontainers.image.description="CTBRec Alpine with Intel VA-API hardware encoding packages"
