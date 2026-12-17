# syntax=docker/dockerfile:1
FROM docker.io/sbx/shell-docker-image AS build

USER agent
ENV HOME=/home/agent
RUN set -eux; \
    curl -fsSL https://opencode.ai/v2/install | bash; \
    "$HOME/.opencode/bin/opencode" --version

USER root
RUN set -eux; \
    mkdir -p /out/usr/local/bin /out/etc/profile.d; \
    cp -L /home/agent/.opencode/bin/opencode /out/usr/local/bin/opencode; \
    chmod 0755 /out/usr/local/bin/opencode; \
    rm -rf /home/agent/.opencode; \
    /out/usr/local/bin/opencode --version; \
    printf 'export OPENCODE_CONFIG_DIR=/home/agent/.config/opencode\n' > /out/etc/profile.d/opencode-env.sh

FROM scratch
COPY --from=build /out /
