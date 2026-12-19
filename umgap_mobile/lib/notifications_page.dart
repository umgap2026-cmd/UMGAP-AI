import 'package:flutter/material.dart';
import 'api_service.dart';
import 'u_kit.dart';
import 'update_service.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  bool loading = true;
  bool _failed = false; // gagal memuat, beda dari "memang kosong"
  List<dynamic> rows = [];
  String _role = '';

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final r = await ApiService.storage.read(key: 'role') ?? '';

    if (mounted) {
      setState(() => _role = r.trim().toLowerCase());
    }

    load();
  }

  bool get _isAdmin => _role == 'admin';
  bool get _isOwner => _role == 'owner';
  bool get _canPost => _isAdmin || _isOwner;

  Future<void> load() async {
    try {
      final result = await ApiService.getNotifications();
      if (!mounted) return;
      setState(() {
        rows = result;
        loading = false;
        _failed = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { loading = false; _failed = true; });
      uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _markRead(int id) async {
    try {
      await ApiService.markNotificationRead(id);
    } catch (_) {}
    load();
  }

  Future<void> _dismiss(int id) async {
    final ok = await uConfirm(
      context,
      icon: Icons.delete_rounded,
      color: UColors.danger,
      title: 'Hapus Notifikasi?',
      message: 'Pengumuman ini akan disembunyikan dari daftar kamu.\n'
          'Pengguna lain tidak terpengaruh.',
      confirmLabel: 'Hapus',
    );

    if (!ok) return;

    try {
      await ApiService.dismissAnnouncement(id);
      if (!mounted) return;
      uSnack(context, 'Notifikasi dihapus');
      load();
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _clearAll() async {
    final ok = await uConfirm(
      context,
      icon: Icons.delete_rounded,
      color: UColors.danger,
      title: 'Hapus Semua Pengumuman?',
      message: _canPost
          ? 'Semua pengumuman akan dihapus dan tidak terlihat oleh semua karyawan.'
          : 'Semua pengumuman akan disembunyikan dari daftar kamu.\nPengguna lain tidak terpengaruh.',
      confirmLabel: 'Hapus Semua',
    );

    if (!ok) return;

    try {
      await ApiService.clearAllAnnouncements();
      if (!mounted) return;
      uSnack(context, 'Semua pengumuman dihapus');
      load();
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _openDetail(Map<String, dynamic> item) async {
    final id = item['id'] as int;
    final isRead = item['is_read'] == true || item['read_at'] != null;
    if (!isRead) await _markRead(id);

    if (!mounted) return;
    await uShowSheet(context, (_) => _DetailSheet(item: item));
  }

  Future<void> _adminDelete(int id) async {
    final ok = await uConfirm(
      context,
      icon: Icons.delete_rounded,
      color: UColors.danger,
      title: 'Hapus Pengumuman?',
      message: 'Pengumuman akan dihapus dan tidak terlihat semua karyawan.',
      confirmLabel: 'Hapus',
    );

    if (!ok) return;

    try {
      await ApiService.deleteAnnouncement(id);
      if (!mounted) return;
      uSnack(context, 'Pengumuman dihapus');
      load();
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _showCreateSheet() async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();

    await uShowSheet(
      context,
      (ctx) => _CreateSheet(
        titleCtrl: titleCtrl,
        bodyCtrl: bodyCtrl,
        onSend: (title, body) async {
          await ApiService.createAnnouncement(title: title, body: body);
          if (mounted) {
            uSnack(context, 'Pengumuman berhasil dikirim');
            load();
          }
        },
      ),
    );

    titleCtrl.dispose();
    bodyCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unread = rows.where((r) {
      final item = r as Map;
      return item['is_read'] == false || item['read_at'] == null;
    }).length;

    return UAppScaffold(
      title: 'Pengumuman',
      subtitle: loading || _failed
          ? null
          : unread > 0 ? '$unread belum dibaca' : 'Semua sudah dibaca',
      onRefresh: load,
      actions: [
        if (rows.isNotEmpty)
          UHeaderIconBtn(
            icon: Icons.delete_sweep_rounded,
            tooltip: 'Hapus Semua',
            onTap: _clearAll,
          ),
      ],
      fab: _canPost
          ? FloatingActionButton.extended(
              onPressed: _showCreateSheet,
              icon: const Icon(Icons.edit_rounded),
              label: const Text('Tulis'),
            )
          : null,
      body: loading
          ? const USkeletonList()
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, 100),
              children: [
                if (_failed && rows.isEmpty)
                  UErrorState(onRetry: load)
                else if (rows.isEmpty)
                  const UEmptyState(
                    icon: Icons.campaign_rounded,
                    title: 'Tidak ada pengumuman',
                    subtitle: 'Belum ada notifikasi baru',
                  ),
                for (final r in rows) _row(Map<String, dynamic>.from(r)),
              ],
            ),
    );
  }

  Widget _row(Map<String, dynamic> item) {
    final isRead = item['is_read'] == true || item['read_at'] != null;
    final id = item['id'] as int;
    // Belum dibaca = putih & ikon berwarna; sudah dibaca = memudar.
    final color = isRead ? UColors.textSoft : UColors.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.md),
      child: Dismissible(
        key: ValueKey(id),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) async {
          if (_canPost) {
            await _adminDelete(id);
          } else {
            await _dismiss(id);
          }
          return false;
        },
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: USpace.lg),
          decoration: BoxDecoration(
            color: UColors.danger,
            borderRadius: BorderRadius.circular(URadius.lg),
          ),
          child: const Icon(Icons.delete_rounded, color: Colors.white, size: 26),
        ),
        child: UCard(
          color: isRead ? UColors.surfaceMid : UColors.card,
          onTap: () => _openDetail(item),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(clipBehavior: Clip.none, children: [
              UIconTile(Icons.campaign_rounded, color: color),
              if (!isRead)
                Positioned(
                  top: -3, right: -3,
                  child: Container(
                    width: 12, height: 12,
                    decoration: BoxDecoration(
                      color: UColors.danger,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ]),
            const SizedBox(width: USpace.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  '${item['title'] ?? '-'}',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: UText.h5.copyWith(
                      fontWeight: isRead ? FontWeight.w600 : FontWeight.w800),
                ),
                const SizedBox(height: USpace.xs),
                Text(
                  '${item['message'] ?? item['body'] ?? ''}',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: UText.bodyS,
                ),
                const SizedBox(height: USpace.sm),
                Text(_when(item), style: UText.caption),
              ]),
            ),
            const SizedBox(width: USpace.sm),
            UIconAction(
              Icons.close_rounded,
              color: UColors.danger,
              size: 32,
              tooltip: 'Hapus',
              onTap: () => _canPost ? _adminDelete(id) : _dismiss(id),
            ),
          ]),
        ),
      ),
    );
  }
}

String _when(Map item) =>
    uDateTimeLabel('${item['created_at'] ?? item['created_at_wib'] ?? '-'}');

class _DetailSheet extends StatelessWidget {
  final Map<String, dynamic> item;
  const _DetailSheet({required this.item});

  // Deteksi pengumuman soal update aplikasi (dibuat via app_version() /
  // fitur Pengumuman admin dgn judul "Update Aplikasi ...") supaya bisa
  // ditawarkan tombol update yg beneran jalan, bukan cuma teks.
  bool get _isUpdateAnnouncement =>
      '${item['title'] ?? ''}'.toLowerCase().contains('update aplikasi');

  @override
  Widget build(BuildContext context) => USheet(
    title: '${item['title'] ?? '-'}',
    subtitle: _when(item),
    icon: Icons.campaign_rounded,
    trailing: UIconAction(
      Icons.close_rounded,
      color: UColors.textMid,
      tooltip: 'Tutup',
      onTap: () => Navigator.pop(context),
    ),
    footer: _isUpdateAnnouncement
        ? UPrimaryButton(
            label: 'Update Sekarang',
            icon: Icons.system_update_rounded,
            onPressed: () => UpdateService.checkAndPrompt(context),
          )
        : null,
    child: UCard(
      child: Text('${item['message'] ?? item['body'] ?? ''}', style: UText.body),
    ),
  );
}

class _CreateSheet extends StatefulWidget {
  final TextEditingController titleCtrl;
  final TextEditingController bodyCtrl;
  final Future<void> Function(String, String) onSend;

  const _CreateSheet({
    required this.titleCtrl,
    required this.bodyCtrl,
    required this.onSend,
  });

  @override
  State<_CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends State<_CreateSheet> {
  bool _sending = false;

  Future<void> _send() async {
    final title = widget.titleCtrl.text.trim();
    final body = widget.bodyCtrl.text.trim();

    if (title.isEmpty) {
      uSnack(context, 'Judul wajib diisi', isError: true);
      return;
    }

    if (body.isEmpty) {
      uSnack(context, 'Isi pengumuman wajib diisi', isError: true);
      return;
    }

    setState(() => _sending = true);

    try {
      await widget.onSend(title, body);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        uSnack(context, e.toString(), isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => USheet(
    title: 'Tulis Pengumuman',
    subtitle: 'Notifikasi dikirim ke semua karyawan',
    icon: Icons.campaign_rounded,
    footer: UPrimaryButton(
      label: 'Kirim Pengumuman',
      icon: Icons.send_rounded,
      loading: _sending,
      onPressed: _send,
    ),
    child: Column(children: [
      UField(
        controller: widget.titleCtrl,
        label: 'Judul *',
        hint: 'Contoh: Libur Lebaran 2026',
        prefixIcon: Icons.title_rounded,
      ),
      const SizedBox(height: USpace.base),
      UField(
        controller: widget.bodyCtrl,
        label: 'Isi Pengumuman *',
        hint: 'Tulis pengumuman di sini…',
        maxLines: 5,
      ),
    ]),
  );
}
