# syntax=docker/dockerfile:1
FROM docker.io/sbx/shell-docker-image

USER agent
ENV HOME=/home/agent
ENV SHELL=/bin/bash

# Install herdr and herdr-core (hc) into ~/.local/bin at build time
RUN set -eux; \
    mkdir -p "$HOME/.local/bin"; \
    curl -fsSL https://herdr.dev/install.sh | sh; \
    "$HOME/.local/bin/herdr" --version; \
    curl -fsSL https://releases.herdr.dev/core/install.sh | sh; \
    "$HOME/.local/bin/hc" --version

USER root
# Ensure /etc/sandbox-persistent.sh sources mixin /etc/profile.d/*-env.sh drop-ins
# for non-interactive shells (via BASH_ENV) as well as interactive ones.
RUN set -eux; \
    touch /etc/sandbox-persistent.sh; \
    if ! grep -q '/etc/profile.d/\*-env.sh' /etc/sandbox-persistent.sh; then \
      printf '\nfor _f in /etc/profile.d/*-env.sh; do [ -r "$_f" ] && . "$_f"; done; unset _f\n' >> /etc/sandbox-persistent.sh; \
    fi

USER agent
LABEL com.docker.sandboxes.flavor="herdr"
ENTRYPOINT ["herdr"]
