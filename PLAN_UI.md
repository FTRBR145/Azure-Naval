# Rencana: UI baru dan fitur harian (Azure Naval)

Dibuat 31 Desember 2026. Acuan tata letak: empat tangkapan layar dari game kapal perang lain di Roblox (pelabuhan, hadiah, dua layar tempur). Yang diambil hanya susunan dan jenis fiturnya. Gaya visual, nama, ikon, dan teks harus orisinal Azure Naval (navy kaca, aksen teal dan merah muda yang sudah ada di `UI.lua`).

## 1. Isi gambar acuan dan padanannya di Azure Naval

| Di gambar | Di Azure Naval sekarang | Rencana |
|---|---|---|
| Bar atas: level, mata uang, pengaturan | Level dan koin ada di menu | Bar atas tetap: level + bar XP, koin, tombol pengaturan |
| Tombol kiri: Research, Season, Missions, Rewards, Store, Invite | Ada upgrade, cat, jejak ombak, regu | Menu kiri: Misi, Hadiah, Musim, Toko, Undang |
| Tab kelas + kartu kapal | Empat kelas di daftar kiri | Kartu kapal dengan siluet, harga, status terkunci |
| Panel kanan: statistik kapal, tab Upgrades / Guns / Skins | Panel statistik + tombol SHIP dan UPGRADES | Tab: Upgrade, Cat, Jejak ombak |
| Tombol BATTLE besar dengan nama peta dan waktu | LET'S SAIL | Tombol besar dengan nama peta dan hitung mundur |
| Hadiah harian 7 hari | Belum ada | Fitur baru |
| Hadiah waktu di laut | Belum ada | Fitur baru |
| Kode promo | Belum ada | Fitur baru |
| Misi | Belum ada | Fitur baru |
| HUD tempur: skor tim, kill feed, minimap, tombol senjata, status kapal | Sudah ada sebagian besar | Ganti tampilan saja; gameplay tidak berubah |
| Titik rebut A/B/C | Tidak ada | Mode baru; ditunda (lihat bagian 5) |

## 2. Fitur baru (urut prioritas)

1. **Hadiah harian.** 7 hari berurutan, koin makin besar, hari ke-7 berisi kosmetik. Memakai tanggal server (UTC), bukan jam pemain. Terlewat satu hari berarti kembali ke hari 1.
2. **Hadiah waktu di laut.** Lima tingkat (4, 11, 21, 34, 54 menit bermain per hari). Dihitung server dari waktu di dalam pertempuran.
3. **Misi.** Tiga misi harian dan tiga mingguan, diambil acak dari kumpulan misi. Contoh: menangkan 2 pertempuran, tenggelamkan 3 kapal, beri 40.000 damage, kena 5 torpedo, pakai AIR WING 3 kali. Progres dihitung server dari `Weapons`/`Match`. Hadiah diambil lewat tombol Klaim.
4. **Kode promo.** Daftar kode di server, sekali pakai per akun, dibatasi laju.
5. **Toko.** Hanya kosmetik (cat, jejak ombak), sesuai keputusan "monetisasi kosmetik saja". Tidak ada "max out this ship" atau paket kapal + uang. Ada rak harian yang berganti.
6. **Musim.** Jalur gratis berdasarkan XP, hadiah kosmetik. Ditunda sampai fitur 1-5 stabil.
7. **Undang teman.** Sudah ada regu; tambahkan tampilan bonus koin untuk regu dan tombol undang di menu.

## 3. Rancangan data

`PlayerData` naik versi (tanpa menghapus data lama):

- `Daily = { Day = 1, LastClaim = "2026-12-31", Streak = 0 }`
- `Sea = { Date = "...", Seconds = 0, Claimed = {} }` (reset tiap hari UTC)
- `Missions = { Day = {...}, Week = {...} }`, tiap misi: `{ Id, Progress, Claimed }`, dengan tanggal reset
- `Codes = { [kode] = true }`
- Semua hadiah lewat satu fungsi server yang mencatat ke `AnalyticsService` (sama seperti hadiah sekarang).
- Klien hanya meminta (`ClaimDaily`, `ClaimSea`, `ClaimMission`, `Redeem`) dan menerima keadaan; server memeriksa semuanya.

## 4. Urutan kerja

| Tahap | Isi | Selesai bila |
|---|---|---|
| 0 | Desain di Figma: pelabuhan, hadiah, misi, toko, HUD tempur, versi HP | Kamu setuju dengan tampilannya |
| 1 | Server: data v2, hadiah harian, waktu di laut, misi, kode, migrasi data lama | Diuji di Studio (ganti tanggal server palsu, klaim dua kali ditolak) |
| 2 | Pelabuhan baru di `Menu.lua`, modal Hadiah, Misi, Toko | Dites di layar PC dan HP landscape |
| 3 | HUD tempur ditata ulang di `Hud.lua` (tampilan saja) | Satu pertempuran penuh tanpa error |
| 4 | Musim dan rak toko harian | Menyusul |
| 5 | Uji HP, cadangan, publish, restart server | Sesuai `RELEASE.md` |

Aku mulai dari tahap 0 karena Figma sudah tersambung. Tahap 2 dan 3 kutulis langsung dalam Luau mengikuti desain itu (Figma tidak bisa diimpor ke Roblox secara otomatis).

## 5. Risiko dan keputusan terbuka

- **Kolaborasi.** `Menu.lua` dan `Hud.lua` akan banyak berubah. Selama tahap 2-3, temanmu sebaiknya tidak mengedit dua file itu.
- **Data pemain.** Perubahan skema menyentuh penyimpanan yang dipakai pemain nyata. Cadangan place dan migrasi yang mundur-aman wajib.
- **Waktu.** Semua hitungan tanggal dan waktu hanya dari server.
- **Mode titik rebut A/B/C.** Menarik, tapi mengubah aturan menang, bot, dan peta. Sebaiknya jadi proyek terpisah setelah UI selesai.
- **Mata uang kedua** (seperti "research" di gambar): tidak dipakai. Upgrade yang ada sudah memakai koin dan tidak menambah mata uang.
- **Aset.** Jangan menyalin logo, nama, atau ikon game acuan.

## 6. Desain di Figma (tahap 0, mulai 31 Desember 2026)

File: https://www.figma.com/design/6vbo6q6XTw0jUeI8qhsXET (Azure Naval - Port UI). Halaman "Port" berisi tiga layar 1920x1080: pelabuhan, modal Hadiah, modal Misi.
Token warna ada di koleksi variabel "AN Tokens" (sama dengan `UI.lua`). Huruf: Oswald untuk judul, Inter sebagai pengganti BuilderSans untuk isi.
Angka hadiah di desain (harian 200-800 + cat langka di hari 7; waktu di laut 150-900) adalah usulan awal dan bisa diubah.
Ikon masih lingkaran dengan singkatan; ikon asli dibuat setelah tata letak disetujui.
