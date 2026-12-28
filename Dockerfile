# syntax=docker/dockerfile:1
ARG HUGO_VERSION=0.173.1

FROM golang:1.27-alpine AS build
ARG HUGO_VERSION
ARG TARGETARCH
RUN apk add --no-cache git libstdc++ libgcc ca-certificates wget \
 && ARCH=$([ "${TARGETARCH:-amd64}" = "arm64" ] && echo arm64 || echo amd64) \
 && wget -qO /tmp/hugo.tgz "https://github.com/gohugoio/hugo/releases/download/v${HUGO_VERSION}/hugo_extended_${HUGO_VERSION}_linux-${ARCH}.tar.gz" \
 && tar -xzf /tmp/hugo.tgz -C /usr/local/bin hugo && rm /tmp/hugo.tgz
WORKDIR /src
COPY . .
RUN hugo --gc --minify

FROM nginx:alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/public /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO /dev/null http://127.0.0.1/ || exit 1
