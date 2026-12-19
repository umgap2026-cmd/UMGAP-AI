# Rencana Penyempurnaan UI/UX — Home UMGAP (`home_page.dart`)

> Brief untuk Codex. Target file utama: `umgap_mobile/lib/home_page.dart`
> (boleh menyentuh `u_kit.dart` HANYA untuk menambah komponen bersama, lihat
> aturan). Tujuan: mengangkat tampilan Home ke kesan **premium, konsisten, dan
> "frosted glass" ala iOS**, tanpa mengubah logika, data, maupun navigasi.
> Ini penyempurnaan visual & interaksi — BUKAN tulis ulang.

## ⚠️ Aturan wajib (jangan dilanggar)
1. **Baca dulu sebelum mengubah:** `home_page.dart` dan `u_kit.dart` (untuk tahu
   isi `UColors`, `UText`, `USpace`, `URadius`, `UShadow`, `UHeader`,
   `UHeaderIconBtn`, `UGlassPill`). Jangan menebak nilai token.
2. **Pakai ulang design system, jangan hardcode acak.** Semua warna lewat
   `UColors` / konstanta lokal yang sudah ada (`_cGreen`, `_cOrange`, `_cPurple`,
   `_cTeal`, `_cAmber`, `_cRed`, `_cBlue`); semua radius lewat `URadius`; jarak
   lewat `USpace`; shadow lewat `UShadow` atau `_kCardShadow` yang sudah ada.
   Kalau menemukan angka literal (mis. `20`, `16`, `24`, `28`) yang setara token,
   ganti ke token supaya konsisten.
3. **JANGAN sentuh logika & data.** Biarkan apa adanya: `_loadDashboard`,
   `_loadOwnerStats`, `_loadAvatar`, `_loadTodayAttendance`, `_openAiReview`,
   semua panggilan `ApiService.*`, `NotificationService`, dan **map routing di
   `_go()`** beserta daftar menu (`_shortcutMenus`, `_gridMenus`). Perubahan
   hanya presentational.
4. **Pertahankan ketiga varian role** (admin / owner / karyawan) dan semua key
   data yang dipakai (mis. `summary['total_employees']`, `revenue`, `profit`,
   `salary_total`, `stock_value`, `debt_total`, `receivable_total`,
   `health_score`, `quality_score`, `poin`, `_todayAttendance['checkin_at']`).
   Jangan mengganti nama key atau menghapus state apa pun.
5. **Performa `BackdropFilter`.** Efek blur itu mahal. Terapkan hanya pada kartu
   hero utama (seperti `_AdminOverviewCard` yang sudah begitu) — JANGAN membungkus
   seluruh `ListView` atau tiap kartu grid dengan blur. Untuk sub-elemen, cukup
   tiru "kesan kaca" pakai fill semi-transparan + border tipis, tanpa blur.
6. **Legibilitas.** Header memakai gradient navy→biru→hampir-putih
   (`#0B2246 → #153E75 → #F4F7FB`). Teks putih & efek kaca hanya aman di area
   gelap (atas). Jangan menaruh teks putih di ujung bawah gradient yang terang.

## 🎯 Arah desain (bintang penuntun)
Kesan yang dituju: **bersih, berlapis, tepercaya** — seperti kartu kaca buram di
atas gradient. Ciri konkretnya:
- **Sudut membulat konsisten** (satu skala radius via `URadius`, jangan campur
  banyak angka).
- **Kaca buram** untuk kartu hero: fill gradient semi-transparan + **border
  putih tipis** (~0.18–0.25 opacity) + **shadow lembut berlapis** (bukan shadow
  keras). `_AdminOverviewCard` sudah jadi acuan yang benar.
- **Kedalaman halus**: highlight tepi tipis, gradient lembut, hindari warna blok
  datar yang keras.
- **Ritme spasi** yang lega dan seragam antar section.

## Area perubahan (dengan acuan widget asli)

### 1. Samakan bahasa visual ketiga kartu hero
Sekarang tiga hero pakai gaya berbeda: `_AdminOverviewCard` = frosted glass;
`_OwnerBusinessCard` & `_UserOverviewCard` = kartu gradient solid. **Satukan ke
bahasa "glass hero" yang sama** (radius, border putih tipis, shadow berlapis
yang seragam), sambil **mempertahankan identitas warna aksen per role**: admin =
cyan, owner = amber, karyawan = hijau. Struktur & isi metrik tetap; yang berubah
hanya "kemasan"-nya agar ketiganya terasa satu keluarga.
- Disarankan: bila memungkinkan, buat **satu komponen bersama** di `u_kit.dart`
  (mis. `UGlassCard` — ClipRRect + BackdropFilter opsional + decoration standar)
  lalu pakai di ketiga hero. Jika berisiko mengubah file lain, cukup terapkan
  decoration yang konsisten secara inline di `home_page.dart`. Pilih yang paling
  aman.

### 2. Sub-tile metrik owner lebih "kaca"
Di `_OwnerMainMetric` & `_OwnerMiniMetric`, fill `white.withOpacity(...)` sudah
ada. Rapikan agar seragam: samakan radius (`URadius`), border tipis, dan kontras
angka vs label. Jaga `maxLines: 1` + `ellipsis` (sudah ada) supaya nominal Rp
panjang tidak merusak layout.

### 3. Akses Cepat (chips horizontal)
Chip sekarang tinggi 46, radius 16, `_kCardShadow`. Samakan radius ke token,
beri sedikit ruang antar-chip yang konsisten, dan tambahkan **umpan-balik tekan**
(scale kecil saat ditekan) agar selaras dengan kartu grid.

### 4. Kartu menu grid (`_GridMenuCard`)
Sudah punya animasi scale saat tekan — bagus, pertahankan. Rapikan: radius via
token, ukuran ikon-tile & teks konsisten, dan pastikan bayangan seragam dengan
Akses Cepat. Jaga `childAspectRatio` dan batas 8 item + "Lihat Semua" tetap.

### 5. Aktifkan animasi masuk yang sudah ada
`_entryCtrl` (AnimationController 800ms) **sudah dibuat & di-`forward()` tapi
belum dipakai** di `build`. Manfaatkan untuk **entrance halus** (fade + sedikit
slide-up) yang bertahap: header → Akses Cepat → Menu Utama. Jangan berlebihan;
durasi pendek, kurva `easeOut`.

### 6. Status loading yang rapi
`_dashLoading` ada, dan owner sudah punya spinner. Tambahkan **skeleton/shimmer
ringan** untuk hero admin & karyawan saat data belum masuk (agar tidak sekadar
menampilkan angka 0). Buat sederhana, tanpa paket berat bila bisa.

### 7. (Opsional / stretch) Header adaptif saat scroll
Kalau sempat dan tidak berisiko: buat header sedikit mengecil/meredup saat
di-scroll ke bawah. Tandai opsional — jangan mengorbankan kestabilan demi ini.

## Yang HARUS tetap sama (jangan diubah)
- Semua panggilan API, `NotificationService`, `RefreshIndicator`, dan alur
  `Navigator.push(... uRoute(...))`.
- Isi & urutan `_shortcutMenus` dan `_gridMenus` per role, serta map di `_go()`.
- Semua key data dari `_dashData`, `_ownerStats`, `summary`, `_todayAttendance`.
- Logika `isAdmin` / `isOwner` / karyawan dan tampilan spesifik masing-masing.
- Perilaku tombol utama karyawan ("Absen Sekarang" + state "Sudah Absen").

## Definition of Done
- [ ] `home_page.dart` (dan opsional `u_kit.dart`) satu-satunya file yang diubah;
      file lain tidak tersentuh.
- [ ] Ketiga role (admin/owner/karyawan) tetap tampil benar dan semua tombol
      navigasi berfungsi seperti semula.
- [ ] Radius, spasi, border, dan shadow konsisten via token — tidak ada lagi
      angka literal yang seharusnya token.
- [ ] Ketiga kartu hero terasa satu keluarga (glass), aksen warna per role tetap.
- [ ] `_entryCtrl` benar-benar dipakai untuk entrance animation.
- [ ] Ada skeleton/loading state untuk hero admin & karyawan.
- [ ] `BackdropFilter` hanya di hero utama; tidak ada jank saat scroll.
- [ ] `flutter analyze` bersih (tidak ada warning baru); build jalan.

## Yang perlu Andree konfirmasi sebelum dieksekusi
- **[KONFIRMASI]** Unifikasi hero: mau semua jadi **glass** (mengikuti admin),
  atau justru semua jadi **solid gradient** (mengikuti owner/karyawan)? Default
  brief ini: arah **glass**.
- **[KONFIRMASI]** Pertahankan warna aksen berbeda per role (cyan/amber/hijau),
  atau ingin satu warna aksen seragam?
- **[KONFIRMASI]** Perlu dukungan **dark mode** juga, atau cukup tema terang
  seperti sekarang?
- **[OPSIONAL]** Setuju menambah komponen `UGlassCard` di `u_kit.dart`, atau
  lebih suka perubahan hanya di `home_page.dart` saja?
