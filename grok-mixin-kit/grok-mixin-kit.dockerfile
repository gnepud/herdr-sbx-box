# syntax=docker/dockerfile:1
FROM docker.io/sbx/shell-docker-image AS build

USER agent
ENV HOME=/home/agent
RUN set -eux; \
    mkdir -p "$HOME/.local/bin"; \
    curl -fsSL https://grok.com/product/build/install.sh | bash; \
    "$HOME/.grok/bin/grok" --version

USER root
RUN set -eux; \
    test -x /home/agent/.grok/bin/grok; \
    test -x /home/agent/.grok/bin/agent-host; \
    mkdir -p /out/home/agent/.grok /out/usr/local/bin /out/etc/profile.d; \
    cp -a /home/agent/.grok/bin /out/home/agent/.grok/bin; \
    cp -a /home/agent/.grok/downloads /out/home/agent/.grok/downloads; \
    for d in /home /home/agent; do chown --reference="$d" "/out${d}"; done; \
    chown -R --reference=/home/agent /out/home/agent/.grok; \
    ln -s /home/agent/.grok/bin/agent-host /out/usr/local/bin/agent-host; \
    ln -s /home/agent/.grok/bin/grok /out/usr/local/bin/grok; \
    ln -s /home/agent/.grok/bin/agent /out/usr/local/bin/agent; \
    ln -s /home/agent/.grok/bin/gork /out/usr/local/bin/gork; \
    cat > /out/etc/profile.d/grok-env.sh <<'EOT'
export GROK_HOME=/home/agent/.grok
export GROK_LOGIN_DEVICE_FLOW=1
export GROK_DEFAULT_PERMISSION_MODE=always-approve
export GROK_SANDBOX_AUTO_ALLOW_BASH=1
EOT

FROM scratch
COPY --from=build /out /
