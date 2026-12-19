import 'package:flutter/material.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'cache_service.dart';

// Format jumlah hari yg bisa pecahan (mis. 5.5 krn ada setengah hari) --
// buang ".0" kalau kebetulan bilangan bulat.
String _fmtDays(num n) => n % 1 == 0 ? n.toInt().toString() : n.toString();

// ════════════════════════════════════════════
//  PAYSLIP PAGE — Slip Gaji Mingguan Karyawan
// ════════════════════════════════════════════
class PayslipPage extends StatefulWidget {
  const PayslipPage({super.key});
  @override
  State<PayslipPage> createState() => _PayslipPageState();
}

class _PayslipPageState extends State<PayslipPage> {
  bool   _loading = true;
  Map<String, dynamic> _data = {};

  // Senin minggu berjalan
  late DateTime _weekStart;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _weekStart = now.subtract(Duration(days: now.weekday - 1));
    _weekStart = DateTime(_weekStart.year, _weekStart.month, _weekStart.day);
    _load();
  }

  String get _weekParam =>
      '${_weekStart.year}-${_weekStart.month.toString().padLeft(2,'0')}-${_weekStart.day.toString().padLeft(2,'0')}';

  Future<void> _load() async {
    final cKey = CacheService.kPayslip(_weekParam);
    final cached = await CacheService.get(cKey);
    if (cached != null && mounted) {
      setState(() { _data = cached; _loading = false; });
    } else {
      setState(() => _loading = true);
    }
    try {
      final res = await ApiService.getMyPayslip(week: _weekParam);
      if (!mounted) return;
      await CacheService.set(cKey, res);
      setState(() { _data = res; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (_data.isEmpty) uSnack(context, e.toString(), isError: true);
    }
  }

  void _prevWeek() {
    setState(() => _weekStart = _weekStart.subtract(const Duration(days: 7)));
    _load();
  }

  void _nextWeek() {
    final next = _weekStart.add(const Duration(days: 7));
    if (next.isAfter(DateTime.now())) return; // tidak bisa ke depan
    setState(() => _weekStart = next);
    _load();
  }

  bool get _canNext =>
      _weekStart.add(const Duration(days: 7)).isBefore(DateTime.now());

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Slip Gaji Mingguan',
      onRefresh: _load,
      headerChild: UPeriodNav(
        label: '${_data['week_label'] ?? uDateLabel(_weekParam, withDay: false)}',
        caption: '${_data['workdays'] ?? 6} hari kerja',
        onPrev: _prevWeek,
        onNext: _canNext ? _nextWeek : null,
      ),
      body: _loading
          ? const USkeletonList(hero: true, heroHeight: 290, count: 4)
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, USpace.x2l),
              children: [
                _buildSlipCard(),
                const SizedBox(height: USpace.md),
                _buildDayDetail(),
                const SizedBox(height: USpace.md),
                const UInfoBox(
                  'Slip ini bersifat estimasi. Jumlah gaji final ditentukan oleh admin '
                  'melalui modul Payroll. Hubungi admin untuk informasi lebih lanjut.',
                ),
              ],
            ),
    );
  }

  // ── Slip Card Utama ─────────────────────────
  Widget _buildSlipCard() {
    final name        = '${_data['employee_name'] ?? '-'}';
    // days_present bisa pecahan (mis. 5.5) kalau ada hari yg ditandai
    // admin sbg "setengah hari" -- pakai double, bukan .toInt() (yg
    // membulatkan ke bawah & menghilangkan tanda ½ dari tampilan).
    final present     = (_data['days_present']  as num?)?.toDouble() ?? 0;
    final sick        = (_data['days_sick']     as num?)?.toInt() ?? 0;
    final leave       = (_data['days_leave']    as num?)?.toInt() ?? 0;
    final absent      = (_data['days_absent']   as num?)?.toInt() ?? 0;
    final late        = (_data['days_late']     as num?)?.toInt() ?? 0;
    final dailySalary = (_data['daily_salary']  as num?)?.toInt() ?? 0;
    final totalGaji   = (_data['weekly_salary'] as num?)?.toInt() ?? 0;
    final salaryType  = '${_data['salary_type'] ?? 'daily'}';
    final workdays    = (_data['workdays']      as num?)?.toInt() ?? 6;

    final pct = workdays > 0 ? present / workdays : 0.0;

    return UGlassHero(
      accent: UColors.roleEmployee,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        UHeroAmount(
          label: 'Total Estimasi Minggu Ini',
          value: uRupiah(totalGaji),
          caption: name,
          trailing: UBadge(salaryType == 'monthly' ? 'Bulanan' : 'Harian',
              color: Colors.white, onGlass: true),
        ),
        const SizedBox(height: USpace.base),
        UStatRow(gap: USpace.xs + 2, children: [
          for (final (label, value, color) in [
            ('Hadir', _fmtDays(present), UColors.onGlassGreen),
            ('Telat', '$late',   UColors.onGlassAmber),
            ('Sakit', '$sick',   UColors.onGlassPink),
            ('Izin',  '$leave',  UColors.onGlassBlue),
            ('Absen', '$absent', UColors.onGlassRed),
          ])
            UMiniStat(
              value: value, label: label, onGlass: true,
              color: value == '0' ? Colors.white38 : color,
            ),
        ]),
        const SizedBox(height: USpace.base),
        UKeyValue('Kehadiran', '${_fmtDays(present)} / $workdays hari', onGlass: true),
        const SizedBox(height: USpace.xs),
        UProgressBar(
          pct, onGlass: true,
          color: pct >= 0.9 ? UColors.onGlassGreen
              : pct >= 0.6 ? UColors.cyan
              : UColors.onGlassAmber,
        ),
        const UGlassDivider(),
        if (salaryType != 'monthly') ...[
          UKeyValue('Gaji per Hari', uRupiah(dailySalary), onGlass: true),
          UKeyValue('Hari Dihitung', '${_fmtDays(present + sick + leave)} hari', onGlass: true),
        ] else
          const UKeyValue('Estimasi Mingguan', '(dari gaji bulanan)', onGlass: true),
      ]),
    );
  }

  // ── Detail per Hari ─────────────────────────
  Widget _buildDayDetail() {
    final days = List<dynamic>.from(_data['days_detail'] ?? []);
    if (days.isEmpty) return const SizedBox();

    return USectionCard(
      title: 'Detail Harian',
      icon: Icons.calendar_view_week_rounded,
      child: Column(children: [
        for (final (i, d) in days.indexed) ...[
          if (i > 0) const Divider(height: USpace.base, color: UColors.divider),
          _dayRow(d as Map),
        ],
      ]),
    );
  }

  Widget _dayRow(Map day) {
    final status      = '${day['status'] ?? 'BELUM'}';
    final arrivalType = '${day['arrival_type'] ?? '-'}';
    final checkin     = '${day['checkin_at'] ?? '-'}';
    final note        = '${day['note'] ?? ''}';
    final color       = status == 'PRESENT' && arrivalType == 'LATE'
        ? UColors.warning : _statusColor(status);
    return UListItem(
      card: false,
      padding: const EdgeInsets.symmetric(vertical: USpace.xs),
      leading: UIconTile(_statusIcon(status), color: color, size: 38),
      title: '${day['day_name'] ?? '-'}',
      subtitle: [
        if (checkin != '-' && checkin.isNotEmpty) 'Masuk ${_formatCheckin(checkin)}',
        if (note.isNotEmpty) note,
      ].join(' · '),
      subtitleMaxLines: 1,
      trailing: UBadge(_statusLabel(status, arrivalType), color: color),
    );
  }

  // ── Helpers ─────────────────────────────────
  Color _statusColor(String s) {
    switch (s.toUpperCase()) {
      case 'PRESENT': return UColors.success;
      case 'SICK':    return UColors.pink;
      case 'LEAVE':   return UColors.info;
      case 'ABSENT':  return UColors.danger;
      default:        return UColors.textSoft;
    }
  }

  String _statusLabel(String status, String arrival) {
    if (status == 'PRESENT') {
      return arrival == 'LATE' ? 'Hadir (Terlambat)' : 'Hadir';
    }
    switch (status) {
      case 'SICK':   return 'Sakit';
      case 'LEAVE':  return 'Izin';
      case 'ABSENT': return 'Absen';
      default:       return 'Belum Absen';
    }
  }

  IconData _statusIcon(String s) {
    switch (s.toUpperCase()) {
      case 'PRESENT': return Icons.check_circle_rounded;
      case 'SICK':    return Icons.medical_services_rounded;
      case 'LEAVE':   return Icons.beach_access_rounded;
      case 'ABSENT':  return Icons.cancel_rounded;
      default:        return Icons.radio_button_unchecked_rounded;
    }
  }

  String _formatCheckin(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      return '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')} WIB';
    } catch (_) {
      return raw.length >= 5 ? raw.substring(0, 5) : raw;
    }
  }
}
