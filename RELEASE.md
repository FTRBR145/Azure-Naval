# Panduan rilis Azure Naval

Game sudah **publik sejak 27 Desember 2026**. Untuk memasang versi baru, langsung ke bagian 6. Bagian 1 sampai 4 disimpan sebagai catatan rilis pertama. Langkah-langkah ini harus kamu kerjakan sendiri, karena menyangkut akunmu.

## 1. Unggah sebagai privat

1. Buka `D:\games\Place1.rbxl` di Studio.
2. **File > Publish to Roblox As… > Create new experience.** Nama: `Azure Naval`. Pilih **akun pribadimu** sebagai pemilik, bukan grup: model dan gambar milik akun itu, dan bisa gagal tampil di game milik grup.
3. Di **Creator Hub > experience > Access**, biarkan **Private**.
4. Di Creator Hub, pada pengaturan place, isi **Server size: 8**. Bawaannya 30, padahal satu pertempuran hanya 8 kapal.
5. Pilih perangkat **Computer, Phone, Tablet**. Jangan centang Console dan VR; keduanya belum dites.

> **Catatan alur Publish (dokumentasi Roblox, Desember 2026):** tombol akhir **Publish** pada jendela File > Publish, setelah pertanyaan konten, **merilis game ke publik** (pengguna 16+ yang sudah cek umur). Untuk uji tertutup, pilih **Invite** di jendela itu, atau tes penyimpanan dari Studio dengan Game Settings > Security > Enable Studio Access to API Services.

## 2. Uji di server sungguhan

Bagian ini tidak bisa dites dari file lokal.

- [ ] Masuk, main satu ronde, beli satu upgrade, keluar, masuk lagi. Koin dan upgrade harus tetap ada.
- [ ] Tulisan `PROGRESS IS NOT SAVED HERE` di pelabuhan **tidak** muncul.
- [ ] Main dari HP: tuas kiri, geser untuk membidik, tombol meriam ditahan sambil digeser.
- [ ] Main bersama 2-4 teman, termasuk yang masuk di tengah ronde.
- [ ] Undang teman dari tombol INVITE FRIENDS. Setelah masuk, ia harus langsung ada di regumu dan di timmu.
- [ ] Masuk bersama sebagai party Roblox; semua anggotanya harus jadi satu regu.
- [ ] Dengarkan semua suara dan musik. Belum ada yang mendengarkannya.
- [ ] Buka konsol F9: tidak ada tulisan merah.

## 3. Halaman game

| Isian | Berkas atau teks |
|---|---|
| Ikon | `assets/images/game_icon_v1.png` |
| Thumbnail 1 | `assets/images/thumbnail_1_battle.png` |
| Thumbnail 2 | `assets/images/thumbnail_2_captain.png` |
| Thumbnail 3 | `assets/images/thumbnail_3_gameplay.png` |
| Genre | Action |

Deskripsi:

> Become the warship! Azure Naval is a 4v4 fleet battle on the open sea.
>
> ⚓ Glide across the water in any direction
> 🚀 Cannons, homing missiles, torpedoes and helicopters
> 🏝️ Take cover behind islands and stop missiles with your air defense
> 🚢 Four classes: Destroyer, Cruiser, Carrier and Battleship
> 🌊 Three maps
>
> Bots fill the empty places, so you can always start a battle.
> You get one ship per round. Good luck, Captain!

Sudah dipasang pada 27 Desember 2026 (universe 10795434644, place 74764564262389): deskripsi, ukuran server 8, VR mati. Versi awal yang dibuka dengan "Strap on" ditolak filter teks Roblox. Ikon (109393319085910) dan tiga thumbnail (78329308340201, 131222114608710, 71431650531523) juga sudah dipasang.

## 4. Wajib sebelum publik

- [ ] Isi **Maturity & Compliance questionnaire**. Yang ada di game: ledakan dan tembakan antar kapal; tidak ada darah, judi, atau item acak berbayar; chat Roblox bawaan aktif.
- [ ] Verifikasi akun, kalau Roblox memintanya.
- [ ] Ubah Access menjadi **Public**.

## 5. Toko Robux (opsional)

Dua kosmetik sudah disiapkan dan disembunyikan sampai punya ID.

1. Creator Hub > Monetization > Passes: buat `Royal Gold` (cat lambung) dan `Aurora` (warna jejak air).
2. Isi ID-nya di `src/shared/ShipConfig.lua`, pada `GamePass = 0` milik `Royal` dan `Aurora`.
3. Sinkronkan ke place (`tools/README.md`), lalu publish ulang.

Pembelian baru bisa dites setelah pass dibuat.

## 6. Memasang versi baru ke game yang sudah publik

1. Buka `D:\games\Place1.rbxl` di Studio.
2. **File > Publish to Roblox As…**, pilih experience **Azure Naval**, lalu pilih place-nya untuk **ditimpa (Overwrite)**. Jangan membuat experience baru.
3. Server yang sedang berjalan tetap memakai versi lama. Di Creator Hub buka game > **Configurations > Server management > Restart Servers**, lalu pilih hanya server dengan versi lama (outdated versions).
4. Masuk ke game dan pastikan ada tulisan **YOUR SQUAD** di pelabuhan; itu tanda versi baru sudah terpasang.

Koin, kapal, dan upgrade pemain tidak terpengaruh. Kalau ada masalah, versi sebelumnya bisa dikembalikan dari riwayat versi place di Creator Hub.
