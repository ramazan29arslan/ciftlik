import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import '../models/farm_models.dart';
import 'hesap_yasam_dongusu.dart';

class FarmService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Koleksiyon yolları ─────────────────────────────────
  DocumentReference _farmDoc(String farmId) =>
      _db.collection('farms').doc(farmId);
  CollectionReference _members(String farmId) =>
      _farmDoc(farmId).collection('members');

  // ── Çiftlik oluştur ────────────────────────────────────
  Future<String> createFarm({
    required String name,
    required String ownerId,
    required String ownerEmail,
    required String ownerName,
  }) async {
    final farmRef = _db.collection('farms').doc();
    final farmId = farmRef.id;
    final batch = _db.batch();

    batch.set(farmRef, {
      'name': name.trim(),
      'ownerId': ownerId,
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.set(_members(farmId).doc(ownerId), {
      'role': FarmRole.owner.name,
      'displayName': ownerName,
      'email': ownerEmail,
      'joinedAt': FieldValue.serverTimestamp(),
      'addedBy': ownerId,
    });

    batch.set(_db.collection('userProfiles').doc(ownerId), {
      'activeFarmId': farmId,
      'farmIds': FieldValue.arrayUnion([farmId]),
      'displayName': ownerName,
      'email': ownerEmail,
    }, SetOptions(merge: true));

    await batch.commit();
    return farmId;
  }

  // ── Davet kodu oluştur ─────────────────────────────────
  Future<String> createInviteCode({
    required String farmId,
    required String farmName,
    required String createdBy,
    FarmRole role = FarmRole.member,
    int? maxUses,
    DateTime? expiresAt,
  }) async {
    final code = _generateCode();
    await _db.collection('farmInvites').doc(code).set({
      'farmId': farmId,
      'farmName': farmName,
      'createdBy': createdBy,
      'role': role.name,
      'usedCount': 0,
      'maxUses': maxUses,
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt) : null,
      'status': 'active',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return code;
  }

  // ── Davet kodu ile katıl ───────────────────────────────
  Future<void> joinWithCode({
    required String code,
    required String userId,
    required String userEmail,
    required String displayName,
  }) async {
    final inviteDoc = await _db
        .collection('farmInvites')
        .doc(code.trim().toUpperCase())
        .get();
    if (!inviteDoc.exists) throw Exception('Geçersiz davet kodu');

    final invite = FarmInvite.fromFirestore(inviteDoc.data()!, inviteDoc.id);
    if (!invite.isActive) throw Exception('Bu davet kodu artık geçerli değil');

    // Kullanıcının zaten üyesi olup olmadığını kontrol et
    final memberDoc = await _members(invite.farmId).doc(userId).get();
    if (memberDoc.exists) throw Exception('Bu çiftliğe zaten üyesiniz');

    // Kullanıcının kaç çiftliği var?
    final profileDoc = await _db.collection('userProfiles').doc(userId).get();
    final farmIds = List<String>.from(profileDoc.data()?['farmIds'] ?? []);

    if (farmIds.isNotEmpty) {
      // Birden fazla çiftlik → yönetim panelinden onay gerekli
      final onceki = await _db
          .collection('multiFarmRequests')
          .where('userId', isEqualTo: userId)
          .get();
      final bekleyenVar = onceki.docs.any(
        (d) =>
            d.data()['farmId'] == invite.farmId &&
            d.data()['status'] == 'pending',
      );
      if (bekleyenVar) {
        throw MultiFarmRequestedException(
          '"${invite.farmName}" için isteğiniz zaten onay bekliyor. '
          'Sonucu bildirimlerde ve Çiftlik Üyeleri sayfasında göreceksiniz.',
        );
      }

      await _db.collection('multiFarmRequests').add({
        'userId': userId,
        'userEmail': userEmail,
        'userName': displayName,
        'farmId': invite.farmId,
        'farmName': invite.farmName,
        'inviteCode': code.trim().toUpperCase(),
        'role': invite.role.name,
        'status': 'pending',
        'requestedAt': FieldValue.serverTimestamp(),
      });
      throw MultiFarmRequestedException(
        'Birden fazla çiftliğe katılmak için yönetici onayı gerekiyor. '
        'İsteğiniz iletildi; sonucu bildirimlerde ve Çiftlik Üyeleri '
        'sayfasında göreceksiniz.',
      );
    }

    await _addUserToFarm(
      farmId: invite.farmId,
      userId: userId,
      userEmail: userEmail,
      displayName: displayName,
      role: invite.role,
      addedBy: invite.createdBy,
      makeActive: true,
      inviteCode: invite.code,
    );
  }

  // ── Üye ekle (doğrudan — onay sonrası kullanılır) ──────
  /// [inviteCode] verilirse kullanılan kod profile yazılır ve davetin
  /// sayacı artırılır. Üçü aynı toplu yazımda olmak zorunda: güvenlik
  /// kuralları üyeliği ancak kodu profilde görüp sayacın arttığını
  /// doğrulayınca kabul ediyor (firestore.rules, `davetleKatiliyor`).
  ///
  /// Kod üyelik belgesine yazılmıyor, çünkü onu çiftliğin bütün üyeleri
  /// okuyabiliyor.
  Future<void> _addUserToFarm({
    required String farmId,
    required String userId,
    required String userEmail,
    required String displayName,
    required FarmRole role,
    required String addedBy,
    bool makeActive = false,
    String? inviteCode,
  }) async {
    final batch = _db.batch();

    batch.set(_members(farmId).doc(userId), {
      'role': role.name,
      'displayName': displayName,
      'email': userEmail,
      'joinedAt': FieldValue.serverTimestamp(),
      'addedBy': addedBy,
    });

    final profileUpdate = <String, dynamic>{
      'farmIds': FieldValue.arrayUnion([farmId]),
      'displayName': displayName,
      'email': userEmail,
    };
    if (makeActive) profileUpdate['activeFarmId'] = farmId;
    if (inviteCode != null) profileUpdate['lastInviteCode'] = inviteCode;

    batch.set(
      _db.collection('userProfiles').doc(userId),
      profileUpdate,
      SetOptions(merge: true),
    );

    if (inviteCode != null) {
      batch.update(_db.collection('farmInvites').doc(inviteCode), {
        'usedCount': FieldValue.increment(1),
      });
    }

    await batch.commit();
  }

  // ── Süper admin: isteği onayla ─────────────────────────
  Future<void> approveMultiFarmRequest(String requestId) async {
    final reqDoc = await _db
        .collection('multiFarmRequests')
        .doc(requestId)
        .get();
    if (!reqDoc.exists) throw Exception('İstek bulunamadı');

    final req = MultiFarmRequest.fromFirestore(reqDoc.data()!, reqDoc.id);
    if (req.status != 'pending') throw Exception('Bu istek zaten işlenmiş');

    await _addUserToFarm(
      farmId: req.farmId,
      userId: req.userId,
      userEmail: req.userEmail,
      displayName: req.userName,
      role: req.role,
      addedBy: 'superAdmin',
      makeActive: false,
    );

    if (req.inviteCode != null) {
      await _db.collection('farmInvites').doc(req.inviteCode).update({
        'usedCount': FieldValue.increment(1),
      });
    }

    await reqDoc.reference.update({
      'status': 'approved',
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }

  // ── Süper admin: isteği reddet ─────────────────────────
  Future<void> rejectMultiFarmRequest(String requestId) async {
    await _db.collection('multiFarmRequests').doc(requestId).update({
      'status': 'rejected',
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }

  // ── Üye rolünü değiştir ────────────────────────────────
  Future<void> updateMemberRole(
    String farmId,
    String userId,
    FarmRole role,
  ) async {
    await _members(farmId).doc(userId).update({'role': role.name});
  }

  // ── Üyeyi çıkar ───────────────────────────────────────
  /// Üyeliği siler ve çiftliği o kişinin listesinden düşürür.
  ///
  /// Güvenlik kuralı, başkasının profilinde yalnızca bu çiftliğin
  /// `farmIds` kaydını silmeye izin veriyor; `activeFarmId`'yi
  /// uygulama geçersiz sayıyor ([UserProfile.gecerliCiftlikId]).
  Future<void> removeMember(String farmId, String userId) async {
    final batch = _db.batch();
    batch.delete(_members(farmId).doc(userId));
    batch.set(_db.collection('userProfiles').doc(userId), {
      'farmIds': FieldValue.arrayRemove([farmId]),
    }, SetOptions(merge: true));
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
      // Profil yazılamıyorsa üyelik yine de silinebilmeli: kişi kendi
      // profilinden çiftliği silmiş ya da profili hiç kalmamış olabilir.
      // Erişimi veren üyelik belgesi; kimse kendini çıkarılamaz
      // yapamasın. Yetki gerçekten yoksa bu silme de reddedilir.
      await _members(farmId).doc(userId).delete();
    }
  }

  // ── Çiftlikten ayrıl (kendi isteğiyle) ────────────────
  Future<void> leaveFarm(String userId, String farmId) async {
    final batch = _db.batch();
    batch.delete(_members(farmId).doc(userId));
    batch.set(_db.collection('userProfiles').doc(userId), {
      'farmIds': FieldValue.arrayRemove([farmId]),
      'activeFarmId': FieldValue.delete(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  // ── Aktif çiftliği değiştir ────────────────────────────
  Future<void> setActiveFarm(String userId, String farmId) async {
    await _db.collection('userProfiles').doc(userId).update({
      'activeFarmId': farmId,
    });
  }

  // ── Çiftliği sil (sadece sahip) ───────────────────────
  /// Çiftliği silinmek üzere işaretler.
  ///
  /// Belge hemen silinmiyor; [HesapYasamDongusu.saklamaGunu] gün silme
  /// kuyruğunda bekliyor ve geri alınabiliyor. Süre dolunca sunucudaki
  /// temizlik görevi çiftliği alt koleksiyonlarıyla birlikte siliyor.
  ///
  /// Eski sürüm çiftlik belgesini doğrudan siliyordu ama hayvan, araç,
  /// stok gibi alt koleksiyonlara dokunmuyordu: o kayıtlar erişilemez
  /// biçimde veritabanında kalıyordu. Alt koleksiyonlar istemciden
  /// güvenle silinemez (yarıda kalırsa yine artık veri olur), bu yüzden
  /// kalıcı silme sunucuya ait.
  Future<void> deleteFarm(String farmId, String ownerId) async {
    final membersSnap = await _members(farmId).get();

    final toplu = _db.batch();

    toplu.set(_farmDoc(farmId), {
      'deletedAt': FieldValue.serverTimestamp(),
      'deletedBy': ownerId,
      'deleteReason': HesapYasamDongusu.nedenCiftlik,
    }, SetOptions(merge: true));

    toplu.set(_db.collection('userProfiles').doc(ownerId), {
      'farmIds': FieldValue.arrayRemove([farmId]),
      'activeFarmId': FieldValue.delete(),
    }, SetOptions(merge: true));

    await toplu.commit();

    // Üyelerin listesinden hemen düşsün: silinmiş çiftlik kimsenin
    // ekranında durmamalı. Geri alınırsa üyelikler zaten duruyor.
    //
    // Her profil ayrı yazılıyor: tek bir üyenin profili yazılamadı diye
    // çiftliğin silinmesi geri dönmesin. Kalan kayıtları 15 gün sonra
    // sunucudaki temizlik görevi siliyor.
    await Future.wait([
      for (final uye in membersSnap.docs)
        if (uye.id != ownerId)
          _db
              .collection('userProfiles')
              .doc(uye.id)
              .set({
                'farmIds': FieldValue.arrayRemove([farmId]),
              }, SetOptions(merge: true))
              .catchError(
                (Object e) => debugPrint('Üye listesi güncellenemedi: $e'),
              ),
    ]);

    // Davet kodları hemen kapansın; silinmiş çiftliğe katılım olmamalı.
    final invitesSnap = await _db
        .collection('farmInvites')
        .where('farmId', isEqualTo: farmId)
        .get();
    if (invitesSnap.docs.isNotEmpty) {
      final inviteBatch = _db.batch();
      for (final doc in invitesSnap.docs) {
        inviteBatch.update(doc.reference, {'status': 'expired'});
      }
      await inviteBatch.commit();
    }
  }

  /// Silme kuyruğundaki çiftliği geri al. Süre dolmuşsa reddeder.
  Future<void> restoreFarm(String farmId) async {
    final snap = await _farmDoc(farmId).get();
    final veri = snap.data() as Map<String, dynamic>?;
    if (veri == null || veri['deletedAt'] == null) return;
    if (HesapYasamDongusu.suresiDoldu(veri['deletedAt'])) {
      throw Exception('Bu çiftliğin saklama süresi doldu, geri alınamaz.');
    }

    final membersSnap = await _members(farmId).get();
    final toplu = _db.batch();

    toplu.set(_farmDoc(farmId), {
      'deletedAt': FieldValue.delete(),
      'deletedBy': FieldValue.delete(),
      'deleteReason': FieldValue.delete(),
    }, SetOptions(merge: true));

    for (final uye in membersSnap.docs) {
      toplu.set(_db.collection('userProfiles').doc(uye.id), {
        'farmIds': FieldValue.arrayUnion([farmId]),
      }, SetOptions(merge: true));
    }

    await toplu.commit();
  }

  /// Kullanıcının silme kuyruğundaki çiftlikleri.
  Future<List<FarmInfo>> silinmeyiBekleyenler(String userId) async {
    final snap = await _db
        .collection('farms')
        .where('deletedBy', isEqualTo: userId)
        .get();
    return snap.docs
        .where((d) => d.data()['deletedAt'] != null)
        .where((d) => !HesapYasamDongusu.suresiDoldu(d.data()['deletedAt']))
        .map((d) => FarmInfo.fromFirestore(d.data(), d.id))
        .toList();
  }

  // ── Davet kodunu iptal et ──────────────────────────────
  Future<void> deactivateInvite(String code) async {
    await _db.collection('farmInvites').doc(code).update({'status': 'expired'});
  }

  // ── Çiftlik adını güncelle ─────────────────────────────
  Future<void> renameFarm(String farmId, String newName) async {
    await _farmDoc(farmId).update({'name': newName.trim()});
    // Davet kodlarındaki farmName'i de güncelle
    final invitesSnap = await _db
        .collection('farmInvites')
        .where('farmId', isEqualTo: farmId)
        .where('status', isEqualTo: 'active')
        .get();
    if (invitesSnap.docs.isNotEmpty) {
      final batch = _db.batch();
      for (final doc in invitesSnap.docs) {
        batch.update(doc.reference, {'farmName': newName.trim()});
      }
      await batch.commit();
    }
  }

  // ── Streamler ──────────────────────────────────────────
  Stream<UserProfile?> userProfileStream(String userId) {
    return _db
        .collection('userProfiles')
        .doc(userId)
        .snapshots()
        .map(
          (snap) => snap.exists
              ? UserProfile.fromFirestore(snap.data()!, snap.id)
              : null,
        );
  }

  // Silme / geçiş sırasında izin hatalarını sessizce null'a çevir
  Stream<FarmInfo?> farmStream(String farmId) async* {
    try {
      await for (final snap in _farmDoc(farmId).snapshots()) {
        final veri = snap.data() as Map<String, dynamic>?;
        // Silme kuyruğundaki çiftlik yokmuş gibi davranır.
        yield snap.exists && veri != null && veri['deletedAt'] == null
            ? FarmInfo.fromFirestore(veri, snap.id)
            : null;
      }
    } catch (_) {
      yield null;
    }
  }

  Stream<List<FarmMember>> farmMembersStream(String farmId) async* {
    try {
      await for (final snap in _members(farmId).snapshots()) {
        yield snap.docs
            .map(
              (d) => FarmMember.fromFirestore(
                d.data() as Map<String, dynamic>,
                d.id,
              ),
            )
            .toList();
      }
    } catch (_) {
      yield <FarmMember>[];
    }
  }

  Stream<List<FarmInvite>> farmInvitesStream(String farmId) async* {
    try {
      await for (final snap
          in _db
              .collection('farmInvites')
              .where('farmId', isEqualTo: farmId)
              .where('status', isEqualTo: 'active')
              .snapshots()) {
        yield snap.docs
            .map((d) => FarmInvite.fromFirestore(d.data(), d.id))
            .toList();
      }
    } catch (_) {
      yield <FarmInvite>[];
    }
  }

  Stream<List<MultiFarmRequest>> pendingRequestsStream() {
    return _db
        .collection('multiFarmRequests')
        .where('status', isEqualTo: 'pending')
        .orderBy('requestedAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => MultiFarmRequest.fromFirestore(d.data(), d.id))
              .toList(),
        );
  }

  /// Kullanıcının kendi çok-çiftlik istekleri, en yenisi başta.
  ///
  /// Sıralama istemcide: sunucuda yapılsaydı bu sorgu için ayrıca bir
  /// bileşik dizin yayınlamak gerekirdi, kişi başına istek ise birkaç tane.
  Stream<List<MultiFarmRequest>> myRequestsStream(String userId) {
    return _db
        .collection('multiFarmRequests')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map(
          (snap) =>
              snap.docs
                  .map((d) => MultiFarmRequest.fromFirestore(d.data(), d.id))
                  .toList()
                ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt)),
        );
  }

  Future<List<FarmInfo>> getUserFarms(List<String> farmIds) async {
    if (farmIds.isEmpty) return [];
    // Üyelikten çıkarılmış bir çiftlik listede kalmış olabilir; okunamayan
    // tek çiftlik yüzünden öbürleri de kaybolmasın.
    final docs = await Future.wait(
      farmIds.map<Future<DocumentSnapshot?>>((id) async {
        try {
          return await _farmDoc(id).get();
        } on FirebaseException {
          return null;
        }
      }),
    );
    final sonuc = <FarmInfo>[];
    for (final d in docs) {
      if (d == null) continue;
      final veri = d.data() as Map<String, dynamic>?;
      if (!d.exists || veri == null) continue;
      if (veri['deletedAt'] != null) continue; // silme kuyruğundakiler gelmesin
      sonuc.add(FarmInfo.fromFirestore(veri, d.id));
    }
    return sonuc;
  }

  // ── Yardımcı ───────────────────────────────────────────
  String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random.secure();
    return List.generate(8, (_) => chars[rng.nextInt(chars.length)]).join();
  }
}
