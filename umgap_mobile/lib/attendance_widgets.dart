import 'dart:io';

import 'package:flutter/material.dart';

import 'u_kit.dart';

// ════════════════════════════════════════════════════════════════════
//  Komponen absensi bersama -- dipakai halaman absen karyawan, absen
//  admin sendiri, input absen karyawan, persetujuan, dan riwayat, supaya
//  kelimanya satu gaya. Murni tampilan: semua data & aksi dari pemanggil.
// ════════════════════════════════════════════════════════════════════

// Warna kode status/tipe dari API (ONTIME, LATE, PENDING, ...).
Color attendanceColor(String code) {
  final c = code.toUpperCase();
  if (c.contains('ONTIME') || c.contains('APPROVED') || c.contains('PRESENT')) return UColors.success;
  if (c.contains('LATE')) return UColors.warning;
  if (c.contains('SICK')) return UColors.pink;
  if (c.contains('ABSENT') || c.contains('REJECTED')) return UColors.danger;
  if (c.contains('LEAVE')) return UColors.info;
  if (c.contains('PENDING')) return UColors.purple;
  return UColors.textSoft;
}

IconData attendanceIcon(String code) {
  final c = code.toUpperCase();
  if (c.contains('LATE')) return Icons.schedule_rounded;
  if (c.contains('SICK')) return Icons.medical_services_rounded;
  if (c.contains('ABSENT')) return Icons.cancel_rounded;
  if (c.contains('LEAVE')) return Icons.beach_access_rounded;
  return Icons.fingerprint_rounded;
}

// Kode API -> bahasa yang dibaca pengguna. Kode tak dikenal tampil apa adanya.
String attendanceLabel(String code) => const {
  'ONTIME': 'Tepat Waktu',
  'PRESENT': 'Hadir',
  'LATE': 'Terlambat',
  'SICK': 'Sakit',
  'LEAVE': 'Izin',
  'ABSENT': 'Tidak Hadir',
  'PENDING': 'Menunggu',
  'APPROVED': 'Disetujui',
  'REJECTED': 'Ditolak',
}[code.toUpperCase()] ?? code;

// ── Pilihan tipe kehadiran ───────────────────────────────────────────
// [types]: [{value, label, icon, color}]
class AttendanceTypePicker extends StatelessWidget {
  final List<Map<String, dynamic>> types;
  final String selected;
  final ValueChanged<String> onChanged;

  const AttendanceTypePicker({
    super.key,
    required this.types,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < types.length; i++) ...[
        if (i > 0) const SizedBox(width: USpace.sm),
        Expanded(child: _option(context, types[i])),
      ],
    ],
  );

  Widget _option(BuildContext context, Map<String, dynamic> t) {
    final label = t['label'] as String;
    final color = t['color'] as Color;
    final sel = t['value'] == selected;
    final style = TextStyle(
      color: sel ? Colors.white : UColors.textMid,
      fontSize: 10.5, fontWeight: FontWeight.w700, height: 1.2,
    );
    return Semantics(
      selected: sel,
      child: UPressable(
        onTap: () => onChanged(t['value'] as String),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 60 + MediaQuery.textScalerOf(context).scale(10.5) * 2.4,
          padding: const EdgeInsets.symmetric(horizontal: USpace.xs, vertical: USpace.sm + 2),
          decoration: BoxDecoration(
            color: sel ? color : UColors.inputBg,
            borderRadius: BorderRadius.circular(URadius.md),
            boxShadow: sel ? UShadow.lg(color) : null,
          ),
          child: Column(children: [
            Icon(t['icon'] as IconData, color: sel ? Colors.white : color, size: 26),
            const SizedBox(height: USpace.sm),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown, alignment: Alignment.topCenter,
                child: Text(label.replaceAll(' ', '\n'),
                    textAlign: TextAlign.center, style: style),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── Kartu langkah bernomor ───────────────────────────────────────────
class AttendanceStepCard extends StatelessWidget {
  final int step;
  final String title;
  final bool done;
  final Widget child;

  const AttendanceStepCard({
    super.key,
    required this.step,
    required this.title,
    required this.done,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => UCard(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 28, height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: done ? UColors.success : UColors.primary,
            shape: BoxShape.circle,
          ),
          child: done
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 17)
              : Text('$step', style: const TextStyle(color: Colors.white,
                  fontSize: 13, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: USpace.sm + 2),
        Expanded(child: Text(title, style: UText.h5)),
      ]),
      const SizedBox(height: USpace.md + 2),
      child,
    ]),
  );
}

// ── Tombol kirim + daftar syarat, menempel di bawah layar ───────────
class AttendanceSubmitBar extends StatelessWidget {
  final bool hasLocation;
  final bool hasSelfie;
  final bool loading;
  final VoidCallback onSubmit;

  const AttendanceSubmitBar({
    super.key,
    required this.hasLocation,
    required this.hasSelfie,
    required this.loading,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final ready = hasLocation && hasSelfie;
    return UBottomBar(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          _check('Lokasi GPS', hasLocation),
          const SizedBox(width: USpace.base),
          _check('Foto selfie', hasSelfie),
        ]),
        const SizedBox(height: USpace.sm + 2),
        UPrimaryButton(
          label: ready ? 'Kirim Absensi' : 'Lengkapi data dulu',
          icon: ready ? Icons.fingerprint_rounded : Icons.lock_rounded,
          color: ready ? UColors.success : UColors.textSoft,
          height: 56,
          loading: loading,
          onPressed: onSubmit,
        ),
      ]),
    );
  }

  Widget _check(String label, bool done) => Flexible(
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          size: 17, color: done ? UColors.success : UColors.textLight),
      const SizedBox(width: USpace.xs + 2),
      Flexible(
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: UText.caption.copyWith(
                color: done ? UColors.success : UColors.textMid,
                fontWeight: FontWeight.w700)),
      ),
    ]),
  );
}

// ── Form absen (checkout + tipe + lokasi + selfie + catatan) ─────────
class AttendanceForm extends StatelessWidget {
  final List<Map<String, dynamic>> types;
  final String selectedType;
  final ValueChanged<String> onType;
  final TextEditingController noteController;

  final bool hasLocation;
  final bool locationLoading;
  final String locationText;
  final VoidCallback onLocation;

  final File? selfie;
  final VoidCallback onSelfie;
  final VoidCallback onClearSelfie;

  final bool canCheckout;
  final String? checkoutTime;
  final bool checkoutLoading;
  final VoidCallback onCheckout;

  const AttendanceForm({
    super.key,
    required this.types,
    required this.selectedType,
    required this.onType,
    required this.noteController,
    required this.hasLocation,
    required this.locationLoading,
    required this.locationText,
    required this.onLocation,
    required this.selfie,
    required this.onSelfie,
    required this.onClearSelfie,
    required this.canCheckout,
    required this.checkoutTime,
    required this.checkoutLoading,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: USpace.md);
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(USpace.base),
      children: [
        _checkoutCard(),
        gap,
        AttendanceStepCard(
          step: 1, title: 'Tipe Kehadiran', done: true,
          child: AttendanceTypePicker(
              types: types, selected: selectedType, onChanged: onType),
        ),
        gap,
        AttendanceStepCard(
          step: 2, title: 'Lokasi GPS', done: hasLocation, child: _location()),
        gap,
        AttendanceStepCard(
          step: 3, title: 'Foto Selfie', done: selfie != null, child: _selfie()),
        gap,
        AttendanceStepCard(
          step: 4, title: 'Catatan (Opsional)', done: true,
          child: UField(
            controller: noteController, label: '', maxLines: 3,
            hint: 'Contoh: macet, izin keluarga, dll…',
          ),
        ),
      ],
    );
  }

  Widget _checkoutCard() {
    final done = checkoutTime != null;
    return UListItem(
      icon: Icons.logout_rounded,
      iconColor: canCheckout ? UColors.success : UColors.textSoft,
      title: 'Check-out',
      subtitle: !canCheckout
          ? 'Absen masuk dulu & tunggu disetujui admin'
          : done
              ? 'Sudah check-out jam ${uTimeLabel(checkoutTime!)}'
              : 'Kamu sudah absen masuk hari ini',
      trailing: UTonalButton(
        label: done ? 'Perbarui' : 'Check-out',
        color: UColors.success,
        loading: checkoutLoading,
        onTap: canCheckout && !checkoutLoading ? onCheckout : null,
      ),
    );
  }

  Widget _location() {
    final color = locationLoading
        ? UColors.primary
        : hasLocation ? UColors.success : UColors.warning;
    return Column(children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(USpace.md),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(URadius.md),
        ),
        child: Row(children: [
          if (locationLoading)
            UPulse(child: UIconTile(Icons.location_searching_rounded, color: color, size: 40))
          else
            UIconTile(
              hasLocation ? Icons.location_on_rounded : Icons.location_off_rounded,
              color: color, size: 40,
            ),
          const SizedBox(width: USpace.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                locationLoading
                    ? 'Mengambil lokasi…'
                    : hasLocation ? 'Lokasi berhasil diambil' : 'Lokasi belum diambil',
                style: UText.h5.copyWith(fontSize: 13, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                hasLocation ? locationText : 'Aktifkan GPS lalu tekan tombol di bawah',
                style: UText.caption,
              ),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: USpace.sm + 2),
      USecondaryButton(
        label: locationLoading
            ? 'Mengambil lokasi…'
            : hasLocation ? 'Perbarui Lokasi' : 'Ambil Lokasi GPS',
        icon: Icons.my_location_rounded,
        height: 46,
        onPressed: locationLoading ? null : onLocation,
      ),
    ]);
  }

  Widget _selfie() {
    if (selfie == null) {
      return UPressable(
        onTap: onSelfie,
        scale: 0.98,
        child: Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            color: UColors.inputBg,
            borderRadius: BorderRadius.circular(URadius.md),
          ),
          child: CustomPaint(
            painter: _ViewfinderPainter(),
            child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              UIconTile(Icons.camera_front_rounded, size: 60, circle: true),
              SizedBox(height: USpace.md),
              Text('Tap untuk ambil selfie', style: UText.h5),
              SizedBox(height: 2),
              Text('Gunakan kamera depan', style: UText.caption),
            ]),
          ),
        ),
      );
    }
    return Column(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(URadius.md),
        child: Stack(children: [
          Image.file(selfie!, height: 240, width: double.infinity, fit: BoxFit.cover),
          const Positioned(
            bottom: USpace.md, left: USpace.md,
            child: _PhotoTag(icon: Icons.check_rounded, label: 'Foto siap'),
          ),
          Positioned(
            top: USpace.sm, right: USpace.sm,
            child: UPressable(
              onTap: onClearSelfie,
              scale: 0.9,
              child: Container(
                width: 36, height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: UColors.navy.withValues(alpha: 0.65), shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
              ),
            ),
          ),
        ]),
      ),
      const SizedBox(height: USpace.sm + 2),
      USecondaryButton(label: 'Ganti Foto', icon: Icons.camera_alt_rounded,
          height: 46, onPressed: onSelfie),
    ]);
  }
}

class _PhotoTag extends StatelessWidget {
  final IconData icon;
  final String label;
  const _PhotoTag({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: USpace.md, vertical: 6),
    decoration: BoxDecoration(
      color: UColors.success, borderRadius: BorderRadius.circular(URadius.full)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: Colors.white, size: 15),
      const SizedBox(width: USpace.xs),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 12,
          fontWeight: FontWeight.w700)),
    ]),
  );
}

// Empat siku ala jendela bidik kamera
class _ViewfinderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = UColors.primary.withValues(alpha: 0.40)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const m = USpace.base, l = 22.0;
    for (final (x, y, dx, dy) in [
      (m, m, l, l),
      (s.width - m, m, -l, l),
      (m, s.height - m, l, -l),
      (s.width - m, s.height - m, -l, -l),
    ]) {
      canvas.drawLine(Offset(x, y), Offset(x + dx, y), p);
      canvas.drawLine(Offset(x, y), Offset(x, y + dy), p);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Kartu satu catatan absensi ───────────────────────────────────────
// Nilai kosong boleh berupa '-' seperti yang dikembalikan readValue().
class AttendanceLogCard extends StatelessWidget {
  final String? name;      // diisi di daftar admin; null = riwayat sendiri
  final String type;
  final String status;
  final String date;
  final String checkin;
  final String checkout;
  final bool checkoutAuto;
  final String? sentAt;    // waktu pengajuan, di halaman persetujuan
  final String note;
  final String photoUrl;
  final String mapUrl;
  final void Function(String url)? onMap;
  final Widget? actions;

  const AttendanceLogCard({
    super.key,
    this.name,
    required this.type,
    required this.status,
    required this.date,
    this.checkin = '-',
    this.checkout = '-',
    this.checkoutAuto = false,
    this.sentAt,
    this.note = '-',
    this.photoUrl = '-',
    this.mapUrl = '-',
    this.onMap,
    this.actions,
  });

  static bool _has(String v) => v.isNotEmpty && v != '-';

  @override
  Widget build(BuildContext context) {
    final typeColor = attendanceColor(type);
    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.md),
      child: UCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            name != null
                ? UAvatar(name: name!)
                : UIconTile(attendanceIcon(type), color: typeColor),
            const SizedBox(width: USpace.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name ?? attendanceLabel(type),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: UText.h5),
                const SizedBox(height: 2),
                Text(uDateLabel(date), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: UText.caption),
              ]),
            ),
            const SizedBox(width: USpace.sm),
            if (_has(status))
              UBadge(attendanceLabel(status), color: attendanceColor(status)),
          ]),
          const SizedBox(height: USpace.md),
          Wrap(spacing: USpace.sm, runSpacing: USpace.sm, children: [
            if (name != null && _has(type))
              _Info(attendanceIcon(type), attendanceLabel(type), typeColor),
            if (_has(checkin))
              _Info(Icons.login_rounded, 'Masuk ${uTimeLabel(checkin)}', UColors.primary),
            if (_has(checkout))
              _Info(Icons.logout_rounded,
                  'Pulang ${uTimeLabel(checkout)}${checkoutAuto ? ' (otomatis)' : ''}',
                  UColors.teal),
            if (sentAt != null && _has(sentAt!))
              _Info(Icons.send_rounded, 'Dikirim ${uTimeLabel(sentAt!)}', UColors.primary),
          ]),
          if (_has(note)) ...[
            const SizedBox(height: USpace.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(USpace.md),
              decoration: BoxDecoration(
                color: UColors.surface,
                borderRadius: BorderRadius.circular(URadius.sm),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.sticky_note_2_rounded, size: 16, color: UColors.textSoft),
                const SizedBox(width: USpace.sm),
                Expanded(child: Text(note, style: UText.bodyS)),
              ]),
            ),
          ],
          if (_has(photoUrl)) ...[
            const SizedBox(height: USpace.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(URadius.md),
              child: Image.network(
                photoUrl, height: 180, width: double.infinity, fit: BoxFit.cover,
                loadingBuilder: (_, child, p) => p == null
                    ? child
                    : const USkeleton(width: double.infinity, height: 180),
                errorBuilder: (_, __, ___) => Container(
                  height: 96,
                  width: double.infinity,
                  color: UColors.inputBg,
                  child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.broken_image_rounded, color: UColors.textLight, size: 28),
                    SizedBox(height: USpace.xs),
                    Text('Foto tidak bisa dimuat', style: UText.caption),
                  ]),
                ),
              ),
            ),
          ],
          if (_has(mapUrl) && onMap != null) ...[
            const SizedBox(height: USpace.md),
            USecondaryButton(
              label: 'Lihat Lokasi', icon: Icons.location_on_rounded, height: 42,
              onPressed: () => onMap!(mapUrl),
            ),
          ],
          if (actions != null) ...[const SizedBox(height: USpace.base), actions!],
        ]),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _Info(this.icon, this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: USpace.sm + 2, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(URadius.sm),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: USpace.xs + 2),
      Flexible(
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
      ),
    ]),
  );
}

// ── Kartu rekap kehadiran + gaji satu karyawan (Payroll & Statistik) ──
class EmployeePayCard extends StatelessWidget {
  final String name;
  final String rate;   // 'Rp 120.000/hari'
  final String total;  // total gaji, sudah diformat
  final int present;
  final int absent;
  final int workdays;
  final List<(String code, String label, int value)> stats;

  const EmployeePayCard({
    super.key,
    required this.name,
    required this.rate,
    required this.total,
    required this.present,
    required this.absent,
    required this.workdays,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final pct = workdays > 0 ? (present / workdays).clamp(0.0, 1.0) : 0.0;
    // Merah kalau banyak absen, hijau kalau tidak pernah absen
    final tone = absent > 3
        ? UColors.danger
        : absent > 0 ? UColors.warning : UColors.success;

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.md),
      child: UCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UListItem(
            card: false,
            padding: EdgeInsets.zero,
            leading: UAvatar(name: name),
            title: name,
            titleMaxLines: 2,
            subtitle: rate,
            amount: total,
            amountColor: UColors.primaryDark,
            amountNote: 'Total Gaji',
          ),
          if (workdays > 0) ...[
            const SizedBox(height: USpace.md),
            Row(children: [
              const Expanded(child: Text('Kehadiran', style: UText.caption)),
              Text('$present / $workdays hari',
                  style: UText.caption.copyWith(
                      color: UColors.textDark, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: USpace.xs + 2),
            UProgressBar(pct, color: tone),
          ],
          const SizedBox(height: USpace.md),
          UStatRow(gap: USpace.xs + 2, children: [
            for (final (code, label, value) in stats)
              UMiniStat(
                value: '$value',
                label: label,
                color: value == 0 ? UColors.textLight : attendanceColor(code),
              ),
          ]),
        ]),
      ),
    );
  }
}
