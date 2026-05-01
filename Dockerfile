FROM debian:bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        file \
        libjbig-dev \
        curl \
        pkg-config \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /work
COPY . /work
RUN sh -n scripts/install-m1132.sh \
    && sh -n scripts/setup-cups-m1132.sh \
    && make clean all test
