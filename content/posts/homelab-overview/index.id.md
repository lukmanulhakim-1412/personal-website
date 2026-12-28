---
title: "Gambaran homelab"
date: 2026-12-28
description: "Bagaimana server kecil yang saya kelola sendiri disusun."
tags: ["homelab", "dokploy", "cloudflare", "tailscale"]
---

Situs ini berjalan di server kecil yang saya kelola sendiri. Setup-nya sengaja dibuat sederhana.

```
git push -> GitHub -> Dokploy -> docker build (Hugo + nginx)
                                     |
Pengunjung -> Cloudflare -> Cloudflare Tunnel -> Traefik -> container
```

## Stack

- **Dokploy** membangun dan menjalankan container dari repositori GitHub.
- **Traefik** mengarahkan request ke aplikasi yang tepat.
- **Cloudflare Tunnel** mengekspos situs tanpa membuka port masuk di server.
- **Cloudflare** menangani DNS, proxy, dan TLS.
- **Tailscale** menjadi satu-satunya jalur akses administrasi ke server dan panel Dokploy.
- **Hugo + PaperMod** menghasilkan situs statis, disajikan oleh container **nginx** non-root.
