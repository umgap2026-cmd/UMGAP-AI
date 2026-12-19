import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'cache_service.dart';
import 'finance_widgets.dart';
import 'finance_trip_detail_page.dart';

// ════════════════════════════════════════════
//  PERJALANAN JAKARTA — list semua trip
// ════════════════════════════════════════════
class FinanceTripPage extends StatefulWidget {
  const FinanceTripPage({super.key});
  @override State<FinanceTripPage> createState() => _FinanceTripPageState();
}

class _FinanceTripPageState extends State<FinanceTripPage> {
  bool  _loading = true;
  bool _failed = false;
  List<dynamic> _trips = [];

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    // Cache dulu
    final cached = await CacheService.get(CacheService.kTrips);
    if (cached != null && mounted) {
      final trips = cached['trips'] ?? cached;
      setState(() {
        _trips   = trips is List ? List<dynamic>.from(trips) : [];
        _loading = false;
      });
    } else {
      setState(() => _loading = true);
    }
    // Background refresh
    try {
      final res = await ApiService.financeGetTrips();
      if (!mounted) return;
      await CacheService.set(CacheService.kTrips, res);
      final trips = res['trips'] ?? [];
      setState(() {
        _trips   = trips is List ? List<dynamic>.from(trips) : [];
        _loading = false;
        _failed  = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
      if (_trips.isEmpty) uSnack(context, 'Gagal memuat: $e', isError: true);
    }
  }

  Future<void> _newTrip() async {
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => UDialog(
        icon: Icons.local_shipping_rounded,
        title: 'Perjalanan Baru',
        message: 'Buka catatan perjalanan Jakarta baru.',
        content: UField(
          controller: noteCtrl,
          label: 'Keterangan (opsional)',
          hint: 'Contoh: Jakarta April Minggu 1',
        ),
        actions: [
          USecondaryButton(label: 'Batal', height: 46, color: UColors.textMid,
              onPressed: () => Navigator.pop(ctx, false)),
          UPrimaryButton(label: 'Buka', height: 46,
              onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      HapticFeedback.mediumImpact();
      final res = await ApiService.financeTripNew(note: noteCtrl.text.trim());
      if (!mounted) return;
      final tripId = int.tryParse('${res['id']}') ?? 0;
      await Navigator.push(context,
          uRoute(FinanceTripDetailPage(tripId: tripId)));
      _load();
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
    noteCtrl.dispose();
  }

  Future<void> _showTripOptions(Map<String, dynamic> t, int tripId) async {
    final isOpen = '${t['status']}' == 'OPEN';
    await uShowSheet(context, (ctx) => USheet(
      title: _tripName(t, tripId),
      subtitle: uDateLabel('${t['trip_date'] ?? ''}'),
      icon: Icons.local_shipping_rounded,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        UListItem(
          card: false,
          icon: Icons.open_in_new_rounded,
          title: 'Buka Detail',
          onTap: () {
            Navigator.pop(ctx);
            _open(tripId);
          },
        ),
        if (isOpen)
          UListItem(
            card: false,
            icon: Icons.cancel_rounded,
            iconColor: UColors.warning,
            title: 'Batalkan Perjalanan',
            onTap: () async {
              Navigator.pop(ctx);
              await _cancelTrip(tripId);
            },
          ),
        UListItem(
          card: false,
          icon: Icons.delete_rounded,
          iconColor: UColors.danger,
          title: 'Hapus Perjalanan',
          onTap: () async {
            Navigator.pop(ctx);
            await _deleteTrip(tripId, _tripName(t, tripId));
          },
        ),
      ]),
    ));
  }

  // Catatan kosong dulu tampil sebagai judul kosong.
  String _tripName(Map<String, dynamic> t, int tripId) {
    final note = '${t['note'] ?? ''}'.trim();
    return note.isEmpty ? 'Perjalanan #$tripId' : note;
  }

  void _open(int tripId) => Navigator.push(
      context, uRoute(FinanceTripDetailPage(tripId: tripId))).then((_) => _load());

  Future<void> _cancelTrip(int tripId) async {
    final ok = await uConfirm(
      context,
      title: 'Batalkan Perjalanan?',
      message: 'Statusnya menjadi Dibatalkan. Semua transaksi tetap tersimpan.',
      confirmLabel: 'Batalkan',
      cancelLabel: 'Tidak',
      icon: Icons.cancel_rounded,
      color: UColors.warning,
    );
    if (!ok || !mounted) return;
    try {
      await ApiService.financeTripCancel(tripId: tripId);
      if (!mounted) return;
      uSnack(context, 'Perjalanan dibatalkan');
      _load();
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _deleteTrip(int tripId, String name) async {
    final ok = await uConfirm(
      context,
      title: 'Hapus Perjalanan?',
      message: 'Hapus "$name"? Semua data transaksi dalam perjalanan ini ikut terhapus.',
      confirmLabel: 'Hapus',
      cancelLabel: 'Tidak',
      icon: Icons.delete_rounded,
      color: UColors.danger,
    );
    if (!ok || !mounted) return;
    try {
      await ApiService.financeTripDelete(tripId: tripId);
      if (!mounted) return;
      uSnack(context, 'Perjalanan dihapus');
      _load();
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Perjalanan Jakarta',
      subtitle: 'Catat jual, beli & biaya perjalanan',
      actions: [
        UHeaderIconBtn(icon: Icons.refresh_rounded, tooltip: 'Muat ulang', onTap: _load),
      ],
      fab: FloatingActionButton.extended(
        onPressed: _newTrip,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Perjalanan Baru'),
      ),
      onRefresh: _load,
      body: _loading
          ? const USkeletonList(count: 5)
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, 100),
              itemCount: _trips.length + 1,
              itemBuilder: (_, i) {
                if (_failed && _trips.isEmpty) return UErrorState(onRetry: _load);
                if (_trips.isEmpty) {
                  return UEmptyState(
                    icon: Icons.local_shipping_rounded,
                    title: 'Belum ada perjalanan',
                    subtitle: 'Catat penjualan, pembelian, dan biaya per perjalanan.',
                    action: UTonalButton(
                      label: 'Buka Perjalanan Baru',
                      icon: Icons.add_rounded,
                      onTap: _newTrip,
                    ),
                  );
                }
                if (i == _trips.length) {
                  return const Padding(
                    padding: EdgeInsets.only(top: USpace.sm),
                    child: Text(
                      'Tekan lama untuk batal/hapus perjalanan',
                      textAlign: TextAlign.center,
                      style: UText.caption,
                    ),
                  );
                }
                return _tripCard(_trips[i] as Map<String, dynamic>);
              },
            ),
    );
  }

  Widget _tripCard(Map<String, dynamic> t) {
    final status = '${t['status']}';
    final isOpen = status == 'OPEN';
    final net    = financeInt(t['net_result']);
    final income = financeInt(t['total_income']);
    final tripId = int.tryParse('${t['id']}') ?? 0;
    final color  = isOpen
        ? UColors.primary
        : status == 'CANCELLED' ? UColors.danger : UColors.success;

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UCard(
        padding: const EdgeInsets.all(USpace.md + 2),
        borderColor: isOpen ? UColors.primary.withValues(alpha: 0.35) : null,
        onTap: () => _open(tripId),
        onLongPress: () => _showTripOptions(t, tripId),
        child: Column(children: [
          UListItem(
            card: false,
            padding: EdgeInsets.zero,
            icon: Icons.local_shipping_rounded,
            iconColor: color,
            title: _tripName(t, tripId),
            subtitle: uDateLabel('${t['trip_date'] ?? ''}'),
            below: UBadge(
              isOpen ? 'Berlangsung' : status == 'CANCELLED' ? 'Dibatalkan' : 'Selesai',
              color: color,
            ),
            trailing: const Icon(Icons.chevron_right_rounded,
                size: 22, color: UColors.textLight),
          ),
          if (!isOpen) ...[
            const SizedBox(height: USpace.md),
            UStatRow(children: [
              UMiniStat(label: 'Pemasukan', value: uRupiah(income),
                  color: UColors.success),
              UMiniStat(label: 'Hasil Bersih', value: uRupiah(net),
                  color: net >= 0 ? UColors.success : UColors.danger),
            ]),
          ],
        ]),
      ),
    );
  }
}
