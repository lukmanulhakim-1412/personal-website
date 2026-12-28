# syntax=docker/dockerfile:1
ARG HUGO_VERSION=0.173.1

FROM golang:1.27-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS build
SHELL ["/bin/ash", "-eo", "pipefail", "-c"]
ARG HUGO_VERSION
ARG TARGETARCH
WORKDIR /tmp
RUN apk add --no-cache git libstdc++ libgcc ca-certificates wget \
 && ARCH=$([ "${TARGETARCH:-amd64}" = "arm64" ] && echo arm64 || echo amd64) \
 && BASE="https://github.com/gohugoio/hugo/releases/download/v${HUGO_VERSION}" \
 && F="hugo_extended_${HUGO_VERSION}_linux-${ARCH}.tar.gz" \
 && wget -qO "${F}" "${BASE}/${F}" \
 && wget -qO checksums.txt "${BASE}/hugo_${HUGO_VERSION}_checksums.txt" \
 && grep " ${F}\$" checksums.txt | sha256sum -c - \
 && tar -xzf "${F}" -C /usr/local/bin hugo \
 && rm -f hugo_* checksums.txt
WORKDIR /src
COPY . .
RUN hugo --gc --minify

FROM nginxinc/nginx-unprivileged:alpine@sha256:b5047b9b76845eac124358373c6852377c52e4b05834a47647e955dd91cb8f1e
USER root
RUN apk upgrade --no-cache
COPY --chown=101:101 nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build --chown=101:101 /src/public /usr/share/nginx/html
USER 101
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s CMD ["wget", "-qO", "/dev/null", "http://127.0.0.1:8080/"]
