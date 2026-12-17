# syntax=docker/dockerfile:1
FROM docker.io/sbx/shell-docker-image AS build

USER root
RUN set -eux; \
    mkdir -p /opt/codex /out/opt /out/usr/local/bin /out/etc/profile.d; \
    npm install --prefix /opt/codex --no-fund --no-audit @openai/codex; \
    /opt/codex/node_modules/.bin/codex --version; \
    cp -a /opt/codex /out/opt/codex; \
    ln -s /opt/codex/node_modules/.bin/codex /out/usr/local/bin/codex; \
    cat > /out/etc/profile.d/codex-env.sh <<'EOT'
export BROWSER=xdg-open
export CODEX_HOME=/home/agent/.codex
export GIT_TERMINAL_PROMPT=0
EOT

FROM scratch
COPY --from=build /out /
