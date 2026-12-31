# Rencana Azure Naval

Panduan kerja untuk AI atau developer yang melanjutkan proyek ini. Kondisi teknis terkini ada di `HANDOFF.md`; file ini menjelaskan tujuan, urutan, dan kapan sebuah fase dianggap selesai.

Terakhir diperbarui: 27 Desember 2026, setelah multiplayer dengan regu.

## 1. Tujuan

Pertempuran laut di Roblox dengan gameplay yang sebagian besar terinspirasi *Modern Warships*. Bedanya, pemain adalah shipgirl R15 yang meluncur di atas air dengan perlengkapan kapal perang.

**Inti permainan:** pilih kapal → masuk pertandingan → cari posisi → tembak, kunci, dan menghindar → menang atau tenggelam → dapat hadiah → tingkatkan kapal.

### Sudah pasti

- Gerakan arcade, bebas meluncur ke segala arah.
- Crosshair di tengah; karakter bergeser di layar sesuai arah strafe.
- Avatar R15 dengan perlengkapan kapal dan HUD angkatan laut.
- Server menentukan gerakan, tembakan, dan damage.
- Aset harus orisinal. Jangan meniru karakter, logo, kapal, atau UI dari *Azur Lane* maupun *Modern Warships*.

### Diputuskan pemilik pada 27 Desember 2026

| Hal | Keputusan |
|---|---|
| Mode | PvP tim 4 lawan 4, slot kosong diisi bot |
| Respawn | Tidak ada selama ronde; yang tenggelam menonton teman |
| Aset | Boleh memakai kredit ForgeGUI dan mengunggah ke akun Roblox yang tersambung |
| Monetisasi | Hanya kosmetik |

Pilihan yang diambil saat membangun, boleh diubah: ronde 5 menit; menang bila semua lawan tenggelam atau sisa HP tim terbanyak; tembakan ke teman mati; karakter memakai avatar pemain sendiri.

## 2. Status

| Fase | Isi | Status |
|---|---|---|
| 1 | Gerakan, kamera, HUD, laut | Selesai |
| 2 | Meriam, damage, tabrakan pulau, efek | Selesai |
| 2.5 | Multiplayer, prediksi gerakan, tabrakan kapal, suara | Selesai; suara belum didengarkan orang |
| 3 | Kunci target, misil, pertahanan udara, radar | Selesai |
| 4 | Tim, bot, ronde, menonton, hasil | Selesai |
| 5 | Torpedo, helikopter, empat kelas | Selesai |
| 6 | Hadiah, upgrade, pelabuhan, penyimpanan | Selesai; penyimpanan belum dites di server sungguhan |
| 7 | Model, tiga peta, kontrol HP, performa | Selesai di simulator; HP asli belum dites |
| 7.1 | Masukan pertama pemilik: bidikan otomatis dan teropong, musuh muncul lewat radar, label kapal, sambungan meriam, animasi | Selesai di Studio; menunggu dicoba pemilik |
| 7.2 | Masukan kedua: indikator ancaman kawan dan lawan, torpedo pengejar, tampilan UI baru | Selesai; versi inilah yang publik |
| 7.3 | Main bersama: regu dan undangan, sinyal armada, papan skor, menonton, kembali ke kapal, autopilot, pembagian tim yang adil | Selesai di Studio; belum dipasang ke game yang publik |
| 8 | Rilis | **Publik sejak 27 Desember 2026**; uji di server dan HP sungguhan menunggu pemilik, lihat `RELEASE.md` |

Tempat latihan (Phase 4 nomor 7) diganti tutorial lima langkah, dan bot dibuat lebih mudah di tiga pertempuran pertama. Rincian fase di bagian 4 adalah rencana awal; kondisi sebenarnya ada di `HANDOFF.md`.

## 3. Aturan kerja

### Setiap mulai sesi

1. Baca `HANDOFF.md`, file ini, dan `default.project.json`.
2. Panggil `list_roblox_studios`; pastikan yang terbuka `D:\games\Place1.rbxl`.
3. Bandingkan script di Studio dengan `src` sebelum mengubah apa pun. Kalau berbeda, cari tahu versi mana yang terbaru dulu.
4. Panggil `get_best_practices` untuk area yang akan disentuh, dan muat skill Roblox yang cocok.

### Saat mengubah kode

- `src` adalah sumber utama. Ubah file lokal, lalu salin ke place dengan `tools/sync_place.py` dan cocokkan hash-nya.
- Cadangkan `src` dan `Place1.rbxl` sebelum perubahan besar. Proyek ini belum memakai git; sarankan ke pemilik.
- Client hanya mengirim niat (arah, titik bidik, id target). Server memeriksa tipe, rentang, dan jeda setiap permintaan.
- Semua angka keseimbangan disimpan di `ShipConfig.lua`, bukan tersebar di kode.
- Semua damage lewat `Weapons.lua` dan data kapal di `Ships.lua`. Jangan membuat jalur damage kedua.
- Jangan mengubah `Motor6D` C0/C1 pada avatar R15.
- Jangan mengubah rasa kamera, crosshair, atau geseran strafe tanpa permintaan.

### Saat mengetes

- Setiap fitur dites lewat playtest dengan input sungguhan, bukan hanya memanggil fungsi.
- Studio tidak boleh diminimize; viewport akan kosong.
- `screen_capture` tidak merekam BillboardGui. Untuk papan nama dan angka damage, tangkap jendela Studio dengan `PrintWindow`.
- Mouse MCP bekerja dengan selisih posisi. Dorong pitch ke batas bawah dulu, lalu hitung geserannya (0,0045 radian per piksel).
- Periksa console sebelum menghentikan Play. Hentikan Play sebelum menyimpan.

### Selesai berarti

Kriteria fase terpenuhi, console bersih, script Studio sama dengan `src`, place tersimpan, dan `HANDOFF.md`, `README.md`, serta tabel status di atas diperbarui. Tulis juga apa yang belum dites.

### Wajib minta izin pemilik

- Aset ForgeGUI di luar daftar bagian 5, atau membeli kredit.
- Mempublikasikan place, atau mengubah pengaturan experience.
- Mengubah keputusan di bagian "Sudah pasti".

## 4. Rincian fase

### Phase 2.5: Fondasi multiplayer dan suara

Dikerjakan sebelum senjata baru, karena semua senjata bergantung pada bagian ini.

1. **Tes dua pemain (selesai).** `StudioTestService:ExecuteMultiplayerTestAsync` mendukung sampai 8 client dan bisa dipanggil dari `execute_luau` di mode Edit.
2. **Ukur respons gerakan.** Gerakan sekarang menunggu server tanpa prediksi di client, jadi kemungkinan terasa terlambat di internet. Tes dengan `rbx-network-simulator` pada latensi 50, 100, dan 200 ms.
3. **Putuskan solusinya dari hasil ukur.**
   - Pilihan utama: Server Authority (`BindToSimulation`), yang memberi prediksi dan koreksi bawaan. Pemilik harus mengaktifkan `AuthorityMode` sendiri di Properties. Muat skill `rbx-server-authority` dulu.
   - Cadangan: prediksi sendiri di client untuk kapal lokal, dengan koreksi halus dari server.
   - Ini perubahan terbesar di rencana ini. Lakukan sekarang, sebelum kodenya bertambah.
4. **Tabrakan antar kapal (selesai)**, termasuk kapal latihan.
5. **Suara pertama**, lihat bagian 5. Pakai `AudioPlayer`, `Wire`, dan `AudioEmitter`, bukan `Sound`.

**Selesai bila:** dua pemain melihat posisi, tembakan, damage, dan tenggelam yang sama; gerakan tetap nyaman pada 100 ms; kapal tidak saling menembus; pemain yang keluar tidak meninggalkan error.

### Phase 3: Kunci target, misil, pertahanan udara

1. **Sistem senjata umum.** Pisahkan meriam dari `init.server.lua` menjadi daftar senjata dengan reload dan amunisi masing-masing. Tombol 1–5 memilih slot; klik kiri menembakkan slot aktif.
2. **Kunci target.** Tahan target di dekat crosshair sekitar 1,5 detik. Butuh jarak pandang; pulau memutus kuncian. Server memeriksa jarak, sudut, dan halangan.
3. **Misil.** Mengejar target dengan batas belok, sehingga bisa dihindari atau dibenturkan ke pulau. Punya HP supaya bisa ditembak jatuh.
4. **Peringatan.** Target melihat tanda dikunci, lalu arah datangnya misil.
5. **Pertahanan udara.** Otomatis menembak misil dalam jangkauan, dengan amunisi dan jeda sehingga bisa ditembus serangan serentak.
6. **Radar.** Tampilkan musuh dan misil yang terdeteksi. Pulau di radar digambar sesuai ukurannya.

**Selesai bila:** misil bisa mengenai, dihindari, terhalang pulau, dan dicegat; kuncian palsu dari client ditolak; target selalu mendapat peringatan.

### Phase 4: Pertandingan

1. **Alur ronde di server:** menunggu → hitung mundur → bertempur → hasil → ulang. Mulai setelah `Player.Presence` bernilai Connected.
2. **Tim:** pembagian seimbang, warna kawan dan lawan di papan nama dan radar, titik muncul terpisah, tanpa tembakan ke teman.
3. **Bot:** memakai jalur gerakan dan senjata yang sama dengan pemain. Perilaku: cari target, jaga jarak, berlindung saat HP rendah, bidikan sengaja tidak sempurna. Tiga tingkat kesulitan.
4. **HUD:** timer dari server, jumlah kapal tersisa, daftar tenggelam, peringatan sisa 60 detik.
5. **Menonton teman** setelah tenggelam.
6. **Layar hasil:** menang atau kalah, damage, tenggelam, bantuan.
7. **Tempat latihan** tetap tersedia dengan kapal latihan yang sekarang.

**Selesai bila:** satu orang bisa menyelesaikan tiga ronde berturut-turut dengan bot tanpa error; pemain yang masuk atau keluar di tengah ronde ditangani; pemenang selalu benar.

### Phase 5: Senjata dan kelas kapal lengkap

1. **Torpedo:** lambat, damage besar, jejak tipis di air, tertahan pulau.
2. **Helikopter:** diluncurkan ke area, menyerang beberapa detik, lalu kembali. Bisa ditembak jatuh.
3. **Kelas kapal:**

| Kelas | Peran | HP | Kecepatan | Kekuatan |
|---|---|---|---|---|
| Destroyer | Pengintai lincah | 340.000 | 65 | Torpedo, manuver |
| Cruiser | Serbaguna | 480.000 | 52 | Misil, pertahanan udara |
| Battleship | Garis depan | 720.000 | 38 | Meriam jarak jauh |
| Carrier | Pendukung | 560.000 | 40 | Helikopter, deteksi |

4. **Perlengkapan per kelas** di `Rigging.lua`, dengan moncong senjata mengikuti posisi model.

**Selesai bila:** keempat kelas terasa berbeda, dan tidak ada kelas yang menang jauh di atas 50% dalam simulasi bot melawan bot dengan tingkat yang sama.

### Phase 6: Progres dan data

1. **Hadiah ronde** berdasarkan hasil dan kontribusi, dihitung server.
2. **Dermaga:** pilih kapal, senjata, dan tampilan sebelum bertanding.
3. **Peningkatan** kecil dan terbatas, supaya pemain baru tetap bisa melawan.
4. **Penyimpanan:** `DataStoreService` dengan kunci `User_{UserId}`, `UpdateAsync`, versi data, coba ulang saat gagal, simpan saat keluar dan saat server tutup. Kegagalan memuat tidak boleh menimpa data lama.
5. **Analitik:** muat skill `rbx-instrument-analytics`; catat ronde selesai, kelas dipakai, dan titik pemain berhenti.

**Selesai bila:** data bertahan setelah keluar-masuk, gagal muat tidak menghapus progres, dan tidak ada hadiah ganda. Tes DataStore butuh place yang sudah dipublikasikan, jadi minta izin dulu.

### Phase 7: Aset, peta, dan HP

1. Ganti bagian sementara dengan model final (bagian 5).
2. Tiga peta: kepulauan terbuka, selat sempit, pelabuhan. Permukaan laut diberi gelombang visual; ketinggian untuk logika tetap datar.
3. Kontrol sentuh lewat `InputAction` dan `UserInputService.PreferredInput`: tuas gerak kiri, bidik kanan, tombol tembak dan slot. Tes dengan `rbx-device-simulator-lua`.
4. Performa: muat `rbx-perf-profiling` dan `rbx-scene-analysis`. Target 60 FPS di PC dan 30 FPS di HP kelas menengah dengan 8 kapal.
5. Tes berbagai skala avatar R15.

### Phase 8: Rilis

1. Uji tertutup dengan teman, perbaiki lima keluhan terbanyak.
2. Tutorial singkat: bergerak, menembak, mengunci, berlindung.
3. Ikon, thumbnail, dan deskripsi orisinal.
4. Kuesioner usia konten dan pengaturan experience diisi pemilik.
5. Publikasi hanya setelah izin tertulis dari pemilik.

## 5. Aset lewat ForgeGUI

Per 27 Desember 2026: konektor aktif dan satu akun Roblox pribadi tersambung untuk Model, Image, dan Audio. Upload ke grup dan pembuatan animasi Roblox tidak tersedia. Kredit habis setelah ikon game, logo, dan ikon senjata dibuat; terisi lagi 19 Januari 2027. Suara dan model 3D butuh paket berbayar, jadi model dibuat dengan generator Studio dan suara diambil dari Creator Store.

### Cara kerja

1. Cari dulu di `library_search` dan `toolbox_search` sebelum membuat aset baru.
2. Sebutkan daftar aset ke pemilik, lalu tunggu izin memakai kredit.
3. Buat dengan `delivery` direct supaya tidak langsung terunggah. Pakai `request_id` yang jelas, misalnya `an-sfx-cannon-fire-v1`. Jangan mengulang pekerjaan berstatus `outcome_unknown`.
4. Tunjukkan hasilnya; unggah yang disetujui saja. Ambil `connection_id` dari `publication_connections_list`.
5. Catat id aset di `src/shared/AssetIds.lua`, lalu tes di Studio. Upload berhasil belum berarti lolos moderasi atau bisa diputar.
6. Kalau kredit habis, beri tahu pemilik dan hentikan pembuatan berbayar.

### Gaya visual

Simpan sebagai satu style lewat `style_create`, lalu pakai untuk semua model.

- Anime militer yang bersih: bentuk tegas, detail sedang, terbaca dari jauh.
- Warna HUD: biru tua `10,24,37`, tepi `68,116,139`, teal `57,227,180`, kuning `255,201,105`, merah `255,96,84`.
- Logam abu-abu kebiruan dengan aksen warna per kelas.

### Daftar aset

| Prioritas | Aset | Dipakai di |
|---|---|---|
| 1 | Tembakan meriam, ledakan kena kapal, cipratan air, kena batu | Phase 2.5 |
| 1 | Luncuran kapal (loop), ombak (loop), kapal tenggelam, reload selesai | Phase 2.5 |
| 2 | Sedang mengunci, terkunci, peringatan misil, misil meluncur, tembakan pertahanan udara | Phase 3 |
| 2 | Lima ikon senjata satu gaya | Phase 3 |
| 3 | Musik menunggu, bertempur, menang, kalah | Phase 4 |
| 3 | Panel hasil dan lambang tim | Phase 4 |
| 4 | Model torpedo, misil, helikopter | Phase 5 |
| 4 | Perlengkapan shipgirl untuk empat kelas (lambung, meriam, peluncur terpisah) | Phase 5 dan 7 |
| 5 | Kapal musuh, batu, dermaga, skybox | Phase 7 |

Model perlengkapan dibuat per bagian, bukan satu kesatuan, supaya meriam bisa berputar. Target awal di bawah 5.000 segitiga per bagian. Meriam dan suara ombak yang diulang perlu didengar sambungannya; loop mulus tidak dijamin.

## 6. Angka senjata

Angka yang berlaku ada di `src/shared/ShipConfig.lua`. Hasil 220 pertempuran bot dengan torpedo pengejar: kemenangan tiap kelas 46-55%, rata-rata 133 detik per pertempuran. Kalau angka diubah, ulangi simulasi dengan minimal 180 pertempuran (`tools/playtest/README.md`); 100 terbukti terlalu sedikit.

## 7. Risiko

| Risiko | Penanganan |
|---|---|
| Gerakan terasa terlambat di internet | Diukur dan diperbaiki di Phase 2.5 sebelum menambah senjata |
| Peluru sulit mengenai karena kapal terlalu lincah | Setel kecepatan peluru; tambah penanda titik bidik bila perlu |
| Banyak proyektil membebani server | Batasi jumlah per pemain; ukur dengan 8 kapal menembak bersamaan |
| Pulau jauh tidak termuat karena streaming | Kirim data pulau lewat konfigurasi, bukan membaca part di client |
| Bot terasa curang atau bodoh | Waktu reaksi dan kesalahan bidik yang bisa disetel |
| Aset AI tidak seragam | Satu style, dicek pemilik sebelum diunggah |
| Aset ditolak moderasi | Siapkan cadangan bawaan Roblox; game tetap jalan tanpa aset itu |
| Pekerjaan hilang | Sarankan git dan cadangan `Place1.rbxl` setiap akhir fase |

## 8. Langkah berikutnya

1. Pemilik memasang versi multiplayer ke game yang publik (`RELEASE.md` bagian 6). Versi publik sekarang masih punya tiga bug yang sudah diperbaiki di sini.
2. Pemilik mencobanya dengan teman di server sungguhan: undangan teman, party, dan main dari HP tidak bisa dites dari Studio.
3. Perbaiki temuan dari uji itu. Suara dan musik baru dikerjakan setelah permainan terasa lancar.
4. Setelah itu: setel keseimbangan dari data analitik, lalu tambah kosmetik.
