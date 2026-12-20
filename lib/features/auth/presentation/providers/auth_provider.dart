import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/entities/app_user.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

final currentUserProvider = Provider<AppUser?>((ref) {
  return ref.watch(authStateProvider).value;
});

final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(currentUserProvider)?.uid;
});

// ── OTP kayıt akışı için geçici durum ────────────────────────────────────────

/// Kod doğrulanana kadar elde tutulan kayıt bilgileri.
///
/// Kodun kendisi BİLEREK burada yok: üretimi ve karşılaştırması panelde.
/// Kod istemcide dursaydı doğrulamayı atlamak tek satırlık iş olurdu.
/// `expiresAt` yalnızca arayüzdeki geri sayım için — asıl süre denetimi
/// de panelde yapılıyor.
class OtpPendingData {
  final String email;
  final String name;
  final String password;
  final DateTime expiresAt;

  /// Kayit ekraninda secilen il ve ilce.
  ///
  /// Hesap ancak kod dogrulandiktan sonra olusuyor, profil belgesi de o
  /// zaman yaziliyor; secim o ana kadar burada bekliyor.
  final String il;
  final String? ilce;

  OtpPendingData({
    required this.email,
    required this.name,
    required this.password,
    required this.expiresAt,
    required this.il,
    this.ilce,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

final otpPendingProvider = StateProvider<OtpPendingData?>((ref) => null);
