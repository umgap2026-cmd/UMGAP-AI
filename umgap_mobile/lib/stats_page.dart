import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'api_service.dart';
import 'attendance_widgets.dart';
import 'u_kit.dart';
import 'cache_service.dart';

// ════════════════════════════════════════════
//  STATS PAGE — Professional Edition
// ════════════════════════════════════════════
class StatsPage extends StatefulWidget {
  const StatsPage({super.key});
  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {

  // ── State ─────────────────────────────────
  bool   _loading    = true;
  bool   _failed = false; // gagal memuat, beda dari "memang kosong"
  bool   _exporting  = false;
  Map<String, dynamic> _data = {};
  String _mode   = 'month';       // 'month' | 'range'
  String _month  = _currentMonth();
  DateTime? _dateFrom, _dateTo;

  static String _currentMonth() {
    final n = DateTime.now();
    return '${n.year.toString().padLeft(4,'0')}-${n.month.toString().padLeft(2,'0')}';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ── Load ──────────────────────────────────
  Future<void> _load() async {
    final cKey = CacheService.kStats(_mode == 'range'
        ? '${_dateFrom}_$_dateTo' : _month);
    final cached = await CacheService.get(cKey);
    if (cached != null && mounted) {
      setState(() { _data = cached; _loading = false; });
    } else {
      setState(() => _loading = true);
    }
    try {
      Map<String, dynamic> result;
      if (_mode == 'range' && _dateFrom != null && _dateTo != null) {
        result = await ApiService.getStats(
          dateFrom: _fmtDate(_dateFrom!),
          dateTo:   _fmtDate(_dateTo!),
        );
      } else {
        result = await ApiService.getStats(month: _month);
      }
      if (!mounted) return;
      await CacheService.set(cKey, result);
      setState(() { _data = result; _loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
      if (_data.isEmpty) uSnack(context, e.toString(), isError: true);
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4,'0')}-'
          '${d.month.toString().padLeft(2,'0')}-'
          '${d.day.toString().padLeft(2,'0')}';

  // ── Export Excel ─────────────────────────
  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final bytes = await ApiService.downloadStatsExcel(
        month:    _mode == 'month' ? _month : null,
        dateFrom: _mode == 'range' && _dateFrom != null ? _fmtDate(_dateFrom!) : null,
        dateTo:   _mode == 'range' && _dateTo   != null ? _fmtDate(_dateTo!)   : null,
      );
      final dir  = await getTemporaryDirectory();
      final file = File('${dir.path}/UMGAP_Kehadiran.xlsx');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles(
        [XFile(file.path, mimeType:
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')],
        subject: 'Laporan Kehadiran UMGAP',
      );
    } catch (e) {
      if (!mounted) return;
      uSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  // ── Date range picker ─────────────────────
  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate:   DateTime(2023),
      lastDate:    DateTime.now(),
      initialDateRange: _dateFrom != null && _dateTo != null
          ? DateTimeRange(start: _dateFrom!, end: _dateTo!)
          : null,
    );
    if (picked != null) {
      setState(() {
        _mode     = 'range';
        _dateFrom = picked.start;
        _dateTo   = picked.end;
      });
      _load();
    }
  }

  Future<void> _pickMonth(BuildContext ctx) async {
    final parts  = _month.split('-');
    final picked = await uPickMonth(
        ctx, DateTime(int.parse(parts[0]), int.parse(parts[1])));
    if (picked == null || !mounted) return;
    setState(() {
      _mode  = 'month';
      _month = '${picked.year.toString().padLeft(4,'0')}-'
          '${picked.month.toString().padLeft(2,'0')}';
    });
    _load();
  }

  // ── Period label ─────────────────────────
  String get _periodLabel {
    if (_mode == 'range' && _dateFrom != null && _dateTo != null) {
      return '${_shortDate(_dateFrom!)} – ${_shortDate(_dateTo!)}';
    }
    final parts = _month.split('-');
    const names = ['','Januari','Februari','Maret','April','Mei','Juni',
      'Juli','Agustus','September','Oktober','November','Desember'];
    return '${names[int.parse(parts[1])]} ${parts[0]}';
  }

  String _shortDate(DateTime d) =>
      '${d.day.toString().padLeft(2,'0')}/'
          '${d.month.toString().padLeft(2,'0')}/'
          '${d.year}';

  // ── Data helpers ──────────────────────────
  List<dynamic> get _employees =>
      List<dynamic>.from(_data['employees'] ?? []);

  int _val(Map m, String k) => (m[k] as num?)?.toInt() ?? 0;

  // ════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final employees = _employees;
    final workdays  = _val(_data, 'workdays');

    // Aggregated summary
    int totPresent = 0, totAbsent = 0, totSalary = 0;
    for (final e in employees) {
      final m = Map<String, dynamic>.from(e);
      totPresent += _val(m, 'present_days');
      totAbsent  += _val(m, 'absent_days');
      final daily   = _val(m, 'daily_salary');
      final monthly = _val(m, 'monthly_salary');
      final worked  = _val(m,'present_days') + _val(m,'late_days') +
          _val(m,'sick_days')    + _val(m,'leave_days');
      totSalary += monthly > 0 ? monthly : worked * daily;
    }

    return UAppScaffold(
      title: 'Statistik Kehadiran',
      subtitle: _periodLabel,
      onRefresh: _load,
      actions: [
        UHeaderIconBtn(
          icon: Icons.download_rounded,
          tooltip: 'Export Excel',
          loading: _exporting,
          onTap: _export,
        ),
      ],
      headerChild: Row(children: [
        Expanded(
          child: UChoiceChip(
            label: _mode == 'month' ? _periodLabel : 'Bulanan',
            icon: Icons.calendar_month_rounded,
            selected: _mode == 'month',
            onGlass: true,
            onTap: () => _pickMonth(context),
          ),
        ),
        const SizedBox(width: USpace.sm),
        Expanded(
          child: UChoiceChip(
            label: 'Rentang Tanggal',
            icon: Icons.date_range_rounded,
            selected: _mode == 'range',
            onGlass: true,
            onTap: _pickRange,
          ),
        ),
      ]),
      body: _loading
          ? const USkeletonList(hero: true, heroHeight: 170, count: 4)
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, USpace.x2l),
              children: [
                UGlassHero(
                  accent: UColors.roleAdmin,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    UHeroAmount(
                      label: 'Estimasi Total Gaji',
                      value: uRupiah(totSalary),
                      caption: _periodLabel,
                    ),
                    const SizedBox(height: USpace.base),
                    UStatRow(children: [
                      UMiniStat(value: '$workdays', label: 'Hari Kerja', onGlass: true),
                      UMiniStat(value: '${employees.length}', label: 'Karyawan',
                          onGlass: true, color: UColors.onGlassBlue),
                      UMiniStat(value: '$totPresent', label: 'Total Hadir',
                          onGlass: true, color: UColors.onGlassGreen),
                      UMiniStat(value: '$totAbsent', label: 'Total Absen',
                          onGlass: true, color: UColors.onGlassRed),
                    ]),
                  ]),
                ),
                const SizedBox(height: USpace.md),
                if (_failed && _data.isEmpty)
                  UErrorState(onRetry: _load)
                else if (employees.isEmpty)
                  UEmptyState(
                    icon: Icons.insights_rounded,
                    title: 'Tidak ada data untuk periode ini',
                    action: UTonalButton(
                      label: 'Muat Ulang',
                      icon: Icons.refresh_rounded,
                      onTap: _load,
                    ),
                  )
                else ...[
                  _buildChart(employees),
                  const SizedBox(height: USpace.lg),
                  USectionHeader(title: 'Rincian Karyawan',
                      trailing: UBadge('${employees.length} orang', color: UColors.primary)),
                  const SizedBox(height: USpace.md),
                  for (final e in employees)
                    _buildEmployee(Map<String, dynamic>.from(e), workdays),
                ],
              ],
            ),
    );
  }

  // ── Grafik kehadiran ──────────────────────
  Widget _buildChart(List<dynamic> employees) {
    const limit = 8;
    return USectionCard(
      title: 'Grafik Kehadiran',
      icon: Icons.bar_chart_rounded,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        UStackedBars(
          unit: 'hari',
          // Biru-oranye, bukan hijau-merah: tetap terbedakan bagi buta warna.
          series: const [
            UBarSeries('Hadir', UColors.primary),
            UBarSeries('Absen', UColors.warning),
          ],
          rows: [
            for (final e in employees.take(limit))
              UBarRow('${(e as Map)['employee_name'] ?? '?'}', [
                _val(e, 'present_days') + _val(e, 'late_days'),
                _val(e, 'absent_days'),
              ]),
          ],
        ),
        const SizedBox(height: USpace.sm),
        Text(
          'Jumlah hari per karyawan. Ketuk baris untuk rincian.'
          '${employees.length > limit ? ' Menampilkan $limit dari ${employees.length}.' : ''}',
          style: UText.caption,
        ),
      ]),
    );
  }

  Widget _buildEmployee(Map<String, dynamic> e, int workdays) {
    final present = _val(e, 'present_days') + _val(e, 'late_days');
    final absent  = _val(e, 'absent_days');
    final sick    = _val(e, 'sick_days');
    final leave   = _val(e, 'leave_days');
    final daily   = _val(e, 'daily_salary');
    final monthly = _val(e, 'monthly_salary');
    final worked  = present + sick + leave;
    return EmployeePayCard(
      name: '${e['employee_name'] ?? '?'}',
      rate: monthly > 0 ? '${uRupiah(monthly)}/bln' : '${uRupiah(daily)}/hari',
      total: uRupiah(monthly > 0 ? monthly : worked * daily),
      present: present,
      absent: absent,
      workdays: workdays,
      stats: [
        ('PRESENT', 'Hadir', present),
        ('LATE',    'Telat', _val(e, 'late_days')),
        ('SICK',    'Sakit', sick),
        ('LEAVE',   'Izin',  leave),
        ('ABSENT',  'Absen', absent),
      ],
    );
  }
}
