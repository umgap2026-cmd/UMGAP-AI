import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'cache_service.dart';
import 'finance_widgets.dart';

// ── Format compact: 1.2 M, 500 Jt, 150 Rb, 5.000 ────────────
String _compact(num v) {
  if (v <= 0) return 'Rp -';
  if (v >= 1000000000) return 'Rp ${(v / 1000000000).toStringAsFixed(1)} M';
  if (v >= 1000000)    return 'Rp ${(v / 1000000).toStringAsFixed(1)} Jt';
  if (v >= 1000)       return 'Rp ${(v / 1000).toStringAsFixed(0)} Rb';
  return 'Rp ${v.toStringAsFixed(0)}';
}

class FinanceStockPage extends StatefulWidget {
  const FinanceStockPage({super.key});
  @override
  State<FinanceStockPage> createState() => _FinanceStockPageState();
}

class _FinanceStockPageState extends State<FinanceStockPage> {
  bool          _loading = true;
  bool _failed = false;
  List<dynamic> _materials = [];
  int           _totalValue = 0;
  final _searchCtrl = TextEditingController();
  String        _query = '';

  List<dynamic> get _filteredMaterials {
    if (_query.trim().isEmpty) return _materials;
    final q = _query.trim().toLowerCase();
    return _materials.where((m) {
      final name = '${(m as Map)['name'] ?? m['material_name'] ?? ''}'.toLowerCase();
      return name.contains(q);
    }).toList();
  }

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    // Tampilkan cache dulu (instant)
    final cached = await CacheService.get(CacheService.kMaterials);
    if (cached != null && mounted) {
      setState(() {
        _materials  = List<dynamic>.from(cached['materials'] ?? []);
        _totalValue = (cached['total_value'] as num?)?.toInt() ?? 0;
        _loading    = false;
      });
    } else {
      setState(() => _loading = true);
    }
    // Fetch API di background
    try {
      final res = await ApiService.financeGetMaterials();
      if (!mounted) return;
      await CacheService.set(CacheService.kMaterials, res);
      final mats  = List<dynamic>.from(res['materials'] ?? []);
      final total = (res['total_value'] as num?)?.toInt() ?? 0;
      setState(() { _materials = mats; _totalValue = total; _loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
      if (_materials.isEmpty) uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _showAddMaterial() async {
    final nameCtrl  = TextEditingController();
    final unitCtrl  = TextEditingController(text: 'kg');
    final qtyCtrl   = TextEditingController();
    final priceCtrl = TextEditingController();

    var saving = false;

    await uShowSheet(context, (ctx) => StatefulBuilder(builder: (ctx, setS) => USheet(
      title: 'Tambah Barang Baru',
      subtitle: 'Langsung masuk ke daftar stok gudang',
      icon: Icons.add_box_rounded,
      iconColor: UColors.teal,
      footer: UPrimaryButton(
        label: 'Simpan Barang',
        icon: Icons.save_rounded,
        loading: saving,
        onPressed: saving ? null : () async {
          final name  = nameCtrl.text.trim();
          final unit  = unitCtrl.text.trim().isEmpty ? 'kg' : unitCtrl.text.trim();
          final qty   = double.tryParse(qtyCtrl.text.trim()) ?? 0;
          final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
          if (name.isEmpty) { uSnack(context, 'Nama barang wajib diisi', isError: true); return; }
          if (qty > 0 && price <= 0) { uSnack(context, 'Harga beli wajib diisi jika ada stok awal', isError: true); return; }
          setS(() => saving = true);
          try {
            await ApiService.financeAddMaterial(name: name, unit: unit, initQty: qty, initPrice: price);
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) { uSnack(context, 'Barang "$name" berhasil ditambahkan'); await _load(); }
          } catch (e) {
            if (mounted) uSnack(context, e.toString(), isError: true);
            setS(() => saving = false);
          }
        },
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        UField(
          controller: nameCtrl,
          label: 'Nama Barang *',
          hint: 'Contoh: BC, TM',
          prefixIcon: Icons.label_rounded,
          autofocus: true,
        ),
        const SizedBox(height: USpace.md),
        UField(
          controller: unitCtrl,
          label: 'Satuan',
          hint: 'kg / liter / pcs',
          prefixIcon: Icons.straighten_rounded,
        ),
        const SizedBox(height: USpace.lg),
        const UFieldLabel('Stok awal (opsional)'),
        Row(children: [
          Expanded(child: UField(
            controller: qtyCtrl,
            label: 'Jumlah Awal',
            hint: '0',
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          )),
          const SizedBox(width: USpace.md),
          Expanded(child: UField(
            controller: priceCtrl,
            label: 'Harga Beli',
            hint: '0',
            prefixText: 'Rp ',
            keyboard: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          )),
        ]),
      ]),
    )));
  }

  Future<void> _showAddStock(Map<String, dynamic> material) async {
    final qtyCtrl   = TextEditingController();
    final priceCtrl = TextEditingController();
    final matName   = '${material['name']}';
    final matUnit   = '${material['unit'] ?? 'kg'}';
    final matId     = (material['id'] as num).toInt();
    var saving = false;

    await uShowSheet(context, (ctx) => StatefulBuilder(builder: (ctx, setS) => USheet(
      title: 'Tambah Stok $matName',
      subtitle: 'Untuk barang yang stoknya kurang/habis',
      icon: Icons.add_shopping_cart_rounded,
      iconColor: UColors.teal,
      footer: UPrimaryButton(
        label: 'Tambah Stok',
        icon: Icons.save_rounded,
        loading: saving,
        onPressed: saving ? null : () async {
          final qty   = double.tryParse(qtyCtrl.text.trim()) ?? 0;
          final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
          if (qty <= 0) { uSnack(context, 'Jumlah stok harus lebih dari 0', isError: true); return; }
          if (price <= 0) { uSnack(context, 'Harga wajib diisi', isError: true); return; }
          setS(() => saving = true);
          try {
            await ApiService.financeAddMaterialStock(
                materialId: matId, qty: qty, price: price);
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) { uSnack(context, 'Stok "$matName" berhasil ditambah'); await _load(); }
          } catch (e) {
            if (mounted) uSnack(context, e.toString(), isError: true);
            setS(() => saving = false);
          }
        },
      ),
      child: Row(children: [
        Expanded(child: UField(
          controller: qtyCtrl,
          label: 'Jumlah ($matUnit) *',
          hint: '0',
          autofocus: true,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
        )),
        const SizedBox(width: USpace.md),
        Expanded(child: UField(
          controller: priceCtrl,
          label: 'Harga/$matUnit *',
          hint: '0',
          prefixText: 'Rp ',
          keyboard: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        )),
      ]),
    )));
  }

  Future<void> _showOpname(Map<String, dynamic> material) async {
    final qtyCtrl   = TextEditingController();
    final priceCtrl = TextEditingController();
    final noteCtrl  = TextEditingController();
    final matName   = '${material['name']}';
    final matUnit   = '${material['unit'] ?? 'kg'}';
    final matId     = (material['id'] as num).toInt();
    double toD(dynamic v) => v == null ? 0.0 : double.tryParse('$v') ?? 0.0;
    final bookQty   = toD(material['qty_kg']);
    var saving = false;

    await uShowSheet(context, (ctx) => StatefulBuilder(builder: (ctx, setS) => USheet(
      title: 'Opname $matName',
      subtitle: 'Stok buku saat ini: ${bookQty.toStringAsFixed(1)} $matUnit',
      icon: Icons.balance_rounded,
      iconColor: UColors.teal,
      footer: UPrimaryButton(
        label: 'Catat Opname',
        icon: Icons.save_rounded,
        loading: saving,
        onPressed: saving ? null : () async {
          final qty = double.tryParse(qtyCtrl.text.trim());
          if (qty == null) { uSnack(context, 'Stok fisik wajib diisi', isError: true); return; }
          final price = int.tryParse(priceCtrl.text.trim());
          setS(() => saving = true);
          try {
            final result = await ApiService.financeOpname(
                materialId: matId, actualQty: qty,
                note: noteCtrl.text.trim(), price: price);
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) {
              final type = '${result['type']}';
              final diff = (result['diff'] as num?)?.toDouble() ?? 0;
              final msg = type == 'sesuai'
                  ? 'Stok sudah sesuai, tidak ada penyesuaian.'
                  : type == 'koreksi_tambah'
                      ? 'Opname: kelebihan ${diff.toStringAsFixed(1)}, stok dikoreksi tambah.'
                      : 'Opname: susut ${diff.abs().toStringAsFixed(1)} tercatat.';
              uSnack(context, msg);
              await _load();
            }
          } catch (e) {
            if (mounted) uSnack(context, e.toString(), isError: true);
            setS(() => saving = false);
          }
        },
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        UField(
          controller: qtyCtrl,
          label: 'Stok Fisik ($matUnit) *',
          hint: '0',
          prefixIcon: Icons.scale_rounded,
          autofocus: true,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: USpace.md),
        UField(
          controller: priceCtrl,
          label: 'Harga/$matUnit (opsional)',
          hint: '0',
          prefixText: 'Rp ',
          keyboard: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: USpace.xs + 2),
        const Text('Isi harga hanya kalau stok fisik lebih banyak dan HPP belum ada.',
            style: UText.caption),
        const SizedBox(height: USpace.md),
        UField(
          controller: noteCtrl,
          label: 'Catatan (opsional)',
          hint: 'Contoh: opname mingguan',
          prefixIcon: Icons.sticky_note_2_rounded,
        ),
      ]),
    )));
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredMaterials;
    final kosong = _materials.where(
        (m) => (double.tryParse('${(m as Map)['qty_kg'] ?? 0}') ?? 0) <= 0).length;

    return UAppScaffold(
      title: 'Stok Gudang',
      subtitle: 'Jumlah, HPP, dan nilai barang',
      actions: [
        UHeaderIconBtn(icon: Icons.refresh_rounded, tooltip: 'Muat ulang', onTap: _load),
      ],
      headerChild: USearchField(
        controller: _searchCtrl,
        hint: 'Cari nama barang…',
        onChanged: (v) => setState(() => _query = v),
        suffix: _query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close_rounded, color: UColors.textSoft, size: 18),
                onPressed: () { _searchCtrl.clear(); setState(() => _query = ''); },
              ),
      ),
      fab: FloatingActionButton.extended(
        onPressed: _showAddMaterial,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Barang Baru'),
      ),
      onRefresh: _load,
      body: _loading
          ? const USkeletonList(hero: true, heroHeight: 120, count: 5)
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, 100),
              itemCount: 1 + (list.isEmpty ? 1 : list.length),
              itemBuilder: (_, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: USpace.md),
                    child: UGlassHero(
                      accent: UColors.aqua,
                      child: UHeroAmount(
                        label: 'Total Nilai Stok',
                        value: _compact(_totalValue),
                        caption: '${_materials.length} barang'
                            '${kosong > 0 ? ', $kosong stok kosong' : ''}',
                        trailing: const UIconTile(Icons.inventory_2_rounded,
                            color: UColors.onGlassBlue, onGlass: true, size: 48),
                      ),
                    ),
                  );
                }
                if (_failed && _materials.isEmpty) return UErrorState(onRetry: _load);
                if (list.isEmpty) {
                  return _materials.isEmpty
                      ? const UEmptyState(
                          icon: Icons.inventory_2_rounded,
                          title: 'Belum ada barang di gudang',
                          subtitle: 'Ketuk "Barang Baru" untuk menambahkan',
                        )
                      : const UEmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'Barang tidak ditemukan',
                          subtitle: 'Coba kata kunci lain.',
                        );
                }
                return _materialCard(list[i - 1] as Map<String, dynamic>);
              },
            ),
    );
  }

  Widget _materialCard(Map<String, dynamic> m) {
    final qty   = double.tryParse('${m['qty_kg'] ?? 0}') ?? 0.0;
    final avg   = financeInt(m['avg_cost_per_kg']);
    final value = financeInt(m['total_value']);
    final unit  = '${m['unit'] ?? 'kg'}';
    final color = qty > 0 ? UColors.teal : UColors.textSoft;

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UCard(
        padding: const EdgeInsets.all(USpace.md + 2),
        onTap: () => _showAddStock(m),
        child: Column(children: [
          UListItem(
            card: false,
            padding: EdgeInsets.zero,
            icon: Icons.inventory_2_rounded,
            iconColor: color,
            title: '${m['name']}',
            titleMaxLines: 2,
            subtitle: '${qty.toStringAsFixed(1)} $unit • HPP ${uRupiah(avg)}/$unit',
            amount: _compact(value),
            amountColor: color,
            amountNote: 'Nilai stok',
          ),
          const SizedBox(height: USpace.md),
          Row(children: [
            if (qty <= 0)
              const UBadge('Stok kosong', color: UColors.danger,
                  icon: Icons.error_rounded),
            const Spacer(),
            UTonalButton(
              label: 'Opname', icon: Icons.balance_rounded,
              color: UColors.textMid, onTap: () => _showOpname(m)),
            const SizedBox(width: USpace.sm),
            UTonalButton(
              label: 'Tambah', icon: Icons.add_rounded,
              color: UColors.teal, onTap: () => _showAddStock(m)),
          ]),
        ]),
      ),
    );
  }
}
