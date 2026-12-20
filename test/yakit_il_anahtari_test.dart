import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ciftlik_yonetim/core/constants/turkey_locations.dart';

/// Uygulamanin urettigi il anahtari ile panelin Firestore'a yazdigi
/// anahtarlarin AYNI olmasi gerekiyor; yoksa fiyat sessizce bulunamaz.
///
/// Fikstur gercek veriden alindi. Yenilemek icin (admin/ dizininde):
///   node -e "...getFirestore().collection('yakitFiyatlari').doc('guncel')..."
/// — panelin yazdigi `iller` haritasinin anahtarlari.
void main() {
  late List<String> panelAnahtarlari;

  setUpAll(() {
    final dosya = File('test/fixtures/yakit_il_anahtarlari.json');
    panelAnahtarlari =
        (jsonDecode(dosya.readAsStringSync()) as List).cast<String>();
  });

  group('provinceKey panelle eşleşiyor', () {
    test('fikstür 81 il içeriyor', () {
      expect(panelAnahtarlari.length, 81);
    });

    test('her il için panelde karşılığı var', () {
      final eksik = <String>[];
      for (final il in TurkeyLocations.provinces) {
        final anahtar = TurkeyLocations.provinceKey(il);
        if (!panelAnahtarlari.contains(anahtar)) eksik.add('$il -> $anahtar');
      }
      expect(eksik, isEmpty,
          reason: 'Bu iller için panelde fiyat bulunamaz: $eksik');
    });

    test('Hakkâri şapkası düzleniyor', () {
      // Dart'in cekirdeginde Unicode normalizasyonu yok; 'â' elle
      // eslenmeseydi anahtar "HAKKRI" cikardi ve sessizce eslesmezdi.
      expect(TurkeyLocations.provinceKey('Hakkâri'), 'HAKKARI');
    });

    test('Türkçe harfler doğru düzleniyor', () {
      expect(TurkeyLocations.provinceKey('İstanbul'), 'ISTANBUL');
      expect(TurkeyLocations.provinceKey('Şanlıurfa'), 'SANLIURFA');
      expect(TurkeyLocations.provinceKey('Çanakkale'), 'CANAKKALE');
      expect(TurkeyLocations.provinceKey('Muğla'), 'MUGLA');
      expect(TurkeyLocations.provinceKey('Gümüşhane'), 'GUMUSHANE');
      expect(TurkeyLocations.provinceKey('Kırıkkale'), 'KIRIKKALE');
    });

    test('anahtar yalnız A-Z harflerinden oluşuyor', () {
      for (final il in TurkeyLocations.provinces) {
        expect(TurkeyLocations.provinceKey(il), matches(RegExp(r'^[A-Z]+$')),
            reason: il);
      }
    });
  });
}
