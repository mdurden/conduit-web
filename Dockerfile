# syntax=docker/dockerfile:1.7
#
# Conduit web frontend: static React build served by unprivileged nginx.
#
# react-scripts 1.x uses webpack 3, which needs the legacy OpenSSL provider
# on Node 17+. The toolchain only runs in the build stage; the runtime image
# contains nginx and static files only.

FROM node:22-bookworm-slim AS build
WORKDIR /src
ENV NODE_OPTIONS=--openssl-legacy-provider CI=true
COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --no-audit --no-fund
COPY public ./public
COPY src ./src
ARG GIT_SHA=unknown
RUN npm run build \
 && printf '{"version":"%s"}\n' "${GIT_SHA}" > build/version.json

FROM nginxinc/nginx-unprivileged:1.30-alpine AS runtime
# The upstream image is rebuilt less often than Alpine publishes fixes. Pull in
# patched packages (nginx, musl, zlib, busybox, libxml2, ...) at build time so
# the Trivy gate only fails on vulnerabilities that have no fix yet.
USER root
RUN apk upgrade --no-cache
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/build /usr/share/nginx/html
ARG GIT_SHA=unknown
LABEL org.opencontainers.image.revision=${GIT_SHA} \
      org.opencontainers.image.source="https://github.com/mdurden/conduit-web"
# uid 101 is the nginx user in nginx-unprivileged.
USER 101
EXPOSE 8080
