import 'package:flutter/material.dart';

import 'api_service.dart';
import 'u_kit.dart';

class AdminHppAiPage extends StatefulWidget {
  const AdminHppAiPage({super.key});

  @override
  State<AdminHppAiPage> createState() => _AdminHppAiPageState();
}

class _AdminHppAiPageState extends State<AdminHppAiPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _productNameController = TextEditingController();
  final _batchSizeController = TextEditingController(text: '1');
  final _packagingCostController = TextEditingController(text: '0');
  final _overheadCostController = TextEditingController(text: '0');
  final _laborCostController = TextEditingController(text: '0');
  final _otherCostController = TextEditingController(text: '0');
  final _targetMarginController = TextEditingController(text: '30');
  final _desiredSellingPriceController = TextEditingController(text: '0');

  bool _loading = false;
  Map<String, dynamic>? _result;
  final List<Map<String, TextEditingController>> _items = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _addItem(prefillName: 'Bahan Utama');
    _addItem(prefillName: 'Bahan Pendukung');
  }

  @override
  void dispose() {
    _tabController.dispose();
    _productNameController.dispose();
    _batchSizeController.dispose();
    _packagingCostController.dispose();
    _overheadCostController.dispose();
    _laborCostController.dispose();
    _otherCostController.dispose();
    _targetMarginController.dispose();
    _desiredSellingPriceController.dispose();
    for (final item in _items) {
      for (final c in item.values) {
        c.dispose();
      }
    }
    super.dispose();
  }

  void _addItem({String prefillName = ''}) {
    setState(() {
      _items.add({
        'name': TextEditingController(text: prefillName),
        'qty': TextEditingController(text: '1'),
        'unit': TextEditingController(text: 'pcs'),
        'unit_cost': TextEditingController(text: '0'),
      });
    });
  }

  void _removeItem(int index) {
    if (_items.length <= 1) return;
    final removed = _items.removeAt(index);
    for (final c in removed.values) {
      c.dispose();
    }
    setState(() {});
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final items = _items.map((item) {
        return {
          'name': item['name']!.text.trim(),
          'qty': double.tryParse(item['qty']!.text.replaceAll(',', '.')) ?? 0,
          'unit': item['unit']!.text.trim().isEmpty ? 'pcs' : item['unit']!.text.trim(),
          'unit_cost': double.tryParse(item['unit_cost']!.text.replaceAll(',', '.')) ?? 0,
        };
      }).where((e) => (e['name'] as String).isNotEmpty).toList();

      if (items.isEmpty) {
        throw 'Minimal isi 1 bahan baku';
      }

      final result = await ApiService.calculateHppAi(
        productName: _productNameController.text.trim(),
        batchSize: int.tryParse(_batchSizeController.text) ?? 1,
        packagingCost: double.tryParse(_packagingCostController.text.replaceAll(',', '.')) ?? 0,
        overheadCost: double.tryParse(_overheadCostController.text.replaceAll(',', '.')) ?? 0,
        laborCost: double.tryParse(_laborCostController.text.replaceAll(',', '.')) ?? 0,
        otherCost: double.tryParse(_otherCostController.text.replaceAll(',', '.')) ?? 0,
        targetMarginPercent: double.tryParse(_targetMarginController.text.replaceAll(',', '.')) ?? 0,
        desiredSellingPrice: double.tryParse(_desiredSellingPriceController.text.replaceAll(',', '.')) ?? 0,
        items: items,
      );

      if (!mounted) return;
      setState(() => _result = result);
      _showSnack('Analisis HPP AI berhasil dibuat');
      _tabController.animateTo(1);
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal hitung HPP: $e', isError: true);
    }
    if (mounted) setState(() => _loading = false);
  }

  void _showSnack(String msg, {bool isError = false}) =>
      uSnack(context, msg, isError: isError);

  String _rupiah(dynamic value) {
    final number = (value is num) ? value.toDouble() : double.tryParse('$value') ?? 0;
    final fixed = number.toStringAsFixed(number % 1 == 0 ? 0 : 2);
    final parts = fixed.split('.');
    final chars = parts[0].split('').reversed.toList();
    final buffer = StringBuffer();
    for (int i = 0; i < chars.length; i++) {
      if (i > 0 && i % 3 == 0) buffer.write('.');
      buffer.write(chars[i]);
    }
    final whole = buffer.toString().split('').reversed.join();
    final decimal = parts.length > 1 && parts[1] != '00' ? ',${parts[1]}' : '';
    return 'Rp $whole$decimal';
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'HPP AI',
      subtitle: 'Analisis Harga Pokok Produksi',
      headerChild: UTabSwitch(
        controller: _tabController,
        labels: const ['Kalkulator', 'Insight AI'],
        icons: const [Icons.calculate_rounded, Icons.auto_awesome_rounded],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildFormTab(), _buildInsightTab()],
      ),
    );
  }

  static const _pad = EdgeInsets.fromLTRB(
      USpace.base, USpace.base, USpace.base, USpace.x2l);

  static const _decimal = TextInputType.numberWithOptions(decimal: true);

  Widget _pair(Widget a, Widget b) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: a),
      const SizedBox(width: USpace.sm + 2),
      Expanded(child: b),
    ],
  );

  Widget _buildFormTab() {
    const gap = SizedBox(height: USpace.md);
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: _pad,
      children: [
        const UInfoBox(
          'Hitung HPP + insight AI sebelum menetapkan harga jual.',
          icon: Icons.auto_graph_rounded,
        ),
        gap,
        USectionCard(
          title: 'Informasi Produk',
          icon: Icons.inventory_2_rounded,
          child: Column(children: [
            UField(controller: _productNameController, label: 'Nama Produk',
                hint: 'Contoh: Roti Coklat Premium', prefixIcon: Icons.label_rounded),
            gap,
            _pair(
              UField(controller: _batchSizeController, label: 'Jumlah per Batch',
                  prefixIcon: Icons.layers_rounded, keyboard: TextInputType.number),
              UField(controller: _targetMarginController, label: 'Target Margin %',
                  prefixIcon: Icons.percent_rounded, keyboard: _decimal),
            ),
            gap,
            UField(controller: _desiredSellingPriceController,
                label: 'Harga Jual yang Diinginkan', prefixText: 'Rp ',
                prefixIcon: Icons.sell_rounded, keyboard: _decimal),
          ]),
        ),
        gap,
        USectionCard(
          title: 'Biaya Tambahan',
          icon: Icons.account_balance_wallet_rounded,
          iconColor: UColors.amber,
          child: Column(children: [
            _pair(
              UField(controller: _packagingCostController, label: 'Kemasan',
                  prefixIcon: Icons.all_inbox_rounded, keyboard: _decimal),
              UField(controller: _overheadCostController, label: 'Overhead',
                  prefixIcon: Icons.home_repair_service_rounded, keyboard: _decimal),
            ),
            gap,
            _pair(
              UField(controller: _laborCostController, label: 'Tenaga Kerja',
                  prefixIcon: Icons.badge_rounded, keyboard: _decimal),
              UField(controller: _otherCostController, label: 'Biaya Lain',
                  prefixIcon: Icons.more_horiz_rounded, keyboard: _decimal),
            ),
          ]),
        ),
        const SizedBox(height: USpace.lg),
        USectionHeader(
          title: 'Bahan Baku',
          trailing: UTonalButton(
            label: 'Tambah Bahan',
            icon: Icons.add_rounded,
            onTap: _addItem,
          ),
        ),
        gap,
        for (var i = 0; i < _items.length; i++) _ingredientCard(i),
        const SizedBox(height: USpace.sm),
        UPrimaryButton(
          label: 'Hitung HPP AI',
          icon: Icons.auto_awesome_rounded,
          onPressed: _loading ? null : _submit,
          loading: _loading,
        ),
      ],
    );
  }

  Widget _ingredientCard(int index) {
    final item = _items[index];
    const gap = SizedBox(height: USpace.md);
    return Padding(
      // Kunci ikut datanya: menghapus bahan di tengah tidak menggeser isian lain
      key: ObjectKey(item),
      padding: const EdgeInsets.only(bottom: USpace.md),
      child: USectionCard(
        title: 'Bahan ${index + 1}',
        icon: Icons.shopping_basket_rounded,
        iconColor: UColors.teal,
        trailing: _items.length > 1
            ? UIconAction(Icons.delete_rounded, color: UColors.danger,
                tooltip: 'Hapus bahan', onTap: () => _removeItem(index))
            : null,
        child: Column(children: [
          UField(controller: item['name']!, label: 'Nama Bahan',
              prefixIcon: Icons.label_rounded),
          gap,
          _pair(
            UField(controller: item['qty']!, label: 'Qty',
                prefixIcon: Icons.numbers_rounded, keyboard: _decimal),
            UField(controller: item['unit']!, label: 'Satuan',
                prefixIcon: Icons.straighten_rounded),
          ),
          gap,
          UField(controller: item['unit_cost']!, label: 'Harga per Satuan',
              prefixText: 'Rp ', prefixIcon: Icons.payments_rounded, keyboard: _decimal),
        ]),
      ),
    );
  }

  Widget _buildInsightTab() {
    if (_result == null) {
      return ListView(children: const [
        UEmptyState(
          icon: Icons.auto_awesome_rounded,
          title: 'Belum ada analisis HPP',
          subtitle: 'Isi kalkulator lalu tekan Hitung HPP AI',
        ),
      ]);
    }

    final summary = Map<String, dynamic>.from(_result!['summary'] ?? {});
    final ai = Map<String, dynamic>.from(_result!['ai'] ?? {});
    final topCostItems = List<Map<String, dynamic>>.from(_result!['top_cost_items'] ?? const []);
    const gap = SizedBox(height: USpace.md);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: _pad,
      children: [
        UGlassHero(
          accent: UColors.roleAdmin,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            UHeroAmount(
              label: 'Rekomendasi Harga',
              value: _rupiah(summary['recommended_selling_price']),
            ),
            const UGlassDivider(),
            UKeyValue('HPP / unit', _rupiah(summary['hpp_per_unit']), onGlass: true),
            UKeyValue('Margin estimasi', '${summary['estimated_margin_percent'] ?? 0}%',
                onGlass: true),
          ]),
        ),
        gap,
        USectionCard(
          title: 'Ringkasan Biaya',
          icon: Icons.receipt_long_rounded,
          child: Column(children: [
            UKeyValue('Bahan Baku', _rupiah(summary['total_material_cost'])),
            UKeyValue('Total Biaya', _rupiah(summary['total_cost'])),
            UKeyValue('Profit / Unit', _rupiah(summary['estimated_profit_per_unit']),
                color: UColors.success),
            UKeyValue('Harga Jual Input', _rupiah(summary['desired_selling_price'])),
          ]),
        ),
        gap,
        USectionCard(
          title: 'Komponen Biaya Terbesar',
          icon: Icons.stacked_bar_chart_rounded,
          iconColor: UColors.amber,
          child: topCostItems.isEmpty
              ? const Text('Belum ada data.', style: UText.bodyS)
              : Column(children: [
                  for (final (i, item) in topCostItems.indexed) ...[
                    if (i > 0) const Divider(height: USpace.base, color: UColors.divider),
                    UListItem(
                      card: false,
                      padding: const EdgeInsets.symmetric(vertical: USpace.xs),
                      icon: Icons.shopping_basket_rounded,
                      iconColor: UColors.teal,
                      title: '${item['name'] ?? '-'}',
                      subtitle: '${item['qty'] ?? 0} ${item['unit'] ?? ''} × '
                          '${_rupiah(item['unit_cost'])}',
                      amount: _rupiah(item['subtotal']),
                    ),
                  ],
                ]),
        ),
        gap,
        _aiSummaryCard(ai),
        gap,
        _bulletCard('Saran Optimasi', Icons.lightbulb_rounded, UColors.success,
            List<String>.from(ai['suggestions'] ?? const [])),
        gap,
        _bulletCard('Risiko yang Perlu Dicek', Icons.warning_rounded, UColors.warning,
            List<String>.from(ai['risks'] ?? const [])),
      ],
    );
  }

  Widget _aiSummaryCard(Map<String, dynamic> ai) {
    final available = ai['available'] == true;
    return USectionCard(
      title: 'Insight AI',
      icon: Icons.auto_awesome_rounded,
      iconColor: UColors.purple,
      trailing: UBadge(available ? 'AI aktif' : 'Analisis lokal',
          color: available ? UColors.success : UColors.warning),
      child: Text('${ai['summary'] ?? '-'}', style: UText.body),
    );
  }

  Widget _bulletCard(String title, IconData icon, Color color, List<String> items) {
    final list = items.isEmpty ? ['Belum ada data.'] : items;
    return USectionCard(
      title: title,
      icon: icon,
      iconColor: color,
      child: Column(children: [
        for (final (i, text) in list.indexed) ...[
          if (i > 0) const SizedBox(height: USpace.sm),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              margin: const EdgeInsets.only(top: 7),
              width: 6, height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: USpace.sm + 2),
            Expanded(child: Text(text, style: UText.bodyS)),
          ]),
        ],
      ]),
    );
  }
}
