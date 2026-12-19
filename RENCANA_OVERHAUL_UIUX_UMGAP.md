# Rencana Overhaul UI/UX Menyeluruh — UMGAP (Admin · Karyawan · Owner)

> Brief untuk Codex. Aplikasi: **UMGAP** (Flutter, Android) — manajemen karyawan
> untuk usaha rongsok. Tujuan: merombak SELURUH tampilan agar **modern, seragam,
> premium, dan konsisten** di ketiga role, dengan ikonografi yang diperbarui dan
> bahasa desain "frosted glass ala iOS" di atas tema navy. Kerjakan **sampai
> tuntas** — bukan satu layar saja — mengikuti fase di bagian akhir.
> Baseline sudah ada: design system (`UColors`, `UText`, `USpace`, `URadius`,
> `UShadow`) di `u_kit.dart`, dan `home_page.dart` sudah mulai pakai glass.

---

## 🎯 Prinsip desain (bintang penuntun — berlaku di SEMUA layar)
1. **Satu sistem, satu rasa.** Setiap layar harus terlihat seperti bagian dari
   aplikasi yang sama: radius sama, spasi sama, jenis kartu sama, ikon sama,
   tipografi sama. Tidak boleh ada layar yang "beda zaman".
2. **Frosted glass ala iOS** untuk elemen hero/penting: isi kartu **transparan**
   + **blob warna di belakang** + **blur** + border putih tipis + shadow lembut
   berlapis. (Resep lengkap di bawah — ini yang bikin terasa premium, bukan jadul.)
3. **Hierarki jelas.** Angka/aksi penting menonjol; label pendukung redup.
   Banyak ruang kosong. Hindari blok warna datar yang keras.
4. **Modern, bukan ramai.** Bersih dan tenang. Gradient halus, sudut membulat,
   bayangan lembut. Bukan warna norak atau border tebal.
5. **Hemat beban kerja user.** Aksi utama tiap layar harus jelas dan mudah
   dijangkau (terutama untuk karyawan: tombol Absen harus dominan).

---

## ⚙️ Aturan wajib untuk Codex (jangan dilanggar)
- **Baca dulu, ubah kemudian.** Sebelum menyentuh satu layar, baca
  `u_kit.dart` dan file layar itu. Jangan menebak nilai token atau nama widget.
- **Perubahan presentational saja.** JANGAN mengubah logika bisnis, panggilan
  `ApiService.*`, `NotificationService`, map routing, nama field data, atau alur
  state. Semua kunci data (mis. `summary['total_employees']`, `revenue`,
  `profit`, `_todayAttendance['checkin_at']`, dll) tetap.
- **Pertahankan ketiga role** (admin/owner/karyawan) dan semua tampilan
  spesifiknya. Jangan menghapus fitur.
- **Pakai ulang design system.** Semua warna lewat `UColors`/konstanta aksen yang
  ada; radius lewat `URadius`; spasi lewat `USpace`; shadow lewat `UShadow`.
  Ganti angka literal yang setara token menjadi token.
- **Komponen dulu, baru layar.** Bangun/komponenkan elemen bersama di
  `u_kit.dart` (lihat Fase 1), lalu pakai ulang di semua layar. Jangan menyalin
  gaya yang sama berulang kali inline.
- **Performa `BackdropFilter`.** Blur itu mahal. Pakai HANYA di kartu hero utama
  tiap layar — JANGAN membungkus seluruh list atau tiap kartu grid dengan blur.
  Untuk sub-elemen, tiru "kesan kaca" dengan fill semi-transparan + border tipis
  TANPA blur.
- **Jaga `flutter analyze` bersih** (tanpa warning baru) dan build tetap jalan
  setelah tiap fase.

---

## 🧊 Resep "frosted glass" yang BENAR (acuan baku)
Kaca terasa flat kalau isinya pekat atau tidak ada yang diblur. Aturan bakunya:
1. **Isi SANGAT transparan** — gradient `Colors.white.withOpacity(0.16)` →
   `0.05`. BUKAN navy pekat (`0.6–0.8`).
2. **Ada blob warna terang DI BELAKANG kartu** — lingkaran warna aksen
   (opacity ~0.45–0.55) dilukis **sebelum** lapisan blur, di dalam `Stack`.
   Inilah yang jadi "kabut warna" saat diblur. Tanpa ini, blur di atas gradient
   mulus tidak terlihat.
3. **Lapisan blur menutup seluruh kartu** — `BackdropFilter(ImageFilter.blur
   (sigmaX: 26, sigmaY: 26))` di dalam `ClipRRect`.
4. **Border putih tipis** (opacity ~0.30, width ~1.2) + **shadow lembut
   berlapis** (shadow di luar `ClipRRect` supaya tidak terpotong).

Urutan lapisan (paling belakang → depan): blob warna → BackdropFilter → isi
(fill transparan + border). Jadikan ini komponen `UGlassCard`/`UGlassHero` di
`u_kit.dart`, dengan parameter `accent` (warna blob) agar tiap role punya warna
sendiri: **admin = cyan, owner = amber, karyawan = hijau.**

---

## 🎨 Ikonografi (perbarui yang jadul — berlaku global)
- **Satu keluarga ikon.** Pakai **`Icons.*_rounded`** secara konsisten di SELURUH
  aplikasi (varian rounded terasa lebih modern & cocok dengan sudut membulat).
  Ganti ikon non-rounded/legacy yang masih dipakai.
- **Audit & ganti ikon yang kurang pas.** Telusuri semua `Icons.` di proyek;
  samakan maknanya dan gayanya. Contoh pemetaan yang disarankan (sesuaikan):
  Kelola User → `people_alt_rounded`, Pengumuman → `campaign_rounded`,
  Absensi → `fingerprint_rounded`, Persetujuan → `fact_check_rounded`,
  Kasir/Keuangan → `storefront_rounded`/`point_of_sale_rounded`,
  Payroll → `payments_rounded`, Statistik → `insights_rounded`,
  Input Poin → `star_rounded`, Stok → `inventory_2_rounded`,
  Hutang/Piutang → `account_balance_wallet_rounded`.
- **Tile ikon seragam.** Tiap ikon menu duduk dalam "tile" membulat berwarna
  lembut (soft-tint) dengan ukuran, radius, dan padding yang SAMA di semua grid.
- **(Opsional)** Jika ingin ikon lebih bermerek, pertimbangkan satu set ikon
  (mis. paket `lucide_icons` / `phosphor_flutter`) — tapi kalau dipakai, pakai
  **satu set saja** untuk seluruh app, jangan campur dengan Material. Tandai ini
  keputusan opsional; default brief: `Icons.*_rounded`.

---

## 🧩 Komponen bersama yang harus ada di `u_kit.dart` (Fase 1)
Bangun ini dulu, lalu semua layar memakainya:
- **`UGlassHero`** — kartu hero kaca (resep di atas), param `accent`.
- **`UGlassCard`** — kartu kaca ringan untuk sub-panel (boleh tanpa blur).
- **`UCard`** — kartu putih standar (radius, padding, shadow seragam) untuk list.
- **`UMenuTile`** — tile menu grid (ikon rounded dalam tile soft-tint + label),
  dengan animasi scale saat ditekan.
- **`UShortcutChip`** — chip "Akses Cepat" horizontal, seragam dgn `UMenuTile`.
- **`UStatTile`** — tile metrik kecil (angka besar + label redup), varian untuk
  di atas kaca (teks putih) dan di atas putih (teks gelap).
- **`USectionHeader`** — judul section + aksi opsional ("Lihat Semua").
- **`UAppScaffold`** — kerangka halaman seragam: background gradient navy di
  area atas → terang di bawah, padding konsisten, `RefreshIndicator`.
- **`USkeleton`** — placeholder shimmer untuk loading.
- **`UEmptyState`** — tampilan "data kosong" yang rapi (ikon + pesan).
- **`UPrimaryButton` / `USecondaryButton`** — tombol seragam (tinggi, radius,
  state tekan, state disabled/loading).
- **`UBottomNav`** (jika app pakai bottom nav) — kaca melayang, ikon rounded,
  indikator aktif konsisten.

> Setelah komponen ini ada, "menyeragamkan" tiap layar = mengganti widget lama
> dengan komponen ini. Itu inti pekerjaannya.

---

## 📱 Cakupan per ROLE (kerjakan semuanya)

### A. HOME (ketiga role) — `home_page.dart`
- Satukan ketiga kartu hero (`_AdminOverviewCard`, `_OwnerBusinessCard`,
  `_UserOverviewCard`) ke **`UGlassHero`** dengan warna aksen per role
  (cyan/amber/hijau). Terapkan resep glass yang benar (fill transparan + blob
  warna + blur) — perbaiki yang sekarang masih pakai fill navy pekat & orb putih.
- Akses Cepat → `UShortcutChip`; Menu Utama → `UMenuTile` (grid seragam).
- Aktifkan `_entryCtrl` untuk animasi masuk bertahap (header → akses cepat →
  menu). Tambahkan `USkeleton` saat `_dashLoading`.
- Header: gradient navy, greeting, tanggal (`UGlassPill`), tombol notifikasi &
  logout seragam.

### B. Role KARYAWAN (prioritas UX: cepat & jelas)
Layar yang perlu diseragamkan (sesuaikan dgn file nyata):
- **Home karyawan** — hero kaca hijau berisi status hari ini; **tombol "Absen
  Sekarang" harus dominan** (tombol besar, jelas), dan state "Sudah Absen"
  terbaca jelas.
- **Absensi** (`attendance_page.dart`, `admin_submit_attendance_page.dart` untuk
  alur terkait) — form/aksi absen rapi, foto & lokasi (jika ada) tampil bersih,
  umpan balik sukses jelas.
- **Slip gaji / Payroll (tampilan karyawan)** — kartu ringkas, angka jelas.
- **Poin** (`points` / Input Poin tampilan karyawan) — tampilan skor rapi.
- **Pengumuman** (`announcements`) — list kartu `UCard` + `UEmptyState`.
- **Profil / Pengaturan** — konsisten.
- **Lupa password** (`forgot_password_page.dart`) — form bersih, 3 langkah OTP
  jelas.

### C. Role ADMIN
- **Home admin** — hero kaca cyan (sudah jadi acuan glass).
- **Kelola User** — list `UCard`, avatar, aksi; form tambah/edit seragam.
- **Persetujuan Absensi** — list approval rapi, aksi setuju/tolak jelas.
- **Pengumuman (kelola)** — buat/edit seragam.
- **Absensi (kelola)** & rekap.
- **Input Poin** — form seragam.
- **Statistik** — lihat bagian D (chart).

### D. Role OWNER (banyak angka & chart)
- **Home owner** — hero kaca amber; metrik (`_OwnerMainMetric`,
  `_OwnerMiniMetric`) → `UStatTile` seragam, nominal Rp `maxLines:1`+ellipsis.
- **Statistik / Insight / AI Review** (`finance_*`, `statistik`) — **standarkan
  chart**: satu palet warna, grid halus, label jelas, tooltip konsisten. Kartu
  chart pakai `UCard`. (Jika belum pakai, pertimbangkan `fl_chart` — satu library
  chart saja untuk seluruh app.)
- **Keuangan** (`finance_kasir`, `finance_debt`, `finance_expense`,
  `finance_stock`, `finance_report`, `finance_margin_report`,
  `finance_shrinkage_report`, `finance_trip*`, `finance_mitra*`,
  `finance_customer_profitability`, `finance_hpp_diagnostics`) — seragamkan
  SEMUA: kartu, tabel, form input, warna status (hijau=masuk, merah=keluar),
  angka Rp rata kanan & konsisten.
- **Invoice / Nota** (`invoice_page`, `invoice_print_page`, `nota_detail`) —
  tampilan rapi; layar cetak biarkan fungsinya, rapikan tampilannya.

> Catatan: daftar file di atas dari struktur `umgap_mobile/lib`. Codex harus
> men-scan folder `lib` dan memastikan **tidak ada layar yang terlewat** —
> termasuk dialog, bottom sheet, dan empty/error state.

---

## 🎛️ Konsistensi yang wajib dicek di tiap layar (checklist mikro)
- [ ] Background & header mengikuti `UAppScaffold`.
- [ ] Radius, spasi, border, shadow lewat token (tidak ada angka liar).
- [ ] Ikon `*_rounded` dalam tile soft-tint seragam.
- [ ] Kartu memakai `UCard`/`UGlassCard`/`UGlassHero` — bukan container ad-hoc.
- [ ] Tombol memakai `UPrimaryButton`/`USecondaryButton` (state tekan & loading).
- [ ] Loading → `USkeleton`; kosong → `UEmptyState`.
- [ ] Teks memakai skala `UText` (judul/isi/caption konsisten).
- [ ] Warna status konsisten (sukses/hijau, bahaya/merah, info/biru, amber).
- [ ] Nominal Rp & angka: format konsisten, tidak overflow.
- [ ] Transisi/animasi halus & tidak berlebihan.

---

## 🗺️ Rencana eksekusi bertahap (kerjakan berurutan, "sampai kelar")
**Fase 0 — Persiapan.** Scan `lib`, daftar semua layar & role-nya, baca
`u_kit.dart`. Catat inkonsistensi (ikon, warna, radius) jadi daftar kerja.

**Fase 1 — Fondasi design system.** Bangun semua komponen bersama di
`u_kit.dart` (daftar di atas) + resep glass. Ini pondasi semua fase berikut.

**Fase 2 — Home ketiga role.** Terapkan `UGlassHero` + komponen baru di
`home_page.dart`. Ini "wajah" aplikasi — selesaikan dulu agar standar visual
terlihat.

**Fase 3 — Role Karyawan.** Seragamkan semua layar karyawan (prioritas tombol
Absen & alur harian).

**Fase 4 — Role Admin.** Seragamkan semua layar admin.

**Fase 5 — Role Owner & Keuangan.** Seragamkan semua layar finance + standarkan
chart.

**Fase 6 — Poles & QA.** Audit ulang pakai checklist mikro di SETIAP layar,
rapikan dialog/bottom sheet/empty state yang terlewat, `flutter analyze` bersih,
uji ketiga role end-to-end.

> Setelah tiap fase: pastikan build jalan & tidak ada regresi fungsi sebelum
> lanjut. Jangan loncat fase.

---

## ✅ Definition of Done (keseluruhan)
- [ ] Komponen bersama di `u_kit.dart` lengkap & dipakai di semua layar.
- [ ] Ketiga role terlihat satu kesatuan (glass hero + kartu + ikon seragam).
- [ ] Semua ikon `*_rounded` & konsisten; tidak ada ikon jadul tersisa.
- [ ] Tidak ada layar/dialog/empty-state yang masih bergaya lama.
- [ ] Glass benar-benar "frosted" (fill transparan + blob + blur), bukan flat.
- [ ] `BackdropFilter` hanya di hero; scroll mulus tanpa jank.
- [ ] Semua fungsi, data, routing tetap jalan (tanpa regresi).
- [ ] `flutter analyze` bersih; build sukses.

## Yang perlu Andree konfirmasi sebelum Codex mulai
- **[KONFIRMASI]** Warna aksen per role tetap beda (cyan/amber/hijau) atau mau
  satu warna aksen seragam?
- **[KONFIRMASI]** Perlu **dark mode** juga, atau cukup tema terang + hero navy?
- **[KONFIRMASI]** Ikon: cukup `Icons.*_rounded`, atau mau pakai set bermerek
  (lucide/phosphor) untuk seluruh app?
- **[KONFIRMASI]** Library chart untuk owner/statistik: `fl_chart` boleh
  ditambahkan, atau sudah ada library tertentu yang harus dipakai?
- **[OPSIONAL]** Ada 1–2 warna brand resmi UMGAP yang wajib dipakai? Sebutkan
  hex-nya biar palet diselaraskan.
