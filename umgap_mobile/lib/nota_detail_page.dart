import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'finance_widgets.dart';
import 'invoice_page.dart';
import 'invoice_print_page.dart';

// Parse "DD/MM/YYYY HH:MM:SS" (format created_at_wib dari backend) jadi
// DateTime -- dipakai supaya cetak ulang nota lama ikut tanggal nota
// ASLINYA, bukan tanggal hari ini dicetak ulang.
DateTime? _parseWibDate(String? s) {
  if (s == null || s.isEmpty) return null;
  try {
    final parts = s.split(' ');
    final dmy = parts[0].split('/');
    final hms = parts.length > 1 ? parts[1].split(':') : ['0', '0', '0'];
    return DateTime(
      int.parse(dmy[2]), int.parse(dmy[1]), int.parse(dmy[0]),
      int.parse(hms[0]), hms.length > 1 ? int.parse(hms[1]) : 0,
      hms.length > 2 ? int.parse(hms[2]) : 0,
    );
  } catch (_) {
    return null;
  }
}

// ════════════════════════════════════════════
//  DETAIL NOTA — dipanggil dari Riwayat Nota
//  (baca fin_transactions via get_fin_invoice_detail,
//   sumber yg sama dgn invoice_print.html di web)
// ════════════════════════════════════════════
class NotaDetailPage extends StatefulWidget {
  final int txnId;
  const NotaDetailPage({super.key, required this.txnId});

  @override
  State<NotaDetailPage> createState() => _NotaDetailPageState();
}

class _NotaDetailPageState extends State<NotaDetailPage> {
  bool _loading = true;
  bool _cancelling = false;
  bool _changed = false;
  Map<String, dynamic>? _invoice;
  List<dynamic> _items = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res = await ApiService.invoiceFullDetail(widget.txnId);
      if (!mounted) return;
      setState(() {
        _invoice = Map<String, dynamic>.from(res['invoice'] ?? {});
        _items   = List<dynamic>.from(res['items'] ?? []);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = uErrorText(e); });
    }
  }

  void _printNota() {
    final inv = _invoice;
    if (inv == null) return;
    final isBeli = inv['nota_type'] == 'BELI';
    final cartItems = _items.map((it) {
      final m = Map<String, dynamic>.from(it);
      final note = '${m['note'] ?? ''}';
      return CartItem(
        productId:   (m['material_id'] as num?)?.toInt() ?? 0,
        productName: '${m['product_name'] ?? '-'}',
        price:       (m['price'] as num?)?.toInt() ?? 0,
        qty:         (m['qty'] as num?)?.toDouble() ?? 0,
        isReturn:    m['is_return'] == true,
        note:        note.isNotEmpty ? note : null,
      );
    }).toList();

    Navigator.push(context, MaterialPageRoute(
      builder: (_) => InvoicePrintPage(
        invoiceId:       inv['id'],
        invoiceNo:       '${inv['invoice_no'] ?? ''}',
        customerName:    '${inv['customer_name'] ?? ''}',
        customerPhone:   '${inv['customer_phone'] ?? ''}',
        paymentMethod:   '${inv['payment_method'] ?? 'CASH'}',
        notes:           '${inv['notes'] ?? ''}',
        discount:        (inv['discount'] as num?)?.toDouble() ?? 0,
        subtotal:        (inv['subtotal'] as num?)?.toDouble() ?? 0,
        reverseSubtotal: (inv['reverse_subtotal'] as num?)?.toDouble() ?? 0,
        grandTotal:      (inv['grand_total'] as num?)?.toDouble() ?? 0,
        dpExcess:        (inv['dp_excess'] as num?)?.toDouble() ?? 0,
        dpExcessAsCash:  inv['dp_excess_as_cash'] == true,
        items:           cartItems,
        isPaid:          inv['is_paid'] == true,
        isBeli:          isBeli,
        createdAt:       _parseWibDate(inv['created_at_wib'] as String?),
      ),
    ));
  }

  Future<void> _editNota() async {
    final updated = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => InvoicePage(editTxnId: widget.txnId),
    ));
    if (updated == true) {
      _changed = true;
      _load();
    }
  }

  void _snack(String msg, {bool isError = false}) {
    uSnack(context, msg, isError: isError);
  }

  String _rp(num v) {
    final s = v.abs().toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');
    return (v < 0 ? '-Rp ' : 'Rp ') + s;
  }

  // Sinkron dgn REASON_TEMPLATES di routes/web/nota.py
  static const _deleteReasons = {
    'SALAH_INPUT': 'Salah input data',
    'DUPLIKAT': 'Nota duplikat',
    'BATAL_PELANGGAN': 'Dibatalkan pelanggan',
    'BATAL_PEMASOK': 'Dibatalkan pemasok',
    'SALAH_JUMLAH_HARGA': 'Kesalahan jumlah/harga barang',
    'UJI_COBA': 'Nota uji coba',
    'LAINNYA': 'Lainnya…',
  };

  Future<void> _cancelNota() async {
    String mode = 'REVERSE';
    String reasonTemplate = 'SALAH_INPUT';
    final reasonOtherCtrl = TextEditingController();

    final ok = await uShowSheet<bool>(context, (ctx) => StatefulBuilder(
      builder: (ctx, setD) => USheet(
        title: 'Hapus Nota',
        subtitle: '${_invoice?['invoice_no'] ?? ''}',
        icon: Icons.delete_rounded,
        iconColor: UColors.danger,
        footer: Row(children: [
          Expanded(
            child: USecondaryButton(label: 'Batal', color: UColors.textMid,
                onPressed: () => Navigator.pop(ctx, false)),
          ),
          const SizedBox(width: USpace.md),
          Expanded(
            child: UPrimaryButton(
              label: 'Ya, Hapus',
              color: UColors.danger,
              onPressed: () {
                if (reasonTemplate == 'LAINNYA' && reasonOtherCtrl.text.trim().isEmpty) {
                  _snack('Alasan wajib diisi', isError: true);
                  return;
                }
                Navigator.pop(ctx, true);
              },
            ),
          ),
        ]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const UFieldLabel('Bagaimana stok & keuangan diperlakukan?'),
          _modeOption(
            title: 'Kembalikan stok & keuangan',
            caption: 'Stok, HPP, dan hutang/piutang terkait dikembalikan',
            selected: mode == 'REVERSE',
            onTap: () => setD(() => mode = 'REVERSE'),
          ),
          const SizedBox(height: USpace.sm),
          _modeOption(
            title: 'Hapus dari riwayat saja',
            caption: 'Stok & keuangan TIDAK disentuh',
            selected: mode == 'KEEP',
            onTap: () => setD(() => mode = 'KEEP'),
          ),
          const SizedBox(height: USpace.base),
          UDropdownField<String>(
            label: 'Alasan penghapusan',
            value: reasonTemplate,
            items: [
              for (final e in _deleteReasons.entries) (e.key, e.value),
            ],
            onChanged: (v) => setD(() => reasonTemplate = v!),
          ),
          if (reasonTemplate == 'LAINNYA') ...[
            const SizedBox(height: USpace.md),
            UField(controller: reasonOtherCtrl, label: 'Tulis alasan'),
          ],
        ]),
      ),
    ));
    if (ok != true) return;

    setState(() => _cancelling = true);
    try {
      await ApiService.invoiceDelete(
        txnId: widget.txnId,
        mode: mode,
        reasonTemplate: reasonTemplate,
        reasonOther: reasonOtherCtrl.text.trim(),
      );
      if (!mounted) return;
      _snack(mode == 'REVERSE'
          ? 'Nota dihapus, stok & keuangan sudah dikembalikan'
          : 'Nota dihapus dari riwayat');
      _changed = true;
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal menghapus: $e', isError: true);
      setState(() => _cancelling = false);
    }
  }

  Widget _modeOption({
    required String title,
    required String caption,
    required bool selected,
    required VoidCallback onTap,
  }) => UCard(
    padding: const EdgeInsets.all(USpace.md),
    borderColor: selected ? UColors.primary : UColors.inputBorder,
    onTap: onTap,
    child: Row(children: [
      Icon(selected
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          color: selected ? UColors.primary : UColors.textLight, size: 22),
      const SizedBox(width: USpace.md),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: UText.h5),
          const SizedBox(height: 2),
          Text(caption, style: UText.caption),
        ]),
      ),
    ]),
  );

  String _buildWaText() {
    final inv = _invoice!;
    final isBeli = inv['nota_type'] == 'BELI';
    final buf = StringBuffer();
    buf.writeln('🧾 *${isBeli ? "Nota Pembelian" : "Nota Penjualan"}*');
    buf.writeln('No. Nota : ${inv['invoice_no'] ?? '-'}');
    buf.writeln('Tanggal  : ${inv['created_at_wib'] ?? '-'}');
    buf.writeln('${isBeli ? "Pemasok" : "Customer"} : ${inv['customer_name']?.toString().isNotEmpty == true ? inv['customer_name'] : '-'}');
    buf.writeln('');
    for (final it in _items) {
      final item = it as Map<String, dynamic>;
      final isReturn = item['is_return'] == true;
      final qty = (item['qty'] as num?)?.toDouble() ?? 0;
      final price = (item['price'] as num?)?.toDouble() ?? 0;
      final sub = (item['subtotal'] as num?)?.toDouble() ?? 0;
      buf.writeln('${item['product_name'] ?? '-'}'
          '${isReturn ? (isBeli ? " (Jual)" : " (Beli)") : ""}');
      buf.writeln('  ${_fmtQty(qty)} ${item['unit'] ?? ''} x ${_rp(price)} = '
          '${isReturn ? "-" : ""}${_rp(sub)}');
    }
    buf.writeln('');
    buf.writeln('Subtotal : ${_rp((inv['subtotal'] as num?)?.toDouble() ?? 0)}');
    final revSub = (inv['reverse_subtotal'] as num?)?.toDouble() ?? 0;
    if (revSub > 0) buf.writeln('Barang ${isBeli ? "Jual" : "Beli"} : -${_rp(revSub)}');
    final disc = (inv['discount'] as num?)?.toDouble() ?? 0;
    if (disc > 0) buf.writeln('Diskon : -${_rp(disc)}');
    buf.writeln('*TOTAL : ${_rp((inv['grand_total'] as num?)?.toDouble() ?? 0)}*');
    buf.writeln(inv['is_paid'] == true ? '✅ Lunas' : '⏳ Belum Lunas');
    return buf.toString();
  }

  String _fmtQty(double q) =>
      q == q.truncateToDouble() ? q.toInt().toString() : q.toStringAsFixed(2);

  Future<void> _shareWa() async {
    if (_invoice == null) return;
    final text = _buildWaText();
    final encoded = Uri.encodeComponent(text);
    final waScheme = Uri.parse('whatsapp://send?text=$encoded');
    final waWeb    = Uri.parse('https://wa.me/?text=$encoded');
    if (await canLaunchUrl(waScheme)) {
      await launchUrl(waScheme, mode: LaunchMode.externalApplication);
      return;
    }
    if (await canLaunchUrl(waWeb)) {
      await launchUrl(waWeb, mode: LaunchMode.externalApplication);
      return;
    }
    await Share.share(text, subject: 'Nota ${_invoice!['invoice_no'] ?? ''}');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _changed);
      },
      child: UAppScaffold(
        title: '${_invoice?['invoice_no'] ?? 'Detail Nota'}',
        subtitle: _invoice == null
            ? null
            : uDateTimeLabel('${_invoice!['created_at_wib'] ?? '-'}'),
        onBack: () => Navigator.pop(context, _changed),
        actions: [
          if (_invoice != null)
            UHeaderIconBtn(icon: Icons.print_rounded,
                tooltip: 'Cetak / bagikan PDF & gambar', onTap: _printNota),
          if (_invoice != null && _invoice!['cancelled_at'] == null)
            UHeaderIconBtn(icon: Icons.edit_rounded,
                tooltip: 'Edit nota', onTap: _editNota),
          if (_invoice != null)
            UHeaderIconBtn(icon: Icons.share_rounded,
                tooltip: 'Bagikan ke WA', onTap: _shareWa),
        ],
        onRefresh: _load,
        body: _loading
            ? const USkeletonList(hero: true, heroHeight: 130, count: 4)
            : _error != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(USpace.base),
                    children: [
                      UErrorState(
                        title: 'Nota belum bisa dimuat',
                        subtitle: _error!,
                        onRetry: _load,
                      ),
                    ],
                  )
                : _buildDetail(),
      ),
    );
  }

  Widget _buildDetail() {
    final inv = _invoice!;
    final isBeli = inv['nota_type'] == 'BELI';
    final isPaid = inv['is_paid'] == true;
    final isCancelled = inv['cancelled_at'] != null;
    final hasMixed = inv['has_mixed_items'] == true;
    final color    = isBeli ? UColors.danger : UColors.success;
    final customer = '${inv['customer_name'] ?? ''}';
    final dpExcess = (inv['dp_excess'] as num?)?.toDouble() ?? 0;
    final dpAsCash = inv['dp_excess_as_cash'] == true;
    final reverse  = (inv['reverse_subtotal'] as num?)?.toDouble() ?? 0;

    final forwardItems = _items.where((e) => (e as Map)['is_return'] != true).toList();
    final reverseItems = _items.where((e) => (e as Map)['is_return'] == true).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(
          USpace.base, USpace.base, USpace.base, USpace.x2l),
      children: [
        UGlassHero(
          accent: isBeli ? UColors.danger : UColors.green,
          child: UHeroAmount(
            label: isBeli ? 'Nota Pembelian' : 'Nota Penjualan',
            value: _rp((inv['grand_total'] as num?)?.toDouble() ?? 0),
            caption: customer.isEmpty ? null : customer,
            trailing: UBadge(
              isCancelled ? 'Dibatalkan' : isPaid ? 'Lunas' : 'Belum Lunas',
              onGlass: true,
              color: isCancelled
                  ? UColors.onGlassRed
                  : isPaid ? UColors.onGlassGreen : UColors.onGlassAmber,
            ),
          ),
        ),
        const SizedBox(height: USpace.md),

        // ── Info ──
        USectionCard(
          title: 'Informasi Nota',
          icon: Icons.info_rounded,
          child: Column(children: [
            UKeyValue(isBeli ? 'Pemasok' : 'Customer', customer.isEmpty ? '-' : customer),
            if (inv['customer_phone']?.toString().isNotEmpty == true)
              UKeyValue('No. HP', '${inv['customer_phone']}'),
            UKeyValue('Kasir', '${inv['created_by_name'] ?? '-'}'),
            UKeyValue('Pembayaran', financePayLabel(inv['payment_method'])),
            if (inv['notes']?.toString().isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: USpace.sm),
                child: UInfoBox('${inv['notes']}', icon: Icons.sticky_note_2_rounded),
              ),
          ]),
        ),
        const SizedBox(height: USpace.md),

        // ── Barang ──
        USectionCard(
          title: 'Item Nota',
          icon: Icons.inventory_2_rounded,
          iconColor: UColors.teal,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (hasMixed) ...[
              UFieldLabel(isBeli ? 'Barang Dibeli' : 'Barang Terjual'),
              for (final e in forwardItems)
                _itemRow(e as Map<String, dynamic>, color),
              const SizedBox(height: USpace.md),
              UFieldLabel(isBeli ? 'Barang Dijual' : 'Barang Dibeli'),
              for (final e in reverseItems)
                _itemRow(e as Map<String, dynamic>, color),
            ] else
              for (final e in _items) _itemRow(e as Map<String, dynamic>, color),
          ]),
        ),
        const SizedBox(height: USpace.md),

        // ── Ringkasan ──
        USectionCard(
          title: 'Ringkasan',
          icon: Icons.calculate_rounded,
          child: Column(children: [
            UKeyValue('Subtotal', _rp((inv['subtotal'] as num?)?.toDouble() ?? 0)),
            if (reverse > 0)
              UKeyValue(isBeli ? 'Barang Jual' : 'Barang Beli', '- ${_rp(reverse)}',
                  color: UColors.warning),
            for (final d in List<Map<String, dynamic>>.from(inv['discount_breakdown'] ?? []))
              UKeyValue('${d['label']}', '- ${_rp((d['amount'] as num?)?.toDouble() ?? 0)}',
                  color: UColors.danger),
            const Divider(height: USpace.lg, color: UColors.divider),
            UKeyValue('TOTAL', _rp((inv['grand_total'] as num?)?.toDouble() ?? 0),
                bold: true, color: color),
            if (dpExcess > 0)
              UKeyValue(
                dpAsCash ? 'Kembalian (sudah tunai)' : 'Sisa Saldo (dari DP)',
                _rp(dpExcess),
                color: dpAsCash ? UColors.success : UColors.amber,
              ),
          ]),
        ),

        if (!isCancelled) ...[
          const SizedBox(height: USpace.lg),
          USecondaryButton(
            label: 'Hapus Nota',
            icon: Icons.delete_rounded,
            color: UColors.danger,
            loading: _cancelling,
            onPressed: _cancelling ? null : _cancelNota,
          ),
        ],
      ],
    );
  }

  Widget _itemRow(Map<String, dynamic> item, Color color) {
    final isReturn = item['is_return'] == true;
    final qty   = (item['qty'] as num?)?.toDouble() ?? 0;
    final price = (item['price'] as num?)?.toDouble() ?? 0;
    final sub   = (item['subtotal'] as num?)?.toDouble() ?? 0;
    final note  = '${item['note'] ?? ''}';
    return UListItem(
      card: false,
      title: '${item['product_name'] ?? '-'}',
      titleMaxLines: 2,
      subtitle: '${_fmtQty(qty)} ${item['unit'] ?? ''} × ${_rp(price)}'
          '${note.isEmpty ? '' : '\n$note'}',
      subtitleMaxLines: 3,
      amount: (isReturn ? '- ' : '') + _rp(sub),
      amountColor: isReturn ? UColors.warning : color,
    );
  }
}
