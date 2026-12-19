import 'package:flutter/material.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'finance_widgets.dart';

class FinanceCustomerProfitabilityPage extends StatefulWidget {
  const FinanceCustomerProfitabilityPage({super.key});
  @override
  State<FinanceCustomerProfitabilityPage> createState() => _FinanceCustomerProfitabilityPageState();
}

class _FinanceCustomerProfitabilityPageState extends State<FinanceCustomerProfitabilityPage> {
  bool _loading = true;
  bool _failed = false;
  List<Map<String, dynamic>> _rows = [];
  late DateTime _from;
  late DateTime _to;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = DateTime(now.year, now.month, 1);
    _to = DateTime(now.year, now.month, now.day);
    _load();
  }

  String _fmt(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.financeCustomerProfitability(
          from: _fmt(_from), to: _fmt(_to));
      if (!mounted) return;
      setState(() {
        _rows = List<dynamic>.from(res).cast<Map<String, dynamic>>();
        _loading = false;
        _failed = false;
      });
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
      firstDate: DateTime(2020, 1, 1),
      lastDate: _to,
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
      firstDate: _from,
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
      title: 'Pelanggan Menguntungkan',
      subtitle: 'Peringkat keuntungan per pelanggan',
      actions: [
        UHeaderIconBtn(icon: Icons.refresh_rounded, tooltip: 'Muat ulang', onTap: _load),
      ],
      headerChild: FinanceRangeBar(
          from: _from, to: _to, onFrom: _pickFrom, onTo: _pickTo),
      onRefresh: _load,
      body: _loading
          ? const USkeletonList(hero: true, count: 5)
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
                    icon: Icons.emoji_events_rounded,
                    title: 'Belum ada data pelanggan di rentang ini',
                    subtitle: 'Coba ubah tanggal di bagian atas.',
                  )
                else ...[
                  _championHero(_rows.first),
                  const SizedBox(height: USpace.lg),
                  USectionHeader(
                    title: 'Peringkat Semua Pelanggan',
                    trailing: UBadge('${_rows.length} orang', color: UColors.primary),
                  ),
                  const SizedBox(height: USpace.md),
                  for (var i = 0; i < _rows.length; i++) _card(i + 1, _rows[i]),
                ],
              ],
            ),
    );
  }

  Widget _championHero(Map<String, dynamic> c) => UGlassHero(
    accent: UColors.gold,
    child: UHeroAmount(
      label: 'Paling menguntungkan: ${c['party_name'] ?? '-'}',
      value: uRupiah(c['keuntungan']),
      caption: '${uInt(c['jumlah_transaksi'])} transaksi di rentang ini',
      trailing: const UIconTile(Icons.emoji_events_rounded,
          color: UColors.onGlassAmber, onGlass: true, size: 48),
    ),
  );

  Widget _card(int rank, Map<String, dynamic> c) {
    final pct = (c['keuntungan_pct'] as num?)?.toDouble() ?? 0.0;
    final rankColor = rank <= 3 ? UColors.amber : UColors.primary;

    return FinanceReportCard(
      leading: Container(
        width: 40, height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: rankColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(URadius.sm),
        ),
        child: Text('#$rank', style: UText.h5.copyWith(color: rankColor)),
      ),
      title: '${c['party_name'] ?? '-'}',
      subtitle: '${uInt(c['jumlah_transaksi'])} transaksi',
      badge: '${pct.toStringAsFixed(1)}%',
      color: pct < 0 ? UColors.danger : UColors.success,
      stats: [
        ('Omzet', uRupiah(c['omzet'])),
        ('HPP', uRupiah(c['hpp'])),
        ('Untung', uRupiah(c['keuntungan'])),
      ],
    );
  }
}
