import 'dart:io';

import 'package:ciftlik_yonetim/core/constants/app_constants.dart';
import 'package:ciftlik_yonetim/core/constants/crop_catalog.dart';
import 'package:ciftlik_yonetim/core/constants/vehicle_brands.dart';
import 'package:ciftlik_yonetim/core/utils/farm_icons.dart';
import 'package:ciftlik_yonetim/features/animals/domain/entities/animal.dart';
import 'package:flutter_test/flutter_test.dart';

/// Varlik yolundan dosya adini ayiklar: assets/icons/inek.webp -> inek
String _slug(String? yol) => yol == null ? '' : yol.split('/').last.split('.').first;

void main() {
  group('ikon dosyalari', () {
    test('kodda gecen her slug icin dosya var', () {
      final eksik = <String>[];
      for (final yol in _tumYollar()) {
        if (!File(yol).existsSync()) eksik.add(yol);
      }
      expect(eksik, isEmpty, reason: 'dosyasi olmayan ikon: $eksik');
    });

    test('klasordeki her dosya kodda taniniyor', () {
      final dizin = Directory('assets/icons');
      expect(dizin.existsSync(), isTrue);
      final fazla = <String>[];
      for (final f in dizin.listSync().whereType<File>()) {
        if (!f.path.endsWith('.webp')) continue;   // .DS_Store gibi dosyalar
        final slug = f.path.split('/').last.split('.').first;
        if (FarmIcons.path(slug) == null) fazla.add(slug);
      }
      expect(fazla, isEmpty, reason: 'kodda karsiligi olmayan dosya: $fazla');
    });

    test('144 ikon var', () {
      final n = Directory('assets/icons')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.webp'))
          .length;
      expect(n, 144);
    });
  });

  group('hayvan ikonu cinsiyet ve yasa gore secilir', () {
    final dogum = DateTime.now();
    final eski = DateTime.now().subtract(const Duration(days: 365 * 4));

    test('sigir', () {
      expect(_slug(FarmIcons.animal('Sığır', cinsiyet: AnimalGender.female, dogum: eski)), 'inek');
      expect(_slug(FarmIcons.animal('Sığır', cinsiyet: AnimalGender.male, dogum: eski)), 'boga');
      expect(_slug(FarmIcons.animal('Sığır', cinsiyet: AnimalGender.male, dogum: dogum)), 'buzagi');
      expect(_slug(FarmIcons.animal('Sığır', cinsiyet: AnimalGender.female, dogum: dogum)), 'buzagi');
    });

    test('koyun ve keci', () {
      expect(_slug(FarmIcons.animal('Koyun', cinsiyet: AnimalGender.male, dogum: eski)), 'koc');
      expect(_slug(FarmIcons.animal('Koyun', cinsiyet: AnimalGender.female, dogum: eski)), 'koyun');
      expect(_slug(FarmIcons.animal('Koyun', dogum: dogum)), 'kuzu');
      expect(_slug(FarmIcons.animal('Keçi', cinsiyet: AnimalGender.male, dogum: eski)), 'teke');
      expect(_slug(FarmIcons.animal('Keçi', dogum: dogum)), 'oglak');
    });

    test('tavuk ve horoz', () {
      expect(_slug(FarmIcons.animal('Tavuk', cinsiyet: AnimalGender.male, dogum: eski)), 'horoz');
      expect(_slug(FarmIcons.animal('Tavuk', cinsiyet: AnimalGender.female, dogum: eski)), 'tavuk');
      expect(_slug(FarmIcons.animal('Tavuk', dogum: dogum)), 'civciv');
    });

    test('dogum tarihi yoksa yetiskin kabul edilir', () {
      expect(_slug(FarmIcons.animal('Sığır', cinsiyet: AnimalGender.female)), 'inek');
      expect(_slug(FarmIcons.animal('Koyun', cinsiyet: AnimalGender.male)), 'koc');
    });

    test('cinsiyet yoksa disi ikonu gosterilir', () {
      expect(_slug(FarmIcons.animal('Sığır', dogum: eski)), 'inek');
    });
  });

  group('katalogdaki her deger bir ikona oturur', () {
    test('hayvan turleri', () {
      for (final t in AppConstants.animalTypes) {
        expect(FarmIcons.animal(t), isNotNull, reason: t);
      }
    });

    test('arac tipleri', () {
      for (final t in VehicleBrands.getTypes()) {
        expect(FarmIcons.vehicle(t), isNotNull, reason: t);
      }
    });

    test('traktor ekipmanlarinin her cinsi', () {
      for (final c in kTractorEquipmentKinds) {
        expect(FarmIcons.vehicle('Traktör Ekipmanı', model: c), isNotNull, reason: c);
      }
    });

    test('romork ve tirmik ayri ikon alir', () {
      final r = _slug(FarmIcons.vehicle('Traktör Ekipmanı', model: 'Römork'));
      final t = _slug(FarmIcons.vehicle('Traktör Ekipmanı', model: 'Tırmık'));
      final d = _slug(FarmIcons.vehicle('Traktör Ekipmanı', model: 'Damperli Römork'));
      expect({r, t, d}.length, 3, reason: 'ucu de farkli olmali: $r $t $d');
    });

    test('yapi tipleri', () {
      for (final t in AppConstants.buildingTypes) {
        expect(FarmIcons.building(t), isNotNull, reason: t);
      }
    });

    test('stok kategorileri', () {
      for (final k in AppConstants.stockCategories) {
        expect(FarmIcons.stock(k), isNotNull, reason: k);
      }
    });

    test('butun urunler', () {
      for (final urunler in CropCatalog.byCategory.values) {
        for (final u in urunler) {
          expect(FarmIcons.cropExact(u), isNotNull, reason: u);
        }
      }
    });

    test('urun kategorileri', () {
      for (final k in CropCatalog.byCategory.keys) {
        expect(FarmIcons.crop(null, kategori: k), isNotNull, reason: k);
      }
    });
  });

  group('binek arac modelden ayirt edilir', () {
    test('pikap, suv, minivan, otomobil', () {
      expect(_slug(FarmIcons.vehicle('Araç', model: 'Hilux')), 'pikap');
      expect(_slug(FarmIcons.vehicle('Araç', model: 'Tucson')), 'suv');
      expect(_slug(FarmIcons.vehicle('Araç', model: 'Vito')), 'minivan');
      expect(_slug(FarmIcons.vehicle('Araç', model: 'Corolla')), 'otomobil');
      expect(_slug(FarmIcons.vehicle('Araç')), 'otomobil');
    });
  });

  test('stok kalemi once urun adina bakar', () {
    expect(_slug(FarmIcons.stockItem('Buğday', 'Yem')), 'bugday');
    expect(_slug(FarmIcons.stockItem('Elle girilmis bir sey', 'Yem')), 'yem');
    expect(FarmIcons.stockItem(null, null), isNull);
  });

  test('bilinmeyen deger genel ikona duser', () {
    expect(_slug(FarmIcons.animal('Deve kusu')), 'diger_hayvan');
    expect(_slug(FarmIcons.vehicle('Hovercraft')), 'diger_arac');
    expect(_slug(FarmIcons.stock('Bilinmeyen')), 'diger_stok');
    expect(_slug(FarmIcons.crop('Bilinmeyen')), 'diger_urun');
  });

  group('Ekipman araclara tasindi', () {
    test('stok kategorilerinde artik Ekipman yok', () {
      expect(AppConstants.stockCategories, isNot(contains('Ekipman')));
    });

    test('eski Ekipman kayitlari hala ikon buluyor', () {
      // Kategori listeden kalkti ama Firestore'da eski kayitlar durabilir;
      // gosterim bozulmamali.
      expect(FarmIcons.stock('Ekipman'), isNotNull);
    });

    test('ekipman araclarda bir tip olarak duruyor', () {
      expect(VehicleBrands.getTypes(), contains('Traktör Ekipmanı'));
      expect(AppConstants.vehicleTypes, contains('Traktör Ekipmanı'));
    });

    test('ekipman turlerinin hepsi secilebilir ve her birinin ikonu var', () {
      expect(kTractorEquipmentKinds.length, greaterThan(20));
      for (final tur in kTractorEquipmentKinds) {
        expect(FarmIcons.vehicle('Traktör Ekipmanı', model: tur), isNotNull,
            reason: '$tur icin ikon yok');
      }
    });

    test('ekipman turleri birbirinden ayirt ediliyor', () {
      String? i(String t) => FarmIcons.vehicle('Traktör Ekipmanı', model: t);
      expect(i('Römork'), isNot(i('Pulluk')));
      expect(i('Diskaro (Goble)'), isNot(i('Römork')));
      expect(i('Mibzer (Ekim Makinesi)'), isNot(i('Balya Makinesi')));
    });
  });

}

/// Testin dosya varligini kontrol edebilmesi icin kodun urettigi butun yollar.
List<String> _tumYollar() {
  final yollar = <String>{};
  void ekle(String? y) { if (y != null) yollar.add(y); }

  for (final t in AppConstants.animalTypes) {
    for (final g in [null, AnimalGender.male, AnimalGender.female]) {
      ekle(FarmIcons.animal(t, cinsiyet: g));
      ekle(FarmIcons.animal(t, cinsiyet: g, dogum: DateTime.now()));
    }
  }
  for (final t in VehicleBrands.getTypes()) {
    ekle(FarmIcons.vehicle(t));
    for (final c in kTractorEquipmentKinds) {
      ekle(FarmIcons.vehicle(t, model: c));
    }
  }
  for (final m in ['Hilux', 'Tucson', 'Vito', 'Corolla']) {
    ekle(FarmIcons.vehicle('Araç', model: m));
  }
  for (final t in AppConstants.buildingTypes) ekle(FarmIcons.building(t));
  for (final k in AppConstants.stockCategories) ekle(FarmIcons.stock(k));
  for (final v in CropCatalog.byCategory.values) {
    for (final u in v) ekle(FarmIcons.cropExact(u));
  }
  for (final k in CropCatalog.byCategory.keys) ekle(FarmIcons.crop(null, kategori: k));
  for (final b in kListingUnitsForTest) ekle(FarmIcons.unit(b));
  return yollar.toList();
}

const kListingUnitsForTest = [
  'adet', 'kg', 'ton', 'balya', 'çuval', 'teneke', 'römork', 'litre', 'dönüm'
];
