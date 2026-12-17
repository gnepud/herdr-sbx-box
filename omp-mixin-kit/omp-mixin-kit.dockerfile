# syntax=docker/dockerfile:1
FROM docker.io/sbx/shell-docker-image AS build

USER agent
ENV HOME=/home/agent
RUN set -eux; \
    mkdir -p "$HOME/.local/bin"; \
    curl -fsSL https://omp.sh/install | sh; \
    "$HOME/.local/bin/omp" --version

USER root
RUN set -eux; \
    mkdir -p /out/usr/local/bin /out/etc/profile.d; \
    cp -L /home/agent/.local/bin/omp /out/usr/local/bin/omp; \
    chmod 0755 /out/usr/local/bin/omp; \
    rm -rf /home/agent/.local/bin/omp; \
    /out/usr/local/bin/omp --version; \
    printf 'export OMP_HOME=/home/agent/.omp\n' > /out/etc/profile.d/omp-env.sh

FROM scratch
COPY --from=build /out /
