# moorhen-docker

A Dockerfile and GitHub Actions workflow that build [Moorhen](https://github.com/moorhen-coot/Moorhen)
(the web-based [Coot](https://www2.mrc-lmb.cam.ac.uk/personal/pemsley/coot/) molecular graphics
program) and publish a ready-to-run image to the GitHub Container Registry.

> Moorhen is upstream's work; this repo just packages it. Issues and PRs about the
> application itself belong on [moorhen-coot/Moorhen](https://github.com/moorhen-coot/Moorhen).

## Run it

```sh
docker run --rm -p 8080:80 ghcr.io/sidxz/moorhen:latest
# open http://localhost:8080
```

The container is a small nginx serving the static Moorhen bundle. All
computation happens in your browser (WebAssembly); there is no backend
and no telemetry.

## What's in here

| File | Purpose |
|---|---|
| `Dockerfile` | Three-stage build: emsdk → node/webpack → nginx. |
| `nginx.conf` | Adds the `Cross-Origin-Opener-Policy` and `Cross-Origin-Embedder-Policy` headers required by Moorhen's threaded WASM, plus gzip/caching. |
| `.github/workflows/build.yml` | Builds on push to `main` / tags / manual dispatch and pushes to `ghcr.io/<owner>/moorhen`. |

## Building locally

```sh
docker build -t moorhen:dev .

# pin a specific `moorhen` npm version
docker build --build-arg MOORHEN_VERSION=0.22.7 -t moorhen:0.22.7 .

# pin a specific moorhen-dist git ref
docker build --build-arg MOORHEN_DIST_REF=main -t moorhen:dev .
```

The build is fast (~2 minutes) because the published [`moorhen` npm
package](https://www.npmjs.com/package/moorhen) already ships the
prebuilt WebAssembly modules. We use upstream's
[`moorhen-dist`](https://github.com/moorhen-coot/moorhen-dist) recipe
as a thin React/CRA wrapper that consumes the library and emits a
deployable static bundle.

## Deploying behind a reverse proxy

Cross-origin isolation must be preserved end-to-end. If you front this
container with another proxy (Traefik, Caddy, Cloudflare, ...), make
sure that proxy does **not** strip or override:

- `Cross-Origin-Opener-Policy: same-origin`
- `Cross-Origin-Embedder-Policy: require-corp`

Without these headers, modern browsers refuse to grant Moorhen access
to `SharedArrayBuffer` and the app fails to start.

## License

The Dockerfile, nginx config, and CI in this repository are released
under the MIT license. Moorhen itself is LGPL-3.0; see the upstream
repository for details.
