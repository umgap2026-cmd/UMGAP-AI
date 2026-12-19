import 'package:flutter/material.dart';
import 'api_service.dart';
import 'nota_detail_page.dart';
import 'u_kit.dart';

class FinanceHppDiagnosticsPage extends StatefulWidget {
  const FinanceHppDiagnosticsPage({super.key});
  @override
  State<FinanceHppDiagnosticsPage> createState() => _FinanceHppDiagnosticsPageState();
}

class _FinanceHppDiagnosticsPageState extends State<FinanceHppDiagnosticsPage> {
  bool _loading = true;
  Map<String, dynamic> _data = {};

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.financeHppDiagnostics();
      if (!mounted) return;
      setState(() { _data = res; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      uSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalOrphan = uInt(_data['total_orphan']);
    final rows = List<dynamic>.from(_data['rows'] ?? []).cast<Map<String, dynamic>>();

    return UAppScaffold(
      title: 'Diagnostik HPP',
      subtitle: 'Cek penjualan tanpa catatan biaya di titik waktunya',
      actions: [
        UHeaderIconBtn(icon: Icons.refresh_rounded, tooltip: 'Muat ulang', onTap: _load),
      ],
      onRefresh: _load,
      body: _loading
          ? const USkeletonList(hero: true, count: 4)
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, USpace.x2l),
              children: [
                if (_data.isEmpty)
                  UErrorState(onRetry: _load)
                else
                  _hero(totalOrphan),
                if (totalOrphan > 0) ...[
                  const SizedBox(height: USpace.md),
                  const UInfoBox(
                    'Transaksi ini memakai HPP rata-rata SAAT INI, bukan saat transaksi '
                    'dibuat. Laporan HPP lama bisa meleset.',
                    variant: UInfoBoxVariant.warning,
                  ),
                  const SizedBox(height: USpace.lg),
                  const USectionHeader(title: 'Transaksi Terdampak'),
                  const SizedBox(height: USpace.md),
                  for (final r in rows) _card(r),
                ],
              ],
            ),
    );
  }

  Widget _hero(int total) {
    final healthy = total == 0;
    return UGlassHero(
      accent: healthy ? UColors.green : UColors.danger,
      child: UHeroAmount(
        label: healthy ? 'HPP sudah akurat' : 'HPP tidak akurat',
        value: '$total transaksi',
        caption: healthy
            ? 'Semua penjualan punya catatan biaya (HPP)'
            : 'Penjualan tanpa catatan biaya di tanggalnya',
        trailing: UIconTile(
          healthy ? Icons.check_circle_rounded : Icons.warning_rounded,
          color: healthy ? UColors.onGlassGreen : UColors.onGlassRed,
          onGlass: true, size: 48,
        ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> row) {
    final txnId = (row['transaction_id'] as num?)?.toInt();
    final unit  = '${row['unit'] ?? 'kg'}';
    final date  = '${row['created_at_wib'] ?? ''}';

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UCard(
        padding: const EdgeInsets.all(USpace.md + 2),
        onTap: txnId == null
            ? null
            : () => Navigator.push(context, uRoute(NotaDetailPage(txnId: txnId))),
        child: Column(children: [
          UListItem(
            card: false,
            padding: EdgeInsets.zero,
            icon: Icons.calculate_rounded,
            iconColor: UColors.danger,
            title: '${row['material_name'] ?? '-'}',
            subtitle: '${row['party_name'] ?? '-'}'
                '${date.isNotEmpty ? ' • ${uDateTimeLabel(date)}' : ''}',
            trailing: txnId == null
                ? null
                : const Icon(Icons.chevron_right_rounded,
                    size: 22, color: UColors.textLight),
          ),
          const SizedBox(height: USpace.md),
          UStatRow(children: [
            UMiniStat(label: 'Jumlah', value: '${row['qty_kg']} $unit'),
            UMiniStat(label: 'Harga/$unit', value: uRupiah(row['price_per_kg'])),
            UMiniStat(label: 'Est. HPP kini', value: uRupiah(row['estimated_hpp_now']),
                color: UColors.danger),
          ]),
        ]),
      ),
    );
  }
}
