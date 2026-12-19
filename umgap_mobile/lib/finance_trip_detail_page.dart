import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'cache_service.dart';
import 'finance_widgets.dart';

// ════════════════════════════════════════════
//  DETAIL PERJALANAN — semua aksi dalam 1 trip
// ════════════════════════════════════════════
class FinanceTripDetailPage extends StatefulWidget {
  final int tripId;
  const FinanceTripDetailPage({super.key, required this.tripId});
  @override State<FinanceTripDetailPage> createState() => _FinanceTripDetailPageState();
}

class _FinanceTripDetailPageState extends State<FinanceTripDetailPage> {
  bool  _loading = true;
  bool  _failed  = false;
  Map<String, dynamic> _data = {};
  List<dynamic> _materials   = [];

  bool get _isOpen {
    final trip = _data['trip'];
    if (trip == null) return false;
    return '${(trip as Map<String, dynamic>)['status']}' == 'OPEN';
  }

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final tripKey = CacheService.kTripDetail(widget.tripId);
    // Materials dari cache dulu
    final cachedMat = await CacheService.get(CacheService.kMaterials);
    // Trip detail dari cache dulu
    final cachedTrip = await CacheService.get(tripKey);
    if (cachedTrip != null && mounted) {
      setState(() {
        _data      = cachedTrip;
        _materials = cachedMat != null
            ? List<dynamic>.from(cachedMat['materials'] ?? [])
            : [];
        _loading   = false;
      });
    } else {
      setState(() => _loading = true);
    }
    // Background refresh
    try {
      final results = await Future.wait([
        ApiService.financeTripDetail(tripId: widget.tripId),
        ApiService.financeGetMaterials(),
      ]);
      if (!mounted) return;
      final tripData = results[0];
      final matData  = results[1];
      await Future.wait([
        CacheService.set(tripKey, tripData),
        CacheService.set(CacheService.kMaterials, matData),
      ]);
      setState(() {
        _data      = tripData;
        _materials = matData['materials'] ?? [];
        _loading   = false;
        _failed    = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
      if (_data.isEmpty) uSnack(context, e.toString(), isError: true);
    }
  }

  // ── Input Jual ke Lapak ──────────────────
  Future<void> _addSell() async {
    final parties = List<dynamic>.from(_data['parties'] ?? []);
    await _showItemDialog(
      title:     'Jual ke Lapak',
      color:     UColors.success,
      icon:      Icons.point_of_sale_rounded,
      showParty: true,
      parties:   parties,
      showPayment: true,
      onSubmit:  (partyId, partyName, payType, items) async {
        await ApiService.financeTripSell(
          tripId:      widget.tripId,
          partyId:     partyId,
          partyName:   partyName,
          paymentType: payType,
          items:       items,
        );
      },
    );
  }

  // ── Input Beli -- judul ikut nama/catatan perjalanan yg dibuat
  //    user (dulu hardcode "di Jakarta", bikin salah kalau perjalanan
  //    ke kota lain) ──────────────────────────
  String get _tripLabel {
    final trip = (_data['trip'] ?? <String, dynamic>{}) as Map<String, dynamic>;
    final note = '${trip['note'] ?? ''}'.trim();
    return note.isEmpty ? 'Perjalanan #${widget.tripId}' : note;
  }

  Future<void> _addBuy() async {
    await _showItemDialog(
      title:     'Beli Barang',
      color:     UColors.danger,
      icon:      Icons.shopping_cart_rounded,
      showParty: false,
      parties:   [],
      showPayment: false,
      onSubmit:  (_, __, ___, items) async {
        await ApiService.financeTripBuy(
          tripId: widget.tripId,
          items:  items,
        );
      },
    );
  }

  // ── Input Pengeluaran ────────────────────
  Future<void> _addExpense() async {
    final nameCtrl = TextEditingController();
    final nomCtrl  = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => UDialog(
        icon: Icons.payments_rounded,
        iconColor: UColors.danger,
        title: 'Biaya Perjalanan',
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          UField(
            controller: nameCtrl,
            label: 'Keterangan',
            hint: 'Ongkir, makan, bensin…',
            prefixIcon: Icons.label_rounded,
          ),
          const SizedBox(height: USpace.md),
          UField(
            controller: nomCtrl,
            label: 'Nominal',
            hint: '0',
            prefixText: 'Rp ',
            keyboard: TextInputType.number,
          ),
        ]),
        actions: [
          USecondaryButton(label: 'Batal', height: 46, color: UColors.textMid,
              onPressed: () => Navigator.pop(ctx, false)),
          UPrimaryButton(label: 'Simpan', height: 46,
              onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ApiService.financeTripExpense(tripId: widget.tripId, items: [{
        'expense_name': nameCtrl.text.trim().isEmpty ? 'Pengeluaran' : nameCtrl.text.trim(),
        'subtotal':     double.tryParse(nomCtrl.text) ?? 0,
      }]);
      if (mounted) { uSnack(context, 'Pengeluaran dicatat'); _load(); }
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
    nameCtrl.dispose(); nomCtrl.dispose();
  }

  // ── Input Balikan ────────────────────────
  Future<void> _addReturn() async {
    int? matId;
    final qtyCtrl   = TextEditingController();
    final noteCtrl  = TextEditingController();
    bool toStock    = true;

    final ok = await uShowSheet<bool>(context, (ctx) => StatefulBuilder(
      builder: (ctx, setS) => USheet(
        title: 'Catat Balikan Barang',
        subtitle: 'Barang yang dibawa pulang atau dibuang',
        icon: Icons.undo_rounded,
        iconColor: UColors.purple,
        footer: UPrimaryButton(
          label: 'Simpan',
          icon: Icons.save_rounded,
          onPressed: () => Navigator.pop(ctx, true),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UDropdownField<int>(
            label: 'Jenis Barang',
            value: matId,
            hint: 'Pilih barang',
            icon: Icons.inventory_2_rounded,
            items: [
              for (final m in _materials)
                (int.tryParse('${(m as Map)['id']}') ?? 0, '${m['name']}'),
            ],
            onChanged: (v) => setS(() => matId = v),
          ),
          const SizedBox(height: USpace.md),
          UField(
            controller: qtyCtrl,
            label: 'Berat (kg)',
            hint: '0',
            prefixIcon: Icons.scale_rounded,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: USpace.md),
          UField(
            controller: noteCtrl,
            label: 'Keterangan',
            hint: 'Contoh: barang kotor',
            prefixIcon: Icons.sticky_note_2_rounded,
          ),
          const SizedBox(height: USpace.md),
          const UFieldLabel('Barangnya ke mana?'),
          USegmented(
            labels: const ['Masuk Stok', 'Dibuang'],
            icons: const [Icons.inventory_2_rounded, Icons.delete_rounded],
            color: toStock ? UColors.success : UColors.danger,
            index: toStock ? 0 : 1,
            onChanged: (i) => setS(() => toStock = i == 0),
          ),
        ]),
      ),
    ));

    // Batal / tutup sheet = tidak menyimpan apa pun.
    if (ok != true) return;
    if (matId == null || !mounted) return;
    try {
      await ApiService.financeTripReturn(tripId: widget.tripId, items: [{
        'material_id':    matId,
        'qty_kg':         double.tryParse(qtyCtrl.text) ?? 0,
        'return_to_stock': toStock,
        'note':           noteCtrl.text.trim(),
      }]);
      if (mounted) {
        uSnack(context, toStock ? 'Balikan masuk stok' : 'Balikan dicatat (dibuang)');
        _load();
      }
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
    qtyCtrl.dispose(); noteCtrl.dispose();
  }

  // ── Tutup perjalanan ─────────────────────
  Future<void> _closeTrip() async {
    final summary = (_data['summary'] ?? <String, dynamic>{}) as Map<String, dynamic>;
    final net     = (double.tryParse('${summary['net_result'] ?? 0}') ?? 0).toInt();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => UDialog(
        icon: Icons.flag_rounded,
        title: 'Tutup Perjalanan?',
        message: 'Setelah ditutup tidak bisa tambah transaksi lagi.',
        content: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: USpace.base, vertical: USpace.sm),
          decoration: BoxDecoration(
            color: net >= 0 ? UColors.successLight : UColors.dangerLight,
            borderRadius: BorderRadius.circular(URadius.md),
          ),
          child: UKeyValue('Estimasi Hasil Bersih', uRupiah(net), bold: true,
              color: net >= 0 ? UColors.success : UColors.danger),
        ),
        actions: [
          USecondaryButton(label: 'Batal', height: 46, color: UColors.textMid,
              onPressed: () => Navigator.pop(ctx, false)),
          UPrimaryButton(label: 'Tutup', height: 46,
              onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      HapticFeedback.heavyImpact();
      final res = await ApiService.financeTripClose(tripId: widget.tripId);
      if (!mounted) return;
      final finalNet = (double.tryParse('${res['net_result'] ?? 0}') ?? 0).toInt();
      uSnack(context, 'Perjalanan ditutup! Hasil: ${uRupiah(finalNet)}');
      _load();
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  // ── Generic item dialog ──────────────────
  Future<void> _showItemDialog({
    required String title,
    required Color  color,
    required IconData icon,
    required bool showParty,
    required bool showPayment,
    required List<dynamic> parties,
    required Future<void> Function(int? partyId, String partyName,
        String payType, List<Map<String, dynamic>> items) onSubmit,
  }) async {
    int?   partyId;
    String partyName  = '';
    final  partyCtrl  = TextEditingController();
    String payType    = 'CASH';
    final  items      = <Map<String, dynamic>>[];
    Map<String, dynamic> newItem() => {
      'material_id': null,
      'qty_ctrl':    TextEditingController(),
      'price_ctrl':  TextEditingController(),
    };
    items.add(newItem());

    await uShowSheet(context, (ctx) => StatefulBuilder(builder: (ctx, setS) {
      final total = items.fold<int>(0, (sum, item) {
        final qty   = double.tryParse((item['qty_ctrl'] as TextEditingController).text) ?? 0;
        final price = double.tryParse((item['price_ctrl'] as TextEditingController).text) ?? 0;
        return sum + (qty * price).toInt();
      });

      return USheet(
        heightFactor: 0.9,
        title: title,
        subtitle: _tripLabel,
        icon: icon,
        iconColor: color,
        footer: Column(mainAxisSize: MainAxisSize.min, children: [
          UKeyValue('Total', uRupiah(total), bold: true, color: color),
          const SizedBox(height: USpace.sm),
          UPrimaryButton(
            label: 'Simpan',
            icon: Icons.save_rounded,
            onPressed: () async {
              final submitItems = items.map((item) => {
                'material_id':  item['material_id'],
                'qty_kg':       double.tryParse(
                    (item['qty_ctrl'] as TextEditingController).text) ?? 0,
                'price_per_kg': double.tryParse(
                    (item['price_ctrl'] as TextEditingController).text) ?? 0,
              }).toList();
              Navigator.pop(ctx);
              try {
                HapticFeedback.mediumImpact();
                await onSubmit(partyId, partyName, payType, submitItems);
                if (mounted) { uSnack(context, 'Berhasil disimpan'); _load(); }
              } catch (e) {
                if (mounted) uSnack(context, e.toString(), isError: true);
              }
            },
          ),
        ]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Pilih lapak
          if (showParty) ...[
            if (parties.isNotEmpty) ...[
              UDropdownField<int>(
                label: 'Pilih Lapak',
                value: partyId,
                hint: 'Pilih lapak atau ketik baru',
                icon: Icons.storefront_rounded,
                items: [
                  for (final p in parties)
                    (int.tryParse('${(p as Map)['id']}') ?? 0, '${p['name']}'),
                ],
                onChanged: (v) => setS(() => partyId = v),
              ),
              const SizedBox(height: USpace.md),
            ],
            UField(
              controller: partyCtrl,
              label: partyId == null ? 'Nama Lapak Baru' : 'Atau ketik nama baru',
              prefixIcon: Icons.edit_rounded,
              onChanged: (v) => partyName = v,
            ),
            const SizedBox(height: USpace.md),
          ],

          // Metode pembayaran
          if (showPayment) ...[
            const UFieldLabel('Metode Pembayaran'),
            USegmented(
              labels: const ['Tunai', 'Transfer', 'Hutang'],
              index: const ['CASH', 'TRANSFER', 'HUTANG'].indexOf(payType),
              onChanged: (i) => setS(
                  () => payType = const ['CASH', 'TRANSFER', 'HUTANG'][i]),
            ),
            const SizedBox(height: USpace.lg),
          ],

          // Barang
          USectionHeader(
            title: 'Barang',
            trailing: UTonalButton(
              label: 'Tambah',
              icon: Icons.add_rounded,
              onTap: () => setS(() => items.add(newItem())),
            ),
          ),
          const SizedBox(height: USpace.md),
          for (final e in items.asMap().entries)
            _itemForm(
              index: e.key,
              item: e.value,
              setS: setS,
              onRemove: items.length > 1
                  ? () => setS(() => items.removeAt(e.key))
                  : null,
            ),
        ]),
      );
    }));
  }

  // Satu baris barang di form jual/beli
  Widget _itemForm({
    required int index,
    required Map<String, dynamic> item,
    required StateSetter setS,
    VoidCallback? onRemove,
  }) {
    final matId = item['material_id'] as int?;
    final selected = matId == null
        ? null
        : _materials.firstWhere(
            (m) => (int.tryParse('${(m as Map)['id']}') ?? 0) == matId,
            orElse: () => <String, dynamic>{},
          ) as Map<String, dynamic>;
    final stok = double.tryParse('${selected?['qty_kg'] ?? 0}') ?? 0.0;
    final avg  = financeInt(selected?['avg_cost_per_kg']);

    return Container(
      key: ObjectKey(item),
      margin: const EdgeInsets.only(bottom: USpace.sm + 2),
      padding: const EdgeInsets.all(USpace.md),
      decoration: BoxDecoration(
        color: UColors.surface,
        borderRadius: BorderRadius.circular(URadius.lg),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Barang ${index + 1}', style: UText.h5)),
          if (onRemove != null)
            UIconAction(Icons.close_rounded, color: UColors.danger, size: 32,
                tooltip: 'Hapus baris', onTap: onRemove),
        ]),
        const SizedBox(height: USpace.sm),
        UDropdownField<int>(
          value: matId,
          hint: 'Pilih barang',
          icon: Icons.inventory_2_rounded,
          items: [
            for (final m in _materials)
              (
                int.tryParse('${(m as Map)['id']}') ?? 0,
                '${m['name']} · ${financeQty(m['qty_kg'])} kg'
                    ' · ${uRupiah(financeInt(m['avg_cost_per_kg']))}/kg',
              ),
          ],
          onChanged: (v) => setS(() => item['material_id'] = v),
        ),
        if (selected != null) ...[
          const SizedBox(height: USpace.sm),
          UBadge(
            stok > 0
                ? 'Tersedia ${stok.toStringAsFixed(1)} kg • HPP ${uRupiah(avg)}/kg'
                : 'Stok kosong',
            icon: stok > 0 ? Icons.inventory_2_rounded : Icons.warning_rounded,
            color: stok > 0 ? UColors.success : UColors.danger,
          ),
        ],
        const SizedBox(height: USpace.md),
        Row(children: [
          Expanded(child: UField(
            controller: item['qty_ctrl'] as TextEditingController,
            label: 'Berat (kg)',
            hint: '0',
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setS(() {}),
          )),
          const SizedBox(width: USpace.md),
          Expanded(child: UField(
            controller: item['price_ctrl'] as TextEditingController,
            label: 'Harga/kg',
            hint: '0',
            prefixText: 'Rp ',
            keyboard: TextInputType.number,
            onChanged: (_) => setS(() {}),
          )),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const UAppScaffold(
        title: 'Detail Perjalanan',
        body: USkeletonList(hero: true, heroHeight: 180, count: 4),
      );
    }

    if (_failed && _data.isEmpty) {
      return UAppScaffold(
        title: 'Detail Perjalanan',
        body: ListView(
          padding: const EdgeInsets.all(USpace.base),
          children: [UErrorState(onRetry: _load)],
        ),
      );
    }

    final trip    = (_data['trip']    ?? <String, dynamic>{}) as Map<String, dynamic>;
    final items   = List<dynamic>.from(_data['items']   ?? []);
    final summary = (_data['summary'] ?? <String, dynamic>{}) as Map<String, dynamic>;
    final net     = financeInt(summary['net_result']);
    final status  = '${trip['status']}';

    return UAppScaffold(
      title: _tripLabel,
      subtitle: uDateLabel('${trip['trip_date'] ?? '-'}'),
      onRefresh: _load,
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(
            USpace.base, USpace.base, USpace.base, USpace.x2l),
        children: [
          UGlassHero(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              UHeroAmount(
                label: 'Hasil Bersih',
                value: uRupiah(net),
                color: net >= 0 ? UColors.onGlassGreen : UColors.onGlassRed,
                trailing: UBadge(
                  _isOpen
                      ? 'Berlangsung'
                      : status == 'CANCELLED' ? 'Dibatalkan' : 'Selesai',
                  onGlass: true,
                  color: _isOpen
                      ? UColors.onGlassBlue
                      : status == 'CANCELLED'
                          ? UColors.onGlassRed : UColors.onGlassGreen,
                ),
              ),
              const SizedBox(height: USpace.base),
              UStatRow(children: [
                UMiniStat(
                  label: 'Jual', onGlass: true, color: UColors.onGlassGreen,
                  value: uRupiah(financeInt(summary['total_jual']))),
                UMiniStat(
                  label: 'Beli', onGlass: true, color: UColors.onGlassRed,
                  value: uRupiah(financeInt(summary['total_beli']))),
                UMiniStat(
                  label: 'Biaya', onGlass: true, color: UColors.onGlassRed,
                  value: uRupiah(financeInt(summary['total_expense']))),
              ]),
            ]),
          ),
          const SizedBox(height: USpace.lg),
          if (items.isEmpty)
            UEmptyState(
              icon: Icons.receipt_long_rounded,
              title: 'Belum ada transaksi',
              subtitle: _isOpen ? 'Ketuk tombol di bawah untuk mulai catat' : '',
            )
          else ...[
            USectionHeader(
              title: 'Transaksi',
              trailing: UBadge('${items.length}', color: UColors.primary),
            ),
            const SizedBox(height: USpace.md),
            for (final item in items) _itemCard(item as Map<String, dynamic>),
          ],
        ],
      ),

      // Tombol aksi hanya jika perjalanan masih OPEN
      bottomBar: !_isOpen ? null : UBottomBar(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: _actionTile('Jual', Icons.point_of_sale_rounded,
                UColors.success, _addSell)),
            const SizedBox(width: USpace.sm),
            Expanded(child: _actionTile('Beli', Icons.shopping_cart_rounded,
                UColors.danger, _addBuy)),
            const SizedBox(width: USpace.sm),
            Expanded(child: _actionTile('Biaya', Icons.payments_rounded,
                UColors.warning, _addExpense)),
            const SizedBox(width: USpace.sm),
            Expanded(child: _actionTile('Balikan', Icons.undo_rounded,
                UColors.purple, _addReturn)),
          ]),
          const SizedBox(height: USpace.md),
          USecondaryButton(
            label: 'Tutup & Selesaikan Perjalanan',
            icon: Icons.flag_rounded,
            height: 46,
            onPressed: _closeTrip,
          ),
        ]),
      ),
    );
  }

  Widget _actionTile(String label, IconData icon, Color color, VoidCallback onTap) =>
      UPressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: USpace.sm + 1),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(URadius.md),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: USpace.xs),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: UText.caption.copyWith(
                    color: color, fontWeight: FontWeight.w700)),
          ]),
        ),
      );

  Widget _itemCard(Map<String, dynamic> item) {
    final type = '${item['type']}';
    final qty  = double.tryParse('${item['qty_kg'] ?? 0}') ?? 0;
    final style = switch (type) {
      'JUAL'    => const FinanceTxnStyle('Jual ke lapak',
          Icons.point_of_sale_rounded, UColors.success, '+'),
      'BELI'    => const FinanceTxnStyle('Beli barang',
          Icons.shopping_cart_rounded, UColors.danger, '-'),
      'EXPENSE' => FinanceTxnStyle('${item['expense_name'] ?? 'Pengeluaran'}',
          Icons.payments_rounded, UColors.danger, '-'),
      'RETURN'  => const FinanceTxnStyle('Balikan barang',
          Icons.undo_rounded, UColors.purple, ''),
      _         => FinanceTxnStyle(type,
          Icons.receipt_long_rounded, UColors.textSoft, ''),
    };
    final pay = item['payment_type'];

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UListItem(
        icon: style.icon,
        iconColor: style.color,
        title: style.label,
        titleMaxLines: 2,
        subtitle: [
          if (item['material_name'] != null && type != 'EXPENSE') '${item['material_name']}',
          if (qty > 0) '${qty.toStringAsFixed(1)} kg',
          if (item['party_name'] != null) '${item['party_name']}',
        ].join(' • '),
        below: pay != null && type == 'JUAL'
            ? UBadge(financePayLabel(pay),
                color: '$pay' == 'HUTANG' ? UColors.danger : UColors.info)
            : null,
        amount: style.amount(financeInt(item['subtotal'])),
        amountColor: style.color,
      ),
    );
  }
}
