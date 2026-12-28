---
title: "Homelab overview"
date: 2026-12-28
description: "How my small self-managed server is set up."
tags: ["homelab", "dokploy", "cloudflare", "tailscale"]
---

This site runs on a small self-managed server. The setup is intentionally simple.

```
git push -> GitHub -> Dokploy -> docker build (Hugo + nginx)
                                     |
Visitor -> Cloudflare -> Cloudflare Tunnel -> Traefik -> container
```

## Stack

- **Dokploy** builds and runs the container from the GitHub repository.
- **Traefik** routes incoming requests to the right application.
- **Cloudflare Tunnel** exposes the site without opening inbound ports on the server.
- **Cloudflare** handles DNS, proxying and TLS.
- **Tailscale** is the only way to reach the server and the Dokploy panel for administration.
- **Hugo + PaperMod** generate the static site, served by a non-root **nginx** container.
