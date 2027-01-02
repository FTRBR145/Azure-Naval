# Lobby and Store GUI brief (for Gemini)

Catatan untuk pemilik: salin bagian "Prompt untuk Gemini" ke Gemini bersama screenshot game sekarang (layar port). Hasil gambar disimpan di `assets/gui/`. Mengunggah ke Roblox butuh izin pemilik; sebelum itu kode memakai bentuk polos dari `UI.lua`.

## Prompt untuk Gemini

You are the UI artist for **Azure Naval**, a Roblox 4v4 naval combat game with anime "shipgirl" captains. Design game UI screens and the art pieces for them, in the **same style as the attached screenshot** of the current port screen.

### Style (take from the existing game, do not invent a new one)
- Dark navy panels with a thin cyan/teal glowing edge and angled, clipped corners. Panel fill about `#0A1825` at 77 percent opacity, edge `#44748B`, highlight cyan `#60E8FF`.
- Accent colors: teal `#39E3B4` (primary, confirm), amber `#FFC969` (price, warning, secondary button), red `#FF6054`, pale text `#DCEEF6`, dim text `#96B0BE`.
- Fonts: Oswald (titles, buttons), Builder Sans (body). Uppercase short labels.
- Logo: the "AZURE NAVAL" anchor wordmark, top center.
- Flat, crisp, game-HUD look. No photos. Readable at phone size (smallest text equals 11 px at 1080p).

### Screen 1: Lobby HUD (player walks around a 3D harbor)
Keep it minimal so the 3D world stays visible.
- Top right: profile bar (level, thin XP bar, record line, coins with a COINS caption), 330 x 74.
- Top center: squad strip (4 round slots, invite button), below the logo.
- Bottom center: one status line, for example "4 V 4 FLEET BATTLE - 2 CAPTAINS READY - STARTS IN 0:24".
- Bottom right: one **MENU** button (amber).
- A small context prompt that floats over a kiosk: "E  OPEN STORE" (pill, amber).
- Mobile: virtual thumbstick bottom left, jump button bottom right (thin outline circles).
- No SET SAIL button here: battle starts from a glowing pad on the pier.

### Screen 2: Store (full screen page, opens from the kiosk or MENU)
The world is not drawn behind it, so use a full background: dark navy to deep blue vertical gradient, faint sea-chart grid and subtle wave lines. Plain and light to render.
- Top bar: **BACK** button (amber, left), tabs **SHIPS / COSMETICS / UPGRADES**, coins (right).
- Left column (110 px): categories (Destroyer, Cruiser, Battleship, Carrier, Variants). Selected one is teal.
- Center: scrollable grid of item cards, 3 or 4 per row. Card has the ship silhouette or swatch, name, status line (SELECTED, OWNED, price, NOT ON SALE, SOON, REWARD). Selected card has a bright teal edge.
- Right column (about 190 px): a 3D viewport frame for the preview (leave the inside empty, drawn by the game), then name, role line, stat bars (HULL, SPEED, GUNS, MISSILES, TORPEDOES, AIR WING, DEFENSE), price, and one big action button (USE THIS SHIP / BUY - 2,500 COINS / PREVIEW ONLY).
- Cosmetics tab: the left column lists the kinds (Hull Paint, Wake, Weapon Trail, Sinking FX, Title, Banner, Pose, Captain Set, Air Wing Skin); the grid shows swatches with a small price tag under each (ON, OWNED, price, SOON, REWARD).
- Phone layout: one column. Grid first, preview opens when a card is tapped.

### Deliverables (please give each as a separate PNG with transparent background where it makes sense)
1. Full mockup of Screen 1 and Screen 2 (16:9, 1920 x 1080), plus a phone portrait mockup of Screen 2.
2. Store page background, 1920 x 1080, seamless, no UI on it.
3. Panel frame (9-slice friendly, 1024 x 512) and small slot frame (128 x 128), same as the current game's "Panel" and "Slot" sheets.
4. Button set: primary teal, secondary amber, disabled, pressed (each 9-slice friendly).
5. Tab bar pieces (selected and unselected) and the round category icons: destroyer, cruiser, battleship, carrier, paint drop, wake, trail, explosion, title, banner, pose, captain set, aircraft.
6. Keep every piece on one shared sprite sheet layout if possible (max 1024 x 1024 per sheet), with a JSON or text list of rectangles.

### Rules
- Do not copy existing commercial game UI. Keep the Azure Naval look from the screenshot.
- Text in images only for the logo and big titles. Everything else (labels, prices) is live text, so leave those areas empty.
- Tell me the exact pixel rectangles and the 9-slice margins of each piece.

## Catatan integrasi (untuk Claude, sesudah gambar jadi)
- **Update 2 Jan 2027 (arahan pemilik):** gaya visual diganti dari navy gelap kaku ke **Uma Musume Warship Academy v2** (selaras `assets/ui/season-pass-v2-umamusume.png`: laut cerah, frame chamfered navy + trim emas + rivet, tombol diagonal-striped beveled teal/amber, tab miring, 13 medali ikon bulat beroutline tegas).
- **Semua file sudah tersedia di `assets/gui/` (belum diunggah ke Roblox — butuh izin pemilik):**
  - Mockup referensi: `screen1_lobby_hud.png` (1920×1080), `screen2_store_desktop.png` (tab `SHIPS`, 1920×1080), `screen3_store_upgrades.png` (tab `UPGRADES`, 1920×1080), `screen4_store_cosmetics.png` (tab `COSMETICS`, 1920×1080), `screen2_store_phone.png` (1080×1920). *(Catatan kecil: di mockup `SHIPS` ada `1,500 COINS` di atas `BUY • 2,800 COINS`, dan di `UPGRADES` bar base `TORPEDOES` lebih pendek — di game live semua angka/bar terisi otomatis dari `ShipConfig`.)*
  - Background Store tanpa UI: `store_bg_1920x1080.png` (1920×1080).
  - Potongan 9-slice standalone (tengah kosong): `panel_frame_1024x512.png`, `slot_frame_128x128.png`, `btn_primary_teal.png`, `btn_secondary_amber.png`, `btn_disabled.png`, `btn_pressed.png`, `tab_selected.png`, `tab_unselected.png`.
  - 13 ikon kategori individual (128×128, transparan): `icons/icon_<name>.png`.
  - **Sprite sheet bersama (≤ 1024×1024) + metadata koordinat & `sliceCenter`:** `sheet_ui_kit.png` (1024×1024), `sheet_icons.png` (1024×512), `sprite_sheet.json`.
  - Generator ulang (bila perlu ubah warna/margin): `tools/build_lobby_gui.py`.
- **Aturan panel preview kanan (`Showroom.lua`, dikonfirmasi pemilik):**
  - Saat pemain mengklik **kapal** di tab `SHIPS` atau `UPGRADES`, `ViewportFrame` kanan wajib menampilkan **karakter R15 pemain sendiri yang sedang memakai rigging kapal tersebut** (bukan model kapal kosong).
  - Saat pemain mengklik **kosmetik yang bisa dipakai** (`Paint`, `Wake`, `CaptainSet`, `Pose`, `AirSkin`), preview juga tampil di karakter R15 pemain. Untuk **efek/UI non-wearable** (`KillEffect`, `Trail`, `Banner`, `Title`), tampilkan aksi efek/visual aslinya di atas air / kartu profil.
- Menu sekarang: `src/client/Menu.lua` (panel port, belanja), `Showroom.lua` (preview ViewportFrame), `UI.lua` (warna dan pembantu, sheet `Panel` dan `Slot` lewat `UI.Skin`).
- Halaman toko baru dipisah menjadi file sendiri (`Store.lua`) yang memakai `Showroom` sebagai panel preview kanan (tampilkan **karakter pemain** saat item bisa dipakai, atau efek VFX saat non-wearable); `Menu.lua` hanya menyisakan profil dan antrean.
- Gambar baru baru bisa dipakai setelah diunggah (izin pemilik); ID masuk `AssetIds.lua`. Sampai itu, toko memakai bentuk polos UI.lua.
- Lobby 3D: lihat rencana pass 3 sampai 5 di percakapan (LobbyWorld server, LobbyControl client).
