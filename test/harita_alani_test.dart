import 'package:ciftlik_yonetim/core/models/harita_alani.dart';
import 'package:ciftlik_yonetim/core/services/konum_paylasimi.dart';
import 'package:ciftlik_yonetim/features/buildings/presentation/providers/buildings_provider.dart';
import 'package:ciftlik_yonetim/features/fields/presentation/providers/fields_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Konya ovasında kenarları enlem/boylama paralel bir kare. WGS84'te
/// 38. enlemde 0,001 derece ≈ 110,994 m kuzey, 87,833 m doğu.
final kare = HaritaAlani(const [
  HaritaNoktasi(38.000, 32.500),
  HaritaNoktasi(38.000, 32.501),
  HaritaNoktasi(38.001, 32.501),
  HaritaNoktasi(38.001, 32.500),
]);

void main() {
  group('alan hesabı', () {
    test('bilinen dikdörtgenin alanı', () {
      expect(kare.metrekare, closeTo(110.994 * 87.833, 10));
    });

    test('dönüş yönü ve başlangıç köşesi sonucu değiştirmiyor', () {
      final ters = HaritaAlani(kare.noktalar.reversed.toList());
      final kaydir = HaritaAlani([
        ...kare.noktalar.skip(2),
        ...kare.noktalar.take(2),
      ]);
      expect(ters.metrekare, closeTo(kare.metrekare!, 0.01));
      expect(kaydir.metrekare, closeTo(kare.metrekare!, 0.01));
    });

    test('üçten az köşede alan yok', () {
      expect(HaritaAlani(kare.noktalar.take(1).toList()).metrekare, isNull);
      expect(HaritaAlani(kare.noktalar.take(2).toList()).metrekare, isNull);
    });

    test('merkez', () {
      expect(kare.merkez.enlem, closeTo(38.0005, 1e-9));
      expect(kare.merkez.boylam, closeTo(32.5005, 1e-9));
      final tek = HaritaAlani(const [HaritaNoktasi(38, 32.5)]);
      expect(tek.merkez, const HaritaNoktasi(38, 32.5));
      // Aynı doğru üzerindeki köşeler sıfıra bölmesin.
      final dogru = HaritaAlani(const [
        HaritaNoktasi(38, 32),
        HaritaNoktasi(38, 33),
        HaritaNoktasi(38, 34),
      ]);
      expect(dogru.merkez.boylam, closeTo(33, 1e-9));
    });

    test('sırasız köşeler yakalanıyor', () {
      final n = kare.noktalar;
      expect(kare.kenarlarKesisiyor, isFalse);
      expect(HaritaAlani([n[0], n[2], n[1], n[3]]).kenarlarKesisiyor, isTrue);
      // Girintili ama düzgün bir şekil kesişme sayılmamalı.
      expect(
        HaritaAlani([
          ...n,
          const HaritaNoktasi(38.0005, 32.5005),
        ]).kenarlarKesisiyor,
        isFalse,
      );
    });
  });

  test('sığdıran yakınlık alanı ekrana sığdırıyor', () {
    final y = sigdiranYakinlik(kare, genislik: 400, yukseklik: 600);
    final metre = pikselBasinaMetre(38, y);
    expect(87.8 / metre, lessThan(400));
    expect(111 / metre, lessThan(600));
    expect(111 / metre, greaterThan(150));
    final tek = HaritaAlani(const [HaritaNoktasi(38, 32.5)]);
    expect(sigdiranYakinlik(tek, genislik: 400, yukseklik: 600), 17);
  });

  group('kayıt', () {
    test('tarla köşeleri gidip geliyor', () {
      final tarla = createField(farmId: 'c', name: 'Kuzey', mapArea: kare);
      final okunan = FieldData.fromFirestore({
        ...tarla.toJson(),
        'createdAt': '2027-01-01',
        'updatedAt': '2027-01-01',
      }, tarla.id);
      expect(okunan.mapArea!.noktalar, kare.noktalar);
      expect(okunan.copyWith(name: 'x').mapArea, isNotNull);
      expect(okunan.copyWith(clearMapArea: true).mapArea, isNull);
    });

    test('yapı köşeleri gidip geliyor', () {
      final yapi = createBuilding(name: 'Ahır', type: 'Ahır', mapArea: kare);
      final okunan = BuildingData.fromFirestore({
        ...yapi.toJson(),
        'createdAt': '2027-01-01',
        'updatedAt': '2027-01-01',
      }, yapi.id);
      expect(okunan.mapArea!.noktalar, kare.noktalar);
      expect(okunan.copyWith(clearMapArea: true).mapArea, isNull);
    });

    test('eski ve bozuk kayıtlar uygulamayı düşürmüyor', () {
      expect(HaritaAlani.fromJson(null), isNull);
      expect(HaritaAlani.fromJson('x'), isNull);
      expect(HaritaAlani.fromJson([]), isNull);
      expect(
        HaritaAlani.fromJson([
          {'lat': 38, 'lng': 32},
          {'lat': 'a', 'lng': 32},
          {'lat': 380, 'lng': 32},
          5,
        ])!.noktalar,
        const [HaritaNoktasi(38, 32)],
      );
    });
  });

  group('paylaşılan metin', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('iki haritanın bağlantısı da var, gönderenin kendisi üstte', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final satirlar = KonumPaylasimi.metin(
        ad: 'Kuzey Tarla',
        yer: kare,
        alanM2: 12450,
      ).split('\n');
      expect(satirlar, [
        '📍 Kuzey Tarla (12,45 dönüm)',
        '',
        'Apple Haritalar: https://maps.apple.com/'
            '?ll=38.000500%2C32.500500&q=Kuzey+Tarla',
        'Google Haritalar: https://www.google.com/maps/search/'
            '?api=1&query=38.000500%2C32.500500',
      ]);

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(
        KonumPaylasimi.metin(ad: 'Ahır', yer: kare).split('\n')[2],
        startsWith('Google Haritalar'),
      );
    });

    test('alan bilinmiyorsa yazılmıyor, küçük alan m² yazılıyor', () {
      final tek = HaritaAlani(const [HaritaNoktasi(38, 32.5)]);
      expect(
        KonumPaylasimi.metin(ad: 'Kuyu', yer: tek),
        startsWith('📍 Kuyu\n'),
      );
      expect(KonumPaylasimi.alanMetni(312.4), '312 m²');
    });
  });
}
