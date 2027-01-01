import 'package:ciftlik_yonetim/core/di/providers.dart';
import 'package:ciftlik_yonetim/core/di/settings_provider.dart';
import 'package:ciftlik_yonetim/core/di/yakit_gecmis_provider.dart';
import 'package:ciftlik_yonetim/core/models/farm_models.dart';
import 'package:ciftlik_yonetim/core/router/app_router.dart';
import 'package:ciftlik_yonetim/core/services/activity_log_service.dart';
import 'package:ciftlik_yonetim/core/services/firestore_service.dart';
import 'package:ciftlik_yonetim/core/services/yakit_fiyat_servisi.dart';
import 'package:ciftlik_yonetim/core/theme/tema_verisi.dart';
import 'package:ciftlik_yonetim/core/theme/uygulama_temasi.dart';
import 'package:ciftlik_yonetim/core/utils/weather_service.dart';
import 'package:ciftlik_yonetim/features/animals/data/models/animal_model.dart';
import 'package:ciftlik_yonetim/features/animals/domain/entities/animal.dart';
import 'package:ciftlik_yonetim/features/animals/presentation/providers/animals_provider.dart';
import 'package:ciftlik_yonetim/features/buildings/presentation/providers/buildings_provider.dart';
import 'package:ciftlik_yonetim/features/documents/presentation/providers/documents_provider.dart';
import 'package:ciftlik_yonetim/features/farms/presentation/providers/farm_provider.dart';
import 'package:ciftlik_yonetim/features/fields/presentation/providers/fields_provider.dart';
import 'package:ciftlik_yonetim/features/notifications/presentation/providers/app_announcements_provider.dart';
import 'package:ciftlik_yonetim/features/stock/data/models/stock_model.dart';
import 'package:ciftlik_yonetim/features/stock/presentation/providers/stock_provider.dart';
import 'package:ciftlik_yonetim/features/temalar/ortak/bolumler.dart';
import 'package:ciftlik_yonetim/features/temalar/tema_secimi_page.dart';
import 'package:ciftlik_yonetim/features/temalar/temali_sayfalar.dart';
import 'package:ciftlik_yonetim/features/transfers/presentation/providers/sale_transfer_provider.dart';
import 'package:ciftlik_yonetim/features/vehicles/data/models/vehicle_model.dart';
import 'package:ciftlik_yonetim/features/vehicles/domain/entities/vehicle.dart';
import 'package:ciftlik_yonetim/features/vehicles/presentation/providers/vehicles_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Firestore'a gitmeyen depo. Yazma cagrilari sessizce kabul ediliyor.
///
/// Silinen kayit listeden Firestore akisiyla dusuyor; burada akis yok,
/// o yuzden silme istekleri not ediliyor: "animals/h1".
class SahteDepo implements FirestoreService {
  final silinenler = <String>[];

  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName == #delete) {
      silinenler.add(
        '${i.namedArguments[#collection]}/${i.namedArguments[#docId]}',
      );
    }
    return Future<void>.value();
  }
}

class SahteGunluk implements ActivityLogService {
  @override
  dynamic noSuchMethod(Invocation i) => Future<void>.value();
}

class _Ayarlar extends SettingsNotifier {
  @override
  Future<bool> konumuEslestir() async => false;
  @override
  Future<bool> yakitiIldenGuncelle({bool zorla = false}) async => false;
}

class _Hava extends WeatherNotifier {
  _Hava(WeatherData? veri) {
    state = AsyncValue.data(veri);
  }
  @override
  Future<void> loadWeather() async {}
}

final _t = DateTime(2026);
DateTime _gun(int n) {
  final s = DateTime.now();
  return DateTime(s.year, s.month, s.day + n);
}

class OrnekCiftlik {
  final List<AnimalModel> hayvanlar;
  final List<AnimalVaccinationModel> asilar;
  final List<VehicleModel> araclar;
  final List<MaintenanceRecordModel> bakimlar;
  final List<StockItemModel> stoklar;
  final List<FieldData> tarlalar;
  final List<BuildingData> yapilar;
  final WeatherData? hava;

  const OrnekCiftlik({
    this.hayvanlar = const [],
    this.asilar = const [],
    this.araclar = const [],
    this.bakimlar = const [],
    this.stoklar = const [],
    this.tarlalar = const [],
    this.yapilar = const [],
    this.hava,
  });

  static const bos = OrnekCiftlik();

  static AnimalModel hayvan(
    String id,
    String tur,
    String no, {
    String? ad,
    AnimalGender cinsiyet = AnimalGender.female,
    int yasGun = 1500,
    AnimalStatus durum = AnimalStatus.active,
  }) => AnimalModel(
    id: id,
    farmId: 'f',
    tagNumber: no,
    name: ad,
    type: tur,
    gender: cinsiyet,
    birthDate: _gun(-yasGun),
    status: durum,
    createdAt: _t,
    updatedAt: _t,
  );

  static FieldData tarla(String id, String ad, double donum, [String? urun]) =>
      FieldData(
        id: id,
        farmId: 'f',
        name: ad,
        areaM2: donum * 1000,
        isPlanted: urun != null,
        currentCropName: urun,
        createdAt: _t,
        updatedAt: _t,
      );

  static StockItemModel stok(
    String id,
    String ad,
    String tur,
    String birim,
    double miktar,
    double enAz,
  ) => StockItemModel(
    id: id,
    farmId: 'f',
    name: ad,
    category: tur,
    unit: birim,
    currentQuantity: miktar,
    minimumQuantity: enAz,
    createdAt: _t,
    updatedAt: _t,
  );

  static OrnekCiftlik dolu({int tarlaSayisi = 4}) => OrnekCiftlik(
    hayvanlar: [
      hayvan('h1', 'Sığır', '0417', ad: 'Sarıkız'),
      hayvan('h2', 'Sığır', '0422', ad: 'Papatya', yasGun: 1100),
      hayvan(
        'h3',
        'Sığır',
        '0398',
        ad: 'Kınalı',
        cinsiyet: AnimalGender.male,
        yasGun: 800,
      ),
      hayvan('h4', 'Sığır', '0431', ad: 'Benek', yasGun: 150),
      for (var i = 0; i < 14; i++) hayvan('s$i', 'Sığır', '05${i + 10}'),
      for (var i = 0; i < 26; i++) hayvan('k$i', 'Koyun', '11${i + 10}'),
      for (var i = 0; i < 4; i++) hayvan('c$i', 'Keçi', '21${i + 10}'),
    ],
    asilar: [
      AnimalVaccinationModel(
        id: 'a1',
        animalId: 'h1',
        vaccineName: 'Şap',
        vaccinationDate: _gun(-180),
        nextVaccinationDate: _gun(0),
      ),
      AnimalVaccinationModel(
        id: 'a2',
        animalId: 'h2',
        vaccineName: 'Çiçek aşısı',
        vaccinationDate: _gun(-300),
        nextVaccinationDate: _gun(6),
      ),
    ],
    araclar: [
      VehicleModel(
        id: 'v1',
        farmId: 'f',
        type: 'Traktör',
        brand: 'New Holland',
        model: 'TD110',
        plate: '42 AB 123',
        currentKm: 12450,
        createdAt: _t,
        updatedAt: _t,
      ),
      VehicleModel(
        id: 'v2',
        farmId: 'f',
        type: 'Kamyon',
        brand: 'Ford',
        model: 'Cargo',
        plate: '42 CD 456',
        status: VehicleStatus.broken,
        createdAt: _t,
        updatedAt: _t,
      ),
      VehicleModel(
        id: 'v3',
        farmId: 'f',
        type: 'Römork',
        brand: 'Alp',
        model: '8 ton',
        createdAt: _t,
        updatedAt: _t,
      ),
    ],
    bakimlar: [
      MaintenanceRecordModel(
        id: 'b1',
        vehicleId: 'v1',
        maintenanceType: 'Yağ değişimi',
        maintenanceDate: _gun(-180),
        nextMaintenanceDate: _gun(3),
      ),
    ],
    stoklar: [
      stok('st1', 'Süt yemi', 'Yem', 'çuval', 4, 10),
      stok('st2', 'Motorin', 'Yakıt', 'litre', 850, 200),
      stok('st3', 'Üre gübresi', 'Gübre', 'kg', 1250.5, 500),
      stok('st4', 'Şap aşısı', 'İlaç', 'adet', 0, 20),
    ],
    tarlalar: [
      tarla('t1', 'Köyaltı', 46, 'Buğday'),
      tarla('t2', 'Dere boyu', 24.5, 'Arpa'),
      tarla('t3', 'Yukarı tarla', 12, 'Yonca'),
      tarla('t4', 'Kavaklık', 18),
      for (var i = 4; i < tarlaSayisi; i++)
        tarla('t${i + 1}', 'Uzun adlı ova tarlası ${i + 1}', 30, 'Ayçiçeği'),
    ].take(tarlaSayisi).toList(),
    yapilar: [
      for (final (i, (ad, tur)) in const [
        ('Büyük ahır', 'Ahır'),
        ('Saman deposu', 'Samanlık'),
        ('Ambar', 'Depo'),
        ('Kümes', 'Kümes'),
      ].indexed)
        BuildingData(
          id: 'y$i',
          name: ad,
          type: tur,
          area: 240,
          createdAt: _t,
          updatedAt: _t,
        ),
    ],
    hava: WeatherData(
      city: 'Konya',
      temp: 1,
      description: '',
      weatherCode: 116,
      humidity: 70,
      windSpeed: 12,
      forecast: [
        DayForecast(
          date: _gun(0),
          maxTemp: 3,
          minTemp: -4,
          weatherCode: 116,
          chanceOfRain: 0,
          windSpeedKmph: 12,
          hourly: const [],
        ),
      ],
    ),
  );

  List<Override> ustler(SharedPreferences prefs) {
    final depo = SahteDepo();
    final gunluk = SahteGunluk();
    return [
      sharedPreferencesProvider.overrideWithValue(prefs),
      firestoreServiceProvider.overrideWithValue(depo),
      activityLogServiceProvider.overrideWithValue(gunluk),
      authStateProvider.overrideWith((ref) => Stream.value(null)),
      userProfileStreamProvider.overrideWith((ref) => Stream.value(null)),
      activeFarmProvider.overrideWith(
        (ref) => Stream.value(
          FarmInfo(id: 'f', name: 'Çiftliğim', ownerId: 'u', createdAt: _t),
        ),
      ),
      appAnnouncementsProvider.overrideWith((ref) => Stream.value(const [])),
      incomingTransfersProvider.overrideWith((ref) => Stream.value(const [])),
      yakitOzetiProvider.overrideWith(
        (ref) async => const YakitGunlukOzet(bugun: {YakitTuru.motorin: 54.2}),
      ),
      settingsProvider.overrideWith((ref) => _Ayarlar()),
      weatherProvider.overrideWith((ref) => _Hava(hava)),
      animalsNotifierProvider.overrideWith(
        (ref) => AnimalsNotifier(depo, '', gunluk)..state = hayvanlar,
      ),
      vaccinationsNotifierProvider.overrideWith(
        (ref) => VaccinationsNotifier(depo, '', gunluk)..state = asilar,
      ),
      milkRecordsNotifierProvider.overrideWith(
        (ref) => MilkRecordsNotifier(depo, '', gunluk),
      ),
      vehiclesNotifierProvider.overrideWith(
        (ref) => VehiclesNotifier(depo, '', gunluk)..state = araclar,
      ),
      fuelNotifierProvider.overrideWith(
        (ref) => FuelNotifier(depo, '', gunluk),
      ),
      maintenanceNotifierProvider.overrideWith(
        (ref) => MaintenanceNotifier(depo, '', gunluk)..state = bakimlar,
      ),
      stockNotifierProvider.overrideWith(
        (ref) => StockNotifier(depo, '')..state = stoklar,
      ),
      stockMovementsNotifierProvider.overrideWith(
        (ref) => StockMovementsNotifier(depo, ''),
      ),
      fieldsNotifierProvider.overrideWith(
        (ref) => FieldsNotifier(depo, '', gunluk)..state = tarlalar,
      ),
      buildingsNotifierProvider.overrideWith(
        (ref) => BuildingsNotifier(depo, '', gunluk)..state = yapilar,
      ),
      documentsNotifierProvider.overrideWith(
        (ref) => DocumentsNotifier(depo, ''),
      ),
    ];
  }
}

/// Uygulamanin yonlendiricisi [FirebaseAuth] istedigi icin testte
/// kurulamiyor; ayni yollar burada, hedefi olmayanlar yolunu yaziyor.
GoRouter testYonlendirici(String ilk) {
  Widget hedef(GoRouterState s) => Scaffold(
    appBar: AppBar(title: const Text('hedef')),
    body: Text('hedef:${s.uri}'),
  );
  GoRoute duz(String yol) => GoRoute(path: yol, builder: (_, s) => hedef(s));
  return GoRouter(
    initialLocation: ilk,
    routes: [
      for (final y in [
        AppRoutes.settings,
        AppRoutes.notifications,
        AppRoutes.announcements,
        AppRoutes.saleTransfers,
        AppRoutes.market,
        AppRoutes.marketAdd,
        AppRoutes.login,
        AppRoutes.farmMembers,
      ])
        duz(y),
      GoRoute(path: AppRoutes.tema, builder: (_, _) => const TemaSecimiPage()),
      ShellRoute(
        builder: (_, _, child) => TemaliIskelet(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            builder: (_, _) => const TemaliAnaSayfa(),
          ),
          for (final b in Bolum.values)
            GoRoute(
              path: b.yol,
              builder: (_, _) => TemaliListe(b),
              routes: [
                for (final alt in ['detail/:id', 'add', 'edit/:id'])
                  GoRoute(path: alt, builder: (_, s) => hedef(s)),
              ],
            ),
          duz(AppRoutes.reports),
          duz(AppRoutes.documents),
          duz(AppRoutes.fuelPrices),
        ],
      ),
    ],
  );
}

class TemaDenemesi extends ConsumerWidget {
  final GoRouter yonlendirici;
  const TemaDenemesi(this.yonlendirici, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: temaVerisi(ref.watch(uygulamaTemasiProvider)),
    routerConfig: yonlendirici,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: child!,
    ),
  );
}

/// Ornek ciftligi verilen temada, verilen sayfada acar.
Future<ProviderContainer> temaylaAc(
  WidgetTester t, {
  UygulamaTemasi? tema,
  String yol = AppRoutes.dashboard,
  OrnekCiftlik? ciftlik,
  List<Override> ekUstler = const [],
  Size ekran = const Size(390, 844),
  EdgeInsets guvenli = const EdgeInsets.only(top: 47, bottom: 34),
}) async {
  // Il sorma penceresi testlerin konusu degil.
  SharedPreferences.setMockInitialValues({
    'kullanici_il': 'Konya',
    if (tema != null) UygulamaTemasiNotifier.anahtar: tema.name,
  });
  final prefs = await SharedPreferences.getInstance();
  final o = t.view.devicePixelRatio = 1;
  t.view
    ..physicalSize = ekran * o.toDouble()
    ..padding = FakeViewPadding(top: guvenli.top, bottom: guvenli.bottom)
    ..viewPadding = FakeViewPadding(top: guvenli.top, bottom: guvenli.bottom);
  addTearDown(t.view.reset);

  final yonlendirici = testYonlendirici(yol);
  addTearDown(yonlendirici.dispose);
  final kap = ProviderContainer(
    overrides: [...(ciftlik ?? OrnekCiftlik.dolu()).ustler(prefs), ...ekUstler],
  );
  addTearDown(kap.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: kap,
      child: TemaDenemesi(yonlendirici),
    ),
  );
  await t.pump();
  await t.pump(const Duration(seconds: 1));
  return kap;
}
