import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;

/// Kullanıcının hangi platformdan girdiğini `userProfiles` belgesine yazar.
///
/// Firebase Auth cihaz/işletim sistemi bilgisi tutmuyor; yönetim panelinde
/// platform sütununu gösterebilmek için bu veriyi uygulamanın kendisi
/// bildirmek zorunda.
class PlatformKaydi {
  const PlatformKaydi._();

  /// Panelin beklediği sabit anahtarlar.
  static String get ad {
    if (kIsWeb) return 'web';
    if (Platform.isIOS) return 'ios';
    if (Platform.isAndroid) return 'android';
    if (Platform.isWindows) return 'windows';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isLinux) return 'linux';
    return 'web';
  }

  /// "Version 18.2 (Build 22C150)" gibi. Web'de okunamıyor.
  static String? get surum {
    if (kIsWeb) return null;
    final s = Platform.operatingSystemVersion.trim();
    if (s.isEmpty) return null;
    return s.length > 120 ? s.substring(0, 120) : s;
  }

  /// Girişten sonra çağrılır.
  ///
  /// Hata sessizce yutulur: bu kayıt bir yan bilgi, yazılamaması kullanıcının
  /// uygulamayı kullanmasını engellememeli.
  static Future<void> yaz() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      await FirebaseFirestore.instance.collection('userProfiles').doc(uid).set({
        'lastPlatform': ad,
        'lastPlatformVersion': surum,
        'lastSeenAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Platform kaydı yazılamadı: $e');
    }
  }
}
