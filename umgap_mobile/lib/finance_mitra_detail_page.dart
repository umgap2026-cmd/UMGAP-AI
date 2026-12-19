import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'nota_detail_page.dart';

class FinanceMitraDetailPage extends StatefulWidget {
  final int partyId;
  const FinanceMitraDetailPage({super.key, required this.partyId});
  @override State<FinanceMitraDetailPage> createState() => _FinanceMitraDetailPageState();
}

class _FinanceMitraDetailPageState extends State<FinanceMitraDetailPage> {
  bool _loading = true;
  bool _failed = false;
  Map<String, dynamic> _party = {};

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.financeGetPartyDetail(widget.partyId);
      if (!mounted) return;
      setState(() { _party = res; _loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
      uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _sendReminder() async {
    final debts = List<dynamic>.from(_party['debts'] ?? []);
    if (debts.isEmpty) return;
    final name = '${_party['name'] ?? ''}';
    final net = (_party['saldo_net'] as num?)?.toDouble() ?? 0;
    final buf = StringBuffer();
    buf.writeln('Halo $name, ini pengingat saldo dari ARV LOGAM:');
    buf.writeln();
    for (final d in debts) {
      final m = d as Map<String, dynamic>;
      buf.writeln('- ${m['label']}: ${uRupiah(uInt(m['remaining']))}');
    }
    buf.writeln();
    if (net > 0) {
      buf.writeln('*Total yang perlu diselesaikan ke kami: ${uRupiah(net.round())}*');
    } else if (net < 0) {
      buf.writeln('*Total yang perlu kami selesaikan ke Anda: ${uRupiah(net.abs().round())}*');
    }
    buf.writeln();
    buf.writeln('Mohon konfirmasinya, terima kasih.');
    await Share.share(buf.toString().trim());
  }

  Future<void> _showEdit() async {
    final nameCtrl  = TextEditingController(text: '${_party['name'] ?? ''}');
    final phoneCtrl = TextEditingController(text: '${_party['phone'] ?? ''}');
    final noteCtrl  = TextEditingController(text: '${_party['note'] ?? ''}');
    var saving = false;

    await uShowSheet(context, (ctx) => StatefulBuilder(builder: (ctx, setS) => USheet(
      title: 'Edit Mitra',
      icon: Icons.edit_rounded,
      footer: UPrimaryButton(
        label: 'Simpan',
        icon: Icons.save_rounded,
        loading: saving,
        onPressed: saving ? null : () async {
          final name = nameCtrl.text.trim();
          if (name.isEmpty) { uSnack(context, 'Nama wajib diisi', isError: true); return; }
          setS(() => saving = true);
          try {
            await ApiService.financeEditParty(
                partyId: widget.partyId, name: name,
                phone: phoneCtrl.text.trim(), note: noteCtrl.text.trim());
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) { uSnack(context, 'Mitra berhasil diperbarui'); _load(); }
          } catch (e) {
            if (mounted) uSnack(context, e.toString(), isError: true);
            setS(() => saving = false);
          }
        },
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        UField(
          controller: nameCtrl,
          label: 'Nama *',
          prefixIcon: Icons.person_rounded,
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: USpace.md),
        UField(
          controller: phoneCtrl,
          label: 'No. HP (opsional)',
          prefixIcon: Icons.phone_rounded,
          keyboard: TextInputType.phone,
        ),
        const SizedBox(height: USpace.md),
        UField(
          controller: noteCtrl,
          label: 'Catatan (opsional)',
          prefixIcon: Icons.sticky_note_2_rounded,
        ),
      ]),
    )));
  }

  Future<void> _confirmDelete() async {
    final ok = await uConfirm(
      context,
      title: 'Hapus mitra ini?',
      message: '${_party['name']}',
      confirmLabel: 'Hapus',
      icon: Icons.delete_rounded,
      color: UColors.danger,
    );
    if (!ok) return;
    try {
      await ApiService.financeDeleteParty(widget.partyId);
      if (mounted) { uSnack(context, 'Mitra berhasil dihapus'); Navigator.pop(context); }
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final debts = List<dynamic>.from(_party['debts'] ?? []);
    final piutang = uInt(_party['total_piutang']);
    final hutang  = uInt(_party['total_hutang']);
    final net     = (_party['saldo_net'] as num?)?.toDouble() ?? (piutang - hutang).toDouble();
    final phone   = '${_party['phone'] ?? ''}'.trim();

    return UAppScaffold(
      title: '${_party['name'] ?? 'Detail Mitra'}',
      subtitle: _loading ? null : (phone.isEmpty ? 'Belum ada no. HP' : phone),
      actions: [
        UHeaderIconBtn(icon: Icons.edit_rounded, tooltip: 'Edit', onTap: _showEdit),
        UHeaderIconBtn(icon: Icons.delete_rounded, tooltip: 'Hapus', onTap: _confirmDelete),
      ],
      onRefresh: _load,
      body: _loading
          ? const USkeletonList(hero: true, heroHeight: 180, count: 4)
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, USpace.x2l),
              children: [
                if (_failed && _party.isEmpty)
                  UErrorState(onRetry: _load)
                else ...[
                UGlassHero(
                  accent: net >= 0 ? UColors.green : UColors.danger,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    UHeroAmount(
                      label: 'Saldo Bersih',
                      value: uRupiah(net.abs().toInt()),
                      caption: net > 0
                          ? 'Mereka perlu menyelesaikan ke kami'
                          : net < 0 ? 'Kami perlu menyelesaikan ke mereka' : 'Saldo sudah nol',
                    ),
                    const SizedBox(height: USpace.base),
                    UStatRow(children: [
                      UStatTile.glass(
                        icon: Icons.arrow_downward_rounded,
                        value: uRupiah(piutang),
                        label: 'Piutang',
                        color: UColors.onGlassGreen,
                      ),
                      UStatTile.glass(
                        icon: Icons.arrow_upward_rounded,
                        value: uRupiah(hutang),
                        label: 'Hutang',
                        color: UColors.onGlassRed,
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(height: USpace.md),
                UPrimaryButton(
                  label: 'Kirim Pengingat',
                  icon: Icons.share_rounded,
                  onPressed: debts.isEmpty ? null : _sendReminder,
                ),
                const SizedBox(height: USpace.lg),
                const USectionHeader(title: 'Rincian Terbuka'),
                const SizedBox(height: USpace.md),
                if (debts.isEmpty)
                  const UEmptyState(
                    icon: Icons.task_alt_rounded,
                    color: UColors.success,
                    title: 'Tidak ada hutang/piutang terbuka',
                  )
                else
                  for (final d in debts) _debtCard(d as Map<String, dynamic>),
                ],
              ],
            ),
    );
  }

  Widget _debtCard(Map<String, dynamic> m) {
    final isHutang = m['type'] == 'HUTANG';
    final txnId = (m['transaction_id'] as num?)?.toInt();
    final date  = '${m['created_at_wib'] ?? ''}';
    final note  = '${m['note'] ?? ''}';

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UListItem(
        icon: Icons.account_balance_wallet_rounded,
        iconColor: isHutang ? UColors.danger : UColors.success,
        title: '${m['label'] ?? (isHutang ? 'Hutang' : 'Piutang')}',
        titleMaxLines: 2,
        subtitle: [
          if (date.isNotEmpty) uDateTimeLabel(date),
          if (note.isNotEmpty) note,
        ].join(' • '),
        amount: uRupiah(uInt(m['remaining'])),
        amountColor: isHutang ? UColors.danger : UColors.success,
        below: txnId == null
            ? null
            : UTonalButton(
                label: 'Lihat Nota',
                icon: Icons.receipt_long_rounded,
                onTap: () => Navigator.push(
                    context, uRoute(NotaDetailPage(txnId: txnId))),
              ),
      ),
    );
  }
}
