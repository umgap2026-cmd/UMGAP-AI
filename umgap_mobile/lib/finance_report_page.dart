import 'package:flutter/material.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'cache_service.dart';
import 'finance_widgets.dart';

class FinanceReportPage extends StatefulWidget {
  const FinanceReportPage({super.key});
  @override State<FinanceReportPage> createState() => _FinanceReportPageState();
}

class _FinanceReportPageState extends State<FinanceReportPage>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  bool  _loading  = true;
  bool  _weekLoading = true; // skeleton selagi minggu yang dipilih belum ada datanya
  DateTime _weekStart = DateTime.now();
  Map<String, dynamic> _daily  = {};
  Map<String, dynamic> _weekly = {};

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    final now = DateTime.now();
    _weekStart = now.subtract(Duration(days: now.weekday - 1));
    _weekStart = DateTime(_weekStart.year, _weekStart.month, _weekStart.day);
    _loadDaily(); _loadWeekly();
  }

  @override void dispose() { _tab.dispose(); super.dispose(); }

  Future<void> _loadDaily() async {
    // Cache dulu
    final cached = await CacheService.get(CacheService.kReportDaily);
    if (cached != null && mounted) {
      setState(() { _daily = cached; _loading = false; });
    } else {
      setState(() => _loading = true);
    }
    // Background refresh
    try {
      final res = await ApiService.financeReportDaily();
      if (!mounted) return;
      await CacheService.set(CacheService.kReportDaily, res);
      setState(() { _daily = res; _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _loadWeekly() async {
    final weekStr = '${_weekStart.year}-${_weekStart.month.toString().padLeft(2,'0')}-${_weekStart.day.toString().padLeft(2,'0')}';
    final cacheKey = CacheService.kReportWeekly(weekStr);
    // Cache dulu
    if (mounted) setState(() => _weekLoading = true);
    final cached = await CacheService.get(cacheKey);
    if (cached != null && mounted) {
      setState(() { _weekly = cached; _weekLoading = false; });
    }
    // Background refresh
    try {
      final res = await ApiService.financeReportWeekly(week: weekStr);
      if (!mounted) return;
      await CacheService.set(cacheKey, res);
      setState(() { _weekly = res; _weekLoading = false; });
    } catch (_) { if (mounted) setState(() => _weekLoading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Laporan Keuangan',
      subtitle: 'Harian & mingguan',
      headerChild: UTabSwitch(
        controller: _tab,
        labels: const ['Hari Ini', 'Mingguan'],
        icons: const [Icons.today_rounded, Icons.date_range_rounded],
      ),
      body: _loading
          ? const USkeletonList(hero: true, heroHeight: 190, count: 4)
          : TabBarView(controller: _tab, children: [
              _buildDaily(),
              _buildWeekly(),
            ]),
    );
  }

  Widget _buildDaily() {
    final s    = (_daily['summary'] ?? <String, dynamic>{}) as Map<String, dynamic>;
    final txns = List<dynamic>.from(_daily['transactions'] ?? []);
    final laba        = financeInt(s['laba_kotor']);
    final tripJual    = financeInt(s['trip_jual']);
    final tripBeli    = financeInt(s['trip_beli']);
    final tripExpense = financeInt(s['trip_expense']);

    return RefreshIndicator(
      color: UColors.primary,
      onRefresh: _loadDaily,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(
            USpace.base, USpace.base, USpace.base, USpace.x2l),
        children: [
          UGlassHero(
            accent: UColors.roleOwner,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              UHeroAmount(
                label: 'Laba Kotor',
                value: uRupiah(laba),
                caption: 'Omzet dikurangi HPP, hari ini',
                color: laba < 0 ? UColors.onGlassRed : UColors.onGlassGreen,
              ),
              const SizedBox(height: USpace.md),
              const UGlassDivider(),
              const SizedBox(height: USpace.sm),
              UKeyValue('Omzet Penjualan', uRupiah(financeInt(s['omzet_jual'])),
                  onGlass: true, color: UColors.onGlassGreen),
              UKeyValue('HPP Barang', uRupiah(financeInt(s['hpp'])), onGlass: true),
              UKeyValue('Pengeluaran', uRupiah(financeInt(s['pengeluaran'])),
                  onGlass: true, color: UColors.onGlassRed),
            ]),
          ),
          const SizedBox(height: USpace.md),
          UListItem(
            icon: Icons.inventory_2_rounded,
            iconColor: UColors.teal,
            title: 'Nilai Stok Gudang',
            amount: uRupiah(financeInt(s['nilai_stok'])),
            amountColor: UColors.teal,
          ),
          if (tripJual > 0 || tripBeli > 0 || tripExpense > 0) ...[
            const SizedBox(height: USpace.md),
            USectionCard(
              title: 'Perjalanan Jakarta',
              icon: Icons.local_shipping_rounded,
              child: Column(children: [
                if (tripJual > 0)
                  UKeyValue('Penjualan di Jakarta', uRupiah(tripJual),
                      color: UColors.success),
                if (tripBeli > 0)
                  UKeyValue('Pembelian di Jakarta', uRupiah(tripBeli),
                      color: UColors.danger),
                if (tripExpense > 0)
                  UKeyValue('Biaya Perjalanan', uRupiah(tripExpense),
                      color: UColors.danger),
              ]),
            ),
          ],
          const SizedBox(height: USpace.lg),
          if (txns.isNotEmpty) ...[
            USectionHeader(
              title: 'Transaksi Hari Ini',
              trailing: UBadge('${txns.length}', color: UColors.primary),
            ),
            const SizedBox(height: USpace.md),
            for (final t in txns) _txnCard(t as Map<String, dynamic>),
          ] else
            const UEmptyState(
              icon: Icons.receipt_long_rounded,
              title: 'Belum ada transaksi hari ini',
              subtitle: 'Mulai catat dari menu Kasir',
            ),
        ],
      ),
    );
  }

  Widget _txnCard(Map<String, dynamic> txn) {
    final type  = '${txn['type']}';
    final style = FinanceTxnStyle.of(type);
    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UListItem(
        icon: style.icon,
        iconColor: style.color,
        title: style.label,
        titleMaxLines: 2,
        subtitle: '${txn['party_name'] ?? txn['note'] ?? ''}',
        subtitleMaxLines: 1,
        below: type.endsWith('_TRIP')
            ? const UBadge('Perjalanan',
                icon: Icons.local_shipping_rounded, color: UColors.primary)
            : null,
        amount: style.amount(financeInt(txn['total_amount'])),
        amountColor: style.color,
      ),
    );
  }

  Widget _buildWeekly() {
    final s    = (_weekly['summary'] ?? <String, dynamic>{}) as Map<String, dynamic>;
    final laba = financeInt(s['laba_bersih']);
    final next = _weekStart.add(const Duration(days: 7));
    final isLast = next.isAfter(DateTime.now());

    return RefreshIndicator(
      color: UColors.primary,
      onRefresh: _loadWeekly,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(
            USpace.base, USpace.base, USpace.base, USpace.x2l),
        children: [
          UGlassHero(
            accent: UColors.roleOwner,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              UPeriodNav(
                label: '${_weekly['week_label'] ?? 'Minggu ini'}',
                caption: 'Senin sampai Minggu',
                onPrev: () {
                  setState(() =>
                      _weekStart = _weekStart.subtract(const Duration(days: 7)));
                  _loadWeekly();
                },
                onNext: isLast ? null : () {
                  setState(() => _weekStart = next);
                  _loadWeekly();
                },
              ),
              const SizedBox(height: USpace.lg),
              UHeroAmount(
                label: 'Laba Bersih',
                value: _weekLoading ? 'Memuat…' : uRupiah(laba),
                color: _weekLoading
                    ? null
                    : laba < 0 ? UColors.onGlassRed : UColors.onGlassGreen,
              ),
            ]),
          ),
          const SizedBox(height: USpace.md),
          if (_weekLoading)
            const USkeletonList(count: 2, inline: true, padding: EdgeInsets.zero)
          else
            USectionCard(
              title: 'Rincian Minggu Ini',
              icon: Icons.receipt_long_rounded,
              child: Column(children: [
                UKeyValue('Omzet Penjualan', uRupiah(financeInt(s['omzet_jual'])),
                    color: UColors.success),
                UKeyValue('Modal Beli', uRupiah(financeInt(s['modal_beli']))),
                UKeyValue('HPP Terjual', uRupiah(financeInt(s['hpp']))),
                UKeyValue('Biaya Operasional', uRupiah(financeInt(s['biaya_ops'])),
                    color: UColors.danger),
                const Divider(height: USpace.lg, color: UColors.divider),
                UKeyValue('Laba Bersih', uRupiah(laba), bold: true,
                    color: laba < 0 ? UColors.danger : UColors.success),
              ]),
            ),
        ],
      ),
    );
  }
}
