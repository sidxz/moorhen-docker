# syntax=docker/dockerfile:1.7
#
# Moorhen (https://github.com/moorhen-coot/Moorhen) packaged as an nginx-served
# static site.
#
# Build approach: use upstream's `moorhen-dist` example app
# (https://github.com/moorhen-coot/moorhen-dist), which is the canonical
# "deploy Moorhen as a static site" recipe. It is a minimal React app that
# consumes the published `moorhen` NPM package -- the package already ships
# the prebuilt WebAssembly modules, so no Emscripten compile is needed here.
#
# Build args:
#   MOORHEN_DIST_REF -- git ref of moorhen-dist to build (branch/tag/sha).
#                       Default: main
#   MOORHEN_VERSION  -- optional override for the `moorhen` NPM version.
#                       Leave blank to use whatever moorhen-dist pins.
#                       Examples: 0.22.7  |  ^0.22.0  |  latest
#
# Example:
#   docker build -t moorhen:dev .
#   docker build --build-arg MOORHEN_VERSION=0.22.7 -t moorhen:0.22.7 .

ARG NODE_IMAGE=node:20-bookworm-slim
ARG NGINX_IMAGE=nginx:1.27-alpine

##############################################################
# Stage 1: build the static site via moorhen-dist
##############################################################
FROM ${NODE_IMAGE} AS build

RUN apt-get update && apt-get install -y --no-install-recommends \
        git ca-certificates \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app

ARG MOORHEN_DIST_REF=main
RUN git clone --depth 1 --branch "${MOORHEN_DIST_REF}" \
        https://github.com/moorhen-coot/moorhen-dist.git .

ARG MOORHEN_VERSION=""
RUN if [ -n "${MOORHEN_VERSION}" ]; then \
        echo "Overriding moorhen to version ${MOORHEN_VERSION}"; \
        npm install --no-audit --no-fund "moorhen@${MOORHEN_VERSION}"; \
    fi

# moorhen-dist uses Create React App + react-scripts under the hood. The
# "build" script copies WASM/data assets out of node_modules/moorhen/public/
# into ./public/, then runs `react-scripts build` which emits ./build/.
ENV CI=true
ENV NODE_OPTIONS=--max-old-space-size=4096
ENV GENERATE_SOURCEMAP=false
RUN npm install --no-audit --no-fund
RUN npm run build

##############################################################
# Stage 2: nginx serving the static bundle
##############################################################
FROM ${NGINX_IMAGE}

LABEL org.opencontainers.image.title="Moorhen"
LABEL org.opencontainers.image.description="Moorhen (web-based Coot) served as a static site with COOP/COEP enabled."
LABEL org.opencontainers.image.source="https://github.com/sidxz/moorhen-docker"
LABEL org.opencontainers.image.url="https://moorhen.org"
LABEL org.opencontainers.image.licenses="LGPL-3.0-or-later"

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/ /usr/share/nginx/html/

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD wget -qO- http://127.0.0.1/ >/dev/null 2>&1 || exit 1
