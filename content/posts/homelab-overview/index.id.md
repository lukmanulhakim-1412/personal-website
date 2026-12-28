---
title: "Cara kerja setup ini: server self-hosted kecil saya"
date: 2026-12-28
description: "Kenapa saya memakai satu server kecil dengan Dokploy, Cloudflare Tunnel, dan Tailscale, bagaimana hardening-nya, dan apa manfaatnya."
tags: ["homelab", "dokploy", "cloudflare", "tailscale", "security"]
---

Saya menjalankan aplikasi sendiri di satu server kecil: 2 vCPU, 8 GB RAM, Ubuntu, dari penyedia VPS biasa. Server ini menampung beberapa proyek kecil dan menjadi tempat berlatih hal yang sama dengan pekerjaan saya, dalam skala yang aman untuk dirusak. Tulisan ini menjelaskan kenapa saya memilih tiap komponen, bagaimana semuanya terhubung, dan bagaimana saya mengamankannya.

## Kenapa setup ini

Saya menginginkan empat hal: biaya rendah, perawatan hampir nol, permukaan serangan kecil, dan alur deploy yang terasa seperti platform terkelola.

| Pilihan | Dibanding | Alasan |
| --- | --- | --- |
| **Dokploy** | PaaS terkelola atau Kubernetes | Cluster Kubernetes penuh terlalu berat untuk RAM 8 GB dan jauh melebihi kebutuhan saya. Dokploy berjalan di Docker Swarm, deploy dari Git, dan punya UI serta API. |
| **Cloudflare Tunnel** | Membuka port 80/443 | Server hanya membuat koneksi keluar. Tidak ada port web masuk yang terbuka, dan alamat asli server tidak terekspos. |
| **Tailscale** | SSH publik dan panel admin publik | Administrasi hanya bisa diakses dari perangkat di jaringan privat saya. |
| **Cloudflare** di depan | TLS diterminasi di server | DNS, cache, TLS, dan proteksi DDoS dasar ditangani di edge. |
| **Container Docker** | Install aplikasi langsung di host | Tiap aplikasi terisolasi, bisa direproduksi, dan mudah diganti. |

## Cara kerjanya

Ada dua jalur terpisah: satu untuk pengunjung, satu untuk saya.

```
Pengunjung (jalur publik)
  Browser -> Cloudflare (DNS, TLS, cache)
          -> Cloudflare Tunnel (koneksi keluar dari server)
          -> Traefik (reverse proxy)
          -> container aplikasi

Saya (jalur admin)
  Perangkat saya -> Tailscale (jaringan privat)
                 -> SSH / panel Dokploy di server
```

**Jalur publik.** Pengunjung masuk ke Cloudflare yang menghentikan TLS. Agen tunnel kecil di server menjaga koneksi keluar ke Cloudflare, sehingga request dikirim balik lewat koneksi itu ke Traefik di server. Traefik membaca aturan routing dari Dokploy dan meneruskan tiap hostname ke container yang tepat. Karena TLS berakhir di Cloudflare, hop internal berupa HTTP biasa, dan saya mematikan HTTPS di Dokploy agar tidak terjadi redirect loop.

**Alur deploy.** Saya push kode ke GitHub. Dokploy mengambil repositori, membangun image dari Dockerfile, menjalankan container baru, dan memindahkan trafik setelah container siap. Rollback berarti deploy ulang commit sebelumnya.

**Jalur admin.** Panel Dokploy dan SSH tidak dipublikasikan ke internet. Saya mengaksesnya lewat Tailscale, jadi penyerang di internet publik tidak punya apa pun untuk dihubungi.

## Bagaimana saya mengamankannya

Saya memikirkannya berlapis, supaya satu kesalahan tidak membuka semuanya.

**Jaringan**
- Firewall penyedia menolak semua inbound kecuali yang dibutuhkan jaringan privat. Ini batas utama, karena Docker memublikasikan port dengan mengubah iptables dan melewati firewall host seperti ufw.
- Trafik publik hanya masuk lewat tunnel yang bersifat outbound-only.
- Akses admin hanya ada di jaringan privat.

**Host**
- SSH hanya memakai key. Login password dan login root dimatikan, hanya satu user yang diizinkan, dan percobaan gagal dibatasi.
- User harian tidak punya sudo. Apa pun yang butuh root adalah langkah sengaja yang saya jalankan sendiri.
- Pembaruan keamanan terpasang otomatis.
- Secret disimpan di file yang hanya bisa dibaca pemiliknya, di luar repositori Git, dan tidak pernah ditempel ke chat, tiket, atau log.

**Container dan image**
- Container berjalan sebagai user non-root, dan image dipin dengan digest agar rebuild tidak diam-diam menarik base yang berbeda.
- Tool build yang diunduh diverifikasi dengan checksum resmi.
- Tiap aplikasi punya batas memori dan CPU, sehingga satu container bermasalah tidak menghabiskan sumber daya yang lain.
- Port aplikasi tidak dipublikasikan di interface publik. Trafik ke container hanya lewat Traefik.
- CI memindai image dan Dockerfile untuk kerentanan dan praktik buruk sebelum saya mempercayainya.

## Manfaatnya

- **Biaya rendah.** Satu VPS kecil dan tier gratis Cloudflare serta Tailscale.
- **Perawatan rendah.** Update berjalan otomatis, dan deploy cukup dengan Git push.
- **Permukaan serangan kecil.** Tidak ada port web masuk yang terbuka, tidak ada antarmuka admin publik, container non-root.
- **Tempat latihan yang realistis.** Komponennya (reverse proxy, tunnel, jaringan privat, scan image, batas resource) adalah ide yang sama dengan pekerjaan produksi saya, hanya lebih kecil.

## Trade-off yang saya terima

- **Satu node berarti tanpa high availability.** Jika server mati, semua aplikasi ikut mati. Untuk proyek pribadi ini bisa diterima.
- **Cloudflare adalah dependensi.** Jika tunnel atau Cloudflare bermasalah, akses publik berhenti, meski aplikasi tetap berjalan.
- **Docker Swarm kurang populer dibanding Kubernetes.** Lebih sederhana dan cukup untuk skala ini, tapi ekosistemnya lebih kecil.

## Intinya

Idenya sederhana: buat permukaan publik sekecil mungkin, taruh bidang manajemen di jaringan privat, dan jadikan setiap aplikasi container kecil yang terkunci. Kombinasi Dokploy, Cloudflare Tunnel, dan Tailscale membawa saya sebagian besar jalan itu di satu server murah.
