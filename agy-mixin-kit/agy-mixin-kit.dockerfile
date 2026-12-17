# syntax=docker/dockerfile:1
FROM docker.io/sbx/shell-docker-image AS build

USER agent
ENV HOME=/home/agent
RUN set -eux; \
    mkdir -p "$HOME/.local/bin"; \
    curl -fsSL https://antigravity.google/cli/install.sh | bash; \
    "$HOME/.local/bin/agy" --version

USER root
RUN set -eux; \
    mkdir -p /out/usr/local/bin /out/etc/profile.d; \
    real="$(readlink -f /home/agent/.local/bin/agy)"; \
    cp -a "$real" /out/usr/local/bin/agy; \
    chmod 0755 /out/usr/local/bin/agy; \
    rm -rf /home/agent/.local/bin/agy /home/agent/.local/share/antigravity* /home/agent/.antigravity*; \
    /out/usr/local/bin/agy --version; \
    printf 'export SSH_CONNECTION="sandbox 0 sandbox 0"\n' > /out/etc/profile.d/agy-env.sh

FROM scratch
COPY --from=build /out /
