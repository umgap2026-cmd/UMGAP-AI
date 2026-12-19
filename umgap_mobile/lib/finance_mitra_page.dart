import 'package:flutter/material.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'finance_mitra_detail_page.dart';

class FinanceMitraPage extends StatefulWidget {
  const FinanceMitraPage({super.key});
  @override State<FinanceMitraPage> createState() => _FinanceMitraPageState();
}

class _FinanceMitraPageState extends State<FinanceMitraPage> {
  bool _loading = true;
  bool _failed = false;
  List<dynamic> _parties = [];
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.financeGetParties(search: _query.trim().isEmpty ? null : _query.trim());
      if (!mounted) return;
      setState(() { _parties = res; _loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
      uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _showAddParty() async {
    final nameCtrl  = TextEditingController();
    final phoneCtrl = TextEditingController();
    final noteCtrl  = TextEditingController();
    var saving = false;

    await uShowSheet(context, (ctx) => StatefulBuilder(builder: (ctx, setS) => USheet(
      title: 'Tambah Mitra',
      icon: Icons.person_add_alt_1_rounded,
      footer: UPrimaryButton(
        label: 'Simpan',
        icon: Icons.save_rounded,
        loading: saving,
        onPressed: saving ? null : () async {
          final name = nameCtrl.text.trim();
          if (name.isEmpty) { uSnack(context, 'Nama wajib diisi', isError: true); return; }
          setS(() => saving = true);
          try {
            await ApiService.financeAddParty(
                name: name, phone: phoneCtrl.text.trim(), note: noteCtrl.text.trim());
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) { uSnack(context, 'Mitra berhasil ditambahkan'); _load(); }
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

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Saldo Mitra',
      subtitle: 'Pemasok & pelanggan',
      actions: [
        UHeaderIconBtn(icon: Icons.refresh_rounded, tooltip: 'Muat ulang', onTap: _load),
      ],
      headerChild: USearchField(
        controller: _searchCtrl,
        hint: 'Cari nama mitra…',
        onChanged: (v) => setState(() => _query = v),
        onSubmitted: (_) => _load(),
        suffix: _query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close_rounded, color: UColors.textSoft, size: 18),
                onPressed: () { _searchCtrl.clear(); _query = ''; _load(); },
              ),
      ),
      fab: FloatingActionButton.extended(
        onPressed: _showAddParty,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Mitra'),
      ),
      onRefresh: _load,
      body: _loading
          ? const USkeletonList(count: 7)
          : _parties.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(USpace.base),
                  children: [
                    if (_failed)
                      UErrorState(onRetry: _load)
                    else
                      UEmptyState(
                      icon: Icons.people_alt_rounded,
                      title: _query.trim().isEmpty
                          ? 'Belum ada mitra tersimpan'
                          : 'Mitra tidak ditemukan',
                      subtitle: _query.trim().isEmpty
                          ? 'Ketuk "Tambah Mitra" untuk menambahkan'
                          : 'Coba kata kunci lain.',
                    ),
                  ],
                )
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.fromLTRB(
                      USpace.base, USpace.base, USpace.base, 100),
                  itemCount: _parties.length,
                  itemBuilder: (_, i) => _partyCard(_parties[i] as Map<String, dynamic>),
                ),
    );
  }

  Widget _partyCard(Map<String, dynamic> p) {
    final piutang = uInt(p['total_piutang']);
    final hutang  = uInt(p['total_hutang']);
    final net     = (p['saldo_net'] as num?)?.toDouble() ?? (piutang - hutang).toDouble();
    final color   = net > 0
        ? UColors.success
        : (net < 0 ? UColors.danger : UColors.textSoft);
    final phone   = '${p['phone'] ?? ''}'.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UListItem(
        leading: UAvatar(name: '${p['name']}', size: 42),
        title: '${p['name']}',
        titleMaxLines: 2,
        subtitle: phone.isEmpty ? 'Belum ada no. HP' : phone,
        amount: uRupiah(net.abs().toInt()),
        amountColor: color,
        amountNote: net > 0 ? 'Piutang' : (net < 0 ? 'Hutang' : 'Lunas'),
        trailing: const Icon(Icons.chevron_right_rounded,
            size: 22, color: UColors.textLight),
        onTap: () => Navigator.push(context,
            uRoute(FinanceMitraDetailPage(partyId: (p['id'] as num).toInt()))),
      ),
    );
  }
}
