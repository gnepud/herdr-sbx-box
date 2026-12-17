# syntax=docker/dockerfile:1
FROM docker.io/sbx/shell-docker-image AS build

USER agent
ENV HOME=/home/agent
RUN set -eux; \
    mkdir -p "$HOME/.local/bin"; \
    curl -fsSL https://claude.ai/install.sh | bash; \
    "$HOME/.local/bin/claude" --version

USER root
RUN set -eux; \
    mkdir -p /out/usr/local/bin /out/etc/profile.d; \
    cp -L /home/agent/.local/bin/claude /out/usr/local/bin/claude; \
    chmod 0755 /out/usr/local/bin/claude; \
    rm -rf /home/agent/.local/bin/claude /home/agent/.local/share/claude; \
    /out/usr/local/bin/claude --version; \
    printf 'export IS_SANDBOX=1\nexport CLAUDE_ENV_FILE=/etc/sandbox-persistent.sh\n' > /out/etc/profile.d/claude-env.sh

FROM scratch
COPY --from=build /out /
