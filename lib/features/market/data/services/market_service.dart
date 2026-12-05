import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../domain/entities/listing.dart';
import '../models/listing_model.dart';

/// Pazar ilanlari icin Firestore/Storage erisimi.
///
/// `FirestoreService` kullanilmiyor: o servis her seyi
/// `farms/{farmId}/...` altina yazar, ilanlar ise butun kullanicilarin
/// gordugu **global** `listings` koleksiyonunda durur.
class MarketService {
  MarketService({FirebaseFirestore? db, FirebaseStorage? storage})
    : _db = db ?? FirebaseFirestore.instance,
      _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('listings');

  /// En yeni ilanlar. Filtreleme istemci tarafinda yapiliyor: tek bir
  /// `orderBy(createdAt)` sorgusu bilesik indeks gerektirmez, boylece
  /// yeni bir filtre eklendiginde Firestore'a indeks yuklemek gerekmez.
  Stream<List<ListingModel>> streamRecent({int limit = 400}) {
    return _col
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (s) => s.docs
              .map((d) => ListingModel.fromFirestore(d.data(), d.id))
              .toList(),
        );
  }

  /// Kullanicinin kendi ilanlari — kaldirilmis/satilmis olanlar dahil.
  Stream<List<ListingModel>> streamMine(String userId) {
    return _col.where('sellerUserId', isEqualTo: userId).snapshots().map((s) {
      final list = s.docs
          .map((d) => ListingModel.fromFirestore(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// `createdAt` bilerek sunucu zaman damgasi degil: `serverTimestamp()`
  /// sunucu onaylayana kadar yerel onbellekte null kalir, bu da
  /// `orderBy(createdAt)` listesinde yeni ilanin bir an en alta
  /// dusmesine yol aciyordu.
  Future<void> create(ListingModel listing) {
    return _col.doc(listing.id).set({
      ...listing.toJson(),
      'createdAt': Timestamp.fromDate(listing.createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> update(ListingModel listing) {
    final data = listing.toJson()
      ..remove('viewCount') // baskasinin artirdigi sayaci ezmeyelim
      ..['updatedAt'] = FieldValue.serverTimestamp();
    return _col.doc(listing.id).update(data);
  }

  Future<void> setStatus(String listingId, ListingStatus status) {
    return _col.doc(listingId).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> delete(ListingModel listing) async {
    await _col.doc(listing.id).delete();
    await _deletePhotos(listing.sellerUserId, listing.id);
  }

  /// Goruntulenme sayaci. Ilan sahibi degilsek de artabilmesi icin
  /// kurallarda sadece bu alanin degismesine izin veriliyor.
  Future<void> incrementView(String listingId) async {
    try {
      await _col.doc(listingId).update({'viewCount': FieldValue.increment(1)});
    } catch (_) {
      // Sayac kritik degil, hata kullaniciya gosterilmez.
    }
  }

  /// `fileName` her yuklemede farkli olmali: ilan duzenlenirken ayni
  /// indeks tekrar kullanilirsa eski fotograf uzerine yazilir ve hala
  /// listede duran eski URL bozulur.
  Future<String> uploadPhoto({
    required String userId,
    required String listingId,
    required String fileName,
    required File file,
  }) async {
    final ref = _storage.ref('listings/$userId/$listingId/$fileName');
    await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }

  Future<void> _deletePhotos(String userId, String listingId) async {
    try {
      final dir = await _storage.ref('listings/$userId/$listingId').listAll();
      for (final item in dir.items) {
        await item.delete();
      }
    } catch (_) {
      // Fotograf yoksa veya silinemezse ilan yine de kaldirildi.
    }
  }
}
