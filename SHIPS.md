# Konsep armada Azure Naval: 20 kapal

Dibuat 2 Januari 2027. Konsep ini untuk 20 kapal; **tahap 1 hanya membangun 5** (bagian 3). Sisanya menunggu sampai lima pertama terasa bagus dan seimbang.

## 1. Prinsip

- **Lima kapal per kelas, empat kelas = 20.** Empat kapal yang sudah ada (Swiftwind, Tidewarden, Skyhaven, Ironcrown) menjadi kapal pertama tiap kelas, jadi 16 kapal baru.
- **Setiap kapal punya satu ciri yang terasa saat bermain**, bukan hanya angka yang lebih besar. Ciri itu harus terlihat dari jauh lewat siluet perlengkapannya.
- **Tidak ada kapal yang lebih kuat dari semua yang lain.** Kapal mahal memberi pilihan gaya, bukan kemenangan. Sesuai keputusan pemilik, monetisasi hanya kosmetik; kapal dibuka dengan koin.
- **Tanpa sistem senjata baru.** Semua ciri dibuat dari senjata yang sudah ada (meriam, misil, torpedo, helikopter/sayap udara, pertahanan udara) dengan angka berbeda dan susunan perlengkapan berbeda. Dengan begitu `Weapons.lua`, bot, dan HUD tidak perlu diubah.
- **Aset orisinal.** Nama dan bentuk bukan tiruan kapal nyata, *Azur Lane*, atau *Modern Warships*. Perlengkapan diambil dari `tools/naval_parts.py`, disusun ulang per kapal.
- Gaya: sama dengan empat kapal yang ada. Shipgirl R15 dengan perlengkapan logam abu-abu kebiruan, aksen teal menyala, dan satu warna aksen per kelas (Destroyer biru, Cruiser hijau teal, Carrier kuning, Battleship merah).

## 2. Daftar 20 kapal

Angka di kolom "Beda dari dasar kelas" adalah kelipatan terhadap kapal pertama kelas itu; angka akhir ditetapkan setelah simulasi bot (bagian 5). **Tebal** = dibangun di tahap 1.

### Destroyer (DD): pengintai lincah

| Kode | Nama | Peran dan ciri | Beda dari dasar kelas | Perlengkapan yang terlihat |
|---|---|---|---|---|
| D-01 | Swiftwind | Sudah ada. Torpedo sebar | dasar | 1 meriam 127 mm, tabung torpedo, helikopter |
| **D-09** | **Hailstorm** | Kapal meriam cepat tembak. Menghujani dengan peluru kecil | meriam reload 0,45x, damage 0,4x, jangkauan 0,8x; torpedo 2; HP 0,9x | 2 meriam kembar kecil di bahu, tanpa tabung torpedo di pinggang, 2 autocannon |
| D-05 | Sparkgrass | Picket radar. Melihat jauh, lemah bertarung | radar 1,45x, signature 0,65x; meriam 0,6x | antena radar besar di punggung, meriam kecil |
| D-12 | Undertow | Kapal torpedo. Satu serangan besar lalu menyingkir | torpedo 6, damage 1,2x, reload 1,3x; meriam 0,5x | dua rak torpedo besar, tanpa helikopter |
| D-16 | Mirage | Penyelinap. Hampir tak terlihat sampai menembak | signature 0,5x, radar 0,9x; misil 4 | badan ramping, peluncur misil kotak, cerobong kecil |

### Cruiser (CA): serbaguna

| Kode | Nama | Peran dan ciri | Beda dari dasar kelas | Perlengkapan yang terlihat |
|---|---|---|---|---|
| C-07 | Tidewarden | Sudah ada. Misil dan pertahanan udara seimbang | dasar | 2 meriam tunggal, VLS, Phalanx |
| **C-11** | **Lancer** | Kapal misil. Serangan salvo dari jauh | misil 8, damage 1,0x, reload 0,85x; meriam 0,6x; pertahanan 0,8x | dua blok VLS besar di punggung, satu meriam |
| **C-14** | **Bulwark** | Pelindung udara. Lawan alami sayap udara carrier dan misil | pertahanan peluang 0,65, jeda 0,6x, amunisi +50%; misil 2; kecepatan 0,92x | empat Phalanx, radar berputar besar |
| C-18 | Harrier | Penjelajah helikopter. Dua helikopter sekaligus | helikopter 2, jeda 0,8x; meriam 0,5x | dek helikopter belakang, hangar |
| C-22 | Thunderhead | Penjelajah berat. Meriam besar, lambat | meriam damage 1,8x, reload 1,5x, jangkauan 1,1x; HP 1,15x; kecepatan 0,88x | dua menara meriam 203 mm |

### Carrier (CV): pendukung udara

| Kode | Nama | Peran dan ciri | Beda dari dasar kelas | Perlengkapan yang terlihat |
|---|---|---|---|---|
| V-03 | Skyhaven | Sudah ada. 3 pembom dan 3 pesawat tempur | dasar | dek penerbangan, F-18 |
| **V-06** | **Wrenlet** | Kapal induk kecil dan murah. Pesawat tempur banyak, pembom sedikit | pesawat tempur 5, pembom 2; HP 0,8x; kecepatan 1,15x; radar 0,9x | dek pendek, 5 pesawat kecil di bahu |
| V-10 | Stormcaller | Kapal induk serang. Hanya pembom | pembom 5, bom 8, pesawat tempur 0; reload 1,2x | dek miring, gudang bom |
| V-13 | Sentinel | Pengawas udara. Radar terjauh, pertahanan kuat | radar 1,35x; sayap 2 pembom + 2 tempur; pertahanan 0,45 | kubah radar besar, dek pendek |
| V-17 | Dawnbreaker | Kapal induk armada. Sayap terbesar, paling lambat | pembom 4, tempur 4; HP 1,2x; kecepatan 0,85x | dek panjang penuh, dua menara kontrol |

### Battleship (BB): garis depan

| Kode | Nama | Peran dan ciri | Beda dari dasar kelas | Perlengkapan yang terlihat |
|---|---|---|---|---|
| B-02 | Ironcrown | Sudah ada. Meriam berat jarak jauh | dasar | menara 16 inci tiga laras di dua sisi |
| B-05 | Bastion | Tameng armada. Tahan banting, lambat | HP 1,35x, kecepatan 0,85x; meriam 0,8x; pertahanan 1,2x | lapisan baja tebal, menara pendek |
| **B-08** | **Longspear** | Penembak jitu. Jarak terjauh, reload lama | jangkauan 1,3x, ShellSpeed 1,15x, damage 1,5x, reload 1,4x; radar 1,15x; HP 0,85x | dua laras sangat panjang, menara belakang besar |
| B-11 | Tempest | Kapal tempur cepat. Lincah tapi rapuh | kecepatan 1,3x, HP 0,8x; meriam 0,75x; torpedo 3 | lambung ramping, menara depan dua |
| B-15 | Broadside | Lima menara menghadap samping. Sangat kuat dari jarak dekat | meriam 6 laras, damage 0,8x, reload 0,85x, jangkauan 0,75x | banyak menara kecil di dua sisi |

## 3. Tahap 1: lima kapal

Dipilih supaya tiap kelas mendapat satu pilihan baru dengan gaya bermain yang **sangat berbeda** dari kapal pertama kelasnya, dan Cruiser mendapat dua karena Bulwark memberi lawan nyata bagi sayap udara (Carrier).

| Kapal | Kelas | Harga (koin) | Mengapa dulu |
|---|---|---|---|
| **D-09 Hailstorm** | Destroyer | 800 | Pilihan murah kedua untuk pemain baru; gaya tembak lawan Swiftwind yang torpedo |
| **C-11 Lancer** | Cruiser | 2.800 | Gaya misil murni; memakai VLS yang sudah dimodelkan |
| **C-14 Bulwark** | Cruiser | 3.200 | Lawan udara; menguji pertahanan udara dan sayap carrier sekaligus |
| **V-06 Wrenlet** | Carrier | 2.200 | Carrier termurah; dasar untuk jalur pesawat tempur |
| **B-08 Longspear** | Battleship | 6.500 | Gaya penembak jitu; paling berbeda dari Ironcrown |

Harga kapal pertama kelas: Swiftwind 0, Tidewarden 1.500, Skyhaven 3.500, Ironcrown 5.000. Urutan harga menu: Swiftwind, Hailstorm, Tidewarden, Wrenlet, Lancer, Bulwark, Skyhaven, Ironcrown, Longspear.

## 4. Rencana teknis tahap 1

Kapal yang ada sekarang kuncinya nama kelas (`Destroyer`, `Cruiser`, ...), dipakai di data pemain yang sudah tersimpan, jadi **kunci lama tidak boleh berubah**.

1. **`ShipConfig.lua`**: jadikan `Classes` daftar kapal. Kapal baru punya kunci sendiri (`Hailstorm`, `Lancer`, ...) dan satu bidang baru `Hull = "Destroyer"` (kelas asalnya; kapal lama `Hull` sama dengan dirinya). Ganti `ClassOrder` menjadi `ShipOrder` yang berisi sembilan kapal. Semua angka di situ, tidak tersebar.
2. **Tempat yang membaca `ClassName`/`Code`**: `Menu.lua` (kartu pilih, perlu digulir untuk 9 kartu), `Match.lua:180` (bot memilih dari daftar ini, beri bobot agar kelas tetap seimbang), `Social.lua:170`, `ShipView.lua:61`, `PlayerData.lua` (memuat kapal yang dimiliki dari `Classes`; periksa bahwa kapal baru otomatis tidak dimiliki dan data lama tetap sah).
3. **Model Blender**: satu skrip per kapal (`model_hailstorm.py`, `model_lancer.py`, ...) menyusun ulang bagian dari `naval_parts.py`; bagian baru hanya bila perlu (antena radar besar tidak dibutuhkan di tahap 1; Wrenlet butuh dek pendek; Longspear butuh laras panjang). Lalu `pack_rigging.py`, `export_rigging.py` seperti di `tools/README.md`. Target di bawah 11.000 segitiga per kapal, seperti empat kapal yang ada.
4. **Unggah dan pasang**: lima `.glb` ke Roblox, template di `ReplicatedStorage.AzureNavalModels.<Kapal>`, id di `AssetIds.lua`, satu entri di `FITTED` di `Rigging.lua` per kapal.
5. **Keseimbangan**: ulangi simulasi bot (`tools/playtest/README.md`), minimal 180 pertempuran per perubahan. Syarat: kemenangan tiap kapal 45-55% melawan campuran lain.
6. **Uji di Studio**: semua kapal terbangun, bot memakainya, tembakan keluar dari moncong yang benar, console bersih. Belum diuji di HP.

## 5. Keputusan yang dibutuhkan dari pemilik

1. Apakah lima kapal tahap 1 di bagian 3 sudah sesuai, atau ada yang ingin diganti?
2. Apakah kapal baru dibuka dengan koin saja (sesuai keputusan awal), atau ada yang dibuka dengan level?

## 6. Hal yang belum bisa dikerjakan dari sesi ini

- Roblox Studio tidak sedang terbuka, dan `D:\games\Place1.rbxl` (yang dipakai `HANDOFF.md` dan `sync_place.py`) tidak ditemukan dari sesi ini. Buka place-nya, atau beri tahu di mana file itu sekarang, sebelum ada perubahan ke game.
- Blender 5.3 terpasang tetapi tidak ada di `PATH`; skrip `tools/` harus dipanggil dengan jalur lengkapnya.
- ForgeGUI tidak dibutuhkan untuk tahap ini; kreditnya juga habis sampai 19 Januari 2027.
