import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ciftlik_yonetim/core/services/hesap_yasam_dongusu.dart';

/// Saklama suresi hesabi: yanlis hesaplanirsa ya veri erken siliniyor
/// ya da hic silinmiyor. Ikisi de sessizce olur, bu yuzden test var.
void main() {
  Timestamp gunOnce(num gun) => Timestamp.fromDate(
        DateTime.now().subtract(Duration(minutes: (gun * 24 * 60).round())),
      );

  group('Saklama suresi', () {
    test('15 gun sabiti panelle ayni', () {
      expect(HesapYasamDongusu.saklamaGunu, 15);
    });

    test('yeni silinen kayit icin sure dolmamis', () {
      expect(HesapYasamDongusu.suresiDoldu(gunOnce(0)), isFalse);
      expect(HesapYasamDongusu.suresiDoldu(gunOnce(14)), isFalse);
    });

    test('15 gunu gecince sure dolmus', () {
      expect(HesapYasamDongusu.suresiDoldu(gunOnce(15.1)), isTrue);
      expect(HesapYasamDongusu.suresiDoldu(gunOnce(40)), isTrue);
    });

    test('isaret yoksa sure dolmus sayilmaz', () {
      expect(HesapYasamDongusu.suresiDoldu(null), isFalse);
      expect(HesapYasamDongusu.suresiDoldu('cop'), isFalse);
    });

    test('kalan gun geri sayiyor', () {
      expect(HesapYasamDongusu.kalanGun(gunOnce(0)), 15);
      expect(HesapYasamDongusu.kalanGun(gunOnce(10)), 5);
      expect(HesapYasamDongusu.kalanGun(null), isNull);
    });

    test('sure dolduktan sonra kalan gun negatife dusmez', () {
      expect(HesapYasamDongusu.kalanGun(gunOnce(100)), 0);
    });

    test('DateTime de kabul ediliyor', () {
      final d = DateTime.now().subtract(const Duration(days: 20));
      expect(HesapYasamDongusu.suresiDoldu(d), isTrue);
    });
  });

  group('Durum sabitleri', () {
    test('panelin bekledigi degerler', () {
      expect(HesapYasamDongusu.durumSilinecek, 'pendingDelete');
      expect(HesapYasamDongusu.durumDonduruldu, 'frozen');
      expect(HesapYasamDongusu.durumAktif, 'active');
      expect(HesapYasamDongusu.nedenHesap, 'ownerAccount');
      expect(HesapYasamDongusu.nedenCiftlik, 'owner');
    });
  });
}
