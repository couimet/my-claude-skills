# Image for scripts/coverage-docker.sh: the CI coverage job's toolchain.
#
# The base is the CI runner's release. The kcov commit and digest are the ones
# .github/workflows/ci.yml pins, so a local report comes from the same binary
# the CI job builds. The two files must change together.
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential cmake pkg-config binutils-dev \
      libssl-dev libcurl4-openssl-dev libelf-dev libdw-dev libiberty-dev zlib1g-dev \
      ca-certificates curl git jq python3 xz-utils \
    && rm -rf /var/lib/apt/lists/*

ARG KCOV_COMMIT=a39874f938ce13f7a65f253120d1ec946b349ffe
ARG KCOV_SHA256=dac01569171979477b500924be264d2a1bc649dae6010536228cbb319344d516

RUN curl -fsSL -o /tmp/kcov.tar.gz \
      "https://github.com/SimonKagstrom/kcov/archive/${KCOV_COMMIT}.tar.gz" \
    && echo "${KCOV_SHA256}  /tmp/kcov.tar.gz" | sha256sum -c - \
    && mkdir -p /tmp/kcov-src \
    && tar -xzf /tmp/kcov.tar.gz -C /tmp/kcov-src --strip-components=1 \
    && cmake -S /tmp/kcov-src -B /tmp/kcov-build -DCMAKE_BUILD_TYPE=Release \
    && cmake --build /tmp/kcov-build -j2 \
    && cmake --install /tmp/kcov-build \
    && rm -rf /tmp/kcov-src /tmp/kcov-build /tmp/kcov.tar.gz

# bats matches the version the CI workflow installs, and it lives under
# /usr/local as it does there. shell-coverage.bats proves a missing bats is
# reported by hiding /usr/local from PATH, so a bats in /usr/bin would stay
# visible and defeat the test.
RUN git clone --depth 1 --branch v1.14.0 \
      https://github.com/bats-core/bats-core /tmp/bats-core \
    && /tmp/bats-core/install.sh /usr/local \
    && rm -rf /tmp/bats-core

# The skills-CLI tests run `npx skills@1.5.23`, which needs Node 22.20 or
# later. Ubuntu 24.04 ships Node 18, so install the pinned release instead and
# verify the digest against nodejs.org's signed sums.
ARG NODE_VERSION=v22.20.0
ARG TARGETARCH
RUN set -eu; \
    case "${TARGETARCH:-amd64}" in \
      amd64) node_arch=x64 ;; \
      arm64) node_arch=arm64 ;; \
      *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    tarball="node-${NODE_VERSION}-linux-${node_arch}.tar.xz"; \
    cd /tmp; \
    curl -fsSLo "${tarball}" "https://nodejs.org/dist/${NODE_VERSION}/${tarball}"; \
    curl -fsSL "https://nodejs.org/dist/${NODE_VERSION}/SHASUMS256.txt" \
      | grep " ${tarball}\$" | sha256sum -c -; \
    tar -xJf "${tarball}" -C /usr/local --strip-components=1; \
    rm -f "${tarball}"

WORKDIR /work
