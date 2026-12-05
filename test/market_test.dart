import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ciftlik_yonetim/features/market/data/models/listing_model.dart';
import 'package:ciftlik_yonetim/features/market/domain/entities/listing.dart';
import 'package:ciftlik_yonetim/features/market/domain/market_catalog.dart';
import 'package:ciftlik_yonetim/features/market/presentation/pages/market_list_page.dart';
import 'package:ciftlik_yonetim/features/market/presentation/providers/market_provider.dart';
import 'package:ciftlik_yonetim/features/market/presentation/widgets/market_filter_sheet.dart';
import 'package:ciftlik_yonetim/shared/utils/turkish_text.dart';

ListingModel _listing({
  required String id,
  required ListingCategory category,
  String title = 'Test ilanı',
  double? price,
  String city = 'Konya',
  String? district,
  String? animalType,
  String? breed,
  ListingGender? gender,
  int? ageMonths,
  String? vehicleType,
  String? brand,
  int? year,
  double? km,
  double? workingHours,
  double? areaM2,
  bool? irrigated,
  String? productCategory,
  String? productName,
  List<String> photoUrls = const [],
  ListingStatus status = ListingStatus.active,
  ListingDealType dealType = ListingDealType.sale,
}) {
  final now = DateTime(2026, 12, 1);
  return ListingModel(
    id: id,
    sellerUserId: 'seller-$id',
    sellerName: 'Satıcı',
    category: category,
    dealType: dealType,
    status: status,
    title: title,
    price: price,
    city: city,
    district: district,
    photoUrls: photoUrls,
    animalType: animalType,
    breed: breed,
    gender: gender,
    ageMonths: ageMonths,
    vehicleType: vehicleType,
    brand: brand,
    year: year,
    km: km,
    workingHours: workingHours,
    areaM2: areaM2,
    irrigated: irrigated,
    productCategory: productCategory,
    productName: productName,
    createdAt: now,
    updatedAt: now,
  );
}

final _sample = <ListingModel>[
  _listing(
    id: 'a1',
    category: ListingCategory.animal,
    title: 'Simental düve',
    price: 45000,
    city: 'Konya',
    district: 'Çumra',
    animalType: 'Sığır',
    breed: 'Simental',
    gender: ListingGender.female,
    ageMonths: 20,
  ),
  _listing(
    id: 'v1',
    category: ListingCategory.vehicle,
    title: '2015 John Deere 6130M',
    price: 1250000,
    city: 'Ankara',
    vehicleType: 'Traktör',
    brand: 'John Deere',
    year: 2015,
    km: 42000,
    workingHours: 3800,
  ),
  _listing(
    id: 'f1',
    category: ListingCategory.field,
    title: 'Sulu tarla',
    price: 900000,
    city: 'Konya',
    areaM2: 25000,
    irrigated: true,
    dealType: ListingDealType.rent,
  ),
  _listing(
    id: 'p1',
    category: ListingCategory.product,
    title: 'Buğday samanı',
    city: 'Konya',
    productCategory: 'Tahıl',
    productName: 'Buğday',
  ),
  _listing(
    id: 'x1',
    category: ListingCategory.other,
    title: 'Satılmış ilan',
    price: 100,
    status: ListingStatus.sold,
  ),
];

Widget _wrap(Widget child, {List<ListingModel>? listings}) {
  return ProviderScope(
    overrides: [
      marketListingsProvider.overrideWith(
        (ref) => Stream.value(listings ?? _sample),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  group('trNormalize', () {
    test('Türkçe harfleri ASCII karşılığına indirir', () {
      expect(trNormalize('Sığır'), 'sigir');
      expect(trNormalize('İstanbul'), 'istanbul');
      expect(trNormalize('ÇUKUROVA'), 'cukurova');
      expect(trNormalize('  Şeker Pancarı '), 'seker pancari');
    });

    test('arama Türkçe karakterden bağımsız eşleşir', () {
      expect(trContains('Sığır', 'sigir'), isTrue);
      expect(trContains('Buğday', 'bugday'), isTrue);
      expect(trEquals('İzmir', 'izmir'), isTrue);
      expect(trEquals('İzmir', 'ankara'), isFalse);
    });
  });

  group('MarketCatalog', () {
    test('açılır liste kaynakları yinelenen değer içermiyor', () {
      // Yinelenen deger DropdownButton'da assertion hatasina yol acar.
      for (final list in [
        MarketCatalog.animalTypes,
        MarketCatalog.vehicleTypes,
        MarketCatalog.productCategories,
        MarketCatalog.fuelTypes,
        kListingUnits,
      ]) {
        expect(list.toSet().length, list.length, reason: '$list');
      }
    });

    test('ürün kategorisi listeleri en fazla bir "Diğer" içeriyor', () {
      expect(
        MarketCatalog.productCategories.where((c) => c == kMarketOther).length,
        1,
      );
      for (final c in MarketCatalog.productCategories) {
        final products = MarketCatalog.productsOf(c);
        expect(
          products.where((p) => p == kMarketOther).length,
          lessThan(2),
          reason: c,
        );
        expect(products.toSet().length, products.length, reason: c);
      }
    });

    test('her araç türünün marka listesi yinelenmiyor', () {
      for (final t in MarketCatalog.vehicleTypes) {
        final brands = MarketCatalog.brandsOf(t);
        expect(brands.toSet().length, brands.length, reason: t);
      }
    });
  });

  group('MarketFilter', () {
    test('yayında olmayan ilan hiçbir koşulda listelenmez', () {
      final f = MarketFilter();
      expect(f.matches(_sample.last), isFalse);
      expect(_sample.where(f.matches).length, 4);
    });

    test('kategori filtresi', () {
      final f = MarketFilter()..category = ListingCategory.vehicle;
      expect(_sample.where(f.matches).map((l) => l.id), ['v1']);
    });

    test('il ve ilçe filtresi', () {
      final il = MarketFilter()..city = 'konya';
      expect(_sample.where(il.matches).map((l) => l.id), ['a1', 'f1', 'p1']);

      final ilce = MarketFilter()
        ..city = 'Konya'
        ..district = 'cumra';
      expect(_sample.where(ilce.matches).map((l) => l.id), ['a1']);
    });

    test('fiyatı olmayan ilan fiyat aralığı verilince düşer', () {
      final f = MarketFilter()..minPrice = 1;
      expect(_sample.where(f.matches).map((l) => l.id), ['a1', 'v1', 'f1']);
    });

    test('km ve çalışma saati aralıkları', () {
      expect(
        _sample.where((MarketFilter()..maxKm = 50000).matches).map((l) => l.id),
        ['v1'],
      );
      expect(_sample.where((MarketFilter()..minKm = 50000).matches), isEmpty);
      expect(
        _sample
            .where((MarketFilter()..maxHours = 4000).matches)
            .map((l) => l.id),
        ['v1'],
      );
    });

    test('cinsiyet ve cins filtresi', () {
      final f = MarketFilter()
        ..gender = ListingGender.female
        ..breed = 'simental';
      expect(_sample.where(f.matches).map((l) => l.id), ['a1']);

      final erkek = MarketFilter()..gender = ListingGender.male;
      expect(_sample.where(erkek.matches), isEmpty);
    });

    test('dönüm aralığı m2 alanından türetilir', () {
      final f = MarketFilter()
        ..minAreaDonum = 20
        ..maxAreaDonum = 30;
      expect(_sample.where(f.matches).map((l) => l.id), ['f1']);
    });

    test('kiralık filtresi', () {
      final f = MarketFilter()..dealType = ListingDealType.rent;
      expect(_sample.where(f.matches).map((l) => l.id), ['f1']);
    });

    test('arama Türkçe karakterden bağımsız çalışır', () {
      final f = MarketFilter()..query = 'bugday';
      expect(_sample.where(f.matches).map((l) => l.id), ['p1']);
    });

    test('sadece fotoğraflı filtresi', () {
      final f = MarketFilter()..onlyWithPhoto = true;
      expect(_sample.where(f.matches), isEmpty);
    });

    test('activeCount yalnızca gerçek filtreleri sayar', () {
      final f = MarketFilter()
        ..query = 'traktor'
        ..sort = MarketSort.priceAsc;
      expect(f.activeCount, 0);

      f
        ..city = 'Konya'
        ..minPrice = 1000;
      expect(f.activeCount, 2);
    });

    test('kategori değişince o kategoriye özel filtreler temizlenir', () {
      final f = MarketFilter()
        ..category = ListingCategory.vehicle
        ..brand = 'John Deere'
        ..maxKm = 1000;
      f.clearCategorySpecific();
      expect(f.brand, isNull);
      expect(f.maxKm, isNull);
      expect(f.category, ListingCategory.vehicle);
    });
  });

  group('highlights', () {
    test('her kategori için çökmeden etiket üretir', () {
      for (final l in _sample) {
        expect(() => l.highlights, returnsNormally);
      }
      expect(_sample.first.highlights, contains('Simental'));
      expect(_sample.first.highlights, contains('Dişi'));
      expect(_sample[2].highlights, contains('25 dönüm'));
      expect(_sample[2].highlights, contains('Sulu'));
    });
  });

  group('sıralama', () {
    test('fiyatsız ilan her iki sıralamada da en sonda kalır', () async {
      final container = ProviderContainer(
        overrides: [
          marketListingsProvider.overrideWith((ref) => Stream.value(_sample)),
        ],
      );
      addTearDown(container.dispose);

      // StreamProvider ilk okumada henuz deger uretmemis olur.
      await container.read(marketListingsProvider.future);

      container.read(marketFilterProvider.notifier).state = MarketFilter()
        ..sort = MarketSort.priceAsc;
      expect(container.read(filteredListingsProvider).last.id, 'p1');

      container.read(marketFilterProvider.notifier).state = MarketFilter()
        ..sort = MarketSort.priceDesc;
      expect(container.read(filteredListingsProvider).last.id, 'p1');
      expect(container.read(filteredListingsProvider).first.id, 'v1');
    });
  });

  group('MarketListPage', () {
    testWidgets('ilanları listeler', (tester) async {
      await tester.pumpWidget(_wrap(const MarketListPage()));
      await tester.pumpAndSettle();

      expect(find.text('Pazar'), findsOneWidget);
      expect(find.text('Simental düve'), findsOneWidget);
      expect(find.text('2015 John Deere 6130M'), findsOneWidget);
      // Satilmis ilan listede olmamali.
      expect(find.text('Satılmış ilan'), findsNothing);
    });

    testWidgets('ilan yoksa boş durum gösterir', (tester) async {
      await tester.pumpWidget(_wrap(const MarketListPage(), listings: []));
      await tester.pumpAndSettle();

      expect(find.text('Henüz ilan yok'), findsOneWidget);
    });

    testWidgets('kategori şeridi listeyi daraltır', (tester) async {
      await tester.pumpWidget(_wrap(const MarketListPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Araç').first);
      await tester.pumpAndSettle();

      expect(find.text('2015 John Deere 6130M'), findsOneWidget);
      expect(find.text('Simental düve'), findsNothing);
    });

    testWidgets('arama kutusu filtreler', (tester) async {
      await tester.pumpWidget(_wrap(const MarketListPage()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'simental');
      await tester.pumpAndSettle();

      expect(find.text('Simental düve'), findsOneWidget);
      expect(find.text('2015 John Deere 6130M'), findsNothing);
    });
  });

  group('MarketFilterSheet', () {
    /// Sheet'i gercek yolundan — showModalBottomSheet uzerinden — acar.
    ///
    /// Ekran bilerek uzun: sheet'in ListView'i tembel calistigi icin
    /// varsayilan 800x600 testte alt bolumler hic kurulmuyor.
    Future<void> openSheet(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => MarketFilterSheet.show(context),
                child: const Text('Filtrele-ac'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Filtrele-ac'));
      await tester.pumpAndSettle();
    }

    testWidgets('her kategori seçildiğinde açılır listeler hata vermez', (
      tester,
    ) async {
      await openSheet(tester);

      for (final c in ListingCategory.values) {
        final chip = find.widgetWithText(ChoiceChip, c.shortLabel).first;
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: c.label);
      }
    });

    testWidgets('araç seçilince km ve saat filtreleri görünür', (tester) async {
      await openSheet(tester);

      await tester.tap(
        find.widgetWithText(ChoiceChip, ListingCategory.vehicle.shortLabel),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Önce tür seçin'), findsOneWidget);
      expect(find.text('En az km'), findsOneWidget);
      expect(find.text('En çok km'), findsOneWidget);
      expect(find.text('En az saat'), findsOneWidget);
      expect(find.text('En çok saat'), findsOneWidget);
    });

    testWidgets('hayvan seçilince cinsiyet ve yaş filtreleri görünür', (
      tester,
    ) async {
      await openSheet(tester);

      await tester.tap(
        find.widgetWithText(ChoiceChip, ListingCategory.animal.shortLabel),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Cins (ör. Simental)'), findsOneWidget);
      expect(find.text('En az yaş (ay)'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Dişi'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Erkek'), findsOneWidget);
    });
  });
}
