import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'cache_service.dart';
import 'finance_widgets.dart';
import 'finance_expense_page.dart';
import 'finance_report_page.dart';
import 'finance_stock_page.dart';
import 'finance_debt_page.dart';
import 'finance_trip_page.dart';
import 'finance_mitra_page.dart';
import 'finance_margin_report_page.dart';
import 'finance_shrinkage_report_page.dart';
import 'finance_hpp_diagnostics_page.dart';
import 'finance_customer_profitability_page.dart';

// ════════════════════════════════════════════
//  FINANCE HOME — Menu utama kasir
// ════════════════════════════════════════════
class FinanceKasirPage extends StatefulWidget {
  final String role;
  const FinanceKasirPage({super.key, required this.role});
  @override
  State<FinanceKasirPage> createState() => _FinanceKasirPageState();
}

class _FinanceKasirPageState extends State<FinanceKasirPage> {
  Map<String, dynamic> _summary = {};
  bool _loading = true;

  bool get isOwner => widget.role == 'owner';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    // Tampilkan cache dulu (instant)
    final cached = await CacheService.get(CacheService.kKasirSummary);
    if (cached != null && mounted) {
      setState(() { _summary = cached['summary'] ?? cached; _loading = false; });
    }
    // Fetch API di background
    try {
      final res = await ApiService.financeReportDaily();
      if (!mounted) return;
      await CacheService.set(CacheService.kKasirSummary, res);
      setState(() { _summary = res['summary'] ?? {}; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Kasir & Keuangan',
      subtitle: 'UMGAP Finance',
      onRefresh: _load,
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(
            USpace.base, USpace.base, USpace.base, USpace.x2l),
        children: [
          if (_loading)
            const USkeletonList(hero: true, heroHeight: 190, count: 0,
                inline: true, padding: EdgeInsets.zero)
          else
            _buildSummary(),
          const SizedBox(height: USpace.lg),
          const USectionHeader(title: 'Transaksi'),
          const SizedBox(height: USpace.md),
          _menu(
            icon:  Icons.payments_rounded,
            color: UColors.danger,
            title: 'Catat Uang Keluar',
            sub:   'Ongkir, makan, operasional, dll',
            page:  () => const FinanceExpensePage(),
          ),
          const SizedBox(height: USpace.md),
          const USectionHeader(title: 'Laporan'),
          const SizedBox(height: USpace.md),
          if (isOwner) ...[
            _menu(
              icon:  Icons.insights_rounded,
              color: UColors.primary,
              title: 'Laporan Keuangan',
              sub:   'Harian & mingguan',
              page:  () => const FinanceReportPage(),
            ),
            _menu(
              icon:  Icons.troubleshoot_rounded,
              color: UColors.purple,
              title: 'Diagnostik HPP',
              sub:   'Cek penjualan tanpa catatan biaya',
              page:  () => const FinanceHppDiagnosticsPage(),
            ),
            _menu(
              icon:  Icons.emoji_events_rounded,
              color: UColors.amber,
              title: 'Pelanggan Menguntungkan',
              sub:   'Peringkat keuntungan per pelanggan',
              page:  () => const FinanceCustomerProfitabilityPage(),
            ),
          ],
          _menu(
            icon:  Icons.leaderboard_rounded,
            color: UColors.teal,
            title: 'Laporan Margin',
            sub:   'Omzet vs HPP per barang',
            page:  () => const FinanceMarginReportPage(),
          ),
          _menu(
            icon:  Icons.trending_down_rounded,
            color: UColors.warning,
            title: 'Laporan Susut',
            sub:   'Masuk / keluar / susut per barang',
            page:  () => const FinanceShrinkageReportPage(),
          ),
          const SizedBox(height: USpace.md),
          const USectionHeader(title: 'Stok & Perjalanan'),
          const SizedBox(height: USpace.md),
          _menu(
            icon:  Icons.inventory_2_rounded,
            color: UColors.teal,
            title: 'Stok Gudang',
            sub:   'Lihat & riwayat stok',
            page:  () => const FinanceStockPage(),
          ),
          _menu(
            icon:  Icons.local_shipping_rounded,
            color: UColors.primary,
            title: 'Perjalanan Retail',
            sub:   'Catat jual, beli & biaya trip',
            page:  () => const FinanceTripPage(),
          ),
          const SizedBox(height: USpace.md),
          const USectionHeader(title: 'Hutang & Mitra'),
          const SizedBox(height: USpace.md),
          _menu(
            icon:  Icons.account_balance_wallet_rounded,
            color: UColors.danger,
            title: 'Hutang (ke Pemasok)',
            sub:   'Catat & tandai lunas',
            page:  () => const FinanceDebtPage(type: 'HUTANG'),
          ),
          _menu(
            icon:  Icons.account_balance_wallet_rounded,
            color: UColors.success,
            title: 'Piutang (dari Pelanggan)',
            sub:   'Catat & tandai lunas',
            page:  () => const FinanceDebtPage(type: 'PIUTANG'),
          ),
          _menu(
            icon:  Icons.people_alt_rounded,
            color: UColors.info,
            title: 'Saldo Mitra',
            sub:   'Master mitra & pengingat WA',
            page:  () => const FinanceMitraPage(),
          ),
        ],
      ),
    );
  }

  void _go(Widget page) {
    HapticFeedback.mediumImpact();
    Navigator.push(context, uRoute(page)).then((_) => _load());
  }

  Widget _menu({
    required IconData icon,
    required Color color,
    required String title,
    required String sub,
    required Widget Function() page,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: USpace.sm + 2),
    child: UListItem(
      icon: icon,
      iconColor: color,
      title: title,
      subtitle: sub,
      trailing: const Icon(Icons.chevron_right_rounded,
          size: 22, color: UColors.textLight),
      onTap: () => _go(page()),
    ),
  );

  Widget _buildSummary() {
    final omzet  = financeInt(_summary['omzet_jual']);
    final keluar = financeInt(_summary['pengeluaran']);
    final laba   = financeInt(_summary['laba_kotor']);
    final stok   = financeInt(_summary['nilai_stok']);
    final now    = DateTime.now();
    final today  = 'Hari ini, ${now.day} ${uMonthNames[now.month - 1]} ${now.year}';

    return UGlassHero(
      accent: UColors.role(widget.role),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Laba hari ini khusus Owner; role lain melihat nilai stok.
        if (isOwner)
          UHeroAmount(
            label: 'Laba Kotor',
            value: uRupiah(laba),
            caption: today,
            color: laba < 0 ? UColors.onGlassRed : null,
          )
        else
          UHeroAmount(
            label: 'Nilai Stok Gudang',
            value: uRupiah(stok),
            caption: today,
          ),
        const SizedBox(height: USpace.base),
        UStatRow(children: [
          UStatTile.glass(
            icon: Icons.arrow_downward_rounded,
            value: uRupiah(omzet),
            label: 'Pemasukan',
            color: UColors.onGlassGreen,
          ),
          UStatTile.glass(
            icon: Icons.arrow_upward_rounded,
            value: uRupiah(keluar),
            label: 'Pengeluaran',
            color: UColors.onGlassRed,
          ),
        ]),
        if (isOwner) ...[
          const SizedBox(height: USpace.sm),
          UKeyValue('Nilai Stok Gudang', uRupiah(stok), onGlass: true),
        ],
      ]),
    );
  }
}
