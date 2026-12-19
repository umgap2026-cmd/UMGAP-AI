import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'api_service.dart';
import 'u_kit.dart';
import 'cache_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _picker  = ImagePicker();

  bool   _loading  = true;
  bool   _saving   = false;
  bool   _editMode = false;
  Map<String, dynamic> _profile = {};

  final _phoneCtrl   = TextEditingController();
  final _addressCtrl = TextEditingController();
  String? _birthDate;
  String? _joinDate;
  String? _avatarBase64;
  String  _appVersion = '';

  @override
  void initState() { super.initState(); _load(); _loadVersion(); }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _appVersion = info.version);
    } catch (_) {}
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final cached = await CacheService.get(CacheService.kProfile);
    if (cached != null && mounted) {
      setState(() {
        _profile          = cached;
        _phoneCtrl.text   = cached['phone']   ?? '';
        _addressCtrl.text = cached['address'] ?? '';
        _birthDate        = cached['birth_date'];
        _joinDate         = cached['join_date'];
        _avatarBase64     = cached['avatar'];
        _loading          = false;
      });
    }
    try {
      final res = await ApiService.getMyProfile();
      if (!mounted) return;
      await CacheService.set(CacheService.kProfile, res);
      setState(() {
        _profile          = res;
        _phoneCtrl.text   = res['phone']   ?? '';
        _addressCtrl.text = res['address'] ?? '';
        _birthDate        = res['birth_date'];
        _joinDate         = res['join_date'];
        _avatarBase64     = res['avatar'];
        _loading          = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (_profile.isEmpty) uSnack(context, 'Gagal memuat profil', isError: true);
    }
  }

  Future<void> _pickImage() async {
    final source = await uShowSheet<ImageSource>(
      context, (_) => const _ImageSourceSheet());
    if (source == null) return;

    final file = await _picker.pickImage(
        source: source, maxWidth: 512, maxHeight: 512, imageQuality: 70);
    if (file == null || !mounted) return;

    final bytes = await File(file.path).readAsBytes();
    setState(() => _avatarBase64 = base64Encode(bytes));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      HapticFeedback.mediumImpact();
      await ApiService.updateMyProfile({
        'phone':      _phoneCtrl.text.trim(),
        'address':    _addressCtrl.text.trim(),
        'birth_date': _birthDate,
        'join_date':  _joinDate,
        'avatar':     _avatarBase64,
      });
      if (mounted) {
        HapticFeedback.lightImpact();
        setState(() { _editMode = false; _saving = false; });
        uSnack(context, 'Profil berhasil disimpan');
        _load();
      }
    } catch (e) {
      if (mounted) {
        HapticFeedback.vibrate();
        setState(() => _saving = false);
        uSnack(context, 'Gagal menyimpan: $e', isError: true);
      }
    }
  }

  Future<void> _pickDate(bool isBirth) async {
    final now = DateTime.now();
    final initial = isBirth
        ? (_birthDate != null ? DateTime.tryParse(_birthDate!) ?? DateTime(1990) : DateTime(1990))
        : (_joinDate  != null ? DateTime.tryParse(_joinDate!)  ?? now : now);
    final picked = await showDatePicker(
      context:     context,
      initialDate: initial,
      firstDate:   DateTime(1950),
      lastDate:    DateTime(2100),
    );
    if (picked == null || !mounted) return;
    final str = '${picked.year}-${picked.month.toString().padLeft(2,'0')}-${picked.day.toString().padLeft(2,'0')}';
    setState(() => isBirth ? _birthDate = str : _joinDate = str);
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Profil Saya',
      onRefresh: _load,
      actions: [
        if (!_loading)
          UHeaderIconBtn(
            icon: _editMode ? Icons.close_rounded : Icons.edit_rounded,
            tooltip: _editMode ? 'Batal' : 'Edit',
            onTap: () => setState(() => _editMode = !_editMode),
          ),
      ],
      bottomBar: !_editMode
          ? null
          : UBottomBar(
              child: Row(children: [
                Expanded(
                  child: USecondaryButton(
                    label: 'Batal',
                    color: UColors.textMid,
                    onPressed: () => setState(() => _editMode = false),
                  ),
                ),
                const SizedBox(width: USpace.md),
                Expanded(
                  flex: 2,
                  child: UPrimaryButton(
                    label: 'Simpan Perubahan',
                    icon: Icons.check_rounded,
                    loading: _saving,
                    onPressed: _saving ? null : _save,
                  ),
                ),
              ]),
            ),
      body: _loading
          ? const USkeletonList(hero: true, heroHeight: 210, count: 4)
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, USpace.x2l),
              children: [
                _buildHero(),
                const SizedBox(height: USpace.md),
                _buildPersonalCard(),
                const SizedBox(height: USpace.md),
                _buildSalaryCard(),
                const SizedBox(height: USpace.md),
                const UInfoBox(
                  'Pengingat absen otomatis dikirim setiap pagi jam 06:00 WIB via notifikasi.',
                  icon: Icons.notifications_active_rounded,
                  variant: UInfoBoxVariant.tip,
                ),
                const SizedBox(height: USpace.lg),
                Text(
                  _appVersion.isEmpty
                      ? 'UMGAP • Hak Cipta Dilindungi'
                      : 'UMGAP v$_appVersion • Hak Cipta Dilindungi',
                  textAlign: TextAlign.center,
                  style: UText.caption,
                ),
              ],
            ),
    );
  }

  // ── Identitas ───────────────────────────────
  Widget _buildHero() {
    final name = '${_profile['name'] ?? '-'}';
    final role = '${_profile['role'] ?? '-'}';
    final poin = (_profile['points_admin'] as num?)?.toInt() ?? 0;

    return UGlassHero(
      accent: UColors.role(role),
      child: Column(children: [
        UPressable(
          onTap: _editMode ? _pickImage : null,
          child: Stack(children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.45), width: 2),
              ),
              child: UAvatar(name: name, base64: _avatarBase64, size: 84),
            ),
            if (_editMode)
              Positioned(
                bottom: 2, right: 2,
                child: Container(
                  width: 30, height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: UColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.camera_alt_rounded,
                      color: Colors.white, size: 15),
                ),
              ),
          ]),
        ),
        const SizedBox(height: USpace.md),
        Text(name,
            textAlign: TextAlign.center,
            maxLines: 2, overflow: TextOverflow.ellipsis,
            style: UText.h2.copyWith(color: Colors.white, fontSize: 20)),
        const SizedBox(height: 2),
        Text('${_profile['email'] ?? '-'}',
            maxLines: 1, overflow: TextOverflow.ellipsis, style: UText.heroLabel),
        const SizedBox(height: USpace.md),
        Wrap(
          spacing: USpace.sm, runSpacing: USpace.sm,
          alignment: WrapAlignment.center,
          children: [
            UGlassPill(icon: uRoleIcon(role), label: uRoleLabel(role)),
            UGlassPill(icon: Icons.star_rounded, label: '$poin Poin',
                accentColor: UColors.onGlassAmber),
          ],
        ),
      ]),
    );
  }

  // ── Data pribadi ────────────────────────────
  Widget _buildPersonalCard() {
    const gap = SizedBox(height: USpace.md);
    String date(String? v) => v == null || v.isEmpty ? '-' : uDateLabel(v, withDay: false);

    return USectionCard(
      title: 'Data Pribadi',
      icon:  Icons.contact_page_rounded,
      child: _editMode
          ? Column(children: [
              UField(controller: _phoneCtrl, label: 'No. HP',
                  prefixIcon: Icons.phone_rounded, keyboard: TextInputType.phone),
              gap,
              UField(controller: _addressCtrl, label: 'Alamat', maxLines: 2,
                  prefixIcon: Icons.home_rounded, keyboard: TextInputType.streetAddress),
              gap,
              UPickerField(
                label: 'Tgl Lahir', icon: Icons.cake_rounded,
                value: _birthDate == null ? null : date(_birthDate),
                hint: 'Pilih tanggal lahir', onTap: () => _pickDate(true),
              ),
              gap,
              UPickerField(
                label: 'Tgl Masuk', icon: Icons.work_rounded,
                value: _joinDate == null ? null : date(_joinDate),
                hint: 'Pilih tanggal bergabung', onTap: () => _pickDate(false),
              ),
            ])
          : Column(children: [
              UInfoRow(icon: Icons.phone_rounded, label: 'No. HP',
                  value: _phoneCtrl.text.isNotEmpty ? _phoneCtrl.text : '-'),
              UInfoRow(icon: Icons.home_rounded, label: 'Alamat',
                  value: _addressCtrl.text.isNotEmpty ? _addressCtrl.text : '-'),
              UInfoRow(icon: Icons.cake_rounded, label: 'Tgl Lahir', value: date(_birthDate)),
              UInfoRow(icon: Icons.work_rounded, label: 'Tgl Masuk',
                  value: date(_joinDate), showDivider: false),
            ]),
    );
  }

  // ── Salary Card ─────────────────────────────
  Widget _buildSalaryCard() {
    final daily   = (_profile['daily_salary']   as num?)?.toInt() ?? 0;
    final monthly = (_profile['monthly_salary'] as num?)?.toInt() ?? 0;

    return USectionCard(
      title:     'Informasi Gaji',
      icon:      Icons.account_balance_wallet_rounded,
      iconColor: UColors.success,
      child: Column(children: [
        UKeyValue('Tipe Gaji', monthly > 0 ? 'Bulanan' : 'Harian'),
        if (daily > 0) UKeyValue('Gaji Harian', uRupiah(daily)),
        if (monthly > 0) UKeyValue('Gaji Bulanan', uRupiah(monthly)),
        if (daily == 0 && monthly == 0)
          const UKeyValue('Gaji', 'Belum diset oleh admin'),
      ]),
    );
  }
}

// ─── Image Source Bottom Sheet ───────────────
class _ImageSourceSheet extends StatelessWidget {
  const _ImageSourceSheet();

  @override
  Widget build(BuildContext context) => USheet(
    title: 'Ganti Foto Profil',
    child: Column(children: [
      UListItem(
        icon: Icons.camera_alt_rounded,
        title: 'Ambil dari Kamera',
        trailing: const Icon(Icons.chevron_right_rounded, color: UColors.textLight),
        onTap: () => Navigator.pop(context, ImageSource.camera),
      ),
      const SizedBox(height: USpace.sm + 2),
      UListItem(
        icon: Icons.photo_library_rounded,
        iconColor: UColors.purple,
        title: 'Pilih dari Galeri',
        trailing: const Icon(Icons.chevron_right_rounded, color: UColors.textLight),
        onTap: () => Navigator.pop(context, ImageSource.gallery),
      ),
    ]),
  );
}
