# syntax=docker/dockerfile:1.7
# Commit image for opensim-core: base + pinned Simbody (static, uninstrumented) + mayhem/build.sh.
FROM ghcr.io/savantenvs/base:20261023

ARG COMMIT
ARG REPO_URL
ARG SOURCE_DATE_EPOCH
ARG SANITIZER_FLAGS
ARG COVERAGE_FLAGS=
ARG MAYHEM_JOBS=

# cmake, catch2 (upstream configure requires it; its unit tests are the oracle), BLAS/LAPACK (Simbody's math backend; static Simbody links them through its CMake config).
USER root
RUN [ -n "$SOURCE_DATE_EPOCH" ] && repro-sources-list.sh || true ; \
    apt-get update && apt-get install -yq --no-install-recommends \
        cmake make liblapack-dev libblas-dev catch2 ca-certificates curl \
 && rm -rf /var/lib/apt/lists/*

# Simbody at the commit upstream's dependencies/CMakeLists.txt pins (bc49cfde5f26), built once as
# static libraries under /opt/toolchains/deps (SPEC §6.2 item 19). Upstream's superbuild would
# git-clone it at build time; build.sh points OpenSim's SIMBODY_HOME here instead, so it runs offline.
ARG SIMBODY_COMMIT=bc49cfde5f26a4f9a88bec83341d0db6ba769837
ARG SIMBODY_SHA256=5cf6558ace404a9aefdff355ff0dd12e5884750eb0ba59e3dd3c4a377ddda01c
RUN d=/opt/toolchains/deps/simbody-${SIMBODY_COMMIT} && mkdir -p "$d/src" /tmp/dep-build \
 && curl -fsSL -o /tmp/dep.tgz https://github.com/simbody/simbody/archive/${SIMBODY_COMMIT}.tar.gz \
 && echo "${SIMBODY_SHA256}  /tmp/dep.tgz" | sha256sum -c - \
 && tar -xzf /tmp/dep.tgz --strip-components=1 -C "$d/src" \
 && cmake -S "$d/src" -B /tmp/dep-build -DCMAKE_INSTALL_PREFIX="$d" -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_C_FLAGS_RELEASE="-O2 -g -gdwarf-3 -DNDEBUG" -DCMAKE_CXX_FLAGS_RELEASE="-O2 -g -gdwarf-3 -DNDEBUG" \
      -DSIMBODY_BUILD_SHARED_LIBS=OFF -DBUILD_VISUALIZER=OFF -DBUILD_EXAMPLES=OFF -DBUILD_TESTING=OFF \
 && cmake --build /tmp/dep-build -j"$(nproc)" && cmake --install /tmp/dep-build \
 && rm -rf /tmp/dep-build /tmp/dep.tgz && chmod -R a+rX "$d" && ln -s "$d" /opt/toolchains/deps/simbody
USER mayhem

USER mayhem
WORKDIR /mayhem
COPY --chown=2000:2000 . /mayhem

RUN if [ -x /opt/mayhem/ccache/prefill ]; then /opt/mayhem/ccache/prefill bash mayhem/build.sh; \
    else bash mayhem/build.sh; fi

RUN if [ -f mayhem/test.sh ]; then bash mayhem/test.sh; else echo "no mayhem/test.sh — repo ships no functional tests"; fi

LABEL org.opencontainers.image.source="${REPO_URL}" \
      org.opencontainers.image.revision="${COMMIT}" \
      rlenv.tier="commit" \
      rlenv.source_date_epoch="${SOURCE_DATE_EPOCH}" \
      rlenv.user="mayhem"

USER mayhem
WORKDIR /mayhem
