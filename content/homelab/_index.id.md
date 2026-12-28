---
title: "Homelab"
description: "Bagaimana situs ini di-hosting"
---

Situs ini berjalan di server kecil yang saya kelola sendiri. Setup-nya sengaja dibuat sederhana.

{{< mermaid >}}
flowchart LR
  Dev[Developer] -->|git push| GH[GitHub]
  GH -->|webhook| DK[Dokploy]
  DK -->|docker build| IMG[Hugo build + nginx]
  IMG --> TR[Traefik]
  TR --> CT[Cloudflare Tunnel]
  CT --> CF[Cloudflare]
  CF --> V[Pengunjung]
{{< /mermaid >}}

## Stack

- **Dokploy** membangun dan menjalankan container dari repositori GitHub.
- **Traefik** mengarahkan request ke aplikasi yang tepat.
- **Cloudflare Tunnel** mengekspos situs tanpa membuka port masuk di server.
- **Cloudflare** menangani DNS, proxy, dan TLS.
- **Tailscale** menjadi satu-satunya jalur akses administrasi ke server dan panel Dokploy.
- **Hugo + Blowfish** menghasilkan situs statis, disajikan oleh container **nginx** non-root (filesystem read-only, tanpa capability).
