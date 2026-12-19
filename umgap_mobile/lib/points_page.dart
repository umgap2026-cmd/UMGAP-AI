import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'api_service.dart';
import 'u_kit.dart';
import 'cache_service.dart';

class PointsPage extends StatefulWidget {
  const PointsPage({super.key});
  @override
  State<PointsPage> createState() => _PointsPageState();
}

class _PointsPageState extends State<PointsPage>
    with SingleTickerProviderStateMixin {
  bool loading = true;
  Map<String, dynamic> data = {};
  late TabController _tab;
  final _rankKey = GlobalKey();
  bool _sharing  = false;
  String? _logFilterName;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    load();
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  Future<void> load() async {
    final cached = await CacheService.get(CacheService.kPoints);
    if (cached != null && mounted) setState(() { data = cached; loading = false; });
    try {
      final result = await ApiService.getPoints();
      if (!mounted) return;
      await CacheService.set(CacheService.kPoints, result);
      setState(() { data = result; loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      if (data.isEmpty) uSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> addPoint(int userId, String userName) async {
    final delta = TextEditingController(text: '1');
    final note  = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => UDialog(
        icon: Icons.star_rounded,
        iconColor: UColors.amber,
        title: 'Tambah Poin',
        message: userName,
        content: Column(children: [
          UField(controller: delta, label: 'Jumlah Poin',
              prefixIcon: Icons.exposure_rounded,
              keyboard: TextInputType.number),
          const SizedBox(height: USpace.md),
          UField(controller: note, label: 'Catatan',
              hint: 'Alasan pemberian poin', maxLines: 2),
        ]),
        actions: [
          USecondaryButton(label: 'Batal', height: 46, color: UColors.textMid,
              onPressed: () => Navigator.pop(context, false)),
          UPrimaryButton(label: 'Simpan', height: 46,
              onPressed: () => Navigator.pop(context, true)),
        ],
      ),
    );
    if (ok != true) return;
    await ApiService.addPoints(userId: userId,
        delta: int.tryParse(delta.text) ?? 0, note: note.text);
    await load();
    if (mounted) uSnack(context, 'Poin berhasil ditambahkan');
  }

  Future<void> _shareRanking() async {
    setState(() => _sharing = true);
    try {
      await Future.delayed(const Duration(milliseconds: 100));
      final boundary = _rankKey.currentContext?.findRenderObject()
      as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image   = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final dir  = await getTemporaryDirectory();
      final file = File('${dir.path}/umgap_ranking.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        subject: 'Top 5 Poin Karyawan UMGAP',
        text: '🏆 Leaderboard Poin UMGAP!',
      );
    } catch (e) {
      if (mounted) uSnack(context, 'Gagal share: $e', isError: true);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final employees = List<dynamic>.from(data['employees'] ?? []);
    final logs      = List<dynamic>.from(data['logs'] ?? []);
    final filteredLogs = (_logFilterName == null || _logFilterName!.isEmpty)
        ? logs
        : logs.where((l) => '${l['user_name']}' == _logFilterName).toList();
    final sorted    = [...employees]
      ..sort((a,b) => (b['points_admin'] as num? ?? 0)
          .compareTo(a['points_admin'] as num? ?? 0));
    final top5 = sorted.take(5).toList();

    const pad = EdgeInsets.fromLTRB(
        USpace.base, USpace.base, USpace.base, USpace.x2l);
    const physics = AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics());

    return UAppScaffold(
      title: 'Poin Karyawan',
      actions: [
        UHeaderIconBtn(
          icon: Icons.filter_alt_rounded,
          badge: _logFilterName != null ? '1' : null,
          tooltip: 'Filter Karyawan',
          onTap: () async {
            final names = logs.map((l) => '${l['user_name'] ?? ''}')
                .where((n) => n.isNotEmpty).toList();
            final picked = await uShowNamePicker(context,
                title: 'Filter Log Poin', names: names,
                allLabel: 'Semua Karyawan');
            if (picked != null) {
              setState(() => _logFilterName = picked.isEmpty ? null : picked);
            }
          },
        ),
      ],
      headerChild: UTabSwitch(
        controller: _tab,
        labels: const ['Ranking', 'Karyawan', 'Log Poin'],
      ),
      body: loading
          ? const USkeletonList(hero: true, heroHeight: 300, count: 3)
          : TabBarView(controller: _tab, children: [

        // ════ TAB 1: RANKING ════
        RefreshIndicator(
          color: UColors.primary,
          onRefresh: load,
          child: ListView(
            physics: physics,
            padding: pad,
            children: [
              RepaintBoundary(
                  key: _rankKey,
                  // Ukuran huruf tetap: kartu ini dibagikan sebagai gambar.
                  child: MediaQuery.withNoTextScaling(
                      child: _RankingCard(topList: top5))),
              const SizedBox(height: USpace.base),
              UPrimaryButton(
                label: 'Unduh & Bagikan Ranking',
                icon: Icons.ios_share_rounded,
                loading: _sharing,
                onPressed: _sharing ? null : _shareRanking,
              ),
              if (sorted.length > 5) ...[
                const SizedBox(height: USpace.xl),
                const USectionHeader(title: 'Semua Karyawan'),
                const SizedBox(height: USpace.md),
                for (final (i, e) in sorted.indexed)
                  _EmpCard(item: Map<String, dynamic>.from(e), rank: i + 1),
              ],
            ],
          ),
        ),

        // ════ TAB 2: KARYAWAN ════
        RefreshIndicator(
          color: UColors.primary,
          onRefresh: load,
          child: employees.isEmpty
              ? ListView(physics: physics, children: const [
                  UEmptyState(icon: Icons.people_alt_rounded,
                      title: 'Tidak ada karyawan'),
                ])
              : ListView.builder(
                  physics: physics,
                  padding: pad,
                  itemCount: employees.length,
                  itemBuilder: (_, i) {
                    final item = Map<String, dynamic>.from(employees[i]);
                    // Ambil id dengan aman — bisa int atau String
                    final rawId  = item['id'];
                    final userId = rawId is int ? rawId
                        : int.tryParse('$rawId') ?? 0;
                    final name   = '${item['name'] ?? ''}';
                    if (userId == 0) return const SizedBox.shrink();
                    return _EmpCard(
                        item: item,
                        rank: sorted.indexWhere((e) =>
                        (e['id'] is int ? e['id'] : int.tryParse('${e['id']}') ?? -1)
                            == userId) + 1,
                        onAdd: () => addPoint(userId, name));
                  }),
        ),

        // ════ TAB 3: LOG POIN ════
        RefreshIndicator(
          color: UColors.primary,
          onRefresh: load,
          child: ListView(
            physics: physics,
            padding: pad,
            children: [
              if (_logFilterName != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: USpace.md),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: UTonalButton(
                      label: _logFilterName!,
                      icon: Icons.close_rounded,
                      onTap: () => setState(() => _logFilterName = null),
                    ),
                  ),
                ),
              if (filteredLogs.isEmpty)
                const UEmptyState(icon: Icons.history_rounded,
                    title: 'Tidak ada log poin'),
              for (final l in filteredLogs) _logRow(Map<String, dynamic>.from(l)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _logRow(Map<String, dynamic> item) {
    final delta = int.tryParse('${item['delta']}') ?? 0;
    final isPos = delta >= 0;
    final color = isPos ? UColors.success : UColors.danger;
    final note  = '${item['note'] ?? ''}';
    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UListItem(
        icon: isPos ? Icons.add_rounded : Icons.remove_rounded,
        iconColor: color,
        title: '${item['user_name']}',
        subtitle: '${note.isEmpty ? '' : '$note • '}${item['admin_name']}\n'
            '${uDateTimeLabel('${item['created_at']}')}',
        subtitleMaxLines: 3,
        amount: '${isPos ? '+' : ''}$delta',
        amountColor: color,
      ),
    );
  }
}


// ════════════════════════════════════════════
//  RANKING CARD — yang di-capture jadi PNG
// ════════════════════════════════════════════
class _RankingCard extends StatelessWidget {
  final List<dynamic> topList;
  const _RankingCard({required this.topList});

  static const _medals  = ['🥇','🥈','🥉','4️⃣','5️⃣'];
  static const _colors  = [
    Color(0xFFFFD700), Color(0xFFC0C0C0), Color(0xFFCD7F32),
    Color(0xFF78909C), Color(0xFF90A4AE),
  ];
  static const _bgColors = [
    Color(0xFFFFFDE7), Color(0xFFF5F5F5), Color(0xFFFFF3E0),
    Color(0xFFF5F5F5), Color(0xFFF5F5F5),
  ];

  String _month() {
    final n = DateTime.now();
    const m = ['','Jan','Feb','Mar','Apr','Mei','Jun',
      'Jul','Agu','Sep','Okt','Nov','Des'];
    return '${m[n.month]} ${n.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF0B1733), Color(0xFF1565C0)],
              begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(
              color: const Color(0xFF1565C0).withValues(alpha: 0.3),
              blurRadius: 24, offset: const Offset(0, 8))]),
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        // Header
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('🏆', style: TextStyle(fontSize: 26)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Top 5 Poin Karyawan',
                style: TextStyle(color: Colors.white, fontSize: 16,
                    fontWeight: FontWeight.w800)),
            Text('UMGAP • ${_month()}',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 11)),
          ]),
        ]),
        const SizedBox(height: 16),

        if (topList.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text('Belum ada data poin',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.5))))
        else
          ...topList.asMap().entries.map((e) {
            final i    = e.key;
            final item = Map<String, dynamic>.from(e.value);
            final name = '${item['name'] ?? '?'}';
            final pts  = (item['points_admin'] as num?)?.toInt() ?? 0;
            final top  = i == 0;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: EdgeInsets.symmetric(
                  horizontal: 14, vertical: top ? 14 : 10),
              decoration: BoxDecoration(
                  color: _bgColors[i],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: _colors[i].withValues(alpha: 0.4), width: top ? 2 : 1),
                  boxShadow: top ? [BoxShadow(
                      color: _colors[i].withValues(alpha: 0.25),
                      blurRadius: 12, offset: const Offset(0,4))] : []),
              child: Row(children: [
                SizedBox(width: 36,
                    child: Text(_medals[i],
                        style: TextStyle(fontSize: top ? 24 : 20),
                        textAlign: TextAlign.center)),
                const SizedBox(width: 8),
                Container(
                    width: top ? 40 : 34, height: top ? 40 : 34,
                    decoration: BoxDecoration(
                        color: _colors[i].withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: _colors[i].withValues(alpha: 0.5),
                            width: 1.5)),
                    child: Center(child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: TextStyle(color: _colors[i],
                            fontWeight: FontWeight.w800,
                            fontSize: top ? 16 : 13)))),
                const SizedBox(width: 10),
                Expanded(child: Text(name, style: TextStyle(
                    fontSize: top ? 15 : 13, fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A1A2E)))),
                Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: _colors[i].withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.star_rounded, color: _colors[i],
                          size: top ? 16 : 13),
                      const SizedBox(width: 3),
                      Text('$pts', style: TextStyle(color: _colors[i],
                          fontWeight: FontWeight.w800,
                          fontSize: top ? 16 : 13)),
                    ])),
              ]),
            );
          }),

        const SizedBox(height: 8),
        Text('UMGAP • Manajemen Karyawan Modern',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.3),
                fontSize: 10)),
      ]),
    );
  }
}


// ════════════════════════════════════════════
//  SUB-WIDGETS
// ════════════════════════════════════════════
class _EmpCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final int rank;
  final VoidCallback? onAdd; // null = hanya tampilan ranking
  const _EmpCard({required this.item, required this.rank, this.onAdd});

  // Emas, perak, perunggu
  static const _medals = [UColors.gold, UColors.silver, UColors.bronze];

  @override
  Widget build(BuildContext context) {
    final name = '${item['name'] ?? '?'}';
    final pts  = (item['points_admin'] as num?)?.toInt() ?? 0;
    final top  = rank >= 1 && rank <= 3;

    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UListItem(
        leading: top
            ? UIconTile(Icons.emoji_events_rounded, color: _medals[rank - 1])
            : Container(
                width: 44, height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: UColors.surfaceMid,
                  borderRadius: BorderRadius.circular(URadius.md),
                ),
                child: Text('$rank',
                    style: UText.h5.copyWith(color: UColors.textSoft)),
              ),
        title: name,
        subtitle: onAdd == null ? null : '$pts poin',
        trailing: onAdd == null
            ? UBadge('$pts', icon: Icons.star_rounded, color: UColors.amber)
            : UTonalButton(label: 'Poin', icon: Icons.add_rounded, onTap: onAdd),
      ),
    );
  }
}
