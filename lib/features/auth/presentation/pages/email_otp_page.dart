import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/otp_email_service.dart';
import '../../../../core/di/settings_provider.dart';
import '../providers/auth_provider.dart';

class EmailOtpPage extends ConsumerStatefulWidget {
  const EmailOtpPage({super.key});

  @override
  ConsumerState<EmailOtpPage> createState() => _EmailOtpPageState();
}

class _EmailOtpPageState extends ConsumerState<EmailOtpPage> {
  final _controllers = List.generate(6, (_) => TextEditingController());
  final _focusNodes = List.generate(6, (_) => FocusNode());

  bool _isVerifying = false;
  bool _isResending = false;
  String? _errorMessage;

  // Geri sayım
  Timer? _countdownTimer;
  int _secondsLeft = 600; // 10 dakika

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    for (final c in _controllers) c.dispose();
    for (final f in _focusNodes) f.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _secondsLeft = 600;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        t.cancel();
        if (mounted) {
          setState(() => _errorMessage = 'Kod süresi doldu. Yeni kod isteyin.');
        }
      }
    });
  }

  String get _timeLabel {
    final m = _secondsLeft ~/ 60;
    final s = _secondsLeft % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get _enteredCode => _controllers.map((c) => c.text).join();

  void _onDigitEntered(int index, String value) {
    if (value.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.length == 6) {
      // Pano yapıştırma — 6 haneyi dağıt
      for (var i = 0; i < 6 && i < value.length; i++) {
        _controllers[i].text = value[i];
      }
      _focusNodes[5].requestFocus();
      _verify();
      return;
    }
    if (_enteredCode.length == 6) _verify();
  }

  void _onKeyEvent(int index, RawKeyEvent event) {
    if (event is RawKeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  Future<void> _verify() async {
    final pending = ref.read(otpPendingProvider);
    if (pending == null) {
      context.go(AppRoutes.login);
      return;
    }

    final entered = _enteredCode;
    if (entered.length < 6) {
      setState(() => _errorMessage = '6 haneli kodu eksiksiz girin');
      return;
    }

    if (pending.isExpired) {
      setState(() => _errorMessage = 'Kod süresi doldu. Yeni kod isteyin.');
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    // Karşılaştırma panelde: yanlış denemeler orada sayılıyor, beşinciden
    // sonra kod yanıyor. İstemci yalnızca evet/hayır alıyor.
    final dogru = await OtpEmailService.verifyOtp(
      email: pending.email,
      code: entered,
    );
    if (!mounted) return;
    if (!dogru) {
      setState(() {
        _isVerifying = false;
        _errorMessage = OtpEmailService.lastError;
      });
      for (final c in _controllers) c.clear();
      _focusNodes[0].requestFocus();
      return;
    }

    try {
      // Kod doğru → Firebase hesabı oluştur
      final repo = ref.read(authRepositoryProvider);
      await repo.signUpWithEmail(
        pending.email,
        pending.password,
        displayName: pending.name,
      );

      // Kayit ekraninda secilen il/ilce profile ve cihaza yaziliyor, sonra
      // o ilin yakit fiyati cekiliyor — kullanici ayarlara hic girmeden
      // dogru fiyatla basliyor.
      //
      // Hata yutuluyor: hesap olustu bile, konum yazilamadi diye kaydi
      // basarisiz gostermek yanlis olur. Yerel deger yazildigi icin
      // sonraki acilista konumuEslestir() profile tasiyor.
      try {
        final ayarlar = ref.read(settingsProvider.notifier);
        await ayarlar.konumuAyarla(il: pending.il, ilce: pending.ilce);
        await ayarlar.yakitiIldenGuncelle();
      } catch (e) {
        debugPrint('Konum/yakıt kaydedilemedi: $e');
      }

      // OTP state'ini temizle
      ref.read(otpPendingProvider.notifier).state = null;
      if (mounted) context.go(AppRoutes.dashboard);
    } on FirebaseAuthException catch (e) {
      setState(
        () => _errorMessage = ref.read(authRepositoryProvider).mapError(e),
      );
    } catch (_) {
      setState(() => _errorMessage = 'Hesap oluşturulamadı. Tekrar deneyin.');
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _resend() async {
    final pending = ref.read(otpPendingProvider);
    if (pending == null) return;

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    final sent = await OtpEmailService.sendOtp(
      toEmail: pending.email,
      toName: pending.name,
    );
    if (!mounted) return;

    if (!sent) {
      // Panel hız sınırını da buradan bildiriyor ("biraz bekleyin" gibi);
      // mesajı olduğu gibi gösteriyoruz.
      setState(() {
        _isResending = false;
        _errorMessage = OtpEmailService.lastError;
      });
      return;
    }

    // Süre yeniden başlıyor. Kodun kendisi istemcide tutulmuyor.
    ref.read(otpPendingProvider.notifier).state = OtpPendingData(
      email: pending.email,
      name: pending.name,
      password: pending.password,
      expiresAt: DateTime.now().add(const Duration(minutes: 10)),
      il: pending.il,
      ilce: pending.ilce,
    );

    for (final c in _controllers) c.clear();
    _focusNodes[0].requestFocus();
    _startCountdown();

    setState(() => _isResending = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Yeni kod e-postanıza gönderildi')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(otpPendingProvider);
    final email = pending?.email ?? '';
    final expired = _secondsLeft <= 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () {
            ref.read(otpPendingProvider.notifier).state = null;
            context.go(AppRoutes.login);
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.mark_email_read_outlined,
                  size: 38,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'E-posta Doğrulama',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$email adresine 6 haneli doğrulama kodu gönderildi.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // ── OTP Kutuları ──────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(6, (i) => _buildBox(i)),
              ),

              const SizedBox(height: 20),

              // ── Hata mesajı ───────────────────────────────────────────
              if (_errorMessage != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ── Geri sayım ────────────────────────────────────────────
              if (!expired) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 16,
                      color: _secondsLeft < 60
                          ? AppColors.error
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Kod $_timeLabel sonra geçersiz',
                      style: TextStyle(
                        fontSize: 13,
                        color: _secondsLeft < 60
                            ? AppColors.error
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ] else ...[
                const SizedBox(height: 24),
              ],

              // ── Doğrula butonu ────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (_isVerifying || expired) ? null : _verify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Doğrula ve Kayıt Ol',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),

              // ── Tekrar gönder ─────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 46,
                child: TextButton(
                  onPressed: _isResending ? null : _resend,
                  child: _isResending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Yeni Kod Gönder',
                          style: TextStyle(color: AppColors.primary),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBox(int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: SizedBox(
        width: 46,
        height: 56,
        child: RawKeyboardListener(
          focusNode: FocusNode(),
          onKey: (e) => _onKeyEvent(index, e),
          child: TextFormField(
            controller: _controllers[index],
            focusNode: _focusNodes[index],
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: index == 0 ? 6 : 1, // İlk kutuya yapıştırma için 6
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              counterText: '',
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: _controllers[index].text.isEmpty
                      ? AppColors.border
                      : AppColors.primary,
                  width: _controllers[index].text.isEmpty ? 1.5 : 2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 2,
                ),
              ),
              filled: true,
              fillColor: _controllers[index].text.isNotEmpty
                  ? AppColors.primarySurface
                  : AppColors.surface,
            ),
            onChanged: (v) {
              setState(() {});
              _onDigitEntered(index, v);
            },
          ),
        ),
      ),
    );
  }
}
