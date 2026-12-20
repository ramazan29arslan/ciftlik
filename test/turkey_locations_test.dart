import 'package:flutter_test/flutter_test.dart';
import 'package:ciftlik_yonetim/core/constants/turkey_locations.dart';

void main() {
  group('TurkeyLocations', () {
    test('81 il var', () {
      expect(TurkeyLocations.provinces.length, 81);
    });

    test('973 ilce var — resmi sayi', () {
      final toplam = TurkeyLocations.districtsByProvince.values
          .fold<int>(0, (a, b) => a + b.length);
      expect(toplam, 973);
    });

    test('hicbir il ilcesiz degil', () {
      final bos = TurkeyLocations.districtsByProvince.entries
          .where((e) => e.value.isEmpty)
          .map((e) => e.key);
      expect(bos, isEmpty);
    });

    test('buyuksehir olmayan ilde Merkez var', () {
      // Bayburt buyuksehir degil: merkezi "Merkez" olarak secilebilmeli.
      expect(TurkeyLocations.districtsOf('Bayburt'), contains('Merkez'));
      expect(TurkeyLocations.districtsOf('Kırıkkale'), contains('Merkez'));
    });

    test('buyuksehirde Merkez yok — ilceler adli', () {
      expect(TurkeyLocations.districtsOf('Ankara'), isNot(contains('Merkez')));
      expect(TurkeyLocations.districtsOf('Ankara'), contains('Çankaya'));
      expect(TurkeyLocations.districtsOf('İstanbul'), contains('Kadıköy'));
    });

    test('ilce listesinde yineleme yok', () {
      for (final e in TurkeyLocations.districtsByProvince.entries) {
        expect(e.value.toSet().length, e.value.length, reason: e.key);
      }
    });

    test('bilinmeyen il bos liste doner, patlamaz', () {
      expect(TurkeyLocations.districtsOf('Olmayan İl'), isEmpty);
    });

    test('yakit fiyati icin il adlari panelin bekledigi yazimda', () {
      // Panel il anahtarini Turkce harfleri duzleyerek uretiyor
      // (İstanbul -> ISTANBUL). Yazim bozulursa fiyat eslesmez.
      expect(TurkeyLocations.provinces, contains('İstanbul'));
      expect(TurkeyLocations.provinces, contains('Afyonkarahisar'));
      expect(TurkeyLocations.provinces, contains('Şanlıurfa'));
    });
  });
}
