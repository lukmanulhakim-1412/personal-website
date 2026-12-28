---
title: "Cara kerja setup ini: server self-hosted kecil saya"
date: 2026-12-28
description: "Kenapa saya memakai satu server kecil dengan Dokploy, Cloudflare Tunnel, dan Tailscale, bagaimana hardening-nya, dan bagaimana server ini juga menjalankan AI agent saya 24/7."
tags: ["homelab", "dokploy", "cloudflare", "tailscale", "security", "ai-agents"]
---

Saya menjalankan aplikasi sendiri di satu server kecil: 2 vCPU, 8 GB RAM, Ubuntu, dari penyedia VPS biasa. Server ini menampung beberapa proyek kecil, menjalankan AI coding agent saya sepanjang waktu, dan menjadi tempat berlatih hal yang sama dengan pekerjaan saya, dalam skala yang aman untuk dirusak. Tulisan ini menjelaskan kenapa saya memilih tiap komponen, bagaimana semuanya terhubung, dan bagaimana saya mengamankannya.

## Kenapa setup ini

Saya menginginkan empat hal: biaya rendah, perawatan hampir nol, permukaan serangan kecil, dan alur deploy yang terasa seperti platform terkelola.

| Pilihan | Dibanding | Alasan |
| --- | --- | --- |
| **Dokploy** | PaaS terkelola atau Kubernetes | Cluster Kubernetes penuh terlalu berat untuk RAM 8 GB dan jauh melebihi kebutuhan saya. Dokploy berjalan di Docker Swarm, deploy dari Git, dan punya UI serta API. |
| **Cloudflare Tunnel** | Membuka port 80/443 | Server hanya membuat koneksi keluar. Tidak ada port web masuk yang terbuka, dan alamat asli server tidak terekspos. |
| **Tailscale** | SSH publik dan panel admin publik | Administrasi hanya bisa diakses dari perangkat di jaringan privat saya. |
| **Cloudflare** di depan | TLS diterminasi di server | DNS, cache, TLS, dan proteksi DDoS dasar ditangani di edge. |
| **Container Docker** | Install aplikasi langsung di host | Tiap aplikasi terisolasi, bisa direproduksi, dan mudah diganti. |
| **Herdr + Kiro CLI** | Sesi di laptop atau shell SSH biasa | Terminal agent tetap hidup di server, jadi tugas panjang bertahan saat koneksi putus dan saya bisa attach dari perangkat mana pun. |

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

## Menjalankan AI agent 24/7

Tugas kedua server ini adalah menampung AI coding agent saya, supaya tetap bekerja saat laptop saya tertutup. Dua tool yang bekerja: **Herdr** menjaga terminal tetap hidup, dan **Kiro CLI** adalah agent yang berjalan di dalamnya.

**Masalahnya.** Sesi agent hidup di sebuah terminal. Kalau terminal itu milik koneksi SSH, sesi mati saat koneksi putus, laptop tidur, atau saya logout. Tugas panjang seperti deploy, migrasi, atau refactor tidak boleh bergantung pada koneksi saya.

**Cara kerjanya**
- Herdr menjalankan server kecil di mesin ini sebagai service systemd tingkat user. Terminal yang dibuatnya dimiliki server itu, bukan sesi SSH saya.
- User lingering diaktifkan, jadi service user tetap berjalan tanpa ada yang login, dan kembali menyala setelah reboot.
- Saya terhubung lewat Tailscale dari perangkat mana pun, melihat daftar terminal yang hidup, attach ke salah satunya, dan detach dengan kombinasi tombol. Program di dalamnya tidak sadar.
- Kiro CLI berjalan di dalam terminal itu. Saya bisa memulai tugas, detach, lalu kembali nanti untuk membaca hasilnya atau menjawab pertanyaannya. Percakapan bisa dilanjutkan, jadi agent yang dijalankan ulang meneruskan dengan riwayatnya.
- Herdr juga bisa mengendalikan terminal dari luar: mengirim teks, menekan tombol, menunggu sampai program berhenti bekerja, dan membaca layarnya. Dengan begitu satu agent bisa memulai dan mengawasi agent lain, atau script bisa memeriksa tugas yang panjang.

**Bagaimana agent mengenal server.** Sebuah file steering menjelaskan mesinnya: OS dan resource, cara mengaksesnya, tool yang terpasang, cara aplikasi dipublikasikan, dan aturan yang harus diikuti. Agent juga punya koneksi MCP ke Dokploy, sehingga bisa membuat project, men-deploy aplikasi, dan membaca log build lewat API, bukan lewat klik di UI.

**Pagar pengaman.** Agent yang menyala terus butuh batasan lebih banyak daripada manusia:
- Ia bekerja sebagai user biasa tanpa sudo. Apa pun yang butuh root dikembalikan ke saya sebagai perintah untuk dijalankan.
- Aturannya melarang membuka port publik, melarang meminta secret di chat, dan mewajibkan bertanya sebelum menghapus project, aplikasi, database, atau volume.
- Kredensial disimpan di file yang hanya bisa dibaca pemiliknya. Agent memakainya, tapi tidak pernah muncul di chat, kode, atau log.
- Ia hanya bisa dijangkau lewat jaringan privat, seperti semua hal lain di server ini.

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
- **Agent yang terus bekerja.** Tugas panjang berlanjut saat saya offline, dan bisa saya ambil alih dari perangkat mana pun.
- **Tempat latihan yang realistis.** Komponennya (reverse proxy, tunnel, jaringan privat, scan image, batas resource) adalah ide yang sama dengan pekerjaan produksi saya, hanya lebih kecil.

## Trade-off yang saya terima

- **Satu node berarti tanpa high availability.** Jika server mati, semua aplikasi ikut mati. Untuk proyek pribadi ini bisa diterima.
- **Cloudflare adalah dependensi.** Jika tunnel atau Cloudflare bermasalah, akses publik berhenti, meski aplikasi tetap berjalan.
- **Docker Swarm kurang populer dibanding Kubernetes.** Lebih sederhana dan cukup untuk skala ini, tapi ekosistemnya lebih kecil.
- **Agent yang selalu menyala adalah operator yang kuat.** Saya memperlakukannya sebagai asisten tepercaya dengan aturan jelas, bukan user root tanpa pengawasan, dan saya meninjau apa yang dikerjakannya.

## Intinya

Idenya sederhana: buat permukaan publik sekecil mungkin, taruh bidang manajemen di jaringan privat, dan jadikan setiap aplikasi container kecil yang terkunci. Kombinasi Dokploy, Cloudflare Tunnel, dan Tailscale membawa saya sebagian besar jalan itu di satu server murah, dan Herdr dengan Kiro CLI mengubah mesin yang sama menjadi ruang kerja yang selalu menyala untuk agent saya.
