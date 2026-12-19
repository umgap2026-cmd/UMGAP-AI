import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'finance_widgets.dart';
import 'nota_detail_page.dart';

// ════════════════════════════════════════════
//  RIWAYAT NOTA — mirror dari web /nota
// ════════════════════════════════════════════
class NotaHistoryPage extends StatefulWidget {
  const NotaHistoryPage({super.key});

  @override
  State<NotaHistoryPage> createState() => _NotaHistoryPageState();
}

class _NotaHistoryPageState extends State<NotaHistoryPage> {
  bool _loading = true;
  bool _failed = false;
  List<dynamic> _invoices = [];
  final _searchCtrl = TextEditingController();
  String _typeFilter = 'SEMUA';   // SEMUA | JUAL | BELI
  String _statusFilter = 'SEMUA'; // SEMUA | LUNAS | BELUM
  String _editedFilter = 'SEMUA'; // SEMUA | EDITED | NEW

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.invoiceHistory(limit: 300);
      if (!mounted) return;
      setState(() {
        _invoices = List<dynamic>.from(res['invoices'] ?? []);
        _loading = false;
        _failed = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
      _snack('Gagal memuat riwayat nota: $e', isError: true);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    uSnack(context, msg, isError: isError);
  }

  String _notaType(String invoiceNo) =>
      invoiceNo.toUpperCase().startsWith('BELI') ? 'BELI' : 'JUAL';

  List<dynamic> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _invoices.where((e) {
      final inv = e as Map<String, dynamic>;
      final no      = '${inv['invoice_no'] ?? ''}';
      final cust    = '${inv['customer_name'] ?? ''}';
      final kasir   = '${inv['created_by_name'] ?? ''}';
      final isPaid  = inv['is_paid'] == true;
      final type    = _notaType(no);
      final isEdited = inv['is_edited'] == true;

      final matchQ = q.isEmpty ||
          no.toLowerCase().contains(q) ||
          cust.toLowerCase().contains(q) ||
          kasir.toLowerCase().contains(q);
      final matchType   = _typeFilter == 'SEMUA' || type == _typeFilter;
      final matchStatus = _statusFilter == 'SEMUA' ||
          (_statusFilter == 'LUNAS' && isPaid) ||
          (_statusFilter == 'BELUM' && !isPaid);
      final matchEdited = _editedFilter == 'SEMUA' ||
          (_editedFilter == 'EDITED' && isEdited) ||
          (_editedFilter == 'NEW' && !isEdited);
      return matchQ && matchType && matchStatus && matchEdited;
    }).toList();
  }

  Future<void> _shareList(List<dynamic> list) async {
    if (list.isEmpty) {
      _snack('Tidak ada nota utk dibagikan', isError: true);
      return;
    }
    final buf = StringBuffer('🧾 *Ringkasan Riwayat Nota*\n\n');
    double total = 0;
    for (var i = 0; i < list.length; i++) {
      final inv = list[i] as Map<String, dynamic>;
      final grand = (inv['grand_total'] as num?)?.toDouble() ?? 0;
      total += grand;
      final paidIco = inv['is_paid'] == true ? '✅' : '⏳';
      buf.writeln('${i + 1}. ${inv['invoice_no'] ?? '-'} — '
          '${inv['customer_name'] ?? '-'} — ${_rp(grand)} $paidIco');
    }
    buf.writeln('\nTotal ${list.length} nota — ${_rp(total)}');
    await _launchWhatsAppText(buf.toString());
  }

  Future<void> _launchWhatsAppText(String text) async {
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
    await Share.share(text, subject: 'Riwayat Nota UMGAP');
  }

  String _rp(num v) {
    final s = v.abs().toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');
    return (v < 0 ? '-Rp ' : 'Rp ') + s;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return UAppScaffold(
      title: 'Riwayat Nota',
      subtitle: _loading || _failed ? null : '${filtered.length} nota ditemukan',
      actions: [
        UHeaderIconBtn(icon: Icons.share_rounded,
            tooltip: 'Bagikan ke WA', onTap: () => _shareList(filtered)),
        UHeaderIconBtn(icon: Icons.refresh_rounded,
            tooltip: 'Muat ulang', onTap: _load),
      ],
      headerChild: Column(children: [
        USearchField(
          controller: _searchCtrl,
          hint: 'No. nota, customer, atau kasir…',
          onChanged: (_) => setState(() {}),
          suffix: Row(mainAxisSize: MainAxisSize.min, children: [
            if (_searchCtrl.text.isNotEmpty)
              IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close_rounded, color: UColors.textSoft, size: 18),
                onPressed: () { _searchCtrl.clear(); setState(() {}); },
              ),
            IconButton(
              tooltip: 'Pilih kasir',
              icon: const Icon(Icons.people_alt_rounded, color: UColors.primary, size: 20),
              onPressed: () async {
                final names = _invoices
                    .map((e) => '${(e as Map)['created_by_name'] ?? ''}')
                    .where((n) => n.isNotEmpty).toList();
                final picked = await uShowNamePicker(context,
                    title: 'Pilih Kasir', names: names,
                    allLabel: 'Semua Kasir');
                if (picked != null) {
                  setState(() => _searchCtrl.text = picked);
                }
              },
            ),
          ]),
        ),
        const SizedBox(height: USpace.sm + 2),
        USegmented(
          onGlass: true,
          labels: const ['Semua', 'Jual', 'Beli'],
          index: const ['SEMUA', 'JUAL', 'BELI'].indexOf(_typeFilter),
          onChanged: (i) => setState(
              () => _typeFilter = const ['SEMUA', 'JUAL', 'BELI'][i]),
        ),
      ]),
      onRefresh: _load,
      body: _loading
          ? const USkeletonList(count: 7)
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.md, USpace.base, USpace.x2l),
              itemCount: 1 + (filtered.isEmpty ? 1 : filtered.length),
              itemBuilder: (context, i) {
                if (i == 0) return _filterChips();
                if (_failed && _invoices.isEmpty) return UErrorState(onRetry: _load);
                if (filtered.isEmpty) {
                  return UEmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: _invoices.isEmpty
                        ? 'Belum ada nota' : 'Tidak ada nota yang cocok',
                    subtitle: _invoices.isEmpty
                        ? '' : 'Coba ubah pencarian atau filter di atas.',
                  );
                }
                return _notaCard(filtered[i - 1] as Map<String, dynamic>);
              },
            ),
    );
  }

  // Ketuk sekali untuk menyaring, ketuk lagi untuk kembali ke semua.
  Widget _filterChips() {
    Widget chip(String label, IconData icon, Color color, bool selected, VoidCallback onTap) =>
        Padding(
          padding: const EdgeInsets.only(right: USpace.sm),
          child: UChoiceChip(
              label: label, icon: icon, color: color, selected: selected, onTap: onTap),
        );
    Widget status(String value, String label, IconData icon, Color color) => chip(
        label, icon, color, _statusFilter == value,
        () => setState(() => _statusFilter = _statusFilter == value ? 'SEMUA' : value));
    Widget edited(String value, String label, IconData icon) => chip(
        label, icon, UColors.primary, _editedFilter == value,
        () => setState(() => _editedFilter = _editedFilter == value ? 'SEMUA' : value));

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(children: [
          status('LUNAS', 'Lunas', Icons.check_circle_rounded, UColors.success),
          status('BELUM', 'Belum Lunas', Icons.schedule_rounded, UColors.warning),
          edited('EDITED', 'Baru Diedit', Icons.edit_rounded),
          edited('NEW', 'Belum Diedit', Icons.edit_off_rounded),
        ]),
      ),
    );
  }

  Widget _notaCard(Map<String, dynamic> inv) {
    final isBeli   = _notaType('${inv['invoice_no'] ?? ''}') == 'BELI';
    final isPaid   = inv['is_paid'] == true;
    final grand    = (inv['grand_total'] as num?)?.toDouble() ?? 0;
    final customer = '${inv['customer_name'] ?? ''}';
    final color    = isBeli ? UColors.danger : UColors.success;

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UCard(
        padding: const EdgeInsets.all(USpace.md + 2),
        onTap: () async {
          final changed = await Navigator.push<bool>(context, MaterialPageRoute(
            builder: (_) => NotaDetailPage(txnId: inv['id'] as int),
          ));
          if (changed == true) _load();
        },
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UListItem(
            card: false,
            padding: EdgeInsets.zero,
            icon: isBeli ? Icons.shopping_cart_rounded : Icons.point_of_sale_rounded,
            iconColor: color,
            title: customer.isEmpty ? 'Tanpa nama' : customer,
            titleMaxLines: 2,
            subtitle: '${inv['invoice_no'] ?? '-'}\n'
                '${uDateTimeLabel('${inv['created_at_wib'] ?? '-'}')}',
            amount: _rp(grand),
            amountColor: color,
            amountNote: isBeli ? 'Beli' : 'Jual',
          ),
          const SizedBox(height: USpace.sm + 2),
          Row(children: [
            UBadge(
              isPaid ? 'Lunas' : 'Belum Lunas',
              icon: isPaid ? Icons.check_circle_rounded : Icons.schedule_rounded,
              color: isPaid ? UColors.success : UColors.warning,
            ),
            const SizedBox(width: USpace.sm),
            Expanded(
              child: Text(
                '${inv['created_by_name'] ?? '-'} • ${financePayLabel(inv['payment_method'])}',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: UText.caption,
              ),
            ),
          ]),
          if (inv['is_edited'] == true) ...[
            const SizedBox(height: USpace.sm),
            Row(children: [
              const Icon(Icons.edit_rounded, size: 14, color: UColors.amber),
              const SizedBox(width: USpace.xs + 2),
              Expanded(
                child: Text(
                  'Diedit ${inv['edited_by_name'] ?? '-'}, '
                  '${uDateTimeLabel('${inv['updated_at_wib'] ?? '-'}')}',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: UText.caption.copyWith(
                      color: UColors.amber, fontWeight: FontWeight.w700),
                ),
              ),
            ]),
          ],
        ]),
      ),
    );
  }
}
