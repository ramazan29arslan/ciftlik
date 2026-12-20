import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities/report.dart';

/// Sikayet gonderimi.
///
/// Guvenlik kurallari bu koleksiyona yalnizca olusturma izni veriyor:
/// kullanici kendi sikayetini bile geri okuyamiyor. Sikayet eden kisinin
/// kimligi sikayet edilene sizmamali.
class ReportService {
  ReportService({FirebaseFirestore? db, FirebaseAuth? auth})
    : _db = db ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  static const String collection = 'reports';

  /// Ayni kullanicinin ayni hedefi tekrar tekrar sikayet etmesini
  /// engelleyemiyoruz (okuma izni yok), bu yuzden panelde ayni hedefe
  /// gelen sikayetler gruplanıyor.
  Future<void> gonder({
    required ReportTargetType targetType,
    required String targetId,
    String? targetOwnerId,
    required ReportReason reason,
    String? detail,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Şikayet göndermek için giriş yapmalısınız.');
    }

    final temizDetay = detail?.trim();
    if (reason.aciklamaZorunlu &&
        (temizDetay == null || temizDetay.length < 10)) {
      throw ArgumentError(
        'Bu sebep için en az 10 karakterlik açıklama gerekli.',
      );
    }

    final report = Report(
      id: '',
      targetType: targetType,
      targetId: targetId,
      targetOwnerId: targetOwnerId,
      reason: reason,
      detail: temizDetay?.isEmpty ?? true ? null : temizDetay,
      reporterId: user.uid,
      reporterEmail: user.email,
      reporterName: user.displayName,
      createdAt: DateTime.now(),
    );

    await _db.collection(collection).add({
      ...report.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
