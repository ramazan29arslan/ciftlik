import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// Kullanicinin il ve ilcesi.
class KullaniciKonumu {
  final String? il;
  final String? ilce;

  const KullaniciKonumu({this.il, this.ilce});

  bool get eksik => il == null || il!.trim().isEmpty;

  /// "Konya / Cumra" — ilce yoksa yalniz il.
  String get etiket {
    if (eksik) return '';
    final i = ilce?.trim();
    return (i == null || i.isEmpty) ? il!.trim() : '${il!.trim()} / $i';
  }
}

/// Kullanicinin il/ilce bilgisini `userProfiles` belgesinde tutar.
///
/// Kayit sirasinda soruluyor. Il, yakit fiyatinin hangi ile gore
/// alinacagini belirliyor; ilce simdilik yalniz bilgi olarak duruyor
/// (Petrol Ofisi ilce bazli fiyat vermiyor, il bazli veriyor).
///
/// Firebase Auth bu alanlari tutmuyor, profil belgesi tek yer.
class KonumProfili {
  const KonumProfili._();

  static const _koleksiyon = 'userProfiles';

  static DocumentReference<Map<String, dynamic>>? _belge() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection(_koleksiyon).doc(uid);
  }

  /// Girisli kullanicinin konumunu yazar.
  ///
  /// Hatayi yukari veriyor: kayit akisinda konum sorulup kaydedilemezse
  /// kullanici bunu bilmeli, sessizce kaybolmamali.
  static Future<void> kaydet({required String il, String? ilce}) async {
    final belge = _belge();
    if (belge == null) return;
    await belge.set({
      'il': il.trim(),
      'ilce': ilce?.trim(),
      'konumGuncellendi': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Girisli kullanicinin konumunu okur. Okunamazsa bos doner.
  ///
  /// Burada hata yutuluyor: konum okunamadiginda uygulama calismaya devam
  /// etmeli, yalniz ile bagli fiyat guncellemesi atlanir.
  static Future<KullaniciKonumu> oku() async {
    final belge = _belge();
    if (belge == null) return const KullaniciKonumu();
    try {
      final veri = (await belge.get()).data();
      return KullaniciKonumu(
        il: veri?['il'] as String?,
        ilce: veri?['ilce'] as String?,
      );
    } catch (e) {
      debugPrint('Konum okunamadı: $e');
      return const KullaniciKonumu();
    }
  }
}
