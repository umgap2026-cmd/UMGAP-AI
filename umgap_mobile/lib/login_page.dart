import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'api_service.dart';
import 'forgot_password_page.dart';
import 'home_page.dart';
import 'notification_service.dart';
import 'u_kit.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _loading       = false;
  bool _googleLoading = false;

  late AnimationController _ac;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  static const _webClientId =
      '153316741169-sjsgn3bdsop41hp5m8lhf7ppifla29lu.apps.googleusercontent.com';

  final _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId: _webClientId,
  );

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 700))..forward();
    _fadeAnim  = CurvedAnimation(parent: _ac, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.14), end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ac, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _ac.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _afterLogin(Map<String, dynamic> data) async {
    final role = (data['user']['role'] ?? '') as String;
    if (role != 'admin') {
      try {
        await NotificationService.scheduleAttendanceReminder(hour: 6, minute: 45);
      } catch (_) {}
    }
    try { await NotificationService.setupFCM(); } catch (_) {}
    if (!mounted) return;
    uSnack(context, 'Selamat datang kembali!');
    Navigator.pushReplacement(
      context,
      uRoute(HomePage(role: role, name: data['user']['name'] ?? '')),
    );
  }

  Future<void> _login() async {
    if (_emailCtrl.text.trim().isEmpty || _passwordCtrl.text.isEmpty) {
      HapticFeedback.vibrate();
      uSnack(context, 'Email dan password wajib diisi', isError: true);
      return;
    }
    setState(() => _loading = true);
    FocusScope.of(context).unfocus();
    try {
      HapticFeedback.mediumImpact();
      final data = await ApiService.login(_emailCtrl.text.trim(), _passwordCtrl.text);
      await _afterLogin(data);
    } catch (e) {
      if (!mounted) return;
      HapticFeedback.vibrate();
      uSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginGoogle() async {
    setState(() => _googleLoading = true);
    try {
      await _googleSignIn.signOut();
      final account = await _googleSignIn.signIn();
      if (account == null) {
        if (mounted) setState(() => _googleLoading = false);
        return;
      }
      final auth    = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        if (!mounted) return;
        uSnack(context, 'Gagal mendapat token Google.', isError: true);
        setState(() => _googleLoading = false);
        return;
      }
      final data = await ApiService.googleLogin(idToken: idToken);
      await _afterLogin(data);
    } on PlatformException catch (e) {
      if (!mounted) return;
      final msg = switch (e.code) {
        'sign_in_failed' when (e.message ?? '').contains('ApiException: 10') =>
        'Konfigurasi Google Sign-In belum lengkap.',
        'sign_in_failed' when (e.message ?? '').contains('ApiException: 7') =>
        'Tidak ada koneksi internet.',
        'sign_in_cancelled' => '',
        _ => 'Login Google gagal: ${e.message}',
      };
      if (msg.isNotEmpty) uSnack(context, msg, isError: true);
    } catch (e) {
      if (mounted) uSnack(context, 'Login Google gagal.', isError: true);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final anyLoading = _loading || _googleLoading;

    return Scaffold(
      backgroundColor: UColors.surface,
      // Satu scroll untuk header + form supaya tetap terbaca saat keyboard
      // terbuka atau di layar pendek.
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(children: [
          _buildHero(),
          Transform.translate(
            offset: const Offset(0, -USpace.x3l),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: USpace.lg),
              child: SlideTransition(
                position: _slideAnim,
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: _buildForm(anyLoading),
                ),
              ),
            ),
          ),
          const Text('UMGAP • Hak Cipta Dilindungi', style: UText.caption),
          const SizedBox(height: USpace.x2l),
        ]),
      ),
    );
  }

  // ── Hero ──────────────────────────────────────
  Widget _buildHero() {
    return UHeader(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            USpace.lg, USpace.x2l, USpace.lg, USpace.x3l * 2),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(USpace.base),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
            ),
            child: const UmgapLogo(size: 56),
          ),
          const SizedBox(height: USpace.base),
          Text('UMGAP',
              style: UText.h1.copyWith(
                  color: Colors.white, fontSize: 32, letterSpacing: 4)),
          const SizedBox(height: USpace.xs),
          const Text('Manajemen Karyawan Modern', style: UText.heroLabel),
        ]),
      ),
    );
  }

  // ── Form ──────────────────────────────────────
  Widget _buildForm(bool anyLoading) {
    return UCard(
      padding: const EdgeInsets.all(USpace.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Selamat Datang', style: UText.h2),
        const SizedBox(height: USpace.xs),
        const Text('Masuk untuk melanjutkan', style: UText.body),
        const SizedBox(height: USpace.xl),

        UField(
          controller:  _emailCtrl,
          label:       'Email',
          hint:        'nama@perusahaan.com',
          keyboard:    TextInputType.emailAddress,
          prefixIcon:  Icons.mail_rounded,
          onSubmitted: (_) => anyLoading ? null : _login(),
        ),
        const SizedBox(height: USpace.base),
        UPasswordField(
          controller:  _passwordCtrl,
          hint:        '••••••••',
          onSubmitted: (_) => anyLoading ? null : _login(),
        ),

        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () =>
                Navigator.push(context, uRoute(const ForgotPasswordPage())),
            child: const Text('Lupa password?'),
          ),
        ),
        const SizedBox(height: USpace.xs),

        UPrimaryButton(
          label:     'Masuk',
          onPressed: anyLoading ? null : _login,
          loading:   _loading,
          icon:      Icons.login_rounded,
        ),

        const Padding(
          padding: EdgeInsets.symmetric(vertical: USpace.base),
          child: Row(children: [
            Expanded(child: Divider(color: UColors.surfaceMid)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: USpace.md),
              child: Text('atau', style: UText.caption),
            ),
            Expanded(child: Divider(color: UColors.surfaceMid)),
          ]),
        ),

        _GoogleBtn(
          loading:  _googleLoading,
          disabled: anyLoading,
          onTap:    _loginGoogle,
        ),
      ]),
    );
  }
}

// ─── Google Button ─────────────────────────────
class _GoogleBtn extends StatelessWidget {
  final bool loading, disabled;
  final VoidCallback onTap;
  const _GoogleBtn({required this.loading, required this.disabled, required this.onTap});

  @override
  Widget build(BuildContext context) => UPressable(
    onTap: disabled ? null : onTap,
    child: Container(
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: UColors.card,
        borderRadius: BorderRadius.circular(URadius.md),
        border: Border.all(color: UColors.surfaceMid, width: 1.5),
      ),
      child: loading
          ? const SizedBox(width: 22, height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: UColors.primary))
          : Row(mainAxisSize: MainAxisSize.min, children: [
              Image.asset('assets/images/google_icon.png', width: 20, height: 20),
              const SizedBox(width: USpace.sm + 2),
              Flexible(
                child: Text('Masuk dengan Google',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: UText.h5.copyWith(
                        color: disabled ? UColors.textLight : UColors.textDark)),
              ),
            ]),
    ),
  );
}
