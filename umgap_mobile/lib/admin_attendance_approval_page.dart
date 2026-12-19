import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api_service.dart';
import 'attendance_widgets.dart';
import 'cache_service.dart';
import 'u_kit.dart';

class AdminAttendanceApprovalPage extends StatefulWidget {
  const AdminAttendanceApprovalPage({super.key});

  @override
  State<AdminAttendanceApprovalPage> createState() => _AdminAttendanceApprovalPageState();
}

class _AdminAttendanceApprovalPageState extends State<AdminAttendanceApprovalPage> {
  bool loading = true;
  bool _failed = false; // gagal memuat, beda dari "memang kosong"
  List<dynamic> attendanceList = [];

  @override
  void initState() {
    super.initState();
    loadAttendance();
  }

  Future<void> loadAttendance() async {
    final cached = await CacheService.getList(CacheService.kAttendancePending);
    if (cached != null && mounted) setState(() { attendanceList = cached; loading = false; });
    try {
      final result = await ApiService.getPendingAttendanceList();
      if (!mounted) return;
      await CacheService.set(CacheService.kAttendancePending, result);
      setState(() { attendanceList = result; loading = false; _failed = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { loading = false; _failed = true; });
      if (attendanceList.isEmpty) _showSnack("Gagal memuat absensi: $e", isError: true);
    }
  }

  String readValue(Map item, List<String> keys) {
    for (final k in keys) {
      final v = item[k];
      if (v != null && v.toString().trim().isNotEmpty) return v.toString();
    }
    return "-";
  }

  Future<void> approveItem(Map<String, dynamic> item) async {
    try {
      final result = await ApiService.approvePendingAttendance(item["id"], userId: item["user_id"]);
      if (!mounted) return;
      _showSnack(result["message"] ?? "Absensi berhasil disetujui");
      await loadAttendance();
    } catch (e) {
      if (!mounted) return;
      _showSnack("Gagal approve: $e", isError: true);
    }
  }

  Future<void> rejectItem(Map<String, dynamic> item) async {
    final reasonController = TextEditingController();

    final reason = await uShowSheet<String>(
      context,
      (ctx) => _RejectBottomSheet(controller: reasonController),
    );

    if (reason == null || !mounted) return;

    try {
      final result = await ApiService.rejectPendingAttendance(item["id"], reason: reason);
      if (!mounted) return;
      _showSnack(result["message"] ?? "Absensi berhasil ditolak");
      await loadAttendance();
    } catch (e) {
      if (!mounted) return;
      _showSnack("Gagal reject: $e", isError: true);
    }
  }

  Future<void> openMap(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      _showSnack("Tidak bisa membuka lokasi", isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) =>
      uSnack(context, msg, isError: isError);

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Persetujuan Absensi',
      subtitle: loading || _failed
          ? null
          : attendanceList.isEmpty
              ? 'Semua sudah diproses'
              : '${attendanceList.length} menunggu persetujuan',
      onRefresh: loadAttendance,
      actions: [
        UHeaderIconBtn(
          icon: Icons.refresh_rounded, tooltip: 'Muat ulang', onTap: loadAttendance),
      ],
      body: loading
          ? const USkeletonList()
          : attendanceList.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: USpace.x3l),
                    if (_failed)
                      UErrorState(onRetry: loadAttendance)
                    else
                      const UEmptyState(
                        icon: Icons.fact_check_rounded,
                        color: UColors.success,
                        title: 'Tidak ada absensi pending',
                        subtitle: 'Semua absensi sudah diproses',
                      ),
                  ],
                )
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.all(USpace.base),
                  itemCount: attendanceList.length,
                  itemBuilder: (_, i) {
                    final item = attendanceList[i] as Map<String, dynamic>;
                    return AttendanceLogCard(
                      name:     readValue(item, ["user_name", "name_input"]),
                      type:     readValue(item, ["arrival_type"]),
                      status:   "PENDING",
                      date:     readValue(item, ["work_date"]),
                      sentAt:   readValue(item, ["created_at"]),
                      note:     readValue(item, ["note"]),
                      photoUrl: readValue(item, ["photo_url"]),
                      mapUrl:   readValue(item, ["map_url"]),
                      onMap:    openMap,
                      actions: Row(children: [
                        Expanded(
                          child: USecondaryButton(
                            label: 'Tolak', icon: Icons.close_rounded, height: 46,
                            color: UColors.danger, onPressed: () => rejectItem(item),
                          ),
                        ),
                        const SizedBox(width: USpace.md),
                        Expanded(
                          child: UPrimaryButton(
                            label: 'Setujui', icon: Icons.check_rounded, height: 46,
                            color: UColors.success, onPressed: () => approveItem(item),
                          ),
                        ),
                      ]),
                    );
                  },
                ),
    );
  }
}

// ─── Reject Bottom Sheet ─────────────────────
class _RejectBottomSheet extends StatelessWidget {
  final TextEditingController controller;
  const _RejectBottomSheet({required this.controller});

  @override
  Widget build(BuildContext context) => USheet(
    title: 'Tolak Absensi',
    subtitle: 'Masukkan alasan penolakan untuk karyawan',
    icon: Icons.cancel_rounded,
    iconColor: UColors.danger,
    footer: Row(children: [
      Expanded(
        child: USecondaryButton(
          label: 'Batal', color: UColors.textMid,
          onPressed: () => Navigator.pop(context),
        ),
      ),
      const SizedBox(width: USpace.md),
      Expanded(
        child: UPrimaryButton(
          label: 'Tolak', color: UColors.danger,
          onPressed: () => Navigator.pop(context, controller.text),
        ),
      ),
    ]),
    child: UField(
      controller: controller,
      label: 'Alasan',
      maxLines: 4,
      hint: 'Contoh: Foto tidak jelas, lokasi tidak valid…',
    ),
  );
}
