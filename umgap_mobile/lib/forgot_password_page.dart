import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api_service.dart';
import 'u_kit.dart';

enum _FpMethod { wa, email }

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});
  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  int _step = 1; // 1 = pilih metode, 2 = OTP, 3 = password baru

  _FpMethod? _method;
  final _identifierCtrl = TextEditingController();

  final _otpCtrls = List.generate(6, (_) => TextEditingController());
  final _otpFocus = List.generate(6, (_) => FocusNode());

  final _newPwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();

  bool _sending = false;
  bool _verifying = false;
  bool _saving = false;

  String _maskedTarget = '';
  String? _resetToken;

  int _cooldown = 0;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _identifierCtrl.dispose();
    for (final c in _otpCtrls) {
      c.dispose();
    }
    for (final f in _otpFocus) {
      f.dispose();
    }
    _newPwCtrl.dispose();
    _confirmPwCtrl.dispose();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  String get _identifier => _identifierCtrl.text.trim();
  String get _otp => _otpCtrls.map((c) => c.text).join();

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = 45);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _cooldown -= 1;
        if (_cooldown <= 0) t.cancel();
      });
    });
  }

  Future<void> _sendOtp() async {
    if (_method == null) {
      uSnack(context, 'Pilih metode verifikasi dulu', isError: true);
      return;
    }
    if (_identifier.isEmpty) {
      uSnack(context, 'Isi email atau nomor WhatsApp dulu', isError: true);
      return;
    }
    if (_method == _FpMethod.email && !_identifier.contains('@')) {
      uSnack(context, 'Format email tidak valid', isError: true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    try {
      final data = await ApiService.forgotPasswordRequest(_identifier);
      if (!mounted) return;
      setState(() {
        _maskedTarget = (data['masked_wa'] ?? data['masked_email'] ?? '').toString();
        _step = 2;
      });
      for (final c in _otpCtrls) {
        c.clear();
      }
      _startCooldown();
      FocusScope.of(context).requestFocus(_otpFocus[0]);
    } catch (e) {
      if (mounted) {
        HapticFeedback.vibrate();
        uSnack(context, e.toString(), isError: true);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (_otp.length != 6 || _verifying) return;
    setState(() => _verifying = true);
    try {
      final data = await ApiService.forgotPasswordVerify(
        identifier: _identifier,
        otp: _otp,
      );
      if (!mounted) return;
      setState(() {
        _resetToken = (data['reset_token'] ?? '').toString();
        _step = 3;
      });
    } catch (e) {
      if (!mounted) return;
      HapticFeedback.vibrate();
      uSnack(context, e.toString(), isError: true);
      for (final c in _otpCtrls) {
        c.clear();
      }
      FocusScope.of(context).requestFocus(_otpFocus[0]);
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _savePassword() async {
    final pw = _newPwCtrl.text;
    final cpw = _confirmPwCtrl.text;
    if (pw.isEmpty || cpw.isEmpty) {
      uSnack(context, 'Isi password baru dan konfirmasinya', isError: true);
      return;
    }
    if (pw.length < 6) {
      uSnack(context, 'Password minimal 6 karakter', isError: true);
      return;
    }
    if (pw != cpw) {
      uSnack(context, 'Konfirmasi password tidak sama', isError: true);
      return;
    }
    if (_resetToken == null || _resetToken!.isEmpty) {
      uSnack(context, 'Sesi reset tidak valid, mulai ulang.', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiService.forgotPasswordReset(
        resetToken: _resetToken!,
        newPassword: pw,
      );
      if (!mounted) return;
      uSnack(context, 'Password berhasil diubah. Silakan login.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) uSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _backToStep1() {
    _cooldownTimer?.cancel();
    setState(() {
      _step = 1;
      _cooldown = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return UAppScaffold(
      title: 'Lupa Password',
      subtitle: 'Langkah $_step dari 3',
      headerChild: _buildSteps(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            USpace.base, USpace.base, USpace.base, USpace.x2l),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: UCard(
            key: ValueKey(_step),
            padding: const EdgeInsets.all(USpace.lg),
            child: switch (_step) {
              1 => _buildStep1(),
              2 => _buildStep2(),
              _ => _buildStep3(),
            },
          ),
        ),
      ),
    );
  }

  // ── Penanda langkah ────────────────────────────────
  Widget _buildSteps() {
    const labels = ['Metode', 'Kode OTP', 'Password'];
    return Row(children: [
      for (final (i, label) in labels.indexed) ...[
        if (i > 0) const SizedBox(width: USpace.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 5,
              decoration: BoxDecoration(
                color: _step > i ? UColors.cyan : Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(URadius.full),
              ),
            ),
            const SizedBox(height: USpace.xs + 2),
            Row(children: [
              if (_step > i + 1) ...[
                const Icon(Icons.check_circle_rounded, color: UColors.cyan, size: 13),
                const SizedBox(width: USpace.xs),
              ],
              Flexible(
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: _step == i + 1
                        ? UText.heroLabel.copyWith(
                            color: Colors.white, fontWeight: FontWeight.w800)
                        : UText.heroLabel),
              ),
            ]),
          ]),
        ),
      ],
    ]);
  }

  Widget _heading(String title, String body) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: UText.h3),
      const SizedBox(height: USpace.xs),
      Text(body, style: UText.body),
      const SizedBox(height: USpace.lg),
    ],
  );

  // ── STEP 1: pilih metode + identifier ──────────────
  Widget _buildStep1() {
    final email = _method == _FpMethod.email;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _heading('Pilih cara verifikasi',
          'Kami kirim kode 6 digit untuk reset password akunmu.'),
      Row(children: [
        Expanded(child: _methodChip(
          method: _FpMethod.wa,
          icon: Icons.chat_bubble_rounded,
          label: 'WhatsApp',
          color: UColors.success,
        )),
        const SizedBox(width: USpace.md),
        Expanded(child: _methodChip(
          method: _FpMethod.email,
          icon: Icons.mail_rounded,
          label: 'Email',
          color: UColors.primary,
        )),
      ]),
      const SizedBox(height: USpace.lg),
      UField(
        controller: _identifierCtrl,
        label: email ? 'Email' : 'No. WhatsApp',
        hint: email ? 'email@domain.com' : '08xxxxxxxxxx',
        keyboard: email ? TextInputType.emailAddress : TextInputType.phone,
        prefixIcon: email ? Icons.mail_rounded : Icons.phone_rounded,
        onSubmitted: (_) => _sending ? null : _sendOtp(),
      ),
      const SizedBox(height: USpace.lg),
      UPrimaryButton(
        label: 'Kirim Kode OTP',
        loading: _sending,
        onPressed: _sending ? null : _sendOtp,
        icon: Icons.send_rounded,
      ),
    ]);
  }

  Widget _methodChip({
    required _FpMethod method,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    final selected = _method == method;
    return Semantics(
      selected: selected,
      button: true,
      child: UPressable(
        onTap: () => setState(() => _method = method),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: USpace.base),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.08) : UColors.inputBg,
            borderRadius: BorderRadius.circular(URadius.lg),
            border: Border.all(
                color: selected ? color : UColors.divider, width: 1.6),
          ),
          child: Column(children: [
            UIconTile(icon, color: color),
            const SizedBox(height: USpace.sm),
            Text(label, style: UText.h5.copyWith(
                color: selected ? color : UColors.textMid)),
          ]),
        ),
      ),
    );
  }

  // ── STEP 2: OTP ─────────────────────────────────────
  Widget _buildStep2() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _heading(
        'Masukkan kode OTP',
        _maskedTarget.isEmpty
            ? 'Kode 6 digit sudah dikirim. Berlaku 10 menit.'
            : 'Kode 6 digit dikirim ke $_maskedTarget. Berlaku 10 menit.',
      ),
      Row(children: [
        for (var i = 0; i < 6; i++) ...[
          if (i > 0) const SizedBox(width: USpace.sm),
          Expanded(child: _otpBox(i)),
        ],
      ]),
      const SizedBox(height: USpace.lg),
      UPrimaryButton(
        label: 'Verifikasi',
        loading: _verifying,
        onPressed: (_otp.length == 6 && !_verifying) ? _verifyOtp : null,
        icon: Icons.verified_rounded,
      ),
      const SizedBox(height: USpace.sm),
      if (_cooldown > 0)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: USpace.md),
          child: Text('Kirim ulang OTP dalam $_cooldown detik',
              textAlign: TextAlign.center, style: UText.caption),
        )
      else
        TextButton(
          onPressed: _sending ? null : _sendOtp,
          child: const Text('Kirim ulang OTP'),
        ),
      TextButton.icon(
        onPressed: _backToStep1,
        style: TextButton.styleFrom(foregroundColor: UColors.textSoft),
        icon: const Icon(Icons.arrow_back_rounded, size: 16),
        label: const Text('Ganti metode verifikasi'),
      ),
    ]);
  }

  Widget _otpBox(int i) {
    return TextField(
      controller: _otpCtrls[i],
      focusNode: _otpFocus[i],
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      maxLength: 1,
      buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
      style: UText.h2,
      decoration: uInputDecoration().copyWith(
        contentPadding: const EdgeInsets.symmetric(vertical: USpace.md),
      ),
      onChanged: (v) {
        if (v.isNotEmpty && i < 5) {
          FocusScope.of(context).requestFocus(_otpFocus[i + 1]);
        }
        if (v.isEmpty && i > 0) {
          FocusScope.of(context).requestFocus(_otpFocus[i - 1]);
        }
        setState(() {});
        if (_otp.length == 6) _verifyOtp();
      },
    );
  }

  // ── STEP 3: password baru ──────────────────────────
  Widget _buildStep3() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Align(
        alignment: Alignment.centerLeft,
        child: UIconTile(Icons.check_rounded,
            color: UColors.success, size: 56, circle: true),
      ),
      const SizedBox(height: USpace.base),
      _heading('Verifikasi berhasil', 'Sekarang buat password baru untuk akunmu.'),
      UPasswordField(
        controller: _newPwCtrl,
        label: 'Password Baru',
        hint: 'Minimal 6 karakter',
      ),
      const SizedBox(height: USpace.base),
      UPasswordField(
        controller: _confirmPwCtrl,
        label: 'Konfirmasi Password',
        hint: 'Ulangi password baru',
        onSubmitted: (_) => _saving ? null : _savePassword(),
      ),
      const SizedBox(height: USpace.lg),
      UPrimaryButton(
        label: 'Simpan Password Baru',
        loading: _saving,
        onPressed: _saving ? null : _savePassword,
        icon: Icons.save_rounded,
      ),
    ]);
  }
}
