import 'package:flutter/material.dart';
import 'api_service.dart';
import 'attendance_widgets.dart';
import 'u_kit.dart';
import 'cache_service.dart';

// ════════════════════════════════════════════
//  PAYROLL PAGE  —  Professional Edition
// ════════════════════════════════════════════
class PayrollPage extends StatefulWidget {
  const PayrollPage({super.key});
  @override
  State<PayrollPage> createState() => _PayrollPageState();
}

class _PayrollPageState extends State<PayrollPage> {
  // ── State ────────────────────────────────
  bool   _loading = true;
  bool   _failed = false; // gagal memuat, beda dari "memang kosong"
  Map<String, dynamic> _data = {};
  String _month   = _currentMonth();   // "YYYY-MM"
  final  _search  = TextEditingController();
  String _query   = '';

  // ── Init ─────────────────────────────────
  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() => setState(() => _query = _search.text.trim().toLowerCase()));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // ── Helpers ──────────────────────────────
  static String _currentMonth() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4,'0')}-${now.month.toString().padLeft(2,'0')}';
  }

  String _monthLabel(String m) {
    const names = ['','Januari','Februari','Maret','April','Mei','Juni',
      'Juli','Agustus','September','Oktober','November','Desember'];
    final parts = m.split('-');
    return '${names[int.parse(parts[1])]} ${parts[0]}';
  }

  void _prevMonth() {
    final d = DateTime(int.parse(_month.split('-')[0]), int.parse(_month.split('-')[1]));
    final prev = DateTime(d.year, d.month - 1);
    setState(() => _month = '${prev.year.toString().padLeft(4,'0')}-${prev.month.toString().padLeft(2,'0')}');
    _load();
  }

  void _nextMonth() {
    final d = DateTime(int.parse(_month.split('-')[0]), int.parse(_month.split('-')[1]));
    final next = DateTime(d.year, d.month + 1);
    setState(() => _month = '${next.year.toString().padLeft(4,'0')}-${next.month.toString().padLeft(2,'0')}');
    _load();
  }

  Future<void> _pickMonth(BuildContext context) async {
    final parts  = _month.split('-');
    final picked = await uPickMonth(
        context, DateTime(int.parse(parts[0]), int.parse(parts[1])));
    if (picked == null || !mounted) return;
    setState(() => _month =
        '${picked.year.toString().padLeft(4,'0')}-${picked.month.toString().padLeft(2,'0')}');
    _load();
  }

  // ── Load data ────────────────────────────
  Future<void> _load() async {
    final cKey = CacheService.kPayroll(_month);
    final cached = await CacheService.get(cKey);
    if (cached != null && mounted) {
      setState(() { _data = cached; _loading = false; });
    } else {
      setState(() => _loading = true);
    }
    try {
      final result = await ApiService.getPayroll(month: _month);
      if (!mounted) return;
      await CacheService.set(cKey, result);
      setState(() { _data = result; _loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
      if (_data.isEmpty) uSnack(context, e.toString(), isError: true);
    }
  }

  // ── Computed salary ───────────────────────
  int _totalGaji(Map<String, dynamic> item) {
    final daily   = (item['daily_salary']   as num?)?.toInt() ?? 0;
    final monthly = (item['monthly_salary'] as num?)?.toInt() ?? 0;
    final present = (item['days_present']   as num?)?.toInt() ?? 0;
    final sick    = (item['days_sick']      as num?)?.toInt() ?? 0;
    final leave   = (item['days_leave']     as num?)?.toInt() ?? 0;
    if (monthly > 0) return monthly;
    return (present + sick + leave) * daily;
  }

  // ── Summary totals ────────────────────────
  Map<String, int> _summary(List rows) {
    int totalGaji = 0, totalHadir = 0, totalAbsen = 0;
    for (final r in rows) {
      totalGaji  += _totalGaji(Map<String, dynamic>.from(r));
      totalHadir += (r['days_present'] as num?)?.toInt() ?? 0;
      totalAbsen += (r['days_absent']  as num?)?.toInt() ?? 0;
    }
    return {'gaji': totalGaji, 'hadir': totalHadir, 'absen': totalAbsen};
  }

  // ════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final allRows = List<dynamic>.from(_data['payroll'] ?? []);
    final workdays = (_data['workdays'] as num?)?.toInt() ?? 0;

    final rows = _query.isEmpty
        ? allRows
        : allRows.where((r) =>
        '${r['name']}'.toLowerCase().contains(_query)).toList();

    final sum = _summary(rows);

    return UAppScaffold(
      title: 'Penggajian',
      onRefresh: _load,
      headerChild: UPeriodNav(
        label: _monthLabel(_month),
        caption: '$workdays hari kerja',
        onPrev: _prevMonth,
        onNext: _nextMonth,
        onTap: () => _pickMonth(context),
      ),
      body: _loading
          ? const USkeletonList(hero: true, heroHeight: 150, count: 4)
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
                      label: 'Total Gaji',
                      value: uRupiah(sum['gaji']),
                      caption: _monthLabel(_month),
                    ),
                    const SizedBox(height: USpace.base),
                    UStatRow(children: [
                      UMiniStat(value: '${rows.length}', label: 'Karyawan', onGlass: true),
                      UMiniStat(value: '${sum['hadir']}', label: 'Total Hadir',
                          onGlass: true, color: UColors.onGlassGreen),
                    ]),
                  ]),
                ),
                const SizedBox(height: USpace.base),
                USearchField(
                  controller: _search,
                  hint: 'Cari nama karyawan…',
                  suffix: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (_query.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.close_rounded,
                            color: UColors.textSoft, size: 18),
                        tooltip: 'Hapus pencarian',
                        onPressed: () { _search.clear(); setState(() => _query = ''); },
                      ),
                    IconButton(
                      icon: const Icon(Icons.list_alt_rounded,
                          color: UColors.primary, size: 20),
                      tooltip: 'Pilih karyawan',
                      onPressed: () async {
                        final names = allRows
                            .map((r) => '${(r as Map)['name'] ?? ''}')
                            .where((n) => n.isNotEmpty).toList();
                        final picked = await uShowNamePicker(context,
                            title: 'Pilih Karyawan', names: names,
                            allLabel: 'Semua Karyawan');
                        if (picked != null) {
                          setState(() {
                            _search.text = picked.isEmpty ? '' : picked;
                            _query = picked.toLowerCase();
                          });
                        }
                      },
                    ),
                  ]),
                ),
                const SizedBox(height: USpace.md),
                if (_failed && _data.isEmpty)
                  UErrorState(onRetry: _load)
                else if (rows.isEmpty)
                  UEmptyState(
                    icon: _query.isNotEmpty
                        ? Icons.search_off_rounded : Icons.payments_rounded,
                    title: _query.isNotEmpty
                        ? 'Tidak ada hasil untuk pencarian ini'
                        : 'Tidak ada data payroll',
                    action: _query.isEmpty
                        ? null
                        : UTonalButton(
                            label: 'Hapus pencarian',
                            icon: Icons.close_rounded,
                            onTap: () { _search.clear(); setState(() => _query = ''); },
                          ),
                  ),
                for (final r in rows) _card(Map<String, dynamic>.from(r), workdays),
              ],
            ),
    );
  }

  Widget _card(Map<String, dynamic> item, int workdays) {
    int v(String key) => (item[key] as num?)?.toInt() ?? 0;
    return EmployeePayCard(
      name: '${item['name'] ?? '?'}',
      rate: v('monthly_salary') == 0
          ? '${uRupiah(item['daily_salary'])}/hari'
          : '${uRupiah(item['monthly_salary'])}/bln',
      total: uRupiah(_totalGaji(item)),
      present: v('days_present'),
      absent: v('days_absent'),
      workdays: workdays,
      stats: [
        ('PRESENT', 'Hadir', v('days_present')),
        ('SICK',    'Sakit', v('days_sick')),
        ('LEAVE',   'Izin',  v('days_leave')),
        ('ABSENT',  'Absen', v('days_absent')),
      ],
    );
  }
}
