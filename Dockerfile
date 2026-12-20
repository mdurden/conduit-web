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

# Plain Alpine with Alpine's own nginx package rather than the nginx.org image:
# Alpine publishes nginx security fixes in its repository as soon as they are
# released, and every rebuild picks them up. The nginx.org image lagged behind
# fixable CVEs that failed the Trivy gate.
FROM alpine:3.24 AS runtime
RUN apk upgrade --no-cache \
 && apk add --no-cache nginx \
 && rm -f /etc/nginx/http.d/*.conf
COPY nginx-main.conf /etc/nginx/nginx.conf
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/build /usr/share/nginx/html
ARG GIT_SHA=unknown
LABEL org.opencontainers.image.revision=${GIT_SHA} \
      org.opencontainers.image.source="https://github.com/mdurden/conduit-web"
# A numeric, non-root uid that matches the pod securityContext (runAsUser 101).
# nginx needs no home directory or passwd entry: it only reads static files
# and writes under /tmp.
USER 101:101
EXPOSE 8080
# SIGQUIT lets nginx finish in-flight requests before exiting.
STOPSIGNAL SIGQUIT
# -e sends startup errors to stderr before nginx.conf is read (the compiled-in
# log path is not writable).
CMD ["nginx", "-e", "/dev/stderr", "-g", "daemon off;"]
