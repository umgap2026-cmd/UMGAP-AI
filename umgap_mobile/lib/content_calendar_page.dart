import 'package:flutter/material.dart';
import 'api_service.dart';
import 'u_kit.dart';

// ════════════════════════════════════════════
//  KALENDER KONTEN — daftar rencana posting +
//  tandai selesai, mirror /content di web
//  (templates/content.html) -- gaya list, BUKAN
//  grid kalender visual, sesuai tampilan web.
// ════════════════════════════════════════════
class ContentCalendarPage extends StatefulWidget {
  const ContentCalendarPage({super.key});
  @override
  State<ContentCalendarPage> createState() => _ContentCalendarPageState();
}

class _ContentCalendarPageState extends State<ContentCalendarPage> {
  bool _loading = true;
  bool _failed = false; // gagal memuat, beda dari "memang kosong"
  List<dynamic> _plans = [];

  static const _platforms = ['WhatsApp', 'Instagram', 'TikTok', 'Facebook'];
  static const _platformIcons = {
    'WhatsApp':  Icons.chat_bubble_rounded,
    'Instagram': Icons.photo_camera_rounded,
    'TikTok':    Icons.music_note_rounded,
    'Facebook':  Icons.thumb_up_rounded,
  };
  static const _types = ['Promo', 'Edukasi', 'Produk Baru', 'Testimoni', 'Reminder'];
  static const _typeIcons = {
    'Promo':       Icons.local_fire_department_rounded,
    'Edukasi':     Icons.school_rounded,
    'Produk Baru': Icons.new_releases_rounded,
    'Testimoni':   Icons.star_rounded,
    'Reminder':    Icons.notifications_rounded,
  };

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.contentPlansList();
      if (!mounted) return;
      setState(() { _plans = res; _loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _failed = true; });
      uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _openAddSheet() async {
    DateTime date = DateTime.now();
    String platform = _platforms[0];
    String type = _types[0];
    final notesCtrl = TextEditingController();
    bool saving = false;

    await uShowSheet(
      context,
      (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return USheet(
          title: 'Tambah ke Kalender',
          subtitle: 'Rencana posting konten',
          icon: Icons.event_note_rounded,
          footer: UPrimaryButton(
            label: 'Simpan Rencana',
            icon: Icons.check_rounded,
            loading: saving,
            onPressed: saving ? null : () async {
              setS(() => saving = true);
              try {
                final iso = '${date.year.toString().padLeft(4, '0')}-'
                    '${date.month.toString().padLeft(2, '0')}-'
                    '${date.day.toString().padLeft(2, '0')}';
                await ApiService.contentPlanAdd(
                  planDate: iso, platform: platform, contentType: type,
                  notes: notesCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  uSnack(context, 'Rencana konten ditambahkan');
                  _load();
                }
              } catch (e) {
                if (mounted) uSnack(context, e.toString(), isError: true);
                setS(() => saving = false);
              }
            },
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            UPickerField(
              label: 'Tanggal',
              icon: Icons.calendar_today_rounded,
              value: uDateLabel(date.toIso8601String()),
              onTap: () async {
                final picked = await showDatePicker(
                  context: ctx, initialDate: date,
                  firstDate: DateTime(2020), lastDate: DateTime(2100),
                );
                if (picked != null) setS(() => date = picked);
              },
            ),
            const SizedBox(height: USpace.base),
            const UFieldLabel('Platform'),
            Wrap(spacing: USpace.sm, runSpacing: USpace.sm, children: [
              for (final p in _platforms)
                UChoiceChip(label: p, icon: _platformIcons[p], selected: platform == p,
                    onTap: () => setS(() => platform = p)),
            ]),
            const SizedBox(height: USpace.base),
            const UFieldLabel('Jenis Konten'),
            Wrap(spacing: USpace.sm, runSpacing: USpace.sm, children: [
              for (final t in _types)
                UChoiceChip(label: t, icon: _typeIcons[t], selected: type == t,
                    onTap: () => setS(() => type = t)),
            ]),
            const SizedBox(height: USpace.base),
            UField(controller: notesCtrl, label: 'Catatan (opsional)',
                hint: 'Ide konten, draft caption, dll', maxLines: 2),
          ]),
        );
      }),
    );
  }

  Future<void> _toggleDone(Map plan) async {
    final id = int.tryParse('${plan['id']}') ?? 0;
    final isDone = plan['is_done'] == true;
    try {
      if (isDone) {
        await ApiService.contentPlanUndo(id);
      } else {
        await ApiService.contentPlanDone(id);
      }
      _load();
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _delete(Map plan) async {
    final id = int.tryParse('${plan['id']}') ?? 0;
    final ok = await uConfirm(
      context,
      icon: Icons.delete_rounded,
      color: UColors.danger,
      title: 'Hapus rencana ini?',
      message: '${plan['content_type']} — ${plan['platform']}',
      confirmLabel: 'Hapus',
    );
    if (!ok) return;
    try {
      await ApiService.contentPlanDelete(id);
      _load();
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Kalender Konten',
      subtitle: _loading || _failed
          ? null
          : '${_plans.where((p) => p['is_done'] != true).length} rencana belum selesai',
      onRefresh: _load,
      actions: [
        UHeaderIconBtn(icon: Icons.refresh_rounded, tooltip: 'Muat ulang', onTap: _load),
      ],
      fab: FloatingActionButton.extended(
        onPressed: _openAddSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
      body: _loading
          ? const USkeletonList()
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(
                  USpace.base, USpace.base, USpace.base, 100),
              children: [
                if (_failed && _plans.isEmpty)
                  UErrorState(onRetry: _load)
                else if (_plans.isEmpty)
                  const UEmptyState(
                    icon: Icons.event_note_rounded,
                    title: 'Belum ada rencana konten',
                    subtitle: 'Tekan Tambah untuk membuat rencana',
                  ),
                for (final p in _plans) _planCard(Map<String, dynamic>.from(p)),
              ],
            ),
    );
  }

  Widget _planCard(Map<String, dynamic> p) {
    final isDone   = p['is_done'] == true;
    final platform = '${p['platform'] ?? ''}';
    final type     = '${p['content_type'] ?? ''}';
    final notes    = '${p['notes'] ?? ''}';

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.md),
      child: UCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UListItem(
            card: false,
            padding: EdgeInsets.zero,
            icon: _typeIcons[type] ?? Icons.campaign_rounded,
            iconColor: isDone ? UColors.success : UColors.primary,
            title: type.isEmpty ? 'Konten' : type,
            subtitle: uDateLabel('${p['plan_date'] ?? ''}'),
            trailing: isDone
                ? const UBadge('Selesai', icon: Icons.check_rounded, color: UColors.success)
                : null,
            below: platform.isEmpty ? null : Padding(
              padding: const EdgeInsets.only(top: USpace.xs + 2),
              child: UBadge(platform, icon: _platformIcons[platform],
                  color: UColors.purple),
            ),
          ),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: USpace.sm + 2),
            Text(notes, style: UText.bodyS),
          ],
          const SizedBox(height: USpace.md),
          Row(children: [
            UTonalButton(
              label: isDone ? 'Batal Selesai' : 'Tandai Selesai',
              icon: isDone ? Icons.replay_rounded : Icons.check_rounded,
              color: isDone ? UColors.textSoft : UColors.success,
              onTap: () => _toggleDone(p),
            ),
            const Spacer(),
            UIconAction(Icons.delete_rounded, color: UColors.danger,
                tooltip: 'Hapus', onTap: () => _delete(p)),
          ]),
        ]),
      ),
    );
  }
}
