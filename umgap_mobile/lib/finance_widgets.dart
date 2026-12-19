// ════════════════════════════════════════════════════════════════════
//  finance_widgets.dart — potongan UI bersama untuk layar keuangan.
//  Aturan warna: hijau = uang masuk, merah = uang keluar.
// ════════════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'u_kit.dart';

int financeInt(dynamic v) => (double.tryParse('${v ?? 0}') ?? 0).toInt();

// 120 -> "120", 120.5 -> "120.5"
String financeQty(dynamic v) {
  final n = double.tryParse('${v ?? 0}') ?? 0;
  return n.toStringAsFixed(n.truncateToDouble() == n ? 0 : 1);
}

// Kode metode bayar dari server -> teks layar
String financePayLabel(dynamic v) => switch ('${v ?? ''}'.toUpperCase()) {
  ''         => '-',
  'CASH'     => 'Tunai',
  'TRANSFER' => 'Transfer',
  'HUTANG'   => 'Hutang',
  _          => '$v',
};

// ── Gaya per jenis transaksi ─────────────────────────────────────────
class FinanceTxnStyle {
  final String label;
  final IconData icon;
  final Color color;
  final String sign; // '+', '-', atau '' (netral); supaya arah tidak hanya dari warna
  const FinanceTxnStyle(this.label, this.icon, this.color, this.sign);

  static FinanceTxnStyle of(String type) {
    switch (type) {
      case 'JUAL_GUDANG':
        return const FinanceTxnStyle('Jual ke orang',
            Icons.point_of_sale_rounded, UColors.success, '+');
      case 'BELI_GUDANG':
        return const FinanceTxnStyle('Beli dari orang',
            Icons.shopping_cart_rounded, UColors.danger, '-');
      case 'PENGELUARAN':
        return const FinanceTxnStyle('Pengeluaran',
            Icons.payments_rounded, UColors.danger, '-');
      case 'JUAL_TRIP':
        return const FinanceTxnStyle('Jual di Jakarta',
            Icons.point_of_sale_rounded, UColors.success, '+');
      case 'BELI_TRIP':
        return const FinanceTxnStyle('Beli di Jakarta',
            Icons.shopping_cart_rounded, UColors.danger, '-');
      case 'PENGELUARAN_TRIP':
        return const FinanceTxnStyle('Biaya Perjalanan',
            Icons.local_gas_station_rounded, UColors.danger, '-');
      case 'RETURN_TRIP':
        return const FinanceTxnStyle('Balikan Barang',
            Icons.undo_rounded, UColors.purple, '');
      default:
        return FinanceTxnStyle(type, Icons.receipt_long_rounded, UColors.textSoft, '');
    }
  }

  String amount(dynamic v) => sign.isEmpty ? uRupiah(v) : '$sign ${uRupiah(v)}';
}

// ── Pemilih rentang tanggal di header ────────────────────────────────
class FinanceRangeBar extends StatelessWidget {
  final DateTime from, to;
  final VoidCallback onFrom, onTo;
  const FinanceRangeBar({super.key, required this.from, required this.to,
    required this.onFrom, required this.onTo});

  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: _side('Dari', from, onFrom)),
    const SizedBox(width: USpace.sm),
    Expanded(child: _side('Sampai', to, onTo)),
  ]);

  Widget _side(String label, DateTime d, VoidCallback onTap) => UGlassCard(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: USpace.md, vertical: USpace.sm + 2),
    child: Row(children: [
      const Icon(Icons.calendar_today_rounded, size: 17, color: Colors.white),
      const SizedBox(width: USpace.sm + 2),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: UText.heroCaption),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
            child: Text('${d.day} ${uMonthNames[d.month - 1]} ${d.year}',
                style: UText.heroTitle.copyWith(fontSize: 14)),
          ),
        ]),
      ),
    ]),
  );
}

// ── Kartu laporan: judul + persentase + tiga angka ───────────────────
class FinanceReportCard extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final String badge;
  final Color color;
  final List<(String, String)> stats; // angka terakhir memakai [color]

  const FinanceReportCard({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle = '',
    required this.badge,
    required this.color,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: USpace.sm + 2),
    child: UCard(
      padding: const EdgeInsets.all(USpace.md + 2),
      child: Column(children: [
        Row(children: [
          leading,
          const SizedBox(width: USpace.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: UText.h5),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: UText.caption),
              ],
            ]),
          ),
          const SizedBox(width: USpace.sm),
          UBadge(badge, color: color),
        ]),
        const SizedBox(height: USpace.md),
        UStatRow(children: [
          for (var i = 0; i < stats.length; i++)
            UMiniStat(
              label: stats[i].$1,
              value: stats[i].$2,
              color: i == stats.length - 1 ? color : null,
            ),
        ]),
      ]),
    ),
  );
}
