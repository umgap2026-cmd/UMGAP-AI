import 'package:flutter/material.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'finance_widgets.dart';

class FinanceShrinkageReportPage extends StatefulWidget {
  const FinanceShrinkageReportPage({super.key});
  @override State<FinanceShrinkageReportPage> createState() => _FinanceShrinkageReportPageState();
}

class _FinanceShrinkageReportPageState extends State<FinanceShrinkageReportPage> {
  bool _loading = true;
  bool _failed = false;
  late DateTime _from;
  late DateTime _to;
  List<dynamic> _rows = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = DateTime(now.year, now.month, 1);
    _to   = DateTime(now.year, now.month, now.day);
    _load();
  }

  String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.financeShrinkageReport(from: _iso(_from), to: _iso(_to));
      if (!mounted) return;
      setState(() { _rows = res; _loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
      uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _pickFrom() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _from,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _from = picked);
      _load();
    }
  }

  Future<void> _pickTo() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _to,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _to = picked);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Laporan Susut',
      subtitle: 'Masuk, keluar, dan susut per barang',
      actions: [
        UHeaderIconBtn(icon: Icons.refresh_rounded, tooltip: 'Muat ulang', onTap: _load),
      ],
      headerChild: FinanceRangeBar(
          from: _from, to: _to, onFrom: _pickFrom, onTo: _pickTo),
      onRefresh: _load,
      body: _loading
          ? const USkeletonList(count: 5)
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, USpace.x2l),
              children: [
                if (_failed && _rows.isEmpty)
                  UErrorState(onRetry: _load)
                else if (_rows.isEmpty)
                  const UEmptyState(
                    icon: Icons.trending_down_rounded,
                    title: 'Belum ada data stok di rentang ini',
                    subtitle: 'Coba ubah tanggal di bagian atas.',
                  )
                else
                  for (final r in _rows) _card(r as Map<String, dynamic>),
              ],
            ),
    );
  }

  Widget _card(Map<String, dynamic> row) {
    final unit     = '${row['unit'] ?? ''}';
    final susutPct = double.tryParse('${row['susut_pct'] ?? 0}') ?? 0;
    final Color color = susutPct > 5
        ? UColors.danger
        : (susutPct > 0 ? UColors.amber : UColors.success);

    return FinanceReportCard(
      leading: UIconTile(Icons.inventory_2_rounded, color: color, size: 40),
      title: '${row['name'] ?? '-'}',
      badge: '${susutPct.toStringAsFixed(1)}%',
      color: color,
      stats: [
        ('Masuk', '${financeQty(row['total_in'])} $unit'),
        ('Keluar', '${financeQty(row['total_out'])} $unit'),
        ('Susut', '${financeQty(row['total_susut'])} $unit'),
      ],
    );
  }
}
