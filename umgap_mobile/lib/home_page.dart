import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:google_fonts/google_fonts.dart';

import './api_service.dart';
import 'attendance_page.dart';
import 'admin_attendance_page.dart';
import 'admin_attendance_approval_page.dart';
import 'notifications_page.dart';
import 'products_page.dart';
import 'sales_page.dart';
import 'sales_monitor_page.dart';
import 'users_page.dart';
import 'payroll_page.dart';
import 'stats_page.dart';
import 'points_page.dart';
import 'invoice_page.dart';
import 'login_page.dart';
import 'admin_buy_prices_page.dart';
import 'admin_hpp_ai_page.dart';
import 'caption_ai_page.dart';
import 'content_calendar_page.dart';
import 'u_kit.dart';
import 'notification_service.dart';
import 'profile_page.dart';
import 'payslip_page.dart';
import 'finance_kasir_page.dart';

class HomePage extends StatefulWidget {
  final String role;
  final String name;

  const HomePage({
    super.key,
    required this.role,
    required this.name,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  Map<String, dynamic> _dashData = {};
  Map<String, dynamic> _ownerStats = {};

  int _notifCount = 0;
  bool _dashLoading = true;
  bool _ownerLoading = false;
  bool _aiLoading = false;

  String? _avatarBase64;
  Map<String, dynamic>? _todayAttendance;

  late Timer _clock;
  DateTime _now = DateTime.now();
  late AnimationController _entryCtrl;
  late StreamSubscription<RemoteMessage> _msgSub;

  bool get isAdmin => widget.role == 'admin';
  bool get isOwner => widget.role == 'owner';
  bool get isAdminOrOwner => isAdmin || isOwner;

  List<Map<String, dynamic>> get _shortcutMenus => isAdmin
      ? [
    {
      'title': 'Kasir & Keuangan',
      'icon': Icons.storefront_rounded,
      'color': UColors.green
    },
    {
      'title': 'Absensi',
      'icon': Icons.fingerprint_rounded,
      'color': UColors.primary
    },
    {
      'title': 'Payroll',
      'icon': Icons.payments_rounded,
      'color': UColors.aqua
    },
    {
      'title': 'Statistik',
      'icon': Icons.insights_rounded,
      'color': UColors.violet
    },
    {
      'title': 'Nota',
      'icon': Icons.receipt_long_rounded,
      'color': UColors.orange
    },
    {
      'title': 'Lainnya',
      'icon': Icons.apps_rounded,
      'color': UColors.textSoft
    },
  ]
      : isOwner
      ? [
    {
      'title': 'Kasir',
      'icon': Icons.storefront_rounded,
      'color': UColors.green
    },
    {
      'title': 'Statistik',
      'icon': Icons.insights_rounded,
      'color': UColors.violet
    },
    {
      'title': 'Harga Beli',
      'icon': Icons.price_change_rounded,
      'color': UColors.aqua
    },
    {
      'title': 'AI Review',
      'icon': Icons.auto_awesome_rounded,
      'color': UColors.gold
    },
    {
      'title': 'Lainnya',
      'icon': Icons.apps_rounded,
      'color': UColors.textSoft
    },
  ]
      : [
    {
      'title': 'Absensi',
      'icon': Icons.fingerprint_rounded,
      'color': UColors.primary
    },
    {
      'title': 'Slip Gaji',
      'icon': Icons.payments_rounded,
      'color': UColors.green
    },
  ];

  List<Map<String, dynamic>> get _gridMenus => isAdmin
      ? [
    {
      'title': 'Kelola User',
      'icon': Icons.people_alt_rounded,
      'color': UColors.violet
    },
    {
      'title': 'Pengumuman',
      'icon': Icons.campaign_rounded,
      'color': UColors.green
    },
    {
      'title': 'Absensi',
      'icon': Icons.fingerprint_rounded,
      'color': UColors.primary
    },
    {
      'title': 'Persetujuan Absensi',
      'icon': Icons.fact_check_rounded,
      'color': UColors.gold
    },
    {
      'title': 'Kasir & Keuangan',
      'icon': Icons.storefront_rounded,
      'color': UColors.green
    },
    {
      'title': 'Payroll',
      'icon': Icons.payments_rounded,
      'color': UColors.aqua
    },
    {
      'title': 'Statistik',
      'icon': Icons.insights_rounded,
      'color': UColors.violet
    },
    {
      'title': 'Input Poin',
      'icon': Icons.star_rounded,
      'color': UColors.gold
    },
    {
      'title': 'Nota',
      'icon': Icons.receipt_long_rounded,
      'color': UColors.primary
    },
    {
      'title': 'Harga Beli',
      'icon': Icons.price_change_rounded,
      'color': UColors.orange
    },
    {
      'title': 'HPP AI',
      'icon': Icons.auto_graph_rounded,
      'color': UColors.violet
    },
    {
      'title': 'Caption AI',
      'icon': Icons.auto_awesome_rounded,
      'color': UColors.gold
    },
    {
      'title': 'Kalender Konten',
      'icon': Icons.event_note_rounded,
      'color': UColors.aqua
    },
  ]
      : isOwner
      ? [
    {
      'title': 'Kasir & Keuangan',
      'icon': Icons.storefront_rounded,
      'color': UColors.green
    },
    {
      'title': 'Statistik',
      'icon': Icons.insights_rounded,
      'color': UColors.violet
    },
    {
      'title': 'Nota',
      'icon': Icons.receipt_long_rounded,
      'color': UColors.orange
    },
    {
      'title': 'Harga Beli',
      'icon': Icons.price_change_rounded,
      'color': UColors.aqua
    },
    {
      'title': 'HPP AI',
      'icon': Icons.auto_graph_rounded,
      'color': UColors.violet
    },
    {
      'title': 'AI Review',
      'icon': Icons.auto_awesome_rounded,
      'color': UColors.gold
    },
    {
      'title': 'Profil',
      'icon': Icons.person_rounded,
      'color': UColors.navyMid
    },
  ]
      : [
    {
      'title': 'Absensi',
      'icon': Icons.fingerprint_rounded,
      'color': UColors.primary
    },
    {
      'title': 'Slip Gaji',
      'icon': Icons.payments_rounded,
      'color': UColors.green
    },
    {
      'title': 'Profil',
      'icon': Icons.person_rounded,
      'color': UColors.navyMid
    },
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();

    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });

    _loadDashboard();
    _loadOwnerStats();
    _loadAvatar();
    _loadTodayAttendance();

    _msgSub = NotificationService.onMessageStream.listen((_) {
      if (mounted) {
        _loadDashboard();
        _loadOwnerStats();
        _loadTodayAttendance();
      }
    });

    Future.microtask(() async {
      try {
        await NotificationService.init();
        await NotificationService.setupFCM();
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.cancel();
    _entryCtrl.dispose();
    _msgSub.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _loadDashboard();
      _loadOwnerStats();
      _loadAvatar();
      _loadTodayAttendance();
    }
  }

  Future<void> _loadAvatar() async {
    try {
      final p = await ApiService.getMyProfile();
      final a = p['avatar'] as String?;
      if (mounted && a != null && a.isNotEmpty) {
        setState(() => _avatarBase64 = a);
      }
    } catch (_) {}
  }

  Future<void> _loadTodayAttendance() async {
    if (isAdmin || isOwner) return;

    try {
      final history = await ApiService.getAttendanceHistory();
      if (!mounted) return;

      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      Map<String, dynamic>? found;

      for (final item in history) {
        final m = item as Map<String, dynamic>;
        if ((m['work_date'] ?? '').toString().startsWith(todayStr)) {
          found = m;
          break;
        }
      }

      setState(() => _todayAttendance = found);
    } catch (_) {}
  }

  Future<void> _loadDashboard() async {
    try {
      final futures = await Future.wait([
        ApiService.getDashboard().catchError((_) => <String, dynamic>{}),
        ApiService.getNotifications().catchError((_) => <dynamic>[]),
      ]);

      if (!mounted) return;

      final r = futures[0] as Map<String, dynamic>;
      final nl = futures[1] as List<dynamic>;
      final unread = nl.where((i) => (i as Map)['is_read'] == false).length;

      setState(() {
        _dashData = r;
        _notifCount = unread;
        _dashLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _dashLoading = false);
    }
  }

  Future<void> _loadOwnerStats() async {
    if (!isOwner) return;

    setState(() => _ownerLoading = true);

    try {
      final data = await ApiService.getOwnerInsight();

      if (!mounted) return;

      setState(() {
        _ownerStats = data;
        _ownerLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _ownerLoading = false);
    }
  }

  Future<void> _openAiReview() async {
    if (!isOwner) return;

    setState(() => _aiLoading = true);

    try {
      final result = await ApiService.getOwnerAiReview({
        'salary': _num(_ownerStats['salary_total']),
        'stock': _num(_ownerStats['stock_value']),
        'revenue': _num(_ownerStats['revenue']),
        'profit': _num(_ownerStats['profit']),
        'debt': _num(_ownerStats['debt_total']),
        'receivable': _num(_ownerStats['receivable_total']),
        'quality_score': _num(_ownerStats['quality_score']),
        'health_score': _num(_ownerStats['health_score']),
      });

      if (!mounted) return;

      final analysis = (result['analysis'] ?? result['review'] ?? '').toString();

      uShowSheet(
        context,
        (_) => _AiReviewSheet(
          analysis: analysis.isEmpty
              ? 'AI belum memberikan hasil analisa.'
              : analysis,
        ),
      );
    } catch (e) {
      if (mounted) {
        uSnack(context, 'Gagal memuat AI Review: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  void _go(String title) {
    if (title == 'AI Review') {
      _openAiReview();
      return;
    }

    final routes = <String, Widget>{
      'Pengumuman': const NotificationsPage(),
      'Absensi': isAdmin || isOwner
          ? const AdminAttendancePage()
          : const AttendancePage(),
      'Persetujuan Absensi': const AdminAttendanceApprovalPage(),
      'Kelola User': const UsersPage(),
      'Produk Global': const ProductsPage(),
      'Penjualan': const SalesPage(),
      'Monitor Sales': const SalesMonitorPage(),
      'Payroll': const PayrollPage(),
      'Statistik': const StatsPage(),
      'Input Poin': const PointsPage(),
      'Nota': const InvoicePage(),
      'Harga Beli': const AdminBuyPricesPage(),
      'HPP AI': const AdminHppAiPage(),
      'Caption AI': const CaptionAiPage(),
      'Kalender Konten': const ContentCalendarPage(),
      'Profil': const ProfilePage(),
      'Slip Gaji': const PayslipPage(),
      'Kasir & Keuangan': FinanceKasirPage(role: widget.role),
      'Kasir': FinanceKasirPage(role: widget.role),
    };

    if (title == 'Lainnya') {
      _showAllMenus();
      return;
    }

    final page = routes[title];

    if (page == null) {
      uSnack(context, '$title belum tersedia');
      return;
    }

    if (title == 'Pengumuman') {
      Navigator.push(context, uRoute(page)).then((_) => _loadDashboard());
    } else if (title == 'Profil') {
      Navigator.push(context, uRoute(page)).then((_) => _loadAvatar());
    } else if (title == 'Absensi' && !isAdmin && !isOwner) {
      Navigator.push(context, uRoute(page)).then((_) => _loadTodayAttendance());
    } else {
      Navigator.push(context, uRoute(page)).then((_) {
        _loadDashboard();
        _loadOwnerStats();
      });
    }
  }

  void _openNotif() {
    Navigator.push(context, uRoute(const NotificationsPage()))
        .then((_) => _loadDashboard());
  }

  void _logout() => showDialog(
    context: context,
    builder: (ctx) => UDialog(
      icon: Icons.logout_rounded,
      iconColor: UColors.danger,
      title: 'Keluar',
      message: 'Yakin ingin keluar dari UMGAP?',
      actions: [
        USecondaryButton(
          label: 'Batal',
          height: 46,
          color: UColors.textMid,
          onPressed: () => Navigator.pop(ctx),
        ),
        UPrimaryButton(
          label: 'Keluar',
          height: 46,
          color: UColors.danger,
          onPressed: () async {
            Navigator.pop(ctx);
            await ApiService.logout();
            if (!mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              uRoute(const LoginPage()),
                  (_) => false,
            );
          },
        ),
      ],
    ),
  );

  void _showAllMenus() => uShowSheet(
    context,
    (_) => _AllMenusSheet(
      menus: _gridMenus,
      onTap: (t) {
        Navigator.pop(context);
        _go(t);
      },
    ),
  );

  double _num(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }

  String _rp(dynamic v) {
    final n = _num(v).round();
    if (n <= 0) return 'Rp 0';
    return 'Rp ${n.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
    )}';
  }

  String _compactRp(dynamic v) {
    final n = _num(v);
    if (n >= 1000000000) {
      return 'Rp ${(n / 1000000000).toStringAsFixed(1)} M';
    }
    if (n >= 1000000) {
      return 'Rp ${(n / 1000000).toStringAsFixed(1)} Jt';
    }
    if (n >= 1000) {
      return 'Rp ${(n / 1000).toStringAsFixed(0)} Rb';
    }
    return _rp(n);
  }

  String get _greeting {
    final h = _now.hour;
    if (h < 11) return 'Selamat Pagi';
    if (h < 15) return 'Selamat Siang';
    if (h < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  String get _timeStr =>
      '${_pad(_now.hour)}:${_pad(_now.minute)}:${_pad(_now.second)}';

  String get _dateStr {
    const d = [
      '',
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu'
    ];
    const m = [
      '',
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember'
    ];
    return '${d[_now.weekday]}, ${_now.day} ${m[_now.month]} ${_now.year}';
  }

  @override
  Widget build(BuildContext context) {
    final summary = Map<String, dynamic>.from(_dashData['summary'] ?? {});
    final poin = _dashData['points_admin'] ?? 0;
    final alreadyAbsen = _todayAttendance != null;

    final absenTime = () {
      if (_todayAttendance == null) return '';
      final raw = (_todayAttendance!['checkin_at'] ??
          _todayAttendance!['created_at'] ??
          '') as String;
      try {
        final dt = DateTime.parse(raw).toLocal();
        return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (_) {
        return raw.length >= 5 ? raw.substring(0, 5) : raw;
      }
    }();

    return Scaffold(
      backgroundColor: UColors.surface,
      body: RefreshIndicator(
        color: UColors.primary,
        onRefresh: () async {
          await _loadDashboard();
          await _loadOwnerStats();
          await _loadAvatar();
          await _loadTodayAttendance();
        },
        child: ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: EdgeInsets.zero,
          children: [
            _entrance(
              0.0,
              _buildHeader(
                summary: summary,
                poin: poin,
                alreadyAbsen: alreadyAbsen,
                absenTime: absenTime,
              ),
            ),
            _entrance(
              0.15,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: USpace.base),
                    child: USectionHeader(title: 'Akses Cepat'),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    clipBehavior: Clip.none,
                    padding: const EdgeInsets.fromLTRB(
                      USpace.base, USpace.md, USpace.base, USpace.xl,
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < _shortcutMenus.length; i++) ...[
                          if (i > 0) const SizedBox(width: USpace.sm + 2),
                          UShortcutChip(
                            title: _shortcutMenus[i]['title'] as String,
                            icon: _shortcutMenus[i]['icon'] as IconData,
                            color: _shortcutMenus[i]['color'] as Color,
                            onTap: () => _go(_shortcutMenus[i]['title'] as String),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _entrance(
              0.3,
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  USpace.base, 0, USpace.base, USpace.x2l,
                ),
                child: Column(
                  children: [
                    USectionHeader(
                      title: 'Menu Utama',
                      actionLabel: isAdmin || isOwner ? 'Lihat Semua' : null,
                      onAction: _showAllMenus,
                    ),
                    const SizedBox(height: USpace.md),
                    UMenuGrid(
                      children: [
                        for (final m in isAdmin || isOwner
                            ? _gridMenus.take(8)
                            : _gridMenus)
                          UMenuTile(
                            title: m['title'] as String,
                            icon: m['icon'] as IconData,
                            color: m['color'] as Color,
                            onTap: () => _go(m['title'] as String),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Entrance animation (Area 5 RENCANA_UIUX_HOME.md) -- _entryCtrl
  //    sudah dibuat & di-forward() sejak initState tapi belum dipakai;
  //    dipakai di sini utk fade + slide-up bertahap per section, pakai
  //    Interval di rentang controller yg sama (bukan controller baru). ──
  Widget _entrance(double start, Widget child) {
    final curved = CurvedAnimation(
      parent: _entryCtrl,
      curve: Interval(start, (start + 0.5).clamp(0.0, 1.0), curve: Curves.easeOut),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }

  Widget _buildHeader({
    required Map<String, dynamic> summary,
    required dynamic poin,
    required bool alreadyAbsen,
    required String absenTime,
  }) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: uLightStatusBar,
      child: Stack(
        children: [
          // Gradient navy menutup SELURUH area hero, pudarnya baru mulai di
          // bawah kartu, supaya teks putih di dalam kaca tidak pernah jatuh
          // di atas latar terang.
          const Positioned.fill(
            bottom: 2,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: UGradients.dashboard),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 72,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: UGradients.dashboardFade),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
            padding: const EdgeInsets.fromLTRB(
              USpace.base,
              USpace.base,
              USpace.base,
              68,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    UPressable(
                      onTap: () {
                        Navigator.push(context, uRoute(const ProfilePage()))
                            .then((_) => _loadAvatar());
                      },
                      child: UAvatar(name: widget.name, base64: _avatarBase64, size: 46),
                    ),
                    const SizedBox(width: USpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_greeting, style: UText.heroLabel),
                          const SizedBox(height: 2),
                          Text(
                            widget.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: UText.pageTitle.copyWith(fontSize: 17),
                          ),
                        ],
                      ),
                    ),
                    UHeaderIconBtn(
                      icon: Icons.notifications_rounded,
                      tooltip: 'Pengumuman',
                      badge: _notifCount > 0 ? '$_notifCount' : null,
                      onTap: _openNotif,
                    ),
                    const SizedBox(width: USpace.sm),
                    UHeaderIconBtn(
                      icon: Icons.logout_rounded,
                      tooltip: 'Keluar',
                      onTap: _logout,
                    ),
                  ],
                ),
                const SizedBox(height: USpace.base),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      UGlassPill(
                        icon: Icons.calendar_today_rounded,
                        label: _dateStr,
                      ),
                      const SizedBox(width: USpace.sm),
                      UGlassPill(
                        icon: isAdmin
                            ? Icons.admin_panel_settings_rounded
                            : isOwner
                            ? Icons.business_center_rounded
                            : Icons.badge_rounded,
                        label: isAdmin
                            ? 'Administrator'
                            : isOwner
                            ? 'Pemilik'
                            : 'Karyawan',
                        accentColor: isAdmin
                            ? UColors.cyan
                            : isOwner
                            ? UColors.onGlassAmber
                            : UColors.onGlassGreen,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: USpace.lg),
                isOwner
                    ? _OwnerBusinessCard(
                        stats: _ownerStats,
                        loading: _ownerLoading,
                        aiLoading: _aiLoading,
                        dateLabel: _dateStr,
                        formatRp: _compactRp,
                        onRefresh: _loadOwnerStats,
                        onAiReview: _openAiReview,
                      )
                    : isAdmin
                        ? _AdminOverviewCard(
                            summary: summary,
                            timeStr: _timeStr,
                            loading: _dashLoading,
                            onStatTap: _go,
                          )
                        : _UserOverviewCard(
                            poin: poin,
                            timeStr: _timeStr,
                            alreadyAbsen: alreadyAbsen,
                            absenTime: absenTime,
                            loading: _dashLoading,
                            onAbsen: () => Navigator.push(
                              context,
                              uRoute(const AttendancePage()),
                            ),
                          ),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }
}

// Jam berjalan di hero -- sama untuk admin & karyawan.
class _HeroClock extends StatelessWidget {
  final String label;
  final String time;

  const _HeroClock({required this.label, required this.time});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: UText.heroLabel),
      const SizedBox(height: USpace.xs),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          time,
          style: GoogleFonts.chakraPetch(
            textStyle: UText.heroValue,
            fontSize: 36,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
      ),
    ],
  );
}

class _OwnerBusinessCard extends StatelessWidget {
  final Map<String, dynamic> stats;
  final bool loading;
  final bool aiLoading;
  final String dateLabel;
  final String Function(dynamic) formatRp;
  final VoidCallback onRefresh;
  final VoidCallback onAiReview;

  const _OwnerBusinessCard({
    required this.stats,
    required this.loading,
    required this.aiLoading,
    required this.dateLabel,
    required this.formatRp,
    required this.onRefresh,
    required this.onAiReview,
  });

  double _num(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }

  String _score(dynamic v) {
    final n = _num(v).round();
    if (n <= 0) return '-';
    return '$n/100';
  }

  @override
  Widget build(BuildContext context) {
    final revenue = stats['revenue'] ?? stats['total_revenue'] ?? 0;
    final profit = stats['profit'] ?? stats['profit_estimation'] ?? 0;
    final salary = stats['salary_total'] ?? stats['total_salary'] ?? 0;
    final stock = stats['stock_value'] ?? stats['total_stock'] ?? 0;
    final debt = stats['debt_total'] ?? stats['total_debt'] ?? 0;
    final receivable =
        stats['receivable_total'] ?? stats['total_receivable'] ?? 0;
    final health = stats['health_score'] ?? stats['company_score'] ?? 0;
    final quality = stats['quality_score'] ?? stats['attendance_quality'] ?? 0;

    Widget stat(IconData icon, dynamic value, String label, Color color) =>
        Expanded(
          child: UStatTile.glass(
            icon: icon,
            value: formatRp(value),
            label: label,
            color: color,
            loading: loading,
          ),
        );

    return UGlassHero(
      accent: UColors.roleOwner,
      onLight: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Owner Business Control', style: UText.heroLabel),
                    const SizedBox(height: USpace.xs),
                    Text(
                      'Kesehatan Perusahaan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: UText.h3.copyWith(color: Colors.white, fontSize: 19),
                    ),
                    const SizedBox(height: USpace.xs),
                    Text(dateLabel, style: UText.heroCaption),
                  ],
                ),
              ),
              const SizedBox(width: USpace.sm),
              SizedBox(
                width: 76,
                child: UGlassCard(
                  tint: UColors.gold,
                  padding: const EdgeInsets.symmetric(vertical: USpace.sm),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.health_and_safety_rounded,
                        color: UColors.onGlassAmber,
                        size: 20,
                      ),
                      const SizedBox(height: USpace.xs),
                      loading
                          ? const USkeleton(width: 40, onGlass: true)
                          : Text(_score(health), style: UText.heroTitle),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: USpace.lg),
          // Murni info (tanpa onTap): tidak ada satu halaman spesifik
          // per-metrik untuk owner.
          Row(children: [
            stat(Icons.trending_up_rounded, revenue, 'Omzet', UColors.onGlassGreen),
            stat(Icons.savings_rounded, profit, 'Profit', UColors.onGlassAmber),
            stat(Icons.payments_rounded, salary, 'Gaji', UColors.onGlassRed),
          ]),
          const SizedBox(height: USpace.base),
          Row(children: [
            stat(Icons.inventory_2_rounded, stock, 'Stok', UColors.onGlassBlue),
            stat(Icons.call_made_rounded, debt, 'Hutang', UColors.onGlassRed),
            stat(Icons.call_received_rounded, receivable, 'Piutang', UColors.onGlassGreen),
          ]),
          const SizedBox(height: USpace.base),
          UGlassCard(
            child: Row(
              children: [
                const UIconTile(
                  Icons.verified_rounded,
                  color: UColors.onGlassPurple,
                  size: 40,
                  onGlass: true,
                ),
                const SizedBox(width: USpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Kualitas Operasional', style: UText.heroTitle),
                      const SizedBox(height: 2),
                      Text(
                        'Skor absensi & kerja: ${_score(quality)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: UText.heroLabel,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: USpace.sm),
                UHeaderIconBtn(
                  icon: Icons.refresh_rounded,
                  tooltip: 'Muat ulang',
                  loading: loading,
                  onTap: onRefresh,
                ),
              ],
            ),
          ),
          const SizedBox(height: USpace.base),
          UPressable(
            onTap: aiLoading || loading ? null : onAiReview,
            scale: 0.98,
            child: Container(
              width: double.infinity,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [UColors.amber, UColors.warning],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(URadius.md),
                boxShadow: UShadow.lg(UColors.amber),
              ),
              child: aiLoading
                  ? const _AiLoadingButton()
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        SizedBox(width: USpace.sm),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Review Perusahaan dengan AI',
                              maxLines: 1,
                              style: UText.heroTitle,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiReviewSheet extends StatelessWidget {
  final String analysis;

  const _AiReviewSheet({required this.analysis});

  @override
  Widget build(BuildContext context) => USheet(
    title: 'AI Review Perusahaan',
    subtitle: 'Analisa otomatis berdasarkan data owner',
    icon: Icons.auto_awesome_rounded,
    iconColor: UColors.amber,
    heightFactor: 0.78,
    trailing: UIconAction(
      Icons.close_rounded,
      color: UColors.textMid,
      tooltip: 'Tutup',
      onTap: () => Navigator.pop(context),
    ),
    child: UCard(
      padding: const EdgeInsets.all(USpace.lg),
      child: SelectableText(
        analysis,
        style: UText.body.copyWith(color: UColors.textDark),
      ),
    ),
  );
}

class _AiLoadingButton extends StatefulWidget {
  const _AiLoadingButton();

  @override
  State<_AiLoadingButton> createState() => _AiLoadingButtonState();
}

class _AiLoadingButtonState extends State<_AiLoadingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Timer _timer;

  int _seconds = 0;

  String get _label {
    if (_seconds < 3) return 'Mengumpulkan data...';
    if (_seconds < 6) return 'Menganalisa keuangan...';
    if (_seconds < 9) return 'Menyusun insight AI...';
    return 'Hampir selesai...';
  }

  int get _progress {
    if (_seconds >= 12) return 95;
    return ((_seconds / 12) * 95).round();
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _seconds++);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        RotationTransition(
          turns: _controller,
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            '$_label $_progress%',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: UText.heroTitle,
          ),
        ),
      ],
    );
  }
}

class _AdminOverviewCard extends StatelessWidget {
  final Map<String, dynamic> summary;
  final String timeStr;
  final bool loading;
  // Navigasi tombol bulat (Area interaktif) -- selalu diisi _go() dari
  // HomePage, rute yg dipanggil (Kelola User/Absensi/dst) sudah ada di
  // routes map _go(), tidak ada rute baru yg ditambah di sini.
  final void Function(String title) onStatTap;

  const _AdminOverviewCard({
    required this.summary,
    required this.timeStr,
    required this.loading,
    required this.onStatTap,
  });

  @override
  Widget build(BuildContext context) {
    // Tiap tombol membuka halaman terkait yg sudah ada di routing _go().
    Widget stat(IconData icon, String key, String label, Color color, String route) =>
        Expanded(
          child: UStatTile.glass(
            icon: icon,
            value: '${summary[key] ?? 0}',
            label: label,
            color: color,
            loading: loading,
            onTap: () => onStatTap(route),
          ),
        );

    return UGlassHero(
      accent: UColors.roleAdmin,
      onLight: false,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _HeroClock(label: "Today's Overview", time: timeStr)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: USpace.md, vertical: 6),
                decoration: BoxDecoration(
                  color: UColors.onGlassGreen.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(URadius.full),
                  border: Border.all(
                    color: UColors.onGlassGreen.withValues(alpha: 0.34),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _LivePulseDot(),
                    const SizedBox(width: USpace.xs + 2),
                    Text(
                      'LIVE',
                      style: UText.label.copyWith(
                        color: UColors.onGlassGreen,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: USpace.lg),
          Row(
            children: [
              stat(Icons.people_alt_rounded, 'total_employees', 'Karyawan',
                  Colors.white, 'Kelola User'),
              stat(Icons.fingerprint_rounded, 'total_attendance_today', 'Hadir',
                  UColors.onGlassGreen, 'Absensi'),
              stat(Icons.pending_actions_rounded, 'total_pending', 'Pending',
                  UColors.onGlassAmber, 'Persetujuan Absensi'),
              stat(Icons.inventory_2_rounded, 'total_products', 'Produk',
                  UColors.onGlassPurple, 'Produk Global'),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Dot hijau LIVE yg berdenyut (pulse) -- StatefulWidget kecil
//    berdiri sendiri supaya _AdminOverviewCard tetap Stateless. ──
class _LivePulseDot extends StatefulWidget {
  const _LivePulseDot();
  @override
  State<_LivePulseDot> createState() => _LivePulseDotState();
}

class _LivePulseDotState extends State<_LivePulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, __) {
      final t = _c.value;
      return Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: UColors.onGlassGreen,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: UColors.onGlassGreen.withValues(alpha: 0.25 + t * 0.45),
              blurRadius: 4 + t * 8,
              spreadRadius: t * 2,
            ),
          ],
        ),
      );
    },
  );
}

class _UserOverviewCard extends StatefulWidget {
  final int poin;
  final String timeStr;
  final VoidCallback onAbsen;
  final bool alreadyAbsen;
  final String absenTime;
  final bool loading;

  const _UserOverviewCard({
    required this.poin,
    required this.timeStr,
    required this.onAbsen,
    required this.alreadyAbsen,
    required this.absenTime,
    required this.loading,
  });

  @override
  State<_UserOverviewCard> createState() => _UserOverviewCardState();
}

class _UserOverviewCardState extends State<_UserOverviewCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulse = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return UGlassHero(
      accent: UColors.roleEmployee,
      onLight: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _HeroClock(label: 'Jam Sekarang', time: widget.timeStr)),
              UStatTile.glass(
                icon: Icons.star_rounded,
                value: '${widget.poin}',
                label: 'Poin',
                color: UColors.onGlassAmber,
                loading: widget.loading,
              ),
            ],
          ),
          const UGlassDivider(),
          if (widget.alreadyAbsen) ...[
            UGlassCard(
              tint: UColors.onGlassGreen,
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: UColors.onGlassGreen,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: UColors.navy,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: USpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sudah Absen Hari Ini',
                          style: UText.heroTitle.copyWith(fontSize: 15),
                        ),
                        if (widget.absenTime.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Tercatat masuk pukul ${widget.absenTime}',
                            style: UText.heroLabel.copyWith(
                              color: UColors.onGlassGreen,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: USpace.sm + 2),
            UGlassCard(
              onTap: widget.onAbsen,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_rounded, color: Colors.white, size: 18),
                  SizedBox(width: USpace.sm),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Lihat Riwayat Absensi',
                        maxLines: 1,
                        style: UText.heroTitle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, child) =>
                  Transform.scale(scale: _pulse.value, child: child),
              child: UPressable(
                haptic: false,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  widget.onAbsen();
                },
                child: Container(
                  width: double.infinity,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        UColors.success,
                        Color.lerp(UColors.success, UColors.green, 0.55)!,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(URadius.lg),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                    boxShadow: [
                      BoxShadow(
                        color: UColors.green.withValues(alpha: 0.35),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.fingerprint_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                      SizedBox(width: USpace.sm + 2),
                      Text(
                        'Absen Sekarang',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: USpace.md),
            const Center(
              child: Text(
                'Belum absen hari ini — tap untuk mulai',
                style: UText.heroLabel,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AllMenusSheet extends StatelessWidget {
  final List<Map<String, dynamic>> menus;
  final void Function(String) onTap;

  const _AllMenusSheet({
    required this.menus,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => USheet(
    title: 'Semua Menu',
    heightFactor: 0.72,
    padding: const EdgeInsets.fromLTRB(USpace.base, USpace.xs, USpace.base, USpace.xl),
    child: UMenuGrid(
      children: [
        for (final m in menus)
          UMenuTile(
            title: m['title'] as String,
            icon: m['icon'] as IconData,
            color: m['color'] as Color,
            onTap: () => onTap(m['title'] as String),
          ),
      ],
    ),
  );
}
