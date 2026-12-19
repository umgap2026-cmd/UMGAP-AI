// ════════════════════════════════════════════
//  finance_expense_page.dart — Pengeluaran
// ════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api_service.dart';
import 'u_kit.dart';

class FinanceExpensePage extends StatefulWidget {
  const FinanceExpensePage({super.key});
  @override State<FinanceExpensePage> createState() => _FinanceExpensePageState();
}

class _FinanceExpensePageState extends State<FinanceExpensePage> {
  final _noteCtrl = TextEditingController();
  bool  _loading  = false;
  final List<Map<String, dynamic>> _items = [];

  @override
  void initState() { super.initState(); _addItem(); }

  @override
  void dispose() { _noteCtrl.dispose(); super.dispose(); }

  void _addItem() => setState(() => _items.add({
    'name':    TextEditingController(),
    'nominal': TextEditingController(),
  }));

  void _removeItem(int i) {
    (_items[i]['name']    as TextEditingController).dispose();
    (_items[i]['nominal'] as TextEditingController).dispose();
    setState(() => _items.removeAt(i));
  }

  int get _total => _items.fold(0, (sum, item) =>
  sum + (int.tryParse((item['nominal'] as TextEditingController).text) ?? 0));

  Future<void> _submit() async {
    if (_items.isEmpty) { uSnack(context, 'Tambah minimal 1 pengeluaran', isError: true); return; }
    for (final item in _items) {
      if ((item['name'] as TextEditingController).text.trim().isEmpty) {
        uSnack(context, 'Isi nama pengeluaran', isError: true); return;
      }
      if ((int.tryParse((item['nominal'] as TextEditingController).text) ?? 0) <= 0) {
        uSnack(context, 'Isi nominal pengeluaran', isError: true); return;
      }
    }

    setState(() => _loading = true);
    HapticFeedback.heavyImpact();
    try {
      await ApiService.financeExpense(
        note:  _noteCtrl.text.trim(),
        items: _items.map((item) => {
          'expense_name': (item['name'] as TextEditingController).text.trim(),
          'subtotal':     int.tryParse((item['nominal'] as TextEditingController).text) ?? 0,
        }).toList(),
      );
      if (!mounted) return;
      HapticFeedback.lightImpact();
      uSnack(context, 'Pengeluaran disimpan');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      HapticFeedback.vibrate();
      uSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Pengeluaran',
      subtitle: 'Ongkir, makan, operasional, dll',
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(USpace.base),
        children: [
          UCard(
            child: UField(
              controller: _noteCtrl,
              label: 'Keterangan (opsional)',
              hint: 'Contoh: Perjalanan Jakarta',
              prefixIcon: Icons.sticky_note_2_rounded,
            ),
          ),
          const SizedBox(height: USpace.lg),
          USectionHeader(
            title: 'Detail Pengeluaran',
            trailing: UTonalButton(
              label: 'Tambah', icon: Icons.add_rounded, onTap: _addItem),
          ),
          const SizedBox(height: USpace.md),
          for (final e in _items.asMap().entries)
            Padding(
              padding: const EdgeInsets.only(bottom: USpace.sm + 2),
              child: UCard(
                child: Column(children: [
                  Row(children: [
                    const UIconTile(Icons.payments_rounded,
                        color: UColors.danger, size: 34),
                    const SizedBox(width: USpace.sm + 2),
                    Expanded(child: Text('Pengeluaran ${e.key + 1}', style: UText.h5)),
                    if (_items.length > 1)
                      UIconAction(Icons.close_rounded,
                          color: UColors.danger,
                          tooltip: 'Hapus baris',
                          onTap: () => _removeItem(e.key)),
                  ]),
                  const SizedBox(height: USpace.md),
                  UField(
                    controller: e.value['name'] as TextEditingController,
                    label: 'Nama',
                    hint: 'Ongkir, makan, bensin…',
                    prefixIcon: Icons.label_rounded,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: USpace.md),
                  UField(
                    controller: e.value['nominal'] as TextEditingController,
                    label: 'Nominal',
                    hint: '0',
                    prefixText: 'Rp ',
                    keyboard: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                  ),
                ]),
              ),
            ),
        ],
      ),
      bottomBar: UBottomBar(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          UKeyValue('Total Keluar', uRupiah(_total), bold: true, color: UColors.danger),
          const SizedBox(height: USpace.sm),
          UPrimaryButton(
            label: 'Simpan Pengeluaran',
            icon: Icons.save_rounded,
            loading: _loading,
            onPressed: _loading ? null : _submit,
          ),
        ]),
      ),
    );
  }
}
