import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/services/hesap_yasam_dongusu.dart';
import '../../domain/entities/app_user.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Stream<AppUser?> get authStateChanges => _auth.authStateChanges().map(
    (u) => u != null ? AppUser.fromFirebase(u) : null,
  );

  AppUser? get currentUser {
    final u = _auth.currentUser;
    return u != null ? AppUser.fromFirebase(u) : null;
  }

  Future<AppUser> signInWithEmail(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return AppUser.fromFirebase(cred.user!);
  }

  Future<AppUser> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (displayName != null && displayName.trim().isNotEmpty) {
      await cred.user!.updateDisplayName(displayName.trim());
    }
    // Brevo OTP doğrulaması yapıldığı için Firebase email doğrulaması gönderilmiyor
    return AppUser.fromFirebase(cred.user!);
  }

  Future<AppUser?> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final cred = await _auth.signInWithCredential(credential);
    return AppUser.fromFirebase(cred.user!);
  }

  Future<void> signOut() async {
    await Future.wait([_auth.signOut(), _googleSignIn.signOut()]);
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Kullanıcının hesap durumu: active / frozen / pendingDelete.
  ///
  /// Eskiden `users` koleksiyonundan okunuyordu; orada hiç belge yoktu ve
  /// yönetim paneli de orayı görmüyordu. Tek kaynak artık `userProfiles`.
  Future<String?> getUserAccountStatus(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('userProfiles')
          .doc(uid)
          .get();
      return doc.data()?['accountStatus'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Hesabı dondur ve çıkış yap. Veri silinmez.
  Future<void> freezeAccount(String uid) async {
    await HesapYasamDongusu().hesapDondur(uid);
    await signOut();
  }

  /// Hesabı silinmek üzere işaretle ve çıkış yap.
  ///
  /// Veriler [HesapYasamDongusu.saklamaGunu] gün saklanır; bu süre içinde
  /// tekrar giriş yapılırsa hesap ve hesapla birlikte kapanan çiftlikler
  /// geri gelir.
  Future<void> requestAccountDeletion(String uid) async {
    await HesapYasamDongusu().hesapSilmeyiBaslat(uid);
    await signOut();
  }

  /// Donmuş ya da silinmek üzere işaretlenmiş hesabı geri aç.
  Future<void> reactivateAccount(String uid) async {
    await HesapYasamDongusu().giristeGeriAl(uid);
  }

  /// Login sırasında bekleyen dondurma/silme isteğini geri alır.
  Future<AppUser> signInWithEmailChecked(String email, String password) async {
    final user = await signInWithEmail(email, password);
    await HesapYasamDongusu().giristeGeriAl(user.uid);
    return user;
  }

  String mapError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-posta veya şifre hatalı';
      case 'email-already-in-use':
        return 'Bu e-posta zaten kayıtlı';
      case 'weak-password':
        return 'Şifre en az 6 karakter olmalı';
      case 'invalid-email':
        return 'Geçersiz e-posta adresi';
      case 'too-many-requests':
        return 'Çok fazla deneme. Lütfen bekleyin';
      case 'user-disabled':
        return 'Hesabınız dondurulmuş veya silinmiştir. Destek için iletişime geçin.';
      case 'network-request-failed':
        return 'İnternet bağlantısı yok';
      default:
        return 'Bir hata oluştu. Tekrar deneyin';
    }
  }
}
