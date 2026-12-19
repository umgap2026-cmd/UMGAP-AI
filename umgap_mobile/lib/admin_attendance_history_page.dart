import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api_service.dart';
import 'attendance_widgets.dart';
import 'cache_service.dart';
import 'u_kit.dart';

class AdminAttendanceHistoryPage extends StatefulWidget {
  const AdminAttendanceHistoryPage({super.key});

  @override
  State<AdminAttendanceHistoryPage> createState() => _AdminAttendanceHistoryPageState();
}

class _AdminAttendanceHistoryPageState extends State<AdminAttendanceHistoryPage> {
  bool loading = true;
  bool _failed = false; // gagal memuat, beda dari "memang kosong"
  List<dynamic> attendanceList = [];
  final searchController = TextEditingController();
  String selectedArrival = "SEMUA";

  final _arrivalTypes = [
    {"value": "SEMUA",  "label": "Semua",  "color": UColors.primary},
    {"value": "ONTIME", "label": "Tepat Waktu", "color": UColors.success},
    {"value": "LATE",   "label": "Terlambat", "color": UColors.warning},
    {"value": "SICK",   "label": "Sakit",  "color": UColors.pink},
    {"value": "LEAVE",  "label": "Izin",   "color": UColors.info},
    {"value": "ABSENT", "label": "Tidak Hadir", "color": UColors.danger},
  ];

  @override
  void initState() {
    super.initState();
    loadAttendance();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadAttendance() async {
    final cached = await CacheService.getList(CacheService.kAttendanceAdmin);
    if (cached != null && mounted) {
      setState(() { attendanceList = cached; loading = false; });
    } else {
      setState(() => loading = true);
    }
    try {
      final result = await ApiService.getAdminAttendanceList();
      if (!mounted) return;
      await CacheService.set(CacheService.kAttendanceAdmin, result);
      setState(() { attendanceList = result; loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { loading = false; _failed = true; });
      if (attendanceList.isEmpty) _showSnack("Gagal memuat riwayat: $e", isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) =>
      uSnack(context, msg, isError: isError);

  // ── FIX UTAMA: API admin mengembalikan "employee_name", bukan "user_name" ──
  String readValue(Map item, List<String> keys) {
    for (final k in keys) {
      final v = item[k];
      if (v != null && v.toString().trim().isNotEmpty && v.toString() != 'null') {
        return v.toString();
      }
    }
    return "-";
  }

  Future<void> openMap(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      _showSnack("Tidak bisa membuka lokasi", isError: true);
    }
  }

  List<dynamic> get _filtered {
    return attendanceList.where((e) {
      final item = e as Map<String, dynamic>;
      // FIX: API admin pakai "employee_name", bukan "user_name"
      final name    = readValue(item, ["employee_name", "user_name"]).toLowerCase();
      final arrival = readValue(item, ["arrival_type"]).toUpperCase();
      final matchName    = name.contains(searchController.text.trim().toLowerCase());
      final matchArrival = selectedArrival == "SEMUA" || arrival == selectedArrival;
      return matchName && matchArrival;
    }).toList();
  }

  Future<void> _pickName() async {
    final names = attendanceList
        .map((e) => readValue(e as Map, ["employee_name", "user_name"]))
        .where((n) => n != '-').toList();
    final picked = await uShowNamePicker(context,
        title: 'Pilih Karyawan', names: names, allLabel: 'Semua Karyawan');
    if (picked != null) setState(() => searchController.text = picked);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return UAppScaffold(
      title: 'Riwayat Absensi',
      subtitle: loading || _failed ? null : '${filtered.length} data ditemukan',
      onRefresh: loadAttendance,
      actions: [
        UHeaderIconBtn(
          icon: Icons.refresh_rounded, tooltip: 'Muat ulang', onTap: loadAttendance),
      ],
      headerChild: USearchField(
        controller: searchController,
        hint: 'Cari nama karyawan…',
        onChanged: (_) => setState(() {}),
        suffix: Row(mainAxisSize: MainAxisSize.min, children: [
          if (searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded, color: UColors.textSoft, size: 18),
              tooltip: 'Hapus pencarian',
              onPressed: () { searchController.clear(); setState(() {}); },
            ),
          IconButton(
            icon: const Icon(Icons.list_alt_rounded, color: UColors.primary, size: 20),
            tooltip: 'Pilih dari daftar karyawan',
            onPressed: _pickName,
          ),
        ]),
      ),
      body: loading
          ? const USkeletonList()
          : CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              slivers: [
                SliverToBoxAdapter(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(USpace.base),
                    child: Row(children: [
                      for (final t in _arrivalTypes) ...[
                        if (t != _arrivalTypes.first) const SizedBox(width: USpace.sm),
                        UChoiceChip(
                          label: t["label"] as String,
                          color: t["color"] as Color,
                          selected: selectedArrival == t["value"],
                          onTap: () => setState(() => selectedArrival = t["value"] as String),
                        ),
                      ],
                    ]),
                  ),
                ),
                if (_failed && attendanceList.isEmpty)
                  SliverToBoxAdapter(child: UErrorState(onRetry: loadAttendance))
                else if (filtered.isEmpty)
                  const SliverToBoxAdapter(
                    child: UEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'Tidak ada data yang cocok',
                      subtitle: 'Coba ubah nama atau filter tipe kehadiran.',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                        USpace.base, 0, USpace.base, USpace.x2l),
                    sliver: SliverList.builder(
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final item = filtered[i] as Map<String, dynamic>;
                        return AttendanceLogCard(
                          // FIX: gunakan "employee_name" sebagai key utama
                          name:         readValue(item, ["employee_name", "user_name"]),
                          type:         readValue(item, ["arrival_type"]),
                          status:       readValue(item, ["status"]),
                          date:         readValue(item, ["work_date"]),
                          checkin:      readValue(item, ["checkin_at"]),
                          checkout:     readValue(item, ["checkout_at"]),
                          checkoutAuto: item["checkout_auto"] == true,
                          note:         readValue(item, ["note"]),
                          photoUrl:     readValue(item, ["photo_url"]),
                          mapUrl:       readValue(item, ["map_url"]),
                          onMap:        openMap,
                        );
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}
