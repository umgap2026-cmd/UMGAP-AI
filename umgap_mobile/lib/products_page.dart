import 'package:flutter/material.dart';
import 'api_service.dart';
import 'u_kit.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});
  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  bool loading = true;
  bool _failed = false; // gagal memuat, beda dari "memang kosong"
  List<dynamic> rows = [];
  final _search = TextEditingController();

  @override
  void initState() { super.initState(); load(); }

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> load() async {
    try {
      final result = await ApiService.getProducts();
      if (!mounted) return;
      setState(() { rows = result; loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { loading = false; _failed = true; });
      uSnack(context, e.toString(), isError: true);
    }
  }

  List<dynamic> get _filtered {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return rows;
    return rows.where((e) => '${Map<String,dynamic>.from(e)['name']}'.toLowerCase().contains(q)).toList();
  }

  String _formatRp(dynamic v) {
    final n = int.tryParse('$v') ?? 0;
    return 'Rp ${n.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
  }

  Future<void> addOrEdit({Map<String, dynamic>? item}) async {
    final name  = TextEditingController(text: item?['name']?.toString() ?? '');
    final price = TextEditingController(text: item?['price']?.toString() ?? '0');

    final ok = await uShowSheet<bool>(
      context,
      (ctx) => USheet(
        title: item == null ? 'Tambah Produk' : 'Edit Produk',
        icon: Icons.inventory_2_rounded,
        footer: Row(children: [
          Expanded(
            child: USecondaryButton(
              label: 'Batal',
              color: UColors.textMid,
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ),
          const SizedBox(width: USpace.md),
          Expanded(
            flex: 2,
            child: UPrimaryButton(
              label: 'Simpan',
              icon: Icons.check_rounded,
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ),
        ]),
        child: Column(children: [
          UField(controller: name, label: 'Nama Produk',
              hint: 'Contoh: Produk A', prefixIcon: Icons.label_rounded),
          const SizedBox(height: USpace.md),
          UField(controller: price, label: 'Harga', hint: '0',
              prefixIcon: Icons.payments_rounded, prefixText: 'Rp ',
              keyboard: TextInputType.number),
        ]),
      ),
    );

    if (ok != true) return;
    try {
      if (item == null) {
        await ApiService.addProduct(name: name.text.trim(), price: int.tryParse(price.text) ?? 0);
      } else {
        await ApiService.updateProduct(id: item['id'], name: name.text.trim(), price: int.tryParse(price.text) ?? 0);
      }
      await load();
      if (mounted) uSnack(context, item == null ? 'Produk ditambahkan' : 'Produk diupdate');
    } catch (e) {
      if (!mounted) return;
      uSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return UAppScaffold(
      title: 'Produk Global',
      subtitle: loading || _failed ? null : '${rows.length} produk',
      onRefresh: load,
      fab: FloatingActionButton.extended(
        onPressed: () => addOrEdit(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Produk'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              USpace.base, USpace.base, USpace.base, USpace.xs),
          child: USearchField(
            controller: _search,
            hint: 'Cari produk…',
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: loading
              ? const USkeletonList()
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.fromLTRB(
                      USpace.base, USpace.sm, USpace.base, 100),
                  itemCount: filtered.isEmpty ? 1 : filtered.length,
                  itemBuilder: (_, i) {
                    if (_failed && rows.isEmpty) return UErrorState(onRetry: load);
                    if (filtered.isEmpty) {
                      return const UEmptyState(
                          icon: Icons.inventory_2_rounded, title: 'Tidak ada produk');
                    }
                    final item = Map<String, dynamic>.from(filtered[i]);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
                      child: UListItem(
                        icon: Icons.inventory_2_rounded,
                        title: '${item['name']}',
                        titleMaxLines: 2,
                        below: Padding(
                          padding: const EdgeInsets.only(top: USpace.xs),
                          child: Text(_formatRp(item['price']),
                              style: UText.amount.copyWith(color: UColors.primary)),
                        ),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          UIconAction(Icons.edit_rounded, tooltip: 'Edit',
                              onTap: () => addOrEdit(item: item)),
                          const SizedBox(width: USpace.sm),
                          UIconAction(
                            Icons.delete_rounded,
                            color: UColors.danger,
                            tooltip: 'Hapus',
                            onTap: () async {
                              await ApiService.deleteProduct(item['id']);
                              await load();
                              if (mounted) uSnack(this.context, 'Produk dihapus');
                            },
                          ),
                        ]),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
