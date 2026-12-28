---
title: "How this site is built and deployed"
date: 2026-12-28
description: "Hugo, PaperMod, Docker and Dokploy behind a Cloudflare Tunnel."
tags: ["hugo", "dokploy", "cloudflare", "homelab"]
---

This site is a static Hugo site using the PaperMod theme as a Hugo module.

## Build

A multi-stage Dockerfile builds the site with a pinned Hugo version, then copies `public/` into the non-root `nginx-unprivileged` image, so the container has no build tools and no runtime dependencies.

## Deploy

Every push to `main` triggers Dokploy to rebuild the image and replace the running container. Traefik routes the domain to it, and a Cloudflare Tunnel carries public traffic to Traefik. TLS terminates at Cloudflare, so the Dokploy domain has HTTPS turned off to avoid a redirect loop.

## Why this setup

- No inbound ports are open on the server.
- A static site has a small attack surface and almost no maintenance.
- Adding a post means adding one Markdown file and pushing it.
