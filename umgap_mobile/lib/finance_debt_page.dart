import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'api_service.dart';
import 'nota_detail_page.dart';
import 'u_kit.dart';

class FinanceDebtPage extends StatefulWidget {
  final String type; // 'HUTANG' atau 'PIUTANG'
  const FinanceDebtPage({super.key, required this.type});
  @override State<FinanceDebtPage> createState() => _FinanceDebtPageState();
}

class _FinanceDebtPageState extends State<FinanceDebtPage> {
  bool  _loading = true;
  bool  _failed  = false; // gagal memuat != tidak ada hutang
  Map<String, dynamic> _data = {};
  bool _selecting = false;
  final Set<int> _selectedIds = {};

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.financeGetDebts();
      if (!mounted) return;
      setState(() { _data = res; _loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
    }
  }

  List<Map<String, dynamic>> get _allDebts => List<dynamic>.from(
      _data[widget.type == 'HUTANG' ? 'hutang' : 'piutang'] ?? []).cast<Map<String, dynamic>>();

  List<Map<String, dynamic>> get _selectedDebts =>
      _allDebts.where((d) => _selectedIds.contains(int.tryParse('${d["id"]}') ?? -1)).toList();

  void _toggleSelecting() {
    setState(() {
      _selecting = !_selecting;
      if (!_selecting) _selectedIds.clear();
    });
  }

  void _selectAll() {
    setState(() {
      _selectedIds.addAll(_allDebts.map((d) => int.tryParse('${d["id"]}') ?? -1).where((id) => id != -1));
    });
  }

  void _toggleSelect(int id) {
    setState(() {
      if (_selectedIds.contains(id)) { _selectedIds.remove(id); } else { _selectedIds.add(id); }
    });
  }

  String _composeShareText(List<Map<String, dynamic>> selected) {
    final buf = StringBuffer();
    buf.writeln(selected.length > 1
        ? '*Hutang/Piutang (${selected.length} Terpilih)*'
        : '*Hutang/Piutang*');
    buf.writeln();
    var total = 0;
    for (var i = 0; i < selected.length; i++) {
      final d = selected[i];
      final amount = uInt(d['remaining']);
      total += amount;
      final note = '${d['note'] ?? ''}'.trim();
      buf.writeln('${i + 1}. ${d['party_name'] ?? '-'}: ${uRupiah(amount)}${note.isNotEmpty ? ' ($note)' : ''}');
    }
    buf.writeln();
    buf.writeln('*Total: ${uRupiah(total)}*');
    if (selected.length == 1) {
      final token = '${selected[0]['public_token'] ?? ''}';
      if (token.isNotEmpty) {
        buf.writeln();
        buf.writeln('🧾 Bukti Nota: https://umgap-ai.my.id/n/$token');
      }
    }
    return buf.toString().trim();
  }

  String _composeReminderText(List<Map<String, dynamic>> selected) {
    final buf = StringBuffer();
    buf.writeln('Halo, ini pengingat saldo dari ARV LOGAM:');
    buf.writeln();
    var total = 0;
    for (var i = 0; i < selected.length; i++) {
      final d = selected[i];
      final amount = uInt(d['remaining']);
      total += amount;
      final note = '${d['note'] ?? ''}'.trim();
      final verb = widget.type == 'HUTANG' ? 'kami berhutang' : 'menunggak';
      buf.writeln('${i + 1}. ${d['party_name'] ?? '-'} -- $verb: ${uRupiah(amount)}${note.isNotEmpty ? ' ($note)' : ''}');
    }
    buf.writeln();
    buf.writeln('*Total: ${uRupiah(total)}*');
    if (selected.length == 1) {
      final token = '${selected[0]['public_token'] ?? ''}';
      if (token.isNotEmpty) {
        buf.writeln();
        buf.writeln('🧾 Bukti Nota: https://umgap-ai.my.id/n/$token');
      }
    }
    buf.writeln();
    buf.writeln(widget.type == 'HUTANG' ? 'Mohon konfirmasinya, terima kasih.' : 'Mohon segera dilunasi, terima kasih.');
    return buf.toString().trim();
  }

  Future<void> _shareSelected() async {
    final selected = _selectedDebts;
    if (selected.isEmpty) return;
    await Share.share(_composeShareText(selected));
  }

  Future<void> _sendReminder() async {
    final selected = _selectedDebts;
    if (selected.isEmpty) return;
    await Share.share(_composeReminderText(selected));
  }

  Future<void> _openActionSheet() async {
    final selected = _selectedDebts;
    if (selected.isEmpty) return;
    final action = await uShowSheet<String>(context, (ctx) => USheet(
      title: '${selected.length} Baris Dipilih',
      icon: Icons.checklist_rounded,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        UListItem(
          card: false,
          icon: Icons.share_rounded,
          iconColor: UColors.success,
          title: 'Bagikan',
          subtitle: 'Kirim daftar saldo yang dipilih',
          onTap: () => Navigator.pop(ctx, 'share'),
        ),
        UListItem(
          card: false,
          icon: Icons.notifications_active_rounded,
          iconColor: UColors.amber,
          title: 'Kirim Pengingat',
          subtitle: 'Pesan pengingat untuk mitra',
          onTap: () => Navigator.pop(ctx, 'reminder'),
        ),
      ]),
    ));
    if (action == 'share') {
      _shareSelected();
    } else if (action == 'reminder') {
      _sendReminder();
    }
  }

  Future<void> _bayar(Map<String, dynamic> debt) async {
    final ctrl = TextEditingController(text: '${uInt(debt["remaining"])}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => UDialog(
        icon: Icons.payments_rounded,
        iconColor: UColors.success,
        title: debt['type'] == 'HUTANG' ? 'Bayar Hutang' : 'Terima Piutang',
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          UKeyValue('Nama', '${debt['party_name']}'),
          UKeyValue('Sisa', uRupiah(debt['remaining']), bold: true),
          const SizedBox(height: USpace.md),
          UField(
            controller: ctrl,
            label: 'Jumlah dibayar',
            prefixText: 'Rp ',
            keyboard: TextInputType.number,
          ),
        ]),
        actions: [
          USecondaryButton(label: 'Batal', height: 46, color: UColors.textMid,
              onPressed: () => Navigator.pop(ctx, false)),
          UPrimaryButton(label: 'Konfirmasi', height: 46, color: UColors.success,
              onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ApiService.financePayDebt(debtId: int.tryParse('${debt["id"]}') ?? 0,
          amount: double.tryParse(ctrl.text) ?? 0);
      if (mounted) { uSnack(context, 'Berhasil dicatat'); _load(); }
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
    ctrl.dispose();
  }

  Future<void> _addDebt(String type) async {
    final nameCtrl   = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl   = TextEditingController();
    String reason = 'HUTANG_BARANG';
    bool saving = false;

    await uShowSheet(context, (ctx) => StatefulBuilder(builder: (ctx, setS) {
      final isHutang = type == 'HUTANG';
      return USheet(
        title: isHutang ? 'Tambah Hutang' : 'Tambah Piutang',
        subtitle: isHutang ? 'Kita berhutang ke pemasok' : 'Pelanggan berhutang ke kita',
        icon: Icons.account_balance_wallet_rounded,
        iconColor: isHutang ? UColors.danger : UColors.success,
        footer: UPrimaryButton(
          label: 'Simpan',
          icon: Icons.save_rounded,
          loading: saving,
          onPressed: saving ? null : () async {
            final name = nameCtrl.text.trim();
            final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
            if (name.isEmpty) { uSnack(context, 'Nama wajib diisi', isError: true); return; }
            if (amount <= 0) { uSnack(context, 'Jumlah harus lebih dari 0', isError: true); return; }
            setS(() => saving = true);
            try {
              await ApiService.financeAddDebt(
                type: type, partyName: name, amount: amount,
                note: noteCtrl.text.trim(), reason: reason,
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) { uSnack(context, 'Berhasil dicatat'); _load(); }
            } catch (e) {
              if (mounted) uSnack(context, e.toString(), isError: true);
              setS(() => saving = false);
            }
          },
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UField(
            controller: nameCtrl,
            label: isHutang ? 'Nama Pemasok *' : 'Nama Pelanggan *',
            prefixIcon: Icons.person_rounded,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: USpace.md),
          UField(
            controller: amountCtrl,
            label: 'Jumlah *',
            hint: '0',
            prefixText: 'Rp ',
            keyboard: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: USpace.md),
          const UFieldLabel('Alasan'),
          USegmented(
            labels: const ['Hutang Barang', 'Titip Dana'],
            icons: const [Icons.inventory_2_rounded, Icons.savings_rounded],
            index: reason == 'TITIP_DANA' ? 1 : 0,
            onChanged: (i) => setS(
                () => reason = i == 1 ? 'TITIP_DANA' : 'HUTANG_BARANG'),
          ),
          const SizedBox(height: USpace.md),
          UField(
            controller: noteCtrl,
            label: 'Catatan (opsional)',
            prefixIcon: Icons.sticky_note_2_rounded,
          ),
        ]),
      );
    }));
  }

  Future<void> _editDebt(Map<String, dynamic> debt) async {
    final nameCtrl   = TextEditingController(text: '${debt['party_name'] ?? ''}');
    final amountCtrl = TextEditingController(text: '${(debt['amount'] as num?)?.toInt() ?? 0}');
    final noteCtrl   = TextEditingController(text: '${debt['note'] ?? ''}');
    final ok = await uShowSheet<bool>(context, (ctx) => USheet(
      title: 'Edit Data',
      icon: Icons.edit_rounded,
      footer: UPrimaryButton(
        label: 'Simpan',
        icon: Icons.save_rounded,
        onPressed: () => Navigator.pop(ctx, true),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        UField(controller: nameCtrl, label: 'Nama', prefixIcon: Icons.person_rounded),
        const SizedBox(height: USpace.md),
        UField(
          controller: amountCtrl,
          label: 'Jumlah Total',
          prefixText: 'Rp ',
          keyboard: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: USpace.md),
        UField(controller: noteCtrl, label: 'Catatan',
            prefixIcon: Icons.sticky_note_2_rounded),
      ]),
    ));
    if (ok != true || !mounted) return;
    try {
      await ApiService.financeEditDebt(
        debtId: int.tryParse('${debt["id"]}') ?? 0,
        partyName: nameCtrl.text.trim(),
        amount: double.tryParse(amountCtrl.text.trim()) ?? 0,
        note: noteCtrl.text.trim(),
      );
      if (mounted) { uSnack(context, 'Berhasil diubah'); _load(); }
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _deleteDebt(Map<String, dynamic> debt) async {
    final ok = await uConfirm(
      context,
      title: 'Hapus data ini?',
      message: '${debt['party_name']}, sisa '
          '${uRupiah((debt['remaining'] as num?)?.toInt() ?? 0)}',
      confirmLabel: 'Hapus',
      icon: Icons.delete_rounded,
      color: UColors.danger,
    );
    if (!ok || !mounted) return;
    try {
      await ApiService.financeDeleteDebt(int.tryParse('${debt["id"]}') ?? 0);
      if (mounted) { uSnack(context, 'Berhasil dihapus'); _load(); }
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isHutang = widget.type == 'HUTANG';
    final color    = isHutang ? UColors.danger : UColors.success;
    final debts    = _allDebts;
    final total    = uInt(_data[isHutang ? 'total_hutang' : 'total_piutang']);

    return UAppScaffold(
      title: _selecting
          ? '${_selectedIds.length} dipilih'
          : (isHutang ? 'Hutang' : 'Piutang'),
      subtitle: _selecting
          ? 'Ketuk kartu untuk memilih'
          : (isHutang ? 'Ke pemasok' : 'Dari pelanggan'),
      actions: _selecting
          ? [
              UHeaderIconBtn(icon: Icons.select_all_rounded,
                  tooltip: 'Pilih semua', onTap: _selectAll),
              UHeaderIconBtn(icon: Icons.close_rounded,
                  tooltip: 'Batal memilih', onTap: _toggleSelecting),
            ]
          : [
              UHeaderIconBtn(icon: Icons.checklist_rounded,
                  tooltip: 'Pilih beberapa', onTap: _toggleSelecting),
              UHeaderIconBtn(icon: Icons.refresh_rounded,
                  tooltip: 'Muat ulang', onTap: _load),
            ],
      fab: _selecting
          ? (_selectedIds.isNotEmpty
              ? FloatingActionButton.extended(
                  onPressed: _openActionSheet,
                  icon: const Icon(Icons.checklist_rounded),
                  label: Text('Aksi (${_selectedIds.length})'),
                )
              : null)
          : FloatingActionButton.extended(
              onPressed: () => _addDebt(widget.type),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah'),
            ),
      onRefresh: _load,
      body: _loading
          ? const USkeletonList(hero: true, heroHeight: 120, count: 4)
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, 100),
              children: [
                if (_failed && _data.isEmpty)
                  UErrorState(onRetry: _load)
                else ...[
                  UGlassHero(
                    accent: color,
                    child: UHeroAmount(
                      label: isHutang ? 'Total Hutang' : 'Total Piutang',
                      value: uRupiah(total),
                      caption: debts.isEmpty
                          ? 'Semua sudah lunas'
                          : '${debts.length} catatan belum lunas',
                      trailing: UIconTile(
                        Icons.account_balance_wallet_rounded,
                        color: isHutang ? UColors.onGlassRed : UColors.onGlassGreen,
                        onGlass: true, size: 48,
                      ),
                    ),
                  ),
                  const SizedBox(height: USpace.md),
                  if (debts.isEmpty)
                    UEmptyState(
                      icon: Icons.task_alt_rounded,
                      color: UColors.success,
                      title: isHutang ? 'Tidak ada hutang' : 'Tidak ada piutang',
                      subtitle: 'Semua sudah lunas',
                    )
                  else
                    for (final d in debts) _debtCard(d, color),
                ],
              ],
            ),
    );
  }

  Widget _debtCard(Map<String, dynamic> debt, Color color) {
    final id        = int.tryParse('${debt["id"]}') ?? -1;
    final selected  = _selectedIds.contains(id);
    final remaining = uInt(debt['remaining']);
    final amount    = (debt['amount'] as num?)?.toInt() ?? 0;
    final paid      = (debt['paid_amount'] as num?)?.toInt() ?? (amount - remaining);
    final pct       = amount > 0 ? 1 - (remaining / amount) : 0.0;
    final date      = '${debt['created_at_wib'] ?? ''}';
    final note      = '${debt['note'] ?? ''}';
    final txnId     = (debt['transaction_id'] as num?)?.toInt();
    final isTitip   = debt['reason'] == 'TITIP_DANA';

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UCard(
        padding: const EdgeInsets.all(USpace.md + 2),
        borderColor: _selecting && selected ? UColors.primary : null,
        onTap: _selecting ? () => _toggleSelect(id) : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UListItem(
            card: false,
            padding: EdgeInsets.zero,
            leading: _selecting
                ? SizedBox(
                    width: 42, height: 42,
                    child: Checkbox(
                        value: selected, onChanged: (_) => _toggleSelect(id)),
                  )
                : UAvatar(name: '${debt['party_name']}', size: 42, color: color),
            title: '${debt['party_name']}',
            titleMaxLines: 2,
            subtitle: date.isEmpty ? null : uDateTimeLabel(date),
            amount: uRupiah(remaining),
            amountColor: color,
            amountNote: 'Sisa',
          ),
          const SizedBox(height: USpace.md),
          UProgressBar(pct, color: color, height: 6),
          const SizedBox(height: USpace.xs),
          UKeyValue('Sudah dibayar', '${uRupiah(paid)} / ${uRupiah(amount)}'),
          const SizedBox(height: USpace.xs),
          Wrap(spacing: USpace.sm, runSpacing: USpace.xs, children: [
            UBadge(
              isTitip ? 'Titip Dana' : 'Hutang Barang',
              icon: isTitip ? Icons.savings_rounded : Icons.inventory_2_rounded,
              color: isTitip ? UColors.info : UColors.amber,
            ),
          ]),
          if (note.isNotEmpty) ...[
            const SizedBox(height: USpace.sm),
            Text(note, style: UText.caption,
                maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
          if (!_selecting) ...[
            const SizedBox(height: USpace.md),
            Row(children: [
              Expanded(
                child: Wrap(spacing: USpace.sm, runSpacing: USpace.sm, children: [
                  UTonalButton(
                    label: 'Bayar', icon: Icons.payments_rounded,
                    color: color, onTap: () => _bayar(debt)),
                  if (txnId != null)
                    UTonalButton(
                      label: 'Nota', icon: Icons.receipt_long_rounded,
                      onTap: () => Navigator.push(
                          context, uRoute(NotaDetailPage(txnId: txnId)))),
                ]),
              ),
              UIconAction(Icons.edit_rounded, color: UColors.textMid,
                  tooltip: 'Edit', onTap: () => _editDebt(debt)),
              const SizedBox(width: USpace.sm),
              UIconAction(Icons.delete_rounded, color: UColors.danger,
                  tooltip: 'Hapus', onTap: () => _deleteDebt(debt)),
            ]),
          ],
        ]),
      ),
    );
  }
}
