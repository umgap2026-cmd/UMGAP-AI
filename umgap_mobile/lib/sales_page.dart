import 'package:flutter/material.dart';
import 'api_service.dart';
import 'attendance_widgets.dart' show attendanceLabel;
import 'u_kit.dart';

// ════════════════════════════════════════════
//  SALES PAGE
// ════════════════════════════════════════════
class SalesPage extends StatefulWidget {
  const SalesPage({super.key});
  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  bool loading = true;
  List<dynamic> rows = [];
  List<dynamic> products = [];
  int? selectedProductId;
  final qty  = TextEditingController(text: '1');
  final note = TextEditingController();
  bool submitting = false;

  @override
  void initState() { super.initState(); load(); }

  @override
  void dispose() { qty.dispose(); note.dispose(); super.dispose(); }

  Future<void> load() async {
    try {
      final sales = await ApiService.getSales();
      final prod  = await ApiService.getGlobalProducts();
      if (!mounted) return;
      setState(() {
        rows = sales; products = prod; loading = false;
        if (products.isNotEmpty && selectedProductId == null) {
          selectedProductId = products.first['id'] as int;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> submit() async {
    if (selectedProductId == null) return;
    setState(() => submitting = true);
    try {
      await ApiService.submitSale(productId: selectedProductId!, qty: int.tryParse(qty.text) ?? 0, note: note.text);
      note.clear(); qty.text = '1';
      await load();
      if (mounted) uSnack(context, 'Penjualan berhasil dicatat');
    } catch (e) {
      if (!mounted) return;
      uSnack(context, e.toString(), isError: true);
    }
    if (mounted) setState(() => submitting = false);
  }

  Color _statusColor(String s) {
    final u = s.toUpperCase();
    if (u.contains('APPROVED')) return UColors.success;
    if (u.contains('PENDING'))  return UColors.purple;
    if (u.contains('REJECTED')) return UColors.danger;
    return UColors.textSoft;
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Penjualan',
      onRefresh: load,
      body: loading
          ? const USkeletonList(hero: true, heroHeight: 300, count: 3)
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, USpace.x2l),
              children: [
                // ── Form card ──
                USectionCard(
                  title: 'Input Penjualan',
                  icon: Icons.shopping_bag_rounded,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    UDropdownField<int>(
                      label: 'Produk',
                      icon: Icons.inventory_2_rounded,
                      hint: 'Pilih produk',
                      value: selectedProductId,
                      items: [
                        for (final e in products)
                          (
                            (e as Map)['id'] as int,
                            '${e['name']} — ${uRupiah(e['price'])}',
                          ),
                      ],
                      onChanged: (v) => setState(() => selectedProductId = v),
                    ),
                    const SizedBox(height: USpace.md),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: UField(controller: qty, label: 'Qty',
                          keyboard: TextInputType.number,
                          prefixIcon: Icons.numbers_rounded)),
                      const SizedBox(width: USpace.md),
                      Expanded(flex: 2, child: UField(controller: note, label: 'Catatan',
                          hint: 'Opsional', prefixIcon: Icons.sticky_note_2_rounded)),
                    ]),
                    const SizedBox(height: USpace.base),
                    UPrimaryButton(label: 'Kirim Penjualan',
                        onPressed: submitting ? null : submit,
                        loading: submitting, icon: Icons.send_rounded),
                  ]),
                ),

                const SizedBox(height: USpace.xl),
                const USectionHeader(title: 'Riwayat Penjualan'),
                const SizedBox(height: USpace.md),

                if (rows.isEmpty)
                  const UEmptyState(icon: Icons.shopping_bag_rounded,
                      title: 'Belum ada penjualan', compact: true),
                for (final e in rows) _saleRow(Map<String, dynamic>.from(e)),
              ],
            ),
    );
  }

  Widget _saleRow(Map<String, dynamic> item) {
    final status = '${item['status'] ?? '-'}';
    final note   = '${item['note'] ?? ''}';
    final color  = _statusColor(status);
    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UListItem(
        icon: Icons.shopping_bag_rounded,
        iconColor: color,
        title: '${item['product_name'] ?? '-'}',
        subtitle: 'Qty: ${item['qty'] ?? 0}${note.isEmpty ? '' : ' • $note'}',
        trailing: UBadge(attendanceLabel(status), color: color),
      ),
    );
  }
}
