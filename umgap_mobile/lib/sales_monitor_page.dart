import 'package:flutter/material.dart';
import 'api_service.dart';
import 'attendance_widgets.dart' show attendanceLabel, attendanceColor;
import 'u_kit.dart';

// ════════════════════════════════════════════
//  SALES MONITOR PAGE
// ════════════════════════════════════════════
class SalesMonitorPage extends StatefulWidget {
  const SalesMonitorPage({super.key});
  @override
  State<SalesMonitorPage> createState() => _SalesMonitorPageState();
}

class _SalesMonitorPageState extends State<SalesMonitorPage> with SingleTickerProviderStateMixin {
  bool loading = true;
  bool _failed = false; // gagal memuat, beda dari "memang kosong"
  Map<String, dynamic> data = {};
  late TabController _tab;
  String? _filterName;

  @override
  void initState() { super.initState(); _tab = TabController(length: 2, vsync: this); load(); }
  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  Future<void> load() async {
    try {
      final result = await ApiService.getSalesMonitor();
      if (!mounted) return;
      setState(() { data = result; loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { loading = false; _failed = true; });
      uSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allSummary = List<dynamic>.from(data['summary'] ?? []);
    final allRows    = List<dynamic>.from(data['rows'] ?? []);
    final summary = _filterName == null
        ? allSummary
        : allSummary.where((r) => '${r['employee_name']}' == _filterName).toList();
    final rows = _filterName == null
        ? allRows
        : allRows.where((r) => '${r['employee_name']}' == _filterName).toList();

    const pad = EdgeInsets.fromLTRB(
        USpace.base, USpace.base, USpace.base, USpace.x2l);
    const physics = AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics());

    return UAppScaffold(
      title: 'Monitor Sales',
      actions: [
        UHeaderIconBtn(
          icon: Icons.filter_alt_rounded,
          badge: _filterName != null ? '1' : null,
          tooltip: 'Filter Karyawan',
          onTap: () async {
            final names = allRows.map((r) => '${r['employee_name'] ?? ''}')
                .where((n) => n.isNotEmpty).toList();
            final picked = await uShowNamePicker(context,
                title: 'Filter Monitor Sales', names: names,
                allLabel: 'Semua Karyawan');
            if (picked != null) {
              setState(() => _filterName = picked.isEmpty ? null : picked);
            }
          },
        ),
      ],
      headerChild: UTabSwitch(
        controller: _tab,
        labels: const ['Ringkasan', 'Riwayat'],
        icons: const [Icons.insights_rounded, Icons.history_rounded],
      ),
      body: loading
          ? const USkeletonList()
          : Column(children: [
              if (_filterName != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      USpace.base, USpace.md, USpace.base, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: UTonalButton(
                      label: _filterName!,
                      icon: Icons.close_rounded,
                      onTap: () => setState(() => _filterName = null),
                    ),
                  ),
                ),
              Expanded(child: TabBarView(controller: _tab, children: [
                // Ringkasan
                RefreshIndicator(
                  color: UColors.primary,
                  onRefresh: load,
                  child: ListView(physics: physics, padding: pad, children: [
                    if (_failed && data.isEmpty)
                      UErrorState(onRetry: load)
                    else if (summary.isEmpty)
                      const UEmptyState(icon: Icons.insights_rounded,
                          title: 'Tidak ada data ringkasan'),
                    for (final e in summary) _summaryRow(Map<String, dynamic>.from(e)),
                  ]),
                ),
                // Riwayat
                RefreshIndicator(
                  color: UColors.primary,
                  onRefresh: load,
                  child: ListView(physics: physics, padding: pad, children: [
                    if (_failed && data.isEmpty)
                      UErrorState(onRetry: load)
                    else if (rows.isEmpty)
                      const UEmptyState(icon: Icons.receipt_long_rounded,
                          title: 'Tidak ada riwayat'),
                    for (final e in rows) _historyRow(Map<String, dynamic>.from(e)),
                  ]),
                ),
              ])),
            ]),
    );
  }

  Widget _summaryRow(Map<String, dynamic> item) => Padding(
    padding: const EdgeInsets.only(bottom: USpace.sm + 2),
    child: UListItem(
      leading: UAvatar(name: '${item['employee_name']}'),
      title: '${item['employee_name']}',
      amount: '${item['total_qty']} pcs',
      amountColor: UColors.primary,
      amountNote: 'terjual',
    ),
  );

  Widget _historyRow(Map<String, dynamic> item) {
    final note   = '${item['note'] ?? ''}';
    final status = '${item['status']}';
    return Padding(
      padding: const EdgeInsets.only(bottom: USpace.sm + 2),
      child: UListItem(
        leading: UAvatar(name: '${item['employee_name']}'),
        title: '${item['employee_name']}',
        subtitle: '${item['product_name']} × ${item['qty']}'
            '${note.isEmpty ? '' : '\n$note'}',
        trailing: UBadge(attendanceLabel(status), color: attendanceColor(status)),
      ),
    );
  }
}
