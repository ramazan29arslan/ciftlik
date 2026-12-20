import 'package:ciftlik_yonetim/core/services/yakit_fiyat_servisi.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('YakitDegisim.arasinda', () {
    test('artisi lira ve yuzde olarak hesaplar', () {
      final d = YakitDegisim.arasinda(80, 88)!;
      expect(d.fark, closeTo(8, 0.001));
      expect(d.yuzde, closeTo(10, 0.001));
      expect(d.artti, isTrue);
    });

    test('dususu negatif verir', () {
      final d = YakitDegisim.arasinda(100, 90)!;
      expect(d.fark, closeTo(-10, 0.001));
      expect(d.yuzde, closeTo(-10, 0.001));
      expect(d.artti, isFalse);
    });

    test('ayni fiyatta degismedi', () {
      expect(YakitDegisim.arasinda(87.1, 87.1)!.degismedi, isTrue);
    });

    // "Veri yok" ile "fiyat degismedi" ayni sey degil: ikisini de %0
    // gostermek kullaniciya yanlis bilgi verirdi.
    test('eksik fiyatta null doner, sifir degil', () {
      expect(YakitDegisim.arasinda(null, 88), isNull);
      expect(YakitDegisim.arasinda(80, null), isNull);
      expect(YakitDegisim.arasinda(0, 88), isNull);
    });
  });

  group('guneEnYakin', () {
    final liste = [
      GunlukYakit(gun: DateTime(2026, 12, 18), motorin: 86),
      GunlukYakit(gun: DateTime(2026, 12, 20), motorin: 87),
      GunlukYakit(gun: DateTime(2026, 12, 22), motorin: 88),
    ];

    test('tam gun varsa onu verir', () {
      expect(
        YakitGecmisServisi.guneEnYakin(liste, DateTime(2026, 12, 20))?.motorin,
        86 + 1,
      );
    });

    // Kullanici takvimden kayit olmayan bir gun secebiliyor; o gunun
    // bilinen son fiyati dogru cevap.
    test('kayit yoksa onceki gune duser', () {
      expect(
        YakitGecmisServisi.guneEnYakin(liste, DateTime(2026, 12, 21))?.motorin,
        87,
      );
    });

    test('ilk kayittan oncesi icin null', () {
      expect(
        YakitGecmisServisi.guneEnYakin(liste, DateTime(2026, 12, 17)),
        isNull,
      );
    });

    test('son kayittan sonrasi icin son kaydi verir', () {
      expect(
        YakitGecmisServisi.guneEnYakin(liste, DateTime(2027, 1, 5))?.motorin,
        88,
      );
    });

    test('bos listede null', () {
      expect(YakitGecmisServisi.guneEnYakin([], DateTime(2026, 12, 20)), isNull);
    });
  });

  group('GunlukYakit.tur', () {
    test('her tur dogru alani okur', () {
      const g = GunlukYakit4Test();
      expect(g.kayit.tur(YakitTuru.motorin), 87.1);
      expect(g.kayit.tur(YakitTuru.benzin), 76.0);
      expect(g.kayit.tur(YakitTuru.lpg), 46.59);
    });
  });

  group('YakitTuru adlari', () {
    test('kisa ad basliga sigacak kadar kisa', () {
      for (final t in YakitTuru.values) {
        expect(t.kisa.length, lessThanOrEqualTo(6), reason: t.name);
        expect(t.uzun, isNotEmpty);
      }
    });
  });
}

/// Testte tekrar yazmamak icin sabit bir kayit.
class GunlukYakit4Test {
  const GunlukYakit4Test();
  GunlukYakit get kayit => GunlukYakit(
    gun: DateTime(2026, 12, 20),
    benzin: 76.0,
    motorin: 87.1,
    lpg: 46.59,
  );
}
