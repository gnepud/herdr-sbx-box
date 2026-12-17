# syntax=docker/dockerfile:1
FROM docker.io/sbx/shell-docker-image AS build

USER root
RUN set -eux; \
    mkdir -p /opt/pi /out/opt /out/usr/local/bin /out/etc/profile.d; \
    npm install --prefix /opt/pi --no-fund --no-audit bun; \
    npm install --prefix /opt/pi --no-fund --no-audit --ignore-scripts @earendil-works/pi-coding-agent; \
    /opt/pi/node_modules/.bin/bun --version; \
    /opt/pi/node_modules/.bin/pi --version; \
    cp -a /opt/pi /out/opt/pi; \
    ln -s /opt/pi/node_modules/.bin/bun /out/usr/local/bin/bun; \
    ln -s /opt/pi/node_modules/.bin/pi /out/usr/local/bin/pi; \
    printf 'export PI_SANDBOX=docker-sbx\n' > /out/etc/profile.d/pi-env.sh

FROM scratch
COPY --from=build /out /
