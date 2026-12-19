import 'package:flutter/material.dart';
import 'api_service.dart';
import 'u_kit.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});
  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  bool          _loading = true;
  bool          _failed  = false; // gagal memuat, beda dari "memang kosong"
  List<dynamic> _rows    = [];
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }


  // ── Lihat profil karyawan ────────────────────
  Future<void> _showUserProfile(int userId, String name) async {
    uShowSheet(context, (_) => _UserProfileSheet(userId: userId, name: name));
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await ApiService.getUsers();
      if (!mounted) return;
      setState(() { _rows = r; _loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
      uSnack(context, e.toString(), isError: true);
    }
  }

  List<dynamic> get _filtered {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _rows;
    return _rows.where((e) {
      final m = Map<String, dynamic>.from(e);
      return '${m['name']}'.toLowerCase().contains(q) ||
          '${m['email']}'.toLowerCase().contains(q);
    }).toList();
  }

  // ── Open add/edit dialog ───────────────────
  Future<void> _openForm({Map<String, dynamic>? item}) async {
    final nameC   = TextEditingController(text: item?['name']?.toString() ?? '');
    final emailC  = TextEditingController(text: item?['email']?.toString() ?? '');
    final passC   = TextEditingController();
    final salaryC = TextEditingController(
        text: item?['daily_salary']?.toString() ?? '0');
    String role   = item?['role']?.toString() ?? 'employee';

    if (!mounted) return;
    final ok = await uShowSheet<bool>(
      context,
      (_) => StatefulBuilder(
        builder: (ctx, setLocal) => USheet(
          title: item == null ? 'Tambah User' : 'Edit User',
          subtitle: item == null ? 'Buat akun baru' : emailC.text,
          icon: item == null ? Icons.person_add_rounded : Icons.manage_accounts_rounded,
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
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            UField(controller: nameC, label: 'Nama Lengkap',
                prefixIcon: Icons.person_rounded),
            const SizedBox(height: USpace.md),
            UField(controller: emailC, label: 'Email',
                prefixIcon: Icons.mail_rounded,
                keyboard: TextInputType.emailAddress),
            const SizedBox(height: USpace.md),
            UPasswordField(
              controller: passC,
              label: item == null ? 'Password' : 'Password Baru',
              hint: item == null ? null : 'Kosongkan jika tidak diubah',
            ),
            const SizedBox(height: USpace.md),
            UField(controller: salaryC, label: 'Gaji Harian (Rp)',
                prefixIcon: Icons.payments_rounded,
                keyboard: TextInputType.number),
            const SizedBox(height: USpace.md),
            const UFieldLabel('Role'),
            USegmented(
              labels: const ['Karyawan', 'Admin', 'Pemilik'],
              index: switch (role) { 'admin' => 1, 'owner' => 2, _ => 0 },
              onChanged: (i) => setLocal(
                  () => role = const ['employee', 'admin', 'owner'][i]),
            ),
          ]),
        ),
      ),
    );

    if (ok != true) return;

    final payload = <String, dynamic>{
      'name':         nameC.text.trim(),
      'email':        emailC.text.trim(),
      'role':         role,
      'daily_salary': int.tryParse(salaryC.text) ?? 0,
      if (item == null) 'password': passC.text,
      if (item != null && passC.text.isNotEmpty)
        'new_password': passC.text,
    };

    try {
      if (item == null) {
        await ApiService.createUser(payload);
      } else {
        await ApiService.updateUser(item['id'], payload);
      }
      await _load();
      if (mounted) {
        uSnack(context,
            item == null ? 'User berhasil ditambahkan' : 'User berhasil diupdate');
      }
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> item) async {
    final ok = await uConfirm(
      context,
      icon: Icons.person_remove_rounded,
      color: UColors.danger,
      title: 'Hapus User',
      message: 'Hapus akun ${item['name']}? Tindakan ini tidak bisa dibatalkan.',
      confirmLabel: 'Hapus',
    );
    if (!ok) return;
    try {
      await ApiService.deleteUser(item['id']);
      await _load();
      if (mounted) uSnack(context, 'User dihapus');
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final total    = _rows.length;
    final admins   = _rows.where((e) => e['role'] == 'admin').length;
    final employees = total - admins;

    return UAppScaffold(
      title: 'Kelola User',
      subtitle: 'Akun karyawan dan admin',
      onRefresh: _load,
      actions: [
        UHeaderIconBtn(icon: Icons.refresh_rounded, tooltip: 'Muat ulang', onTap: _load),
      ],
      headerChild: UStatRow(children: [
        UMiniStat(value: '$total', label: 'Total', onGlass: true),
        UMiniStat(value: '$admins', label: 'Admin', onGlass: true,
            color: UColors.onGlassBlue),
        UMiniStat(value: '$employees', label: 'Karyawan', onGlass: true,
            color: UColors.onGlassGreen),
      ]),
      fab: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Tambah User'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              USpace.base, USpace.base, USpace.base, USpace.xs),
          child: USearchField(
            controller: _search,
            hint: 'Cari nama atau email…',
            suffix: _search.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: UColors.textSoft, size: 18),
                    tooltip: 'Hapus pencarian',
                    onPressed: _search.clear,
                  ),
          ),
        ),
        Expanded(
          child: _loading
              ? const USkeletonList()
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.fromLTRB(
                      USpace.base, USpace.sm, USpace.base, 100),
                  itemCount: filtered.isEmpty ? 1 : filtered.length,
                  itemBuilder: (_, i) {
                    if (_failed && _rows.isEmpty) return UErrorState(onRetry: _load);
                    if (filtered.isEmpty) {
                      return UEmptyState(
                        icon: Icons.people_alt_rounded,
                        title: 'Tidak ada user',
                        subtitle: _search.text.trim().isEmpty
                            ? 'Tambahkan user pertama lewat tombol di bawah'
                            : 'Coba ubah kata pencarian',
                      );
                    }
                    final item = Map<String, dynamic>.from(filtered[i]);
                    return _UserCard(
                      item: item,
                      onEdit:   () => _openForm(item: item),
                      onDelete: () => _deleteUser(item),
                      onViewProfile: () => _showUserProfile(
                          (item['id'] as num).toInt(), item['name'] ?? '-'),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

// ════════════════════════════════════════════
//  USER CARD
// ════════════════════════════════════════════
class _UserCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onEdit, onDelete, onViewProfile;
  const _UserCard(
      {required this.item, required this.onEdit,
        required this.onDelete, required this.onViewProfile});

  @override
  Widget build(BuildContext context) {
    final role = '${item['role'] ?? ''}';
    final name = '${item['name']}';

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.md),
      child: UListItem(
        // Ketuk kartu untuk lihat profil
        onTap: onViewProfile,
        leading: UAvatar(name: name, base64: item['avatar'] as String?,
            size: 46, color: UColors.roleText(role)),
        title: name,
        subtitle: '${item['email']}',
        subtitleMaxLines: 1,
        below: Padding(
          padding: const EdgeInsets.only(top: USpace.sm),
          child: Wrap(
            spacing: USpace.sm, runSpacing: USpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              UBadge(uRoleLabel(role), icon: uRoleIcon(role),
                  color: UColors.roleText(role)),
              Text('${uRupiah(item['daily_salary'] ?? 0)}/hari', style: UText.caption),
            ],
          ),
        ),
        trailing: Column(mainAxisSize: MainAxisSize.min, children: [
          UIconAction(Icons.edit_rounded, tooltip: 'Edit', onTap: onEdit),
          const SizedBox(height: USpace.xs + 2),
          UIconAction(Icons.delete_rounded, color: UColors.danger,
              tooltip: 'Hapus', onTap: onDelete),
        ]),
      ),
    );
  }
}

// ════════════════════════════════════════════
//  USER PROFILE BOTTOM SHEET
// ════════════════════════════════════════════
class _UserProfileSheet extends StatefulWidget {
  final int    userId;
  final String name;
  const _UserProfileSheet({required this.userId, required this.name});
  @override
  State<_UserProfileSheet> createState() => _UserProfileSheetState();
}

class _UserProfileSheetState extends State<_UserProfileSheet> {
  bool   _loading = true;
  Map<String, dynamic> _profile = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await ApiService.getUserProfile(widget.userId);
      if (mounted) setState(() { _profile = res; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String text(String key) {
      final v = '${_profile[key] ?? ''}';
      return v.isEmpty || v == 'null' ? '-' : v;
    }

    final name     = '${_profile['name'] ?? widget.name}';
    final role     = '${_profile['role'] ?? '-'}';
    final poin     = (_profile['points'] as num?)?.toInt() ?? 0;
    final hadir    = (_profile['hadir_bulan_ini'] as num?)?.toInt() ?? 0;
    final total    = (_profile['total_hadir'] as num?)?.toInt() ?? 0;
    final daily    = (_profile['daily_salary'] as num?)?.toInt() ?? 0;
    final monthly  = (_profile['monthly_salary'] as num?)?.toInt() ?? 0;

    return USheet(
      heightFactor: 0.85,
      padding: const EdgeInsets.fromLTRB(
          USpace.base, USpace.sm, USpace.base, USpace.x2l),
      child: _loading
          ? const USkeletonList(hero: true, heroHeight: 120, count: 3,
              inline: true, padding: EdgeInsets.zero)
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              UGlassHero(
                accent: UColors.role(role),
                child: Row(children: [
                  UAvatar(name: name, base64: _profile['avatar'] as String?, size: 64),
                  const SizedBox(width: USpace.md + 2),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: UText.h3.copyWith(color: Colors.white)),
                      const SizedBox(height: 2),
                      Text('${_profile['email'] ?? '-'}', maxLines: 1,
                          overflow: TextOverflow.ellipsis, style: UText.heroLabel),
                      const SizedBox(height: USpace.sm),
                      Wrap(spacing: USpace.sm, runSpacing: USpace.sm, children: [
                        UGlassPill(icon: uRoleIcon(role), label: uRoleLabel(role)),
                        UGlassPill(icon: Icons.star_rounded, label: '$poin Poin',
                            accentColor: UColors.onGlassAmber),
                      ]),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: USpace.md),
              UCard(
                child: UStatRow(children: [
                  UMiniStat(value: '$hadir hari', label: 'Hadir Bulan Ini',
                      color: UColors.success),
                  UMiniStat(value: '$total hari', label: 'Total Hadir',
                      color: UColors.primary),
                  UMiniStat(value: uRupiah(monthly > 0 ? monthly : daily),
                      label: monthly > 0 ? 'Gaji Bulanan' : 'Gaji Harian',
                      color: UColors.amber),
                ]),
              ),
              const SizedBox(height: USpace.md),
              USectionCard(
                title: 'Data Pribadi',
                icon: Icons.contact_page_rounded,
                child: Column(children: [
                  UInfoRow(icon: Icons.phone_rounded, label: 'No. HP', value: text('phone')),
                  UInfoRow(icon: Icons.cake_rounded, label: 'Tgl Lahir',
                      value: uDateLabel(text('birth_date'), withDay: false)),
                  UInfoRow(icon: Icons.work_rounded, label: 'Tgl Masuk',
                      value: uDateLabel(text('join_date'), withDay: false)),
                  UInfoRow(icon: Icons.home_rounded, label: 'Alamat',
                      value: text('address'), showDivider: false),
                ]),
              ),
            ]),
    );
  }
}
