---
title: "Bagaimana situs ini dibangun dan di-deploy"
date: 2026-12-28
description: "Hugo, PaperMod, Docker, dan Dokploy di belakang Cloudflare Tunnel."
tags: ["hugo", "dokploy", "cloudflare", "homelab"]
---

Situs ini adalah situs statis Hugo dengan tema PaperMod sebagai Hugo module.

## Build

Dockerfile multi-stage membangun situs dengan versi Hugo yang dipin, lalu menyalin `public/` ke image `nginx-unprivileged` non-root, jadi container tidak membawa build tool dan tanpa dependensi runtime.

## Deploy

Setiap push ke `main` memicu Dokploy membangun ulang image dan mengganti container yang berjalan. Traefik mengarahkan domain ke container, dan Cloudflare Tunnel membawa trafik publik ke Traefik. TLS berakhir di Cloudflare, jadi HTTPS di domain Dokploy dimatikan agar tidak terjadi redirect loop.

## Kenapa begini

- Tidak ada port masuk yang terbuka di server.
- Situs statis punya permukaan serangan kecil dan hampir tanpa perawatan.
- Menambah post cukup dengan satu file Markdown lalu push.
