---
title: "Homelab"
description: "How this site is hosted"
---

This site runs on a small self-managed server. The setup is intentionally simple.

{{< mermaid >}}
flowchart LR
  Dev[Developer] -->|git push| GH[GitHub]
  GH -->|webhook| DK[Dokploy]
  DK -->|docker build| IMG[Hugo build + nginx]
  IMG --> TR[Traefik]
  TR --> CT[Cloudflare Tunnel]
  CT --> CF[Cloudflare]
  CF --> V[Visitor]
{{< /mermaid >}}

## Stack

- **Dokploy** builds and runs the container from the GitHub repository.
- **Traefik** routes incoming requests to the right application.
- **Cloudflare Tunnel** exposes the site without opening inbound ports on the server.
- **Cloudflare** handles DNS, proxying and TLS.
- **Tailscale** is the only way to reach the server and the Dokploy panel for administration.
- **Hugo + Blowfish** generate the static site, served by a non-root **nginx** container (read-only filesystem, no capabilities).
