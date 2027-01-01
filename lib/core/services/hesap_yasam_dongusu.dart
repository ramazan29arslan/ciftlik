import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// Hesap ve çiftlik silme işlemlerinin ortak kuralları.
///
/// Hiçbir şey anında silinmiyor: silme isteği bir işaret bırakıyor,
/// veriler [saklamaGunu] gün boyunca duruyor. Kullanıcı bu süre içinde
/// tekrar giriş yaparsa hesabı ve hesabıyla birlikte işaretlenen
/// çiftlikleri geri geliyor. Süre dolunca sunucudaki temizlik görevi
/// kalıcı olarak siliyor.
///
/// Son silme kararını hep sunucu veriyor: istemci yalnız `deletedAt`
/// yazıyor, bitiş tarihini sunucu bu damgadan hesaplıyor. Böylece
/// cihazın saati yanlışsa ya da oynanmışsa süre değişmiyor.
class HesapYasamDongusu {
  HesapYasamDongusu({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Veriler kaç gün saklanıyor. Panelin SILME_BEKLEME_GUNU'yla aynı olmalı.
  static const int saklamaGunu = 15;

  static const String durumAktif = 'active';
  static const String durumDonduruldu = 'frozen';
  static const String durumSilinecek = 'pendingDelete';

  /// Çiftliği kullanıcı doğrudan sildi.
  static const String nedenCiftlik = 'owner';

  /// Çiftlik, sahibi hesabını sildiği için silindi.
  static const String nedenHesap = 'ownerAccount';

  DocumentReference<Map<String, dynamic>> _profil(String uid) =>
      _db.collection('userProfiles').doc(uid);

  // ── Hesap silme isteği ───────────────────────────────────

  /// Hesabı silinmek üzere işaretler ve sahibi olduğu, henüz
  /// devredilmemiş çiftlikleri de aynı işaretle kapatır.
  ///
  /// Çağıran taraf bundan sonra çıkış yapmalı.
  Future<void> hesapSilmeyiBaslat(String uid) async {
    // Sunucudan okunuyor: önbellekteki liste eksikse bir çiftlik açık
    // kalır. Bağlantı yoksa da burada hemen hata alıyoruz; aksi hâlde
    // yazma kuyrukta bekler ve kullanıcı hiçbir şey görmez.
    final sahipOlduklari = await _db
        .collection('farms')
        .where('ownerId', isEqualTo: uid)
        .get(const GetOptions(source: Source.server));

    final toplu = _db.batch();

    toplu.set(_profil(uid), {
      'accountStatus': durumSilinecek,
      'deletedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Sahip çiftliği devretmeden hesabını siliyorsa çiftlik de gider.
    for (final c in sahipOlduklari.docs) {
      if (c.data()['deletedAt'] != null) continue; // zaten silinmiş
      toplu.set(c.reference, {
        'deletedAt': FieldValue.serverTimestamp(),
        'deletedBy': uid,
        'deleteReason': nedenHesap,
      }, SetOptions(merge: true));
    }

    await toplu.commit();
  }

  /// Hesabı dondurur. Silmeden farkı: veriler hiç silinmez, çiftliklere
  /// dokunulmaz; kullanıcı girince kaldığı yerden devam eder.
  Future<void> hesapDondur(String uid) async {
    await _profil(uid).set({
      'accountStatus': durumDonduruldu,
      'frozenAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ── Girişte geri alma ────────────────────────────────────

  /// Her girişte çağrılır.
  ///
  /// Bekleme süresi dolmamış bir silme isteği varsa hesabı ve o istekle
  /// birlikte kapatılan çiftlikleri geri açar. Kullanıcının bilerek
  /// sildiği çiftlikler geri gelmez — yoksa çiftlik silmek imkânsız
  /// olurdu; onlar silme kuyruğundan tek tek geri alınıyor.
  ///
  /// Geri alma yapıldıysa true döner.
  Future<bool> giristeGeriAl(String uid) async {
    try {
      final snap = await _profil(uid).get();
      final veri = snap.data();
      if (veri == null) return false;

      final durum = veri['accountStatus'] as String?;
      if (durum != durumSilinecek && durum != durumDonduruldu) return false;

      if (durum == durumDonduruldu) {
        await _profil(uid).set({
          'accountStatus': durumAktif,
          'frozenAt': FieldValue.delete(),
          'reactivatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return true;
      }

      // Süre dolmuşsa dokunma: temizlik görevi silecek. Geri almak,
      // sunucunun silmek üzere olduğu veriyi diriltmek olurdu.
      if (suresiDoldu(veri['deletedAt'])) return false;

      // Tek `where`: iki eşitlik koşulu bileşik indeks isterdi.
      final adaylar = await _db
          .collection('farms')
          .where('deletedBy', isEqualTo: uid)
          .get();
      final birlikteKapananlar = adaylar.docs.where(
        (d) =>
            d.data()['ownerId'] == uid &&
            d.data()['deleteReason'] == nedenHesap &&
            d.data()['deletedAt'] != null,
      );

      final toplu = _db.batch();
      toplu.set(_profil(uid), {
        'accountStatus': durumAktif,
        'deletedAt': FieldValue.delete(),
        'reactivatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      for (final c in birlikteKapananlar) {
        toplu.set(c.reference, {
          'deletedAt': FieldValue.delete(),
          'deletedBy': FieldValue.delete(),
          'deleteReason': FieldValue.delete(),
        }, SetOptions(merge: true));
      }

      await toplu.commit();
      return true;
    } catch (e) {
      // Giriş akışını bu yüzden kesmeyelim.
      debugPrint('Girişte geri alma yapılamadı: $e');
      return false;
    }
  }

  // ── Süre hesabı ──────────────────────────────────────────

  /// `deletedAt` damgasından kalan gün. İşaret yoksa null.
  ///
  /// Yukarı yuvarlanıyor: silmenin hemen ardından "14 gün" yazmak
  /// yanıltıcı olur, kullanıcıya söz verilen süre 15 gün. Panel de
  /// aynı şekilde (Math.ceil) hesaplıyor.
  static int? kalanGun(Object? deletedAt) {
    final t = _tarih(deletedAt);
    if (t == null) return null;
    final bitis = t.add(const Duration(days: saklamaGunu));
    final kalanDakika = bitis.difference(DateTime.now()).inMinutes;
    if (kalanDakika <= 0) return 0;
    return (kalanDakika / (24 * 60)).ceil();
  }

  static bool suresiDoldu(Object? deletedAt) {
    final t = _tarih(deletedAt);
    if (t == null) return false;
    return DateTime.now().isAfter(t.add(const Duration(days: saklamaGunu)));
  }

  static DateTime? _tarih(Object? v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }
}
