# Rencana Overhaul UI/UX WEB UMGAP — Responsif (Desktop · Tablet · Mobile)

> Brief untuk Codex. Target: **versi WEB UMGAP** (`umgap-ai.my.id`) yang dirender
> **Flask/Jinja** (HTML/CSS/JS), backend Flask/Gunicorn/Nginx + PostgreSQL.
> Tujuan: merombak SELURUH tampilan web agar **modern, seragam, premium, dan
> benar-benar responsif** — dengan layout yang menyesuaikan **desktop, tablet,
> dan mobile** — untuk ketiga role (admin, karyawan, owner). Kerjakan **sampai
> tuntas** mengikuti fase di bagian akhir.
> Bahasa desain: bersih, premium, frosted-glass ala iOS di atas tema navy —
> konsisten dengan gaya project web lain milik user.

---

## ⚠️ PENTING: ini WEB, bukan Flutter
Brief ini HANYA untuk web (template Jinja + CSS + JS). JANGAN menyentuh
`umgap_mobile/` (aplikasi Flutter). Jangan mengubah logika Python/route/handler;
perubahan bersifat **presentational** (template, CSS, JS ringan).

## Langkah 0 — Deteksi struktur dulu (wajib)
Sebelum apa pun, scan dan laporkan:
- Folder template (mis. `templates/`), daftar semua `.html` + role pemakainya.
- Folder static (mis. `static/css`, `static/js`, `static/img`).
- Apakah ada base template (`base.html`/layout) & blok `{% block %}` yang dipakai
  ulang, atau tiap halaman berdiri sendiri (copy-paste).
- Apakah pakai CSS framework (Bootstrap/Tailwind/dsb) atau CSS tangan.
- Bagaimana aset di-include & apakah ada bundling.
Hasil scan ini menentukan seberapa besar pekerjaan — laporkan sebelum lanjut.

---

## 🎯 Prinsip desain (berlaku semua halaman & semua ukuran layar)
1. **Satu sistem, satu rasa.** Semua halaman memakai komponen & token yang sama:
   warna, radius, spasi, bayangan, tipografi, ikon. Tidak ada halaman "beda zaman".
2. **Responsif sungguhan, bukan sekadar menciut.** Layout benar-benar BERBEDA
   per ukuran (lihat bagian Responsif), bukan cuma elemen yang mengecil.
3. **Premium & tenang.** Frosted glass untuk elemen hero/penting, gradient halus,
   sudut membulat, bayangan lembut, banyak ruang kosong.
4. **Hierarki jelas.** Angka/aksi penting menonjol; pendukung redup.
5. **Cepat & ringan.** CSS rapi, JS seperlunya, tidak berat di HP.

---

## 📐 Responsif: tiga mode layout (INI INTI PERMINTAAN)
Tetapkan breakpoint baku dan pakai konsisten (contoh, sesuaikan):
- **Mobile** `< 768px`
- **Tablet** `768px – 1024px`
- **Desktop** `> 1024px`

Perbedaan layout per mode:

**Desktop (> 1024px)**
- **Sidebar navigasi tetap** di kiri (ikon + label), konten di kanan.
- Konten multi-kolom: grid kartu 3–4 kolom; tabel lebar penuh.
- Topbar ramping (judul halaman, search, profil, notifikasi).
- Dashboard: hero + grid metrik + chart berdampingan.

**Tablet (768–1024px)**
- **Sidebar menciut jadi ikon saja** (rail) atau bisa di-collapse.
- Grid kartu 2 kolom; tabel tetap, tapi kolom non-penting bisa disembunyikan.
- Topbar tetap.

**Mobile (< 768px)**
- **Sidebar jadi drawer** (muncul saat tombol hamburger ditekan) ATAU
  **bottom navigation** untuk menu utama (pilih satu, konsisten).
- Semua jadi **1 kolom**; kartu menumpuk vertikal.
- **Tabel → kartu**: baris tabel berubah jadi kartu-kartu bertumpuk (jangan
  scroll horizontal yang menyiksa). Atau tabel dengan scroll-x yang rapi untuk
  data yang memang harus tabular.
- Tombol aksi utama lebar penuh; target sentuh ≥ 44px.
- Form: field full-width, label jelas.

> Pendekatan: **mobile-first CSS** (tulis dasar untuk mobile, lalu `@media
> (min-width: ...)` menambah untuk tablet & desktop). Uji ketiganya.

---

## 🎨 Design system web (bangun sekali, pakai di semua halaman) — Fase 1
Buat satu file CSS pusat (mis. `static/css/umgap.css`) berisi **design tokens**
(CSS custom properties) + komponen. Jangan hardcode warna/ukuran acak di tiap
halaman.

**Tokens (contoh — sesuaikan ke brand):**
```css
:root{
  /* warna */
  --navy-900:#0B2246; --navy-700:#153E75; --bg:#F4F7FB; --surface:#FFFFFF;
  --accent-cyan:#22D3EE; --accent-amber:#F59E0B; --accent-green:#22C55E;
  --accent-blue:#3B82F6; --accent-violet:#8B5CF6;
  --text:#0F172A; --text-muted:#64748B; --danger:#EF4444; --success:#22C55E;
  /* radius & spasi */
  --r-sm:10px; --r-md:16px; --r-lg:24px; --r-pill:999px;
  --s-1:4px; --s-2:8px; --s-3:12px; --s-4:16px; --s-5:24px; --s-6:32px;
  /* shadow */
  --shadow-sm:0 1px 3px rgba(2,8,23,.06);
  --shadow-md:0 8px 24px rgba(2,8,23,.10);
  --shadow-lg:0 20px 48px rgba(2,8,23,.16);
  /* font */
  --font: "Inter", system-ui, -apple-system, sans-serif;
}
```
Sertakan **dark mode** opsional via `:root[data-theme="dark"]` (lihat konfirmasi).

**Komponen CSS yang wajib ada** (class reusable, dipakai lewat include Jinja):
- `.glass-hero` — kartu hero kaca (resep di bawah), varian warna per role.
- `.card` — kartu putih standar (radius, padding, shadow).
- `.stat-tile` — metrik (angka besar + label redup).
- `.menu-tile` — tile menu (ikon dalam kotak soft-tint + label).
- `.btn`, `.btn-primary`, `.btn-secondary`, `.btn-ghost` — tombol seragam
  (state hover/active/disabled/loading).
- `.table` → responsif (desktop tabel, mobile jadi kartu — pakai teknik
  `data-label` + CSS, atau dua markup dengan `hidden`).
- `.badge` status (sukses/bahaya/info/amber).
- `.input`, `.form-row`, `.form-label` — form seragam.
- `.sidebar`, `.rail`, `.drawer`, `.topbar`, `.bottom-nav` — navigasi responsif.
- `.skeleton` — loading shimmer. `.empty-state` — data kosong rapi.
- `.section-header` — judul + aksi.

---

## 🧊 Resep frosted glass web (acuan baku)
Supaya tidak flat: isi transparan + warna di belakang + blur.
```css
.glass-hero{
  position:relative; border-radius:var(--r-lg); overflow:hidden;
  box-shadow:var(--shadow-lg);
}
.glass-hero::before{ /* blob warna di belakang -> jadi "frost" saat diblur */
  content:""; position:absolute; inset:-40px;
  background:
    radial-gradient(120px 120px at 15% 10%, var(--accent) 0%, transparent 60%),
    radial-gradient(140px 140px at 85% 20%, var(--accent-violet) 0%, transparent 60%),
    radial-gradient(140px 140px at 60% 110%, var(--accent-blue) 0%, transparent 60%);
  filter:saturate(1.1);
}
.glass-hero > .glass-layer{ /* lapisan kaca */
  position:relative; backdrop-filter:blur(26px); -webkit-backdrop-filter:blur(26px);
  background:linear-gradient(135deg, rgba(255,255,255,.16), rgba(255,255,255,.05));
  border:1px solid rgba(255,255,255,.30);
  border-radius:var(--r-lg); padding:var(--s-5); color:#fff;
}
```
Aksen per role via `--accent`: **admin = cyan, owner = amber, karyawan = hijau.**
Catatan: `backdrop-filter` berat — pakai di hero saja, bukan tiap kartu.

---

## 🎨 Ikonografi (perbarui yang jadul)
- Pakai **satu set ikon modern** untuk seluruh web — disarankan **Lucide** atau
  **Phosphor** (SVG, ringan, konsisten) via CDN/inline SVG. Jangan campur banyak
  set. Ganti emoji/ikon lama yang tidak seragam.
- Tiap ikon menu duduk dalam kotak membulat soft-tint, ukuran & radius sama.
- Pemetaan saran: Kelola User → `users`, Pengumuman → `megaphone`,
  Absensi → `fingerprint`, Persetujuan → `clipboard-check`,
  Kasir/Keuangan → `store`/`wallet`, Payroll → `banknote`,
  Statistik → `bar-chart-3`, Poin → `star`, Stok → `boxes`,
  Hutang/Piutang → `scale`, Nota/Invoice → `receipt`.

---

## 📊 Chart (untuk owner/statistik)
- Pakai **satu library chart** untuk seluruh web (mis. **Chart.js** atau
  **ApexCharts** via CDN). Jangan campur.
- Standarkan: satu palet warna (dari tokens), grid halus, tooltip konsisten,
  label jelas, responsif (chart ikut mengecil & tetap terbaca di mobile).
- Kartu chart pakai `.card`.

---

## 📱 Cakupan per ROLE (kerjakan semua halaman)
> Codex scan `templates/` untuk daftar pasti. Perkiraan berdasarkan fitur UMGAP:

### Umum (semua role)
- **Login** & **Lupa Password (OTP-WA)** — layout bersih, center card, responsif.
- **Base layout** — sidebar/topbar/drawer/bottom-nav responsif (satu base,
  dipakai semua halaman).
- **Dashboard** — hero kaca per role + grid metrik + akses cepat.

### Role KARYAWAN
- Dashboard karyawan (hero hijau, status hari ini, tombol **Absen** dominan).
- Absensi (form/aksi, foto+lokasi jika ada, umpan balik sukses).
- Slip gaji / payroll (tampilan karyawan).
- Poin / riwayat poin.
- Pengumuman.
- Profil / ganti password.

### Role ADMIN
- Dashboard admin (hero cyan).
- Kelola User (tabel responsif → kartu di mobile; form tambah/edit).
- Persetujuan Absensi (list approval, aksi setuju/tolak).
- Kelola Pengumuman (buat/edit).
- Kelola Absensi & rekap.
- Input Poin.

### Role OWNER (banyak data & chart)
- Dashboard owner (hero amber, metrik Rp rapi).
- Statistik / Insight / AI Review (chart terstandar).
- Keuangan: kasir, hutang, pengeluaran, stok, laporan, margin, susut (shrinkage),
  trip, mitra, profitabilitas pelanggan, HPP diagnostics — **seragamkan semua**
  (kartu, tabel responsif, form, warna status, angka Rp rata kanan konsisten).
- Invoice / Nota + halaman cetak (rapikan tampilan; **sediakan CSS `@media print`
  khusus** agar hasil cetak nota bersih & benar).

---

## ✅ Checklist mikro tiap halaman
- [ ] Memakai base layout + navigasi responsif (bukan markup sendiri-sendiri).
- [ ] Warna/radius/spasi/shadow lewat tokens (tidak ada nilai liar).
- [ ] Ikon dari satu set modern, dalam tile soft-tint seragam.
- [ ] Kartu `.card`/`.glass-hero`; tombol `.btn-*`; form `.input`.
- [ ] **Diuji di 3 ukuran**: mobile, tablet, desktop — tidak ada overflow,
      teks kepotong, atau tombol ketimpa.
- [ ] Tabel: tabel di desktop, kartu/scroll rapi di mobile.
- [ ] Loading `.skeleton`; kosong `.empty-state`.
- [ ] Angka Rp konsisten; status berwarna konsisten.
- [ ] Target sentuh ≥ 44px di mobile.

---

## 🗺️ Rencana eksekusi bertahap (sampai kelar)
**Fase 0 — Scan & laporkan** struktur template/static (Langkah 0).
**Fase 1 — Fondasi:** buat `umgap.css` (tokens + komponen + resep glass + grid
responsif) dan **base layout responsif** (sidebar/topbar/drawer/bottom-nav).
**Fase 2 — Login + Dashboard ketiga role** (wajah aplikasi).
**Fase 3 — Role Karyawan** (prioritas tombol Absen & alur harian).
**Fase 4 — Role Admin.**
**Fase 5 — Role Owner & Keuangan** (+ standar chart + CSS print nota).
**Fase 6 — Poles & QA:** audit tiap halaman pakai checklist mikro di 3 ukuran
layar, rapikan dialog/modal/empty-state, pastikan tidak ada regresi fungsi.

> Setelah tiap fase: pastikan semua route tetap jalan (render tanpa error) &
> tidak ada fungsi yang rusak sebelum lanjut.

---

## ✅ Definition of Done
- [ ] `umgap.css` + base layout responsif jadi fondasi SEMUA halaman.
- [ ] Ketiga role & semua halaman seragam (glass hero + kartu + ikon + nav sama).
- [ ] **Benar-benar responsif**: layout desktop/tablet/mobile berbeda & rapi,
      diuji di ketiganya.
- [ ] Ikon modern seragam; tidak ada ikon/emoji jadul tersisa.
- [ ] Glass benar-benar frosted (transparan + blob + blur), bukan flat.
- [ ] Chart terstandar; nota punya CSS print yang benar.
- [ ] Semua route/fungsi tetap jalan (tanpa regresi); tidak menyentuh Flutter.

## Yang perlu Andree konfirmasi sebelum Codex mulai
- **[KONFIRMASI]** Warna aksen per role tetap beda (cyan/amber/hijau) atau satu
  warna seragam?
- **[KONFIRMASI]** Perlu **dark mode** juga, atau terang saja?
- **[KONFIRMASI]** Navigasi mobile: **drawer (hamburger)** atau **bottom nav**?
- **[KONFIRMASI]** Set ikon: **Lucide** atau **Phosphor**? Library chart:
  **Chart.js** atau **ApexCharts**?
- **[KONFIRMASI]** Boleh pakai **Tailwind CSS**, atau tetap **CSS tangan**
  (umgap.css)? (Tailwind mempercepat responsif; CSS tangan lebih ringan tanpa
  build step.)
- **[OPSIONAL]** Ada warna brand resmi UMGAP (hex) yang wajib dipakai?
