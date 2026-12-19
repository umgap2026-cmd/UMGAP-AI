import 'package:flutter/material.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'finance_widgets.dart';

class FinanceMarginReportPage extends StatefulWidget {
  const FinanceMarginReportPage({super.key});
  @override State<FinanceMarginReportPage> createState() => _FinanceMarginReportPageState();
}

class _FinanceMarginReportPageState extends State<FinanceMarginReportPage> {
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
      final res = await ApiService.financeMarginReport(from: _iso(_from), to: _iso(_to));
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
      title: 'Laporan Margin',
      subtitle: 'Omzet dibanding HPP per barang',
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
                    icon: Icons.leaderboard_rounded,
                    title: 'Belum ada penjualan di rentang ini',
                    subtitle: 'Coba ubah tanggal di bagian atas.',
                  )
                else
                  for (final r in _rows) _card(r as Map<String, dynamic>),
              ],
            ),
    );
  }

  Widget _card(Map<String, dynamic> row) {
    final margin    = double.tryParse('${row['margin'] ?? 0}') ?? 0;
    final marginPct = double.tryParse('${row['margin_pct'] ?? 0}') ?? 0;
    final isBad     = margin < 0 || marginPct < 10;
    final color     = isBad ? UColors.danger : UColors.success;

    return FinanceReportCard(
      leading: UIconTile(
          isBad ? Icons.trending_down_rounded : Icons.trending_up_rounded,
          color: color, size: 40),
      title: '${row['name'] ?? '-'}',
      subtitle: 'Terjual ${financeQty(row['qty_sold'])} ${row['unit'] ?? ''}',
      badge: '${marginPct.toStringAsFixed(1)}%',
      color: color,
      stats: [
        ('Omzet', uRupiah(row['omzet'])),
        ('HPP', uRupiah(row['hpp'])),
        ('Margin', uRupiah(margin)),
      ],
    );
  }
}
