FROM docker.io/library/debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install --yes --no-install-recommends \
        ansible \
        bash \
        ca-certificates \
        curl \
        git \
        nodejs \
        openssh-client \
        python3 \
        sudo \
    && rm -rf /var/lib/apt/lists/*
