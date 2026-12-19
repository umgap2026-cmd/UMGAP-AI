import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ════════════════════════════════════════════════════════════════════
//  UMGAP DESIGN SYSTEM — u_kit.dart
//  Single source of truth. Jangan definisikan warna/spacing di tempat lain.
// ════════════════════════════════════════════════════════════════════

// ─── COLOR TOKENS ───────────────────────────────────────────────────
class UColors {
  // Brand
  static const navy        = Color(0xFF0B1733);
  static const navyMid     = Color(0xFF14275C);
  static const primary     = Color(0xFF1565C0);
  static const primaryMid  = Color(0xFF1E88E5);
  static const primaryLight= Color(0xFF42A5F5);
  static const primaryDark = Color(0xFF0D47A1);
  static const cyan        = Color(0xFF29B6F6);
  static const accent      = Color(0xFF00B0FF); // ← tetap ada agar tidak breaking

  // Semantic
  static const success     = Color(0xFF2E7D32);
  static const successLight= Color(0xFFE8F5E9);
  static const warning     = Color(0xFFE65100);
  static const warningLight= Color(0xFFFFF3E0);
  static const danger      = Color(0xFFC62828);
  static const dangerLight = Color(0xFFFFEBEE);
  static const info        = Color(0xFF0277BD);
  static const infoLight   = Color(0xFFE3F2FD);
  static const purple      = Color(0xFF6A1B9A);
  static const purpleLight = Color(0xFFF3E5F5);
  static const amber       = Color(0xFFD97706);
  static const amberLight  = Color(0xFFFFF8E1);
  static const teal        = Color(0xFF00838F);
  static const tealLight   = Color(0xFFE0F7FA);
  static const pink        = Color(0xFFAD1457);

  // Aksen cerah -- ikon menu & aksen per role
  static const green       = Color(0xFF00C853);
  static const orange      = Color(0xFFFF6D00);
  static const violet      = Color(0xFF7C4DFF);
  static const aqua        = Color(0xFF00BCD4);
  static const gold        = Color(0xFFFFAB00);
  static const silver      = Color(0xFF8A9BB0);
  static const bronze      = Color(0xFFB87333);

  // Warna blob kaca per role: admin = cyan, owner = amber, karyawan = hijau
  static const roleAdmin    = cyan;
  static const roleOwner    = gold;
  static const roleEmployee = green;

  static Color role(String? role) {
    switch ((role ?? '').trim().toLowerCase()) {
      case 'admin': return roleAdmin;
      case 'owner': return roleOwner;
      default:      return roleEmployee;
    }
  }

  // Warna role untuk teks/badge di atas putih (versi terang terlalu pucat)
  static Color roleText(String? role) {
    switch ((role ?? '').trim().toLowerCase()) {
      case 'admin': return info;
      case 'owner': return amber;
      default:      return success;
    }
  }

  // Versi terang dari warna status, KHUSUS di atas kaca/navy. Warna semantic
  // biasa (success, danger, ...) terlalu gelap untuk terbaca di sana.
  static const onGlassGreen  = Color(0xFF6EE7B7);
  static const onGlassAmber  = Color(0xFFFCD34D);
  static const onGlassRed    = Color(0xFFFCA5A5);
  static const onGlassBlue   = Color(0xFF93C5FD);
  static const onGlassPurple = Color(0xFFC4B5FD);
  static const onGlassPink   = Color(0xFFF9A8D4);

  // Palet chart -- dipakai berurutan oleh semua grafik
  static const chart = <Color>[success, amber, info, purple, danger, teal];

  // Surface
  static const surface     = Color(0xFFF2F5FC);
  static const surfaceMid  = Color(0xFFE8EDF7);
  static const card        = Color(0xFFFFFFFF);
  static const inputBg     = Color(0xFFF0F4FF);
  static const inputBorder = Color(0xFFD3DDEF);

  // Text
  static const textDark    = Color(0xFF0D1B3E);
  static const textMid     = Color(0xFF4A5568);
  // textSoft & textLight digelapkan dari #8FA3BF / #B0C4DE: di atas kartu
  // putih kontras lamanya cuma 2.6:1 & 1.8:1, caption 10-12px susah dibaca.
  static const textSoft    = Color(0xFF64789A);
  static const textLight   = Color(0xFF8496B2);

  // Utility
  static const divider     = Color(0xFFEDF2FB);
  static const overlay     = Color(0x0F1565C0); // 6% primary
  static const disabled    = Color(0xFFCFD8DC);
}

// ─── SPACING TOKENS (8px grid) ──────────────────────────────────────
class USpace {
  static const double xs  = 4;
  static const double sm  = 8;
  static const double md  = 12;
  static const double base= 16;
  static const double lg  = 20;
  static const double xl  = 24;
  static const double x2l = 32;
  static const double x3l = 48;
}

// ─── RADIUS TOKENS ──────────────────────────────────────────────────
class URadius {
  static const double xs  = 6;
  static const double sm  = 10;
  static const double md  = 14;
  static const double lg  = 18;
  static const double xl  = 22;
  static const double x2l = 28;
  static const double full= 999;
}

// ─── SHADOW TOKENS ──────────────────────────────────────────────────
class UShadow {
  static List<BoxShadow> sm(Color color) => [
    BoxShadow(color: color.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2)),
  ];
  static List<BoxShadow> md(Color color) => [
    BoxShadow(color: color.withValues(alpha: 0.09), blurRadius: 16, offset: const Offset(0, 4)),
    BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 1)),
  ];
  static List<BoxShadow> lg(Color color) => [
    BoxShadow(color: color.withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, 8)),
    BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
  ];
  static List<BoxShadow> card = [
    BoxShadow(color: const Color(0xFF0F2A52).withValues(alpha: 0.06),
        blurRadius: 20, offset: const Offset(0, 6)),
  ];
  // Kartu hero kaca -- dua lapis supaya terasa melayang
  static List<BoxShadow> glass = [
    BoxShadow(color: UColors.navy.withValues(alpha: 0.24),
        blurRadius: 28, offset: const Offset(0, 12)),
    BoxShadow(color: Colors.black.withValues(alpha: 0.06),
        blurRadius: 10, offset: const Offset(0, 3)),
  ];
}

// ─── GRADIENT TOKENS ────────────────────────────────────────────────
class UGradients {
  static const header = LinearGradient(
    colors: [UColors.navy, UColors.navyMid, UColors.primary],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  // Dashboard: navy -> biru, lalu memudar ke latar halaman di bawah hero
  static const dashboard = LinearGradient(
    colors: [Color(0xFF0B2246), Color(0xFF153E75)],
    begin: Alignment.topCenter, end: Alignment.bottomCenter,
  );
  static const dashboardFade = LinearGradient(
    colors: [Color(0x00153E75), UColors.surface],
    begin: Alignment.topCenter, end: Alignment.bottomCenter,
  );
  static const primary = LinearGradient(
    colors: [UColors.primaryDark, UColors.primaryMid],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  // Garis pemisah yang memudar di kedua ujung, untuk di atas kaca
  static final divider = LinearGradient(colors: [
    Colors.white.withValues(alpha: 0),
    Colors.white.withValues(alpha: 0.16),
    Colors.white.withValues(alpha: 0),
  ]);
}

// ─── TYPOGRAPHY ──────────────────────────────────────────────────────
class UText {
  static const h1 = TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: UColors.textDark, letterSpacing: -0.5, height: 1.2);
  static const h2 = TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: UColors.textDark, letterSpacing: -0.3);
  static const h3 = TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: UColors.textDark);
  static const h4 = TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: UColors.textDark);
  static const h5 = TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: UColors.textDark);

  static const body  = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: UColors.textMid, height: 1.6);
  static const bodyS = TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: UColors.textMid, height: 1.5);
  static const caption = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: UColors.textSoft);
  static const label  = TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: UColors.textSoft, letterSpacing: 0.5);

  // Judul halaman di header navy
  static const pageTitle = TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.1);
  static const pageSub   = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white60);

  // Nominal & angka: lebar digit seragam supaya kolom Rp lurus
  static const amount = TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: UColors.textDark,
      fontFeatures: [FontFeature.tabularFigures()]);

  // Teks di atas kaca / navy
  static const heroValue = TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white,
      letterSpacing: -0.8, height: 1.15, fontFeatures: [FontFeature.tabularFigures()]);
  static const heroTitle = TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white);
  static const heroLabel = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xB8FFFFFF), letterSpacing: 0.2);
  static const heroCaption = TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0x99FFFFFF));
}

// Ikon status bar terang -- semua header kita navy.
const uLightStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);

// ════════════════════════════════════════════════════════════════════
//  LOGO
// ════════════════════════════════════════════════════════════════════
class UmgapLogo extends StatelessWidget {
  final double size;
  const UmgapLogo({super.key, this.size = 80});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/logo/UMGAP (2).png',
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => _LogoFallback(size: size),
    );
  }
}

class _LogoFallback extends StatelessWidget {
  final double size;
  const _LogoFallback({required this.size});
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      gradient: UGradients.primary,
    ),
    child: Center(child: Text('UM',
        style: TextStyle(color: Colors.white, fontSize: size * 0.32,
            fontWeight: FontWeight.w900, letterSpacing: size * 0.04))),
  );
}

// ════════════════════════════════════════════════════════════════════
//  HEADER — gradient navy dengan rounded bottom
// ════════════════════════════════════════════════════════════════════
class UHeader extends StatelessWidget {
  final Widget child;
  final double bottomRadius;

  const UHeader({
    super.key,
    required this.child,
    this.bottomRadius = URadius.x2l,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: uLightStatusBar,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: UGradients.header,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(bottomRadius)),
        ),
        child: SafeArea(bottom: false, child: child),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  APP BAR — PreferredSizeWidget untuk Scaffold.appBar
// ════════════════════════════════════════════════════════════════════
class UAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final bool showBack;
  final PreferredSizeWidget? bottom;
  final VoidCallback? onBack;

  const UAppBar({
    super.key,
    required this.title,
    this.actions,
    this.showBack = true,
    this.bottom,
    this.onBack,
  });

  @override
  Size get preferredSize =>
      Size.fromHeight(64 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 64,
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      titleTextStyle: DefaultTextStyle.of(context).style.merge(UText.pageTitle),
      titleSpacing: showBack ? USpace.xs : USpace.base,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: uLightStatusBar,
      automaticallyImplyLeading: false,
      leadingWidth: 62,
      leading: showBack ? Center(child: UBackButton(onTap: onBack)) : null,
      iconTheme: const IconThemeData(color: Colors.white),
      actionsIconTheme: const IconThemeData(color: Colors.white),
      actions: actions == null
          ? null
          : [...actions!, const SizedBox(width: USpace.sm)],
      bottom: bottom,
      flexibleSpace: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: UGradients.header,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(URadius.xl)),
        ),
        child: SizedBox.expand(),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  BACK BUTTON — konsisten di semua header custom
// ════════════════════════════════════════════════════════════════════
class UBackButton extends StatelessWidget {
  final VoidCallback? onTap;
  const UBackButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context) => UHeaderIconBtn(
    icon: Icons.arrow_back_ios_new_rounded,
    iconSize: 16,
    tooltip: 'Kembali',
    onTap: () {
      if (onTap != null) { onTap!(); } else { Navigator.pop(context); }
    },
  );
}

// ════════════════════════════════════════════════════════════════════
//  PAGE HEADER + APP SCAFFOLD — kerangka seragam semua halaman
// ════════════════════════════════════════════════════════════════════
class UPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget? child; // isi tambahan di bawah judul: tab, filter, pencarian

  const UPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.showBack = true,
    this.onBack,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return UHeader(
      bottomRadius: URadius.xl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(USpace.base, USpace.md, USpace.base, USpace.base),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              if (showBack) ...[
                UBackButton(onTap: onBack),
                const SizedBox(width: USpace.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: UText.pageTitle),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: UText.pageSub),
                    ],
                  ],
                ),
              ),
              for (final a in actions) ...[const SizedBox(width: USpace.sm), a],
            ]),
            if (child != null) ...[
              const SizedBox(height: USpace.md + 2),
              child!,
            ],
          ],
        ),
      ),
    );
  }
}

class UAppScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? headerChild;
  final Widget body;
  final Future<void> Function()? onRefresh;
  final Widget? fab;
  final Widget? bottomBar;
  final bool showBack;
  final VoidCallback? onBack;
  final bool resizeToAvoidBottomInset;

  const UAppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions = const [],
    this.headerChild,
    this.onRefresh,
    this.fab,
    this.bottomBar,
    this.showBack = true,
    this.onBack,
    this.resizeToAvoidBottomInset = true,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: UColors.surface,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      floatingActionButton: fab,
      bottomNavigationBar: bottomBar,
      body: Column(children: [
        UPageHeader(
          title: title,
          subtitle: subtitle,
          actions: actions,
          showBack: showBack,
          onBack: onBack,
          child: headerChild,
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: onRefresh == null
                ? body
                : RefreshIndicator(
                    color: UColors.primary,
                    onRefresh: onRefresh!,
                    child: body,
                  ),
          ),
        ),
      ]),
    );
  }
}

// Bar aksi yang menempel di bawah layar (simpan, checkout, ...).
// Pakai di Scaffold.bottomNavigationBar; ikut naik saat keyboard terbuka.
class UBottomBar extends StatelessWidget {
  final Widget child;
  const UBottomBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: UColors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(URadius.xl)),
        boxShadow: [BoxShadow(color: UColors.navy.withValues(alpha: 0.08),
            blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(USpace.base, USpace.md, USpace.base, USpace.md),
          child: child,
        ),
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════════════
//  PRESSABLE — umpan balik tekan (mengecil halus + haptic) untuk semua
//  elemen yang bisa ditekan
// ════════════════════════════════════════════════════════════════════
class UPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final bool haptic;

  const UPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.96,
    this.haptic = true,
  });

  @override
  State<UPressable> createState() => _UPressableState();
}

class _UPressableState extends State<UPressable> {
  bool _down = false;

  void _set(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null && widget.onLongPress == null) return widget.child;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap == null ? null : () {
          if (widget.haptic) HapticFeedback.lightImpact();
          widget.onTap!();
        },
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: Duration(milliseconds: _down ? 80 : 160),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  ICON TILE — ikon dalam kotak/lingkaran soft-tint, seragam di mana pun
// ════════════════════════════════════════════════════════════════════
class UIconTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final bool circle;
  final bool onGlass;

  const UIconTile(this.icon, {
    super.key,
    this.color = UColors.primary,
    this.size = 44,
    this.circle = false,
    this.onGlass = false,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color.withValues(alpha: onGlass ? 0.20 : 0.12),
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circle
          ? null
          : BorderRadius.circular(size >= 40 ? URadius.md : URadius.sm),
      border: onGlass
          ? Border.all(color: color.withValues(alpha: 0.35), width: 1.2)
          : null,
    ),
    child: Icon(icon, color: color, size: size * 0.5),
  );
}

// ════════════════════════════════════════════════════════════════════
//  GLASS — kartu kaca
// ════════════════════════════════════════════════════════════════════
// Urutan lapisan UGlassHero (belakang -> depan) itu kuncinya:
//   1) blob warna terang
//   2) blur menutup seluruh kartu -> blob jadi kabut (frost)
//   3) isi: fill putih sangat transparan + border tipis
// Di latar navy (onLight: false) blur-nya BackdropFilter, jadi latar halaman
// ikut membayang. Di latar terang kartu butuh alas navy supaya teks putih
// terbaca, dan yang diburamkan cukup blob-nya sendiri: BackdropFilter di sana
// ikut menyedot putihnya halaman dan membuat tepi kartu kabur keputihan.
// Blur itu mahal: pakai UGlassHero maksimal SATU per layar. Untuk panel di
// dalamnya pakai UGlassCard yang meniru kaca tanpa blur.
class UGlassHero extends StatelessWidget {
  final Widget child;
  final Color accent;
  final EdgeInsets padding;
  final bool onLight; // true = duduk di latar terang, butuh alas navy

  const UGlassHero({
    super.key,
    required this.child,
    this.accent = UColors.cyan,
    this.padding = const EdgeInsets.all(USpace.lg),
    this.onLight = true,
  });

  static const _r = BorderRadius.all(Radius.circular(URadius.xl));

  static Widget _blob(double size, Color color) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );

  List<Widget> get _blobs => [
    Positioned(top: -34, left: -24,
        child: _blob(170, accent.withValues(alpha: 0.50))),
    Positioned(top: 20, right: -40,
        child: _blob(150, UColors.violet.withValues(alpha: 0.45))),
    Positioned(bottom: -50, left: 40,
        child: _blob(160, UColors.primaryMid.withValues(alpha: 0.45))),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      // Shadow HARUS di luar ClipRRect, kalau tidak ikut terpotong.
      decoration: BoxDecoration(borderRadius: _r, boxShadow: UShadow.glass),
      child: ClipRRect(
        borderRadius: _r,
        child: Stack(children: [
          if (onLight) ...[
            const Positioned.fill(
              child: DecoratedBox(decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [UColors.navy, UColors.navyMid],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
              )),
            ),
            Positioned.fill(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(
                    sigmaX: 26, sigmaY: 26, tileMode: TileMode.decal),
                child: Stack(children: _blobs),
              ),
            ),
          ] else ...[
            ..._blobs,
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: const SizedBox.expand(),
              ),
            ),
          ],
          Container(
            width: double.infinity,
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: _r,
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.16),
                  Colors.white.withValues(alpha: 0.05),
                ],
              ),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.30), width: 1.2),
            ),
            child: child,
          ),
        ]),
      ),
    );
  }
}

// Panel di atas hero/navy: kesan kaca TANPA blur.
class UGlassCard extends StatelessWidget {
  final Widget child;
  final Color? tint; // null = putih netral
  final EdgeInsets padding;
  final VoidCallback? onTap;

  const UGlassCard({
    super.key,
    required this.child,
    this.tint,
    this.padding = const EdgeInsets.all(USpace.md),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => UPressable(
    onTap: onTap,
    scale: 0.98,
    child: Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: (tint ?? Colors.white).withValues(alpha: tint == null ? 0.09 : 0.16),
        borderRadius: BorderRadius.circular(URadius.md),
        border: Border.all(
            color: (tint ?? Colors.white).withValues(alpha: tint == null ? 0.16 : 0.34)),
      ),
      child: child,
    ),
  );
}

// Garis pemisah tipis di dalam kartu kaca
class UGlassDivider extends StatelessWidget {
  const UGlassDivider({super.key});
  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    margin: const EdgeInsets.symmetric(vertical: USpace.base),
    decoration: BoxDecoration(gradient: UGradients.divider),
  );
}

// Angka utama di hero: label redup, nominal besar, keterangan.
class UHeroAmount extends StatelessWidget {
  final String label;
  final String value;
  final String? caption;
  final Color? color;
  final Widget? trailing;

  const UHeroAmount({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.color,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: UText.heroLabel),
          const SizedBox(height: USpace.xs),
          FittedBox(
            fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
            child: Text(value, maxLines: 1,
                style: UText.heroValue.copyWith(color: color)),
          ),
          if (caption != null && caption!.isNotEmpty) ...[
            const SizedBox(height: USpace.xs),
            Text(caption!, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: UText.heroCaption),
          ],
        ]),
      ),
      if (trailing != null) ...[const SizedBox(width: USpace.md), trailing!],
    ],
  );
}

// ════════════════════════════════════════════════════════════════════
//  CARD
// ════════════════════════════════════════════════════════════════════
class UCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Color? accentColor;    // left accent bar
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double? radius;
  final Color? color;          // latar, default putih
  final Color? borderColor;    // mis. penanda item terpilih

  const UCard({
    super.key,
    required this.child,
    this.padding,
    this.accentColor,
    this.onTap,
    this.onLongPress,
    this.radius,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final r = radius ?? URadius.lg;
    final Widget card = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: color ?? UColors.card,
        borderRadius: BorderRadius.circular(r),
        border: borderColor == null ? null : Border.all(color: borderColor!, width: 1.4),
        boxShadow: UShadow.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: accentColor != null
            ? IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(width: 4, color: accentColor),
            Expanded(
              child: Padding(
                padding: padding ?? const EdgeInsets.all(USpace.base),
                child: child,
              ),
            ),
          ]),
        )
            : Padding(
          padding: padding ?? const EdgeInsets.all(USpace.base),
          child: child,
        ),
      ),
    );

    return UPressable(onTap: onTap, onLongPress: onLongPress, scale: 0.98, child: card);
  }
}

// ─── Baris daftar standar: ikon/avatar · judul+keterangan · nominal ───
class UListItem extends StatelessWidget {
  final IconData? icon;
  final Color iconColor;
  final Widget? leading;       // ganti ikon, mis. UAvatar
  final String title;
  final int titleMaxLines;
  final String? subtitle;
  final int subtitleMaxLines;
  final Widget? below;         // isi tambahan di bawah subtitle (badge, chip)
  final String? amount;        // nominal rata kanan
  final Color? amountColor;
  final String? amountNote;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool card;             // false = tanpa UCard, untuk di dalam kartu lain
  final EdgeInsets? padding;

  const UListItem({
    super.key,
    this.icon,
    this.iconColor = UColors.primary,
    this.leading,
    required this.title,
    this.titleMaxLines = 1,
    this.subtitle,
    this.subtitleMaxLines = 2,
    this.below,
    this.amount,
    this.amountColor,
    this.amountNote,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.card = true,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final row = Row(children: [
      if (leading != null || icon != null) ...[
        leading ?? UIconTile(icon!, color: iconColor, size: 42),
        const SizedBox(width: USpace.md),
      ],
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, maxLines: titleMaxLines, overflow: TextOverflow.ellipsis,
              style: UText.h5),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(subtitle!, maxLines: subtitleMaxLines, overflow: TextOverflow.ellipsis,
                style: UText.caption),
          ],
          if (below != null) ...[const SizedBox(height: USpace.xs + 2), below!],
        ]),
      ),
      if (amount != null) ...[
        const SizedBox(width: USpace.sm),
        ConstrainedBox(
          // Di layar sempit nominal mengecil dulu, supaya nama tetap terbaca.
          constraints: BoxConstraints(
              maxWidth: (MediaQuery.sizeOf(context).width * 0.34).clamp(96.0, 150.0)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            FittedBox(
              fit: BoxFit.scaleDown, alignment: Alignment.centerRight,
              child: UAmount(amount!, color: amountColor),
            ),
            if (amountNote != null && amountNote!.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(amountNote!, maxLines: 1, overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right, style: UText.caption.copyWith(fontSize: 11)),
            ],
          ]),
        ),
      ],
      if (trailing != null) ...[const SizedBox(width: USpace.sm), trailing!],
    ]);
    if (!card) {
      return UPressable(
        onTap: onTap, onLongPress: onLongPress, scale: 0.98,
        child: Padding(
          padding: padding ?? const EdgeInsets.symmetric(vertical: USpace.sm + 2),
          child: row,
        ),
      );
    }
    return UCard(
      padding: padding ?? const EdgeInsets.all(USpace.md + 2),
      onTap: onTap, onLongPress: onLongPress,
      child: row,
    );
  }
}

// Nominal rata kanan, satu baris, digit sama lebar.
class UAmount extends StatelessWidget {
  final String text;
  final Color? color;
  final double size;
  const UAmount(this.text, {super.key, this.color, this.size = 14});

  @override
  Widget build(BuildContext context) => Text(text,
      maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right,
      style: UText.amount.copyWith(color: color, fontSize: size));
}

// ─── Card dengan header section ──────────────────────────────────────
class USectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color? iconColor;
  final Widget child;
  final Widget? trailing;

  const USectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.iconColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? UColors.primary;
    return UCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header bar
        Padding(
          padding: const EdgeInsets.fromLTRB(USpace.base, USpace.md, USpace.base, USpace.md),
          child: Row(children: [
            UIconTile(icon, color: color, size: 34),
            const SizedBox(width: USpace.sm + 2),
            Expanded(child: Text(title, style: UText.h5)),
            if (trailing != null) trailing!,
          ]),
        ),
        const Divider(height: 1, color: UColors.divider),
        Padding(
          padding: const EdgeInsets.all(USpace.base),
          child: child,
        ),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  BUTTON — backward compatible: outlined sebagai bool parameter
// ════════════════════════════════════════════════════════════════════
class UButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool outlined;   // ← bool, sama seperti sebelumnya
  final Color? color;
  final double height;

  const UButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.icon,
    this.color,
    this.outlined = false,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    final disabled  = onPressed == null || loading;
    final baseColor = color ?? UColors.primary;
    final fg = outlined
        ? (disabled && !loading ? UColors.textLight : baseColor)
        : (disabled && !loading ? UColors.textSoft : Colors.white);

    return Semantics(
      button: true,
      enabled: !disabled,
      child: UPressable(
        scale: 0.98,
        haptic: false,
        onTap: disabled ? null : () {
          HapticFeedback.mediumImpact();
          onPressed!();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: USpace.md),
          decoration: BoxDecoration(
            // Saat loading warnanya tetap (cuma diredupkan) supaya tombol
            // tidak terlihat "mati" ketika sebenarnya sedang bekerja.
            gradient: outlined || (disabled && !loading)
                ? null
                : LinearGradient(
                    colors: [
                      (color ?? UColors.primaryDark)
                          .withValues(alpha: loading ? 0.6 : 1),
                      (color != null
                              ? Color.lerp(color, Colors.white, 0.14)!
                              : UColors.primaryMid)
                          .withValues(alpha: loading ? 0.6 : 1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            color: outlined
                ? UColors.card
                : (disabled && !loading) ? UColors.surfaceMid : null,
            borderRadius: BorderRadius.circular(URadius.md),
            border: outlined
                ? Border.all(
                    color: disabled && !loading
                        ? UColors.disabled
                        : baseColor.withValues(alpha: 0.45),
                    width: 1.4)
                : null,
            boxShadow: (!outlined && !disabled) ? UShadow.lg(baseColor) : null,
          ),
          child: Center(
            child: loading
                ? SizedBox(width: 22, height: 22,
                    child: CircularProgressIndicator(
                        color: outlined ? baseColor : Colors.white,
                        strokeWidth: 2.5))
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    if (icon != null) ...[
                      Icon(icon, color: fg, size: 19),
                      const SizedBox(width: USpace.sm),
                    ],
                    // Mengecil di layar sempit; label tombol tidak terpotong.
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(label,
                          maxLines: 1,
                          style: TextStyle(
                            color: fg,
                            fontWeight: FontWeight.w700,
                            fontSize: height < 44 ? 13 : 15,
                            letterSpacing: 0.2,
                          )),
                      ),
                    ),
                  ]),
          ),
        ),
      ),
    );
  }
}

// Aksi utama halaman / dialog -- isi penuh
class UPrimaryButton extends UButton {
  const UPrimaryButton({
    super.key, required super.label, super.onPressed, super.icon,
    super.loading, super.color, super.height,
  });
}

// Aksi pendamping (batal, kembali, opsi lain) -- garis tepi
class USecondaryButton extends UButton {
  const USecondaryButton({
    super.key, required super.label, super.onPressed, super.icon,
    super.loading, super.color, super.height,
  }) : super(outlined: true);
}

// Tombol kecil soft-tint: "Lihat Semua", "Bayar", "Share", ...
class UTonalButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final VoidCallback? onTap;
  final bool loading;

  const UTonalButton({
    super.key,
    required this.label,
    this.icon,
    this.color = UColors.primary,
    this.onTap,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = onTap == null && !loading ? UColors.textLight : color;
    return UPressable(
      onTap: loading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: USpace.md, vertical: USpace.sm),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(URadius.full),
        ),
        child: Row(mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center, children: [
          if (loading) ...[
            SizedBox(width: 14, height: 14,
                child: CircularProgressIndicator(color: c, strokeWidth: 2)),
            const SizedBox(width: USpace.xs + 2),
          ] else if (icon != null) ...[
            Icon(icon, color: c, size: 16),
            const SizedBox(width: USpace.xs + 2),
          ],
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
    );
  }
}

// Tombol ikon kecil di dalam kartu (edit, hapus, ...)
class UIconAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;

  const UIconAction(this.icon, {
    super.key,
    this.color = UColors.primary,
    this.onTap,
    this.tooltip,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final btn = UPressable(
      onTap: onTap, scale: 0.9,
      child: UIconTile(icon, color: onTap == null ? UColors.textLight : color, size: size),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

// Chip pilihan / filter. onGlass = dipakai di header navy.
class UChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final bool onGlass;

  const UChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.icon,
    this.color = UColors.primary,
    this.onGlass = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = onGlass
        ? (selected ? UColors.navyMid : Colors.white)
        : (selected ? Colors.white : UColors.textMid);
    return Semantics(
      selected: selected,
      child: UPressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: USpace.md + 2, vertical: USpace.sm + 1),
          decoration: BoxDecoration(
            color: onGlass
                ? Colors.white.withValues(alpha: selected ? 1 : 0.10)
                : (selected ? color : UColors.card),
            borderRadius: BorderRadius.circular(URadius.full),
            border: Border.all(
              color: onGlass
                  ? Colors.white.withValues(alpha: selected ? 1 : 0.18)
                  : (selected ? color : UColors.surfaceMid),
            ),
          ),
          child: Row(mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: USpace.xs + 2),
            ],
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ),
    );
  }
}

// Tab geser (segmented) -- pengganti TabBar ad-hoc di tiap halaman.
class USegmented extends StatelessWidget {
  final List<String> labels;
  final List<IconData>? icons;
  final int index;
  final ValueChanged<int> onChanged;
  final bool onGlass;
  final Color color;

  const USegmented({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.icons,
    this.onGlass = false,
    this.color = UColors.primary,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(USpace.xs),
    decoration: BoxDecoration(
      color: onGlass ? Colors.white.withValues(alpha: 0.10) : UColors.surfaceMid,
      borderRadius: BorderRadius.circular(URadius.md),
      border: onGlass ? Border.all(color: Colors.white.withValues(alpha: 0.14)) : null,
    ),
    child: Row(children: [
      for (var i = 0; i < labels.length; i++)
        Expanded(child: _segment(i)),
    ]),
  );

  Widget _segment(int i) {
    final sel = i == index;
    final fg = sel
        ? (onGlass ? UColors.navyMid : color)
        : (onGlass ? Colors.white70 : UColors.textMid);
    return Semantics(
      selected: sel,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () { HapticFeedback.selectionClick(); onChanged(i); },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: USpace.xs),
          decoration: BoxDecoration(
            color: sel ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(URadius.sm),
            boxShadow: sel ? UShadow.sm(UColors.navy) : null,
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icons != null) ...[
              Icon(icons![i], size: 16, color: fg),
              const SizedBox(width: USpace.xs + 2),
            ],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(labels[i], maxLines: 1,
                    style: TextStyle(color: fg, fontSize: 12.5,
                        fontWeight: sel ? FontWeight.w800 : FontWeight.w600)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// USegmented yang terhubung ke TabController -- pengganti TabBar.
class UTabSwitch extends StatelessWidget {
  final TabController controller;
  final List<String> labels;
  final List<IconData>? icons;
  final bool onGlass;

  const UTabSwitch({
    super.key,
    required this.controller,
    required this.labels,
    this.icons,
    this.onGlass = true, // biasanya duduk di header navy
  });

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (_, __) => USegmented(
      labels: labels, icons: icons, onGlass: onGlass,
      index: controller.index,
      onChanged: controller.animateTo,
    ),
  );
}

// Navigasi periode di header navy: < 14 - 19 Des 2026 >
class UPeriodNav extends StatelessWidget {
  final String label;
  final String? caption;
  final VoidCallback? onPrev;
  final VoidCallback? onNext; // null = sudah periode terakhir
  final VoidCallback? onTap;  // mis. buka pemilih tanggal

  const UPeriodNav({
    super.key,
    required this.label,
    this.caption,
    this.onPrev,
    this.onNext,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Row(children: [
    UHeaderIconBtn(icon: Icons.chevron_left_rounded, iconSize: 24,
        tooltip: 'Sebelumnya', onTap: onPrev),
    Expanded(
      child: UPressable(
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: USpace.sm),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 1,
                  style: UText.heroTitle.copyWith(fontSize: 15)),
            ),
          ),
          if (caption != null && caption!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(caption!, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: UText.heroCaption),
          ],
        ]),
      ),
    ),
    UHeaderIconBtn(icon: Icons.chevron_right_rounded, iconSize: 24,
        tooltip: 'Berikutnya', onTap: onNext),
  ]);
}

// Baris label - nilai rata kanan (rincian perhitungan)
class UKeyValue extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  final bool onGlass;
  final bool bold;

  const UKeyValue(this.label, this.value, {
    super.key, this.color, this.onGlass = false, this.bold = false});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: LayoutBuilder(
      builder: (_, box) => Row(children: [
        Expanded(
          child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: onGlass
                  ? UText.heroLabel
                  : UText.bodyS.copyWith(
                      color: bold ? UColors.textDark : UColors.textMid,
                      fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
        ),
        const SizedBox(width: USpace.sm),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: box.maxWidth * 0.62),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: UAmount(value,
                size: bold ? 15 : 13,
                color: color ?? (onGlass ? Colors.white : UColors.textDark)),
          ),
        ),
      ]),
    ),
  );
}

// Deretan kotak statistik sama lebar & sama tinggi
class UStatRow extends StatelessWidget {
  final List<Widget> children;
  final double gap;
  const UStatRow({super.key, required this.children, this.gap = USpace.sm});

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(width: gap),
        Expanded(child: children[i]),
      ],
    ]),
  );
}

// Bar progres membulat
class UProgressBar extends StatelessWidget {
  final double value; // 0..1
  final Color color;
  final double height;
  final bool onGlass;

  const UProgressBar(this.value, {
    super.key, this.color = UColors.primary, this.height = 8, this.onGlass = false});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(URadius.full),
    child: LinearProgressIndicator(
      value: value.isNaN ? 0 : value.clamp(0.0, 1.0),
      minHeight: height,
      backgroundColor: onGlass
          ? Colors.white.withValues(alpha: 0.16) : UColors.surfaceMid,
      valueColor: AlwaysStoppedAnimation(color),
    ),
  );
}

// ════════════════════════════════════════════════════════════════════
//  GRAFIK BATANG BERTUMPUK (mendatar)
//  Nama di kiri, satu sumbu angka bulat, grid tipis; ketuk baris untuk
//  melihat rinciannya. Warna mengikuti seri, tidak pernah urutan baris.
// ════════════════════════════════════════════════════════════════════
class UBarSeries {
  final String label;
  final Color color;
  const UBarSeries(this.label, this.color);
}

class UBarRow {
  final String label;
  final List<int> values; // urut sesuai [UStackedBars.series]
  const UBarRow(this.label, this.values);
  int get total => values.fold(0, (a, b) => a + b);
}

class UStackedBars extends StatelessWidget {
  final List<UBarSeries> series;
  final List<UBarRow> rows;
  final String unit;

  const UStackedBars({super.key, required this.series, required this.rows, this.unit = ''});

  // Jarak garis grid: kelipatan 1/2/5/10/... dengan paling banyak 5 garis
  static int _step(int max) {
    for (var base = 1; ; base *= 10) {
      for (final m in const [1, 2, 5]) {
        if (max / (base * m) <= 5) return base * m;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final max = rows.map((r) => r.total).fold(0, math.max);
    if (max == 0) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: USpace.lg),
        child: Center(child: Text('Belum ada data untuk digambar', style: UText.caption)),
      );
    }
    final step = _step(max);
    final top = (max / step).ceil() * step;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: USpace.base, runSpacing: USpace.xs, children: [
        for (final s in series)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(
                color: s.color, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: USpace.xs + 2),
            Text(s.label, style: UText.caption.copyWith(color: UColors.textMid)),
          ]),
      ]),
      const SizedBox(height: USpace.md),
      LayoutBuilder(builder: (context, box) {
        final labelW = math.min(112.0, box.maxWidth * 0.34);
        // Sisakan setengah lebar angka terakhir agar tidak terpotong.
        final plotW = box.maxWidth - labelW - USpace.sm - 10;
        final ticks = [for (var v = 0; v <= top; v += step) v];
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            Positioned(
              left: labelW + USpace.sm, width: plotW, top: 0, bottom: 0,
              child: Stack(children: [
                for (final t in ticks)
                  Positioned(
                    left: (plotW - 1) * t / top, top: 0, bottom: 0,
                    child: Container(width: 1, color: UColors.surfaceMid),
                  ),
              ]),
            ),
            Column(children: [
              for (final r in rows) _row(r, labelW, plotW, top),
            ]),
          ]),
          const SizedBox(height: USpace.xs),
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(16),
            child: Stack(clipBehavior: Clip.none, children: [
              for (final t in ticks)
                Positioned(
                  left: labelW + USpace.sm + plotW * t / top - 20, width: 40,
                  child: Text('$t', textAlign: TextAlign.center,
                      style: UText.label.copyWith(letterSpacing: 0)),
                ),
            ]),
          ),
        ]);
      }),
    ]);
  }

  Widget _row(UBarRow r, double labelW, double plotW, int top) {
    final detail = [
      for (final (i, s) in series.indexed)
        '${s.label}: ${r.values[i]}${unit.isEmpty ? '' : ' $unit'}',
    ].join('\n');
    final drawn = [
      for (final (i, s) in series.indexed)
        if (r.values[i] > 0) (s.color, r.values[i]),
    ];
    return Tooltip(
      message: '${r.label}\n$detail',
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 3),
      preferBelow: false,
      child: Container(
        color: Colors.transparent, // seluruh baris bisa diketuk
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          SizedBox(
            width: labelW,
            child: Text(r.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: UText.caption.copyWith(
                    color: UColors.textMid, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: USpace.sm),
          for (final (i, (color, value)) in drawn.indexed) ...[
            if (i > 0) const SizedBox(width: 2),
            Container(
              height: 14,
              width: math.max(0, plotW * value / top - (i > 0 ? 2 : 0)),
              decoration: BoxDecoration(
                color: color,
                borderRadius: i == drawn.length - 1
                    ? const BorderRadius.horizontal(right: Radius.circular(4))
                    : BorderRadius.zero,
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  TEXT FIELD
// ════════════════════════════════════════════════════════════════════

// Dekorasi input standar -- untuk TextField/DropdownButtonFormField yang
// tidak bisa memakai UField langsung.
InputDecoration uInputDecoration({
  String? hint,
  String? label,
  IconData? icon,
  Color iconColor = UColors.primary,
  Widget? suffix,
  String? prefixText,
  String? suffixText,
  String? helper,
}) {
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(URadius.md),
      borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    hintText: hint,
    labelText: label,
    helperText: helper,
    prefixText: icon != null ? prefixText : null,
    suffixText: suffixText,
    hintStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: UColors.textLight),
    labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: UColors.textMid),
    // prefixText bawaan Material baru muncul saat fokus/terisi. Tanpa ikon,
    // 'Rp' dipasang sebagai prefixIcon supaya selalu terlihat.
    prefixIcon: icon != null
        ? Icon(icon, color: iconColor, size: 19)
        : prefixText == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: USpace.base, right: USpace.sm),
                child: Text(prefixText.trim(), style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700, color: UColors.textSoft)),
              ),
    prefixIconConstraints: icon == null && prefixText != null
        ? const BoxConstraints() : null,
    suffixIcon: suffix,
    filled: true,
    fillColor: UColors.inputBg,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: USpace.base, vertical: 15),
    border: b(UColors.inputBorder),
    enabledBorder: b(UColors.inputBorder),
    disabledBorder: b(UColors.surfaceMid),
    focusedBorder: b(UColors.primaryMid, 1.5),
    errorBorder: b(UColors.danger),
    focusedErrorBorder: b(UColors.danger, 1.5),
  );
}

// Kotak pencarian
class USearchField extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final Widget? suffix;

  const USearchField({
    super.key,
    this.controller,
    this.hint = 'Cari…',
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: autofocus,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    textInputAction: TextInputAction.search,
    style: const TextStyle(fontSize: 14, color: UColors.textDark, fontWeight: FontWeight.w600),
    decoration: uInputDecoration(
        hint: hint, icon: Icons.search_rounded, iconColor: UColors.textSoft, suffix: suffix)
        .copyWith(fillColor: UColors.card),
  );
}

class UField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool obscure;
  final int maxLines;
  final TextInputType? keyboard;
  final IconData? prefixIcon;
  final Widget? suffixWidget;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;
  final bool readOnly;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final VoidCallback? onTap;
  final String? prefixText;
  final TextInputAction? textInputAction;
  final bool autofocus;
  final TextCapitalization textCapitalization;

  const UField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.obscure = false,
    this.maxLines = 1,
    this.keyboard,
    this.prefixIcon,
    this.suffixWidget,
    this.onChanged,
    this.onSubmitted,
    this.readOnly = false,
    this.focusNode,
    this.inputFormatters,
    this.enabled = true,
    this.onTap,
    this.prefixText,
    this.textInputAction,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (label.isNotEmpty) ...[
        Text(label, style: UText.label.copyWith(
            color: UColors.textMid, fontSize: 12, letterSpacing: 0.2)),
        const SizedBox(height: USpace.xs + 2),
      ],
      TextField(
        controller:    controller,
        focusNode:     focusNode,
        obscureText:   obscure,
        maxLines:      obscure ? 1 : maxLines,
        keyboardType:  keyboard,
        onChanged:     onChanged,
        onSubmitted:   onSubmitted,
        readOnly:      readOnly,
        enabled:       enabled,
        onTap:         onTap,
        textCapitalization: textCapitalization,
        autofocus:     autofocus,
        textInputAction: textInputAction,
        inputFormatters: inputFormatters,
        style: const TextStyle(fontSize: 14, color: UColors.textDark, fontWeight: FontWeight.w600),
        decoration: uInputDecoration(
            hint: hint, icon: prefixIcon, suffix: suffixWidget, prefixText: prefixText),
      ),
    ]);
  }
}

// Kolom yang ditekan untuk memilih (tanggal, material, nama, ...)
// Dropdown bergaya sama dengan UField
class UDropdownField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?>? onChanged;
  final IconData? icon;
  final String? hint;

  const UDropdownField({
    super.key,
    this.label = '',
    required this.value,
    required this.items,
    required this.onChanged,
    this.icon,
    this.hint,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (label.isNotEmpty) ...[
        Text(label, style: UText.caption.copyWith(
            color: UColors.textMid, fontWeight: FontWeight.w700)),
        const SizedBox(height: USpace.xs + 2),
      ],
      DropdownButtonFormField<T>(
        // Nilai dikendalikan pemanggil: buat ulang saat nilainya berubah.
        key: ValueKey(value),
        initialValue: value,
        isExpanded: true,
        icon: const Icon(Icons.expand_more_rounded, color: UColors.textSoft),
        borderRadius: BorderRadius.circular(URadius.md),
        dropdownColor: UColors.card,
        style: const TextStyle(fontFamily: uFontFamily, fontSize: 14,
            color: UColors.textDark, fontWeight: FontWeight.w600),
        decoration: uInputDecoration(hint: hint, icon: icon),
        items: [
          for (final (v, text) in items)
            DropdownMenuItem<T>(
              value: v,
              child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: onChanged,
      ),
    ],
  );
}

// Baris sakelar di dalam form
class USwitchRow extends StatelessWidget {
  final String label;
  final String? caption;
  final IconData icon;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const USwitchRow({
    super.key,
    required this.label,
    this.caption,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(USpace.md + 2, USpace.xs, USpace.sm, USpace.xs),
    decoration: BoxDecoration(
      color: UColors.inputBg,
      borderRadius: BorderRadius.circular(URadius.md),
      border: Border.all(color: UColors.divider),
    ),
    child: Row(children: [
      Icon(icon, color: value ? UColors.primary : UColors.textLight, size: 20),
      const SizedBox(width: USpace.md),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: UText.bodyS.copyWith(
              color: UColors.textDark, fontWeight: FontWeight.w600)),
          if (caption != null) Text(caption!, style: UText.caption),
        ]),
      ),
      Switch(value: value, onChanged: onChanged),
    ]),
  );
}

// Judul kecil di atas sekelompok pilihan (chip, segmented) dalam form
class UFieldLabel extends StatelessWidget {
  final String text;
  const UFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: USpace.sm),
    child: Text(text, style: UText.caption.copyWith(
        color: UColors.textMid, fontWeight: FontWeight.w700)),
  );
}

// Kolom password dengan tombol lihat/sembunyikan
class UPasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final void Function(String)? onSubmitted;
  final TextInputAction? textInputAction;

  const UPasswordField({
    super.key,
    required this.controller,
    this.label = 'Password',
    this.hint,
    this.onSubmitted,
    this.textInputAction,
  });

  @override
  State<UPasswordField> createState() => _UPasswordFieldState();
}

class _UPasswordFieldState extends State<UPasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => UField(
    controller: widget.controller,
    label: widget.label,
    hint: widget.hint,
    obscure: _hidden,
    prefixIcon: Icons.lock_rounded,
    textInputAction: widget.textInputAction,
    onSubmitted: widget.onSubmitted,
    suffixWidget: IconButton(
      onPressed: () => setState(() => _hidden = !_hidden),
      tooltip: _hidden ? 'Lihat password' : 'Sembunyikan password',
      icon: Icon(
        _hidden ? Icons.visibility_off_rounded : Icons.visibility_rounded,
        color: UColors.textSoft, size: 20,
      ),
    ),
  );
}

class UPickerField extends StatelessWidget {
  final String label;
  final String? value;
  final String hint;
  final IconData icon;
  final Color iconColor;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  const UPickerField({
    super.key,
    this.label = '',
    required this.value,
    this.hint = 'Pilih',
    required this.icon,
    this.iconColor = UColors.primary,
    this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final filled = value != null && value!.isNotEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (label.isNotEmpty) ...[
        Text(label, style: UText.label.copyWith(
            color: UColors.textMid, fontSize: 12, letterSpacing: 0.2)),
        const SizedBox(height: USpace.xs + 2),
      ],
      UPressable(
        onTap: onTap, scale: 0.98,
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: USpace.md),
          decoration: BoxDecoration(
            color: UColors.inputBg,
            borderRadius: BorderRadius.circular(URadius.md),
            border: Border.all(color: UColors.inputBorder),
          ),
          child: Row(children: [
            Icon(icon, size: 19, color: iconColor),
            const SizedBox(width: USpace.sm + 2),
            Expanded(
              child: Text(filled ? value! : hint, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: filled ? 14 : 13,
                      fontWeight: filled ? FontWeight.w600 : FontWeight.w500,
                      color: filled ? UColors.textDark : UColors.textLight)),
            ),
            if (filled && onClear != null)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClear,
                child: const Padding(
                  padding: EdgeInsets.all(USpace.sm),
                  child: Icon(Icons.close_rounded, size: 18, color: UColors.textSoft),
                ),
              )
            else
              const Icon(Icons.expand_more_rounded, size: 20, color: UColors.textSoft),
          ]),
        ),
      ),
    ]);
  }
}

// ════════════════════════════════════════════════════════════════════
//  BADGE — status chips
// ════════════════════════════════════════════════════════════════════
class UBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final IconData? icon;
  final bool onGlass;

  const UBadge(this.label, {super.key, this.color, this.icon, this.onGlass = false});

  static Color _auto(String s) {
    final u = s.toUpperCase();
    if (u.contains('ONTIME') || u.contains('APPROVED') || u.contains('PRESENT') || u.contains('ACTIVE')) return UColors.success;
    if (u.contains('LATE'))   return UColors.warning;
    if (u.contains('SICK'))   return UColors.pink;
    if (u.contains('ABSENT') || u.contains('REJECTED') || u.contains('INACTIVE')) return UColors.danger;
    if (u.contains('LEAVE')  || u.contains('TRANSFER')) return UColors.info;
    if (u.contains('PENDING')) return UColors.purple;
    if (u.contains('ADMIN'))   return UColors.primaryDark;
    return UColors.textSoft;
  }

  @override
  Widget build(BuildContext context) {
    final c = color ?? _auto(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: onGlass ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(URadius.full),
        border: onGlass ? Border.all(color: c.withValues(alpha: 0.34)) : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: c),
          const SizedBox(width: USpace.xs),
        ],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: c, fontSize: 11,
                  fontWeight: FontWeight.w700, letterSpacing: 0.2)),
        ),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  INFO ROW — key: value
// ════════════════════════════════════════════════════════════════════
class UInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;
  final bool showDivider;

  const UInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(children: [
          if (icon != null) ...[
            Icon(icon, size: 17, color: UColors.primary.withValues(alpha: 0.7)),
            const SizedBox(width: USpace.sm),
          ],
          SizedBox(
            width: 110,
            child: Text(label, style: UText.bodyS.copyWith(color: UColors.textSoft)),
          ),
          Expanded(child: Text(value,
              style: UText.bodyS.copyWith(
                  color: UColors.textDark, fontWeight: FontWeight.w700))),
        ]),
      ),
      if (showDivider)
        const Divider(height: 1, color: UColors.divider),
    ]);
  }
}

// ════════════════════════════════════════════════════════════════════
//  SECTION HEADER
// ════════════════════════════════════════════════════════════════════
class USectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final String? actionLabel;   // mis. 'Lihat Semua'
  final VoidCallback? onAction;

  const USectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 4, height: 18,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [UColors.primaryDark, UColors.cyan],
              begin: Alignment.topCenter, end: Alignment.bottomCenter),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: USpace.sm),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: UText.h4.copyWith(fontSize: 15)),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(subtitle!, style: UText.caption),
          ],
        ]),
      ),
      if (trailing != null) trailing!,
      if (actionLabel != null)
        UTonalButton(label: actionLabel!, onTap: onAction),
    ]);
  }
}

// ════════════════════════════════════════════════════════════════════
//  EMPTY STATE
// ════════════════════════════════════════════════════════════════════
// Data gagal dimuat -- beda dari data kosong, supaya pengguna tidak mengira
// datanya memang tidak ada.
class UErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  final String title;
  final String subtitle;

  const UErrorState({
    super.key,
    required this.onRetry,
    this.title = 'Data belum bisa dimuat',
    this.subtitle = 'Periksa koneksi lalu coba lagi.',
  });

  @override
  Widget build(BuildContext context) => UEmptyState(
    icon: Icons.cloud_off_rounded,
    title: title,
    subtitle: subtitle,
    action: UTonalButton(
        label: 'Coba Lagi', icon: Icons.refresh_rounded, onTap: onRetry),
  );
}

class UEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;
  final bool compact; // di dalam kartu / sheet
  final Color color;

  const UEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle = '',
    this.action,
    this.compact = false,
    this.color = UColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(compact ? USpace.lg : USpace.x2l),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: compact ? 64 : 88, height: compact ? 64 : 88,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: compact ? 28 : 38, color: color.withValues(alpha: 0.55)),
          ),
          SizedBox(height: compact ? USpace.md : USpace.base),
          Text(title, style: UText.h5, textAlign: TextAlign.center),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: USpace.xs),
            Text(subtitle, style: UText.bodyS, textAlign: TextAlign.center),
          ],
          if (action != null) ...[
            const SizedBox(height: USpace.base),
            action!,
          ],
        ]),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  MENU TILE & SHORTCUT CHIP — grid menu dan "Akses Cepat"
// ════════════════════════════════════════════════════════════════════
class UMenuTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const UMenuTile({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  static const _label = TextStyle(color: UColors.textDark, fontSize: 11,
      fontWeight: FontWeight.w700, height: 1.3);

  @override
  Widget build(BuildContext context) => UPressable(
    onTap: onTap,
    scale: 0.93,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: USpace.xs),
      decoration: BoxDecoration(
        color: UColors.card,
        borderRadius: BorderRadius.circular(URadius.lg),
        boxShadow: UShadow.card,
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        UIconTile(icon, color: color, size: 46),
        const SizedBox(height: USpace.sm),
        // Tinggi 2 baris tetap, supaya ikon sejajar walau panjang label beda
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(11) * 2.75,
          child: title.contains(' ')
              ? Text(title, textAlign: TextAlign.center, maxLines: 2,
                  overflow: TextOverflow.ellipsis, style: _label)
              // Satu kata panjang ("Pengumuman") dikecilkan, bukan dipenggal
              : FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topCenter,
                  child: Text(title, maxLines: 1, style: _label)),
        ),
      ]),
    ),
  );
}

// Grid menu 4 kolom, tinggi tile tetap supaya aman di layar sempit.
class UMenuGrid extends StatelessWidget {
  final List<Widget> children; // UMenuTile
  final EdgeInsets padding;
  final bool scrollable;

  const UMenuGrid({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.scrollable = false,
  });

  @override
  Widget build(BuildContext context) => GridView(
    shrinkWrap: !scrollable,
    physics: scrollable
        ? const BouncingScrollPhysics()
        : const NeverScrollableScrollPhysics(),
    padding: padding,
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 4,
      crossAxisSpacing: USpace.sm + 2,
      mainAxisSpacing: USpace.sm + 2,
      mainAxisExtent: 74 + MediaQuery.textScalerOf(context).scale(11) * 2.75,
    ),
    children: children,
  );
}

class UShortcutChip extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const UShortcutChip({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => UPressable(
    onTap: onTap,
    scale: 0.95,
    child: Container(
      padding: const EdgeInsets.fromLTRB(USpace.sm, USpace.sm, USpace.md + 2, USpace.sm),
      decoration: BoxDecoration(
        color: UColors.card,
        borderRadius: BorderRadius.circular(URadius.lg),
        boxShadow: UShadow.card,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        UIconTile(icon, color: color, size: 32),
        const SizedBox(width: USpace.sm),
        Text(title, style: const TextStyle(color: UColors.textDark,
            fontSize: 12.5, fontWeight: FontWeight.w700)),
      ]),
    ),
  );
}

// ════════════════════════════════════════════════════════════════════
//  STAT TILE — metrik kecil
//    UStatTile(...)        di atas putih: ikon soft-tint + angka gelap
//    UStatTile.glass(...)  di atas hero : lingkaran + angka putih
// ════════════════════════════════════════════════════════════════════
class UStatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final bool loading;
  final VoidCallback? onTap;
  final bool onGlass;

  const UStatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.color = UColors.primary,
    this.loading = false,
    this.onTap,
  }) : onGlass = false;

  const UStatTile.glass({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.color = Colors.white,
    this.loading = false,
    this.onTap,
  }) : onGlass = true;

  @override
  Widget build(BuildContext context) {
    if (onGlass) {
      return UPressable(
        onTap: onTap,
        scale: 0.92,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          UIconTile(icon, color: color, size: 48, circle: true, onGlass: true),
          const SizedBox(height: USpace.sm),
          loading
              ? const USkeleton(width: 34, height: 14, onGlass: true)
              // Dikecilkan kalau sempit, jangan dipotong: ini angka.
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: USpace.xs),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(value, maxLines: 1,
                        style: const TextStyle(color: Colors.white, fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()])),
                  ),
                ),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: UText.heroLabel.copyWith(fontSize: 11)),
        ]),
      );
    }
    return UCard(
      padding: const EdgeInsets.all(USpace.md + 2),
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        UIconTile(icon, color: color, size: 36),
        const SizedBox(height: USpace.sm + 2),
        loading
            ? const USkeleton(width: 56, height: 18)
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, maxLines: 1,
                    style: UText.h3.copyWith(fontSize: 17,
                        fontFeatures: const [FontFeature.tabularFigures()])),
              ),
        const SizedBox(height: 2),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: UText.caption),
      ]),
    );
  }
}

// Angka + label tanpa ikon, berjajar rata dalam satu Row (pakai Expanded).
class UMiniStat extends StatelessWidget {
  final String value;
  final String label;
  final Color? color;
  final bool onGlass;

  const UMiniStat({
    super.key,
    required this.value,
    required this.label,
    this.color,
    this.onGlass = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? (onGlass ? Colors.white : UColors.textDark);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: USpace.xs + 2, vertical: USpace.sm + 1),
      decoration: BoxDecoration(
        color: onGlass
            ? Colors.white.withValues(alpha: 0.09)
            : (color ?? UColors.primary).withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(URadius.sm),
        border: onGlass ? Border.all(color: Colors.white.withValues(alpha: 0.14)) : null,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, maxLines: 1,
              style: TextStyle(color: c, fontSize: 14, fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, maxLines: 1,
              style: onGlass
                  ? UText.heroLabel.copyWith(fontSize: 10.5)
                  : UText.caption.copyWith(fontSize: 10.5, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  SKELETON — placeholder loading yang berdenyut
// ════════════════════════════════════════════════════════════════════
class UPulse extends StatefulWidget {
  final Widget child;
  const UPulse({super.key, required this.child});
  @override
  State<UPulse> createState() => _UPulseState();
}

class _UPulseState extends State<UPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  late final Animation<double> _a = Tween<double>(begin: 0.45, end: 1)
      .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(opacity: _a, child: widget.child);
}

class USkeleton extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  final bool onGlass;

  const USkeleton({
    super.key,
    this.width,
    this.height = 14,
    this.radius = URadius.xs,
    this.onGlass = false,
  });

  // Tulang tanpa animasi -- gabungkan beberapa dalam satu UPulse.
  static Widget bone({double? width, double height = 14, double radius = URadius.xs,
      bool onGlass = false}) => Container(
    width: width, height: height,
    decoration: BoxDecoration(
      color: onGlass ? Colors.white.withValues(alpha: 0.20) : UColors.surfaceMid,
      borderRadius: BorderRadius.circular(radius),
    ),
  );

  @override
  Widget build(BuildContext context) => UPulse(
      child: bone(width: width, height: height, radius: radius, onGlass: onGlass));
}

// Kerangka daftar kartu selagi data dimuat. [hero] menambah blok besar di
// atas untuk halaman yang punya kartu ringkasan.
class USkeletonList extends StatelessWidget {
  final int count;
  final bool hero;
  final double heroHeight;
  final EdgeInsets padding;
  final bool inline; // true = di dalam scroll view lain

  const USkeletonList({
    super.key,
    this.count = 6,
    this.hero = false,
    this.heroHeight = 150,
    this.padding = const EdgeInsets.all(USpace.base),
    this.inline = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = Semantics(
      label: 'Memuat data',
      child: UPulse(
        child: Column(children: [
          if (hero) ...[
            USkeleton.bone(width: double.infinity, height: heroHeight, radius: URadius.xl),
            const SizedBox(height: USpace.base),
          ],
          for (var i = 0; i < count; i++)
            Container(
              margin: const EdgeInsets.only(bottom: USpace.md),
              padding: const EdgeInsets.all(USpace.md + 2),
              decoration: BoxDecoration(
                color: UColors.card,
                borderRadius: BorderRadius.circular(URadius.lg),
              ),
              child: Row(children: [
                USkeleton.bone(width: 42, height: 42, radius: URadius.md),
                const SizedBox(width: USpace.md),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    FractionallySizedBox(
                        widthFactor: i.isEven ? 0.62 : 0.48, child: USkeleton.bone()),
                    const SizedBox(height: USpace.sm),
                    FractionallySizedBox(
                        widthFactor: i.isEven ? 0.40 : 0.55,
                        child: USkeleton.bone(height: 10)),
                  ]),
                ),
                const SizedBox(width: USpace.md),
                USkeleton.bone(width: 64, height: 14),
              ]),
            ),
        ]),
      ),
    );
    if (inline) return content;
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      child: content,
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  AVATAR — foto base64 kalau ada, kalau tidak inisial
// ════════════════════════════════════════════════════════════════════
class UAvatar extends StatelessWidget {
  final String name;
  final String? base64;
  final double size;
  final Color? color;

  const UAvatar({super.key, required this.name, this.base64, this.size = 44, this.color});

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(uInitials(name), style: TextStyle(
          color: Colors.white, fontSize: size * 0.36, fontWeight: FontWeight.w800)),
    );
    final hasPhoto = base64 != null && base64!.isNotEmpty;
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: color == null
              ? const [UColors.cyan, UColors.primaryMid]
              : [Color.lerp(color, Colors.white, 0.18)!, color!],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
      ),
      child: !hasPhoto
          ? fallback
          : ClipOval(
              child: Image.memory(
                base64Decode(base64!.contains(',') ? base64!.split(',').last : base64!),
                fit: BoxFit.cover, width: size, height: size, gaplessPlayback: true,
                errorBuilder: (_, __, ___) => fallback,
              ),
            ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  BOTTOM SHEET
// ════════════════════════════════════════════════════════════════════
Future<T?> uShowSheet<T>(BuildContext context, WidgetBuilder builder,
        {bool isDismissible = true, bool enableDrag = true}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      builder: builder,
    );

class USheetHandle extends StatelessWidget {
  const USheetHandle({super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      margin: const EdgeInsets.only(top: USpace.md, bottom: USpace.sm),
      width: 40, height: 4,
      decoration: BoxDecoration(
        color: UColors.disabled,
        borderRadius: BorderRadius.circular(URadius.full),
      ),
    ),
  );
}

// Isi bottom sheet: pegangan, judul, konten yang bisa di-scroll, tombol.
// Sudah mengurus keyboard & area aman bawah.
class USheet extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final IconData? icon;
  final Color iconColor;
  final Widget child;
  final Widget? trailing;
  final Widget? footer;       // tombol aksi, tetap terlihat saat di-scroll
  final double? heightFactor; // tinggi tetap; null = mengikuti isi
  final bool scrollable;      // false = child sudah punya scroll sendiri
  final EdgeInsets padding;

  const USheet({
    super.key,
    this.title,
    this.subtitle,
    this.icon,
    this.iconColor = UColors.primary,
    required this.child,
    this.trailing,
    this.footer,
    this.heightFactor,
    this.scrollable = true,
    this.padding = const EdgeInsets.fromLTRB(USpace.lg, USpace.xs, USpace.lg, USpace.lg),
  });

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final avail = mq.size.height - mq.viewInsets.bottom - mq.padding.top;
    final body = scrollable
        ? SingleChildScrollView(
            physics: const BouncingScrollPhysics(), padding: padding, child: child)
        : Padding(padding: padding, child: child);
    final fixed = heightFactor != null;
    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: Container(
        height: fixed ? math.min(mq.size.height * heightFactor!, avail) : null,
        constraints: BoxConstraints(maxHeight: avail * 0.94),
        width: double.infinity,
        decoration: const BoxDecoration(
          color: UColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(URadius.x2l)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: fixed ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const USheetHandle(),
              if (title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(USpace.lg, USpace.xs, USpace.lg, USpace.md),
                  child: Row(children: [
                    if (icon != null) ...[
                      UIconTile(icon!, color: iconColor, size: 42),
                      const SizedBox(width: USpace.md),
                    ],
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title!, maxLines: 2, overflow: TextOverflow.ellipsis, style: UText.h4),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: UText.caption),
                        ],
                      ]),
                    ),
                    if (trailing != null) trailing!,
                  ]),
                ),
              fixed ? Expanded(child: body) : Flexible(child: body),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(USpace.lg, USpace.sm, USpace.lg, USpace.md),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  DIALOG
// ════════════════════════════════════════════════════════════════════
class UDialog extends StatelessWidget {
  final IconData? icon;
  final Color iconColor;
  final String title;
  final String? message;
  final Widget? content;
  final List<Widget> actions; // dijajarkan rata; pakai UPrimary/USecondaryButton

  const UDialog({
    super.key,
    this.icon,
    this.iconColor = UColors.primary,
    required this.title,
    this.message,
    this.content,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: UColors.card,
    surfaceTintColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: USpace.xl, vertical: USpace.xl),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(URadius.xl)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(USpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icon != null) ...[
              Center(child: UIconTile(icon!, color: iconColor, size: 56, circle: true)),
              const SizedBox(height: USpace.md + 2),
            ],
            Text(title, style: UText.h3, textAlign: icon != null ? TextAlign.center : TextAlign.start),
            if (message != null && message!.isNotEmpty) ...[
              const SizedBox(height: USpace.sm),
              Text(message!, style: UText.body.copyWith(height: 1.5),
                  textAlign: icon != null ? TextAlign.center : TextAlign.start),
            ],
            if (content != null) ...[const SizedBox(height: USpace.base), content!],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: USpace.lg),
              Row(children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: USpace.sm + 2),
                  Expanded(child: actions[i]),
                ],
              ]),
            ],
          ],
        ),
      ),
    ),
  );
}

// Pemilih bulan. Mengembalikan tanggal 1 bulan terpilih, atau null kalau batal.
Future<DateTime?> uPickMonth(BuildContext context, DateTime current) =>
    uShowSheet<DateTime>(context, (_) => _UMonthSheet(current: current));

class _UMonthSheet extends StatefulWidget {
  final DateTime current;
  const _UMonthSheet({required this.current});
  @override
  State<_UMonthSheet> createState() => _UMonthSheetState();
}

class _UMonthSheetState extends State<_UMonthSheet> {
  late int _year = widget.current.year;

  @override
  Widget build(BuildContext context) => USheet(
    title: 'Pilih Bulan',
    icon: Icons.calendar_month_rounded,
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        UIconAction(Icons.chevron_left_rounded, size: 40, tooltip: 'Tahun sebelumnya',
            onTap: () => setState(() => _year--)),
        Expanded(child: Text('$_year', textAlign: TextAlign.center, style: UText.h3)),
        UIconAction(Icons.chevron_right_rounded, size: 40, tooltip: 'Tahun berikutnya',
            onTap: () => setState(() => _year++)),
      ]),
      const SizedBox(height: USpace.base),
      for (var row = 0; row < 3; row++) ...[
        if (row > 0) const SizedBox(height: USpace.sm + 2),
        Row(children: [
          for (var col = 0; col < 4; col++) ...[
            if (col > 0) const SizedBox(width: USpace.sm + 2),
            Expanded(child: _month(row * 4 + col + 1)),
          ],
        ]),
      ],
    ]),
  );

  Widget _month(int m) {
    final sel = _year == widget.current.year && m == widget.current.month;
    return UPressable(
      onTap: () => Navigator.pop(context, DateTime(_year, m)),
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: sel ? UGradients.primary : null,
          color: sel ? null : UColors.card,
          borderRadius: BorderRadius.circular(URadius.md),
          border: sel ? null : Border.all(color: UColors.divider),
        ),
        child: Text(uMonthNames[m - 1],
            style: UText.h5.copyWith(color: sel ? Colors.white : UColors.textDark)),
      ),
    );
  }
}

// Konfirmasi ya/tidak. Mengembalikan true hanya kalau tombol utama ditekan.
Future<bool> uConfirm(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = 'Ya',
  String cancelLabel = 'Batal',
  IconData icon = Icons.help_outline_rounded,
  Color color = UColors.primary,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => UDialog(
        icon: icon, iconColor: color, title: title, message: message,
        actions: [
          USecondaryButton(label: cancelLabel, height: 46, color: UColors.textMid,
              onPressed: () => Navigator.pop(ctx, false)),
          UPrimaryButton(label: confirmLabel, height: 46, color: color,
              onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    ) ??
    false;

// ════════════════════════════════════════════════════════════════════
//  STAT CARD
// ════════════════════════════════════════════════════════════════════
class UStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const UStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(USpace.base),
      decoration: BoxDecoration(
        color: UColors.card,
        borderRadius: BorderRadius.circular(URadius.lg),
        boxShadow: UShadow.md(color),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(URadius.sm),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: USpace.sm),
        Text(value, style: UText.h2.copyWith(color: color,
            fontFeatures: const [FontFeature.tabularFigures()])),
        const SizedBox(height: 2),
        Text(title, style: UText.caption),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  INFO BOX — tip / warning / info
// ════════════════════════════════════════════════════════════════════
enum UInfoBoxVariant { tip, warning, info, error }

class UInfoBox extends StatelessWidget {
  final String message;
  final UInfoBoxVariant variant;
  final IconData? icon;

  const UInfoBox(this.message, {
    super.key,
    this.variant = UInfoBoxVariant.info,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final config = {
      UInfoBoxVariant.tip:     (UColors.success, UColors.successLight, Icons.lightbulb_outline_rounded),
      UInfoBoxVariant.warning: (UColors.warning, UColors.warningLight, Icons.warning_amber_rounded),
      UInfoBoxVariant.info:    (UColors.info,    UColors.infoLight,    Icons.info_outline_rounded),
      UInfoBoxVariant.error:   (UColors.danger,  UColors.dangerLight,  Icons.error_outline_rounded),
    }[variant]!;

    return Container(
      padding: const EdgeInsets.all(USpace.md),
      decoration: BoxDecoration(
        color: config.$2,
        borderRadius: BorderRadius.circular(URadius.sm),
        border: Border.all(color: config.$1.withValues(alpha: 0.25)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon ?? config.$3, color: config.$1, size: 16),
        const SizedBox(width: USpace.sm),
        Expanded(child: Text(message,
            style: UText.bodyS.copyWith(color: config.$1, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  HEADER ICON BUTTON — untuk button di pojok header
// ════════════════════════════════════════════════════════════════════
class UHeaderIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? badge;
  final String? tooltip;
  final double iconSize;
  final bool loading;

  const UHeaderIconBtn({
    super.key,
    required this.icon,
    required this.onTap,
    this.badge,
    this.tooltip,
    this.iconSize = 20,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final btn = UPressable(
      onTap: loading ? null : onTap,
      scale: 0.9,
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: 40, height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(URadius.md),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: loading
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : Icon(icon, color: Colors.white.withValues(alpha: onTap == null ? 0.4 : 1),
                  size: iconSize),
        ),
        if (badge != null)
          Positioned(top: -5, right: -5,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18),
              height: 18,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: UColors.danger,
                borderRadius: BorderRadius.circular(URadius.full),
              ),
              child: Text(badge!, style: const TextStyle(
                  color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
            ),
          ),
      ]),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

// ════════════════════════════════════════════════════════════════════
//  LOADING OVERLAY
// ════════════════════════════════════════════════════════════════════
class ULoadingOverlay extends StatelessWidget {
  final bool loading;
  final Widget child;

  const ULoadingOverlay({super.key, required this.loading, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      child,
      if (loading)
        const Positioned.fill(
          child: ColoredBox(
            color: Color(0x55000000),
            child: Center(child: CircularProgressIndicator(
                color: UColors.primaryLight, strokeWidth: 2.5)),
          ),
        ),
    ]);
  }
}

// ════════════════════════════════════════════════════════════════════
//  GLASS PILL — untuk header chips
// ════════════════════════════════════════════════════════════════════
class UGlassPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? accentColor;

  const UGlassPill({super.key, required this.icon, required this.label, this.accentColor});

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(URadius.full),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: USpace.xs + 2),
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  HELPERS
// ════════════════════════════════════════════════════════════════════

// Page transition — fade + slide
PageRoute uRoute(Widget page) {
  return PageRouteBuilder(
    pageBuilder: (_, __, ___) => page,
    transitionDuration: const Duration(milliseconds: 280),
    transitionsBuilder: (_, anim, __, child) => FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.04, 0), end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
        child: child,
      ),
    ),
  );
}

// Snack bar
// Pesan error yang layak dibaca pengguna. Error jaringan mentah dari Dio
// panjang & berbahasa teknis; pesan dari server sendiri dibiarkan apa adanya.
String _cleanError(String msg) {
  // Pesan gabungan seperti 'Gagal memuat nota: DioException [...]'
  final i = msg.indexOf('DioException');
  if (i < 0) return msg.replaceFirst(RegExp(r'^Exception: '), '');
  final head = msg.substring(0, i).replaceAll(RegExp(r'[:\s]+$'), '');
  final tail = uErrorText(msg.substring(i));
  return head.isEmpty ? tail : '$head. $tail';
}

String uErrorText(Object e) {
  final raw = '$e'.replaceFirst(RegExp(r'^Exception: '), '').trim();
  if (!raw.contains('DioException')) return raw;
  final code = RegExp(r'status code of (\d{3})').firstMatch(raw)?[1];
  if (code == null) {
    // Interceptor ApiService sudah menulis pesan koneksi dalam bahasa Indonesia.
    final detail = RegExp(r'DioException \[[^\]]*\]: ([^\n]+)').firstMatch(raw)?[1] ?? '';
    return RegExp(r'^(Tidak ada koneksi|Koneksi)').hasMatch(detail)
        ? detail
        : 'Tidak bisa terhubung ke server. Periksa koneksi lalu coba lagi.';
  }
  if (code == '401') return 'Sesi berakhir. Silakan masuk lagi.';
  if (code == '403') return 'Akun ini tidak punya akses ke fitur tersebut.';
  return 'Server sedang bermasalah (kode $code). Coba lagi sebentar lagi.';
}

void uSnack(BuildContext context, String msg, {bool isError = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(isError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            color: Colors.white, size: 20),
        const SizedBox(width: USpace.sm + 2),
        Expanded(child: Text(isError ? _cleanError(msg) : msg, style: const TextStyle(
            color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
      ]),
      behavior: SnackBarBehavior.floating,
      backgroundColor: isError ? UColors.danger : UColors.navyMid,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(URadius.md)),
      margin: const EdgeInsets.all(USpace.base),
      duration: const Duration(seconds: 3),
    ));
}

// Parse angka dari API (num langsung, atau string -- termasuk string
// berkoma desimal spt "1894200.0" yang bikin int.tryParse gagal & jadi 0).
int uInt(dynamic v) {
  if (v is num) return v.toInt();
  return double.tryParse('$v')?.toInt() ?? 0;
}

// Format rupiah
String uRupiah(dynamic v) {
  final n = uInt(v);
  if (n == 0) return 'Rp -';
  return 'Rp ${n.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
}

// '2026-12-19 07:12:00' -> 'Sab, 19 Des 2026'. Tidak dikenali = apa adanya.
// Jam & tanggal dari API sudah WIB, jadi TIDAK dikonversi zona waktunya.
const uDayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const uMonthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
String uDateLabel(String raw, {bool withDay = true}) {
  // Backend memakai dua format: YYYY-MM-DD, dan DD/MM/YYYY untuk nota.
  final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw);
  final dmy = RegExp(r'^(\d{2})/(\d{2})/(\d{4})').firstMatch(raw);
  if (iso == null && dmy == null) return raw;
  final d = iso != null
      ? DateTime(int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!))
      : DateTime(int.parse(dmy![3]!), int.parse(dmy[2]!), int.parse(dmy[1]!));
  final s = '${d.day} ${uMonthNames[d.month - 1]} ${d.year}';
  return withDay ? '${uDayNames[d.weekday - 1]}, $s' : s;
}

// '2026-12-19 07:12:00' -> '07:12'
String uTimeLabel(String raw) =>
    RegExp(r'(\d{2}:\d{2})').firstMatch(raw)?[1] ?? raw;

// '2026-12-19 07:12:00' -> '19 Des 2026 · 07:12'
String uDateTimeLabel(String raw) {
  final date = uDateLabel(raw, withDay: false);
  final time = uTimeLabel(raw);
  return date == raw || time == raw ? raw : '$date · $time';
}

// Nama role untuk ditampilkan
String uRoleLabel(String? role) {
  switch ((role ?? '').trim().toLowerCase()) {
    case 'admin':    return 'Administrator';
    case 'owner':    return 'Pemilik';
    case 'employee': return 'Karyawan';
    default:         return (role == null || role.isEmpty) ? '-' : role;
  }
}

IconData uRoleIcon(String? role) {
  switch ((role ?? '').trim().toLowerCase()) {
    case 'admin': return Icons.admin_panel_settings_rounded;
    case 'owner': return Icons.business_center_rounded;
    default:      return Icons.badge_rounded;
  }
}

// Initials dari nama
String uInitials(String name) {
  final parts = name.trim().split(' ').where((w) => w.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts[0][0].toUpperCase();
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

// ════════════════════════════════════════════
//  LOV — picker nama (karyawan/kasir/dll), mirror
//  pola _showMaterialPicker() di invoice_page.dart:
//  search box + list, tanpa panggilan API (filter
//  dari daftar nama yg sudah ada di memori).
// ════════════════════════════════════════════
Future<String?> uShowNamePicker(
  BuildContext context, {
  required String title,
  required List<String> names,
  String allLabel = 'Semua',
}) async {
  final uniqueNames = names.toSet().toList()..sort();
  String query = '';
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      return StatefulBuilder(builder: (sheetCtx, setModalState) {
        final filtered = uniqueNames.where((n) =>
            query.trim().isEmpty ||
            n.toLowerCase().contains(query.trim().toLowerCase())).toList();
        return DraggableScrollableSheet(
          initialChildSize: 0.65, minChildSize: 0.35, maxChildSize: 0.9,
          expand: false,
          builder: (ctx, scrollController) => Container(
            decoration: const BoxDecoration(
              color: UColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(URadius.x2l)),
            ),
            child: Column(children: [
              const USheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(USpace.lg, USpace.xs, USpace.lg, USpace.md),
                child: Text(title, style: UText.h4),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: USpace.base),
                child: USearchField(
                  autofocus: true,
                  hint: 'Cari nama…',
                  onChanged: (v) => setModalState(() => query = v),
                ),
              ),
              const SizedBox(height: USpace.sm),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(USpace.base, USpace.xs, USpace.base, USpace.lg),
                  children: [
                    if (query.trim().isEmpty)
                      UListItem(
                        card: false,
                        icon: Icons.people_alt_rounded,
                        title: allLabel,
                        onTap: () => Navigator.pop(sheetCtx, ''),
                      ),
                    if (filtered.isEmpty)
                      const UEmptyState(
                        compact: true,
                        icon: Icons.person_search_rounded,
                        title: 'Nama tidak ditemukan',
                      )
                    else
                      ...filtered.map((n) => UListItem(
                        card: false,
                        leading: UAvatar(name: n, size: 42),
                        title: n,
                        onTap: () => Navigator.pop(sheetCtx, n),
                      )),
                  ],
                ),
              ),
            ]),
          ),
        );
      });
    },
  );
}

// ════════════════════════════════════════════════════════════════════
//  TEMA GLOBAL — supaya dialog, input, date picker, menu, dll bawaan
//  Material ikut gaya yang sama tanpa diatur ulang di tiap halaman.
// ════════════════════════════════════════════════════════════════════
const uFontFamily = 'PlusJakartaSans';

ThemeData uTheme() {
  // Style di tema komponen TIDAK mewarisi font tema, jadi setiap style di
  // bawah digabung dari sini. Kalau tidak, hurufnya balik ke Roboto.
  const base = TextStyle(fontFamily: uFontFamily, fontSize: 14, color: UColors.textDark);
  final scheme = ColorScheme.fromSeed(seedColor: UColors.primary).copyWith(
    primary: UColors.primary,
    onPrimary: Colors.white,
    error: UColors.danger,
    surface: UColors.card,
    onSurface: UColors.textDark,
  );
  final rMd = RoundedRectangleBorder(borderRadius: BorderRadius.circular(URadius.md));
  final rXl = RoundedRectangleBorder(borderRadius: BorderRadius.circular(URadius.xl));
  final deco = uInputDecoration();

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: uFontFamily,
    scaffoldBackgroundColor: UColors.surface,
    dividerColor: UColors.divider,
    splashFactory: InkSparkle.splashFactory,
    dialogTheme: DialogThemeData(
      backgroundColor: UColors.card,
      surfaceTintColor: Colors.transparent,
      shape: rXl,
      titleTextStyle: base.merge(UText.h3),
      contentTextStyle: base.merge(UText.body),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: UColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(URadius.x2l))),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: UColors.inputBg,
      isDense: true,
      hintStyle: base.merge(deco.hintStyle),
      labelStyle: base.merge(deco.labelStyle),
      contentPadding: deco.contentPadding,
      border: deco.border,
      enabledBorder: deco.enabledBorder,
      disabledBorder: deco.disabledBorder,
      focusedBorder: deco.focusedBorder,
      errorBorder: deco.errorBorder,
      focusedErrorBorder: deco.focusedErrorBorder,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: UColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(64, 46),
        shape: rMd,
        textStyle: base.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: UColors.primary,
        minimumSize: const Size(64, 46),
        side: BorderSide(color: UColors.primary.withValues(alpha: 0.45), width: 1.4),
        shape: rMd,
        textStyle: base.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: UColors.primary,
        shape: rMd,
        textStyle: base.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: UColors.primary,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(URadius.lg)),
      extendedTextStyle: base.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: UColors.card,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: UColors.navyMid,
      headerForegroundColor: Colors.white,
      shape: rXl,
    ),
    timePickerTheme: TimePickerThemeData(backgroundColor: UColors.card, shape: rXl),
    popupMenuTheme: PopupMenuThemeData(
      color: UColors.card,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: UColors.navy.withValues(alpha: 0.2),
      shape: rMd,
      textStyle: base.copyWith(fontSize: 13, fontWeight: FontWeight.w600, color: UColors.textDark),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: UColors.navyMid, borderRadius: BorderRadius.circular(URadius.sm)),
      textStyle: base.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: UColors.primary),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? UColors.success : UColors.disabled),
    ),
  );
}
