import 'dart:async';
import 'package:ciftlik_yonetim/core/models/activity_log_model.dart';
import 'package:ciftlik_yonetim/core/models/harita_alani.dart';
import 'package:ciftlik_yonetim/core/services/activity_log_service.dart';
import 'package:ciftlik_yonetim/core/services/firestore_service.dart';
import 'package:ciftlik_yonetim/features/farms/presentation/providers/farm_provider.dart';
import 'package:ciftlik_yonetim/features/fields/presentation/pages/field_form_page.dart';
import 'package:ciftlik_yonetim/features/fields/presentation/providers/fields_provider.dart';
import 'package:ciftlik_yonetim/shared/widgets/harita/harita_alan_secici_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';

const a = HaritaNoktasi(38.000, 32.500);
const b = HaritaNoktasi(38.000, 32.501);
const c = HaritaNoktasi(38.001, 32.501);
const d = HaritaNoktasi(38.001, 32.500);

void main() {
  group('Google Haritalar', () {
    late SahteGoogle harita;
    HaritaAlani? sonuc;

    setUp(() {
      harita = SahteGoogle();
      GoogleMapsFlutterPlatform.instance = harita;
      sonuc = null;
    });

    Future<void> ac(WidgetTester t, {HaritaAlani? baslangic}) async {
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => sonuc = await HaritaAlanSeciciPage.ac(
                context,
                baslangic: baslangic,
                yakinNokta: a,
              ),
              child: const Text('aç'),
            ),
          ),
        ),
      );
      await t.tap(find.text('aç'));
      await t.pumpAndSettle();
    }

    Future<void> dokun(WidgetTester t, HaritaNoktasi n) async {
      harita.dokunuslar.add(MapTapEvent(1, LatLng(n.enlem, n.boylam)));
      await t.pumpAndSettle();
    }

    testWidgets('köşeler işaretlenip alan olarak dönüyor', (t) async {
      await ac(t);
      expect(find.text('Köşelere sırayla dokunun'), findsOneWidget);

      await dokun(t, a);
      expect(find.text('Konum işaretlendi'), findsOneWidget);
      await dokun(t, b);
      // İki nokta ne konum ne alan: kaydedilemez.
      await t.tap(find.text('Kaydet'));
      await t.pumpAndSettle();
      expect(sonuc, isNull);

      await dokun(t, c);
      await dokun(t, d);
      expect(find.text('9,75 dönüm'), findsOneWidget);
      expect(harita.alanlar.single.points, hasLength(4));
      expect(harita.daireler, hasLength(4));

      await t.tap(find.text('Kaydet'));
      await t.pumpAndSettle();
      expect(sonuc!.noktalar, [a, b, c, d]);
    });

    testWidgets('tek dokunuş yalnızca konum kaydediyor', (t) async {
      await ac(t);
      await dokun(t, a);
      await t.tap(find.text('Kaydet'));
      await t.pumpAndSettle();
      expect(sonuc!.noktalar, [a]);
      expect(sonuc!.metrekare, isNull);
    });

    testWidgets('köşeye dokununca taşınıyor, siliniyor, geri alınıyor', (
      t,
    ) async {
      await ac(t, baslangic: HaritaAlani(const [a, b, c, d]));
      expect(harita.daireler, hasLength(4));

      await dokun(t, c);
      expect(find.text('Köşe seçildi'), findsOneWidget);
      const yeni = HaritaNoktasi(38.002, 32.502);
      await dokun(t, yeni);
      expect(
        harita.daireler.map((d) => d.center),
        contains(const LatLng(38.002, 32.502)),
      );

      await dokun(t, yeni);
      await t.tap(find.text('Köşeyi sil'));
      await t.pumpAndSettle();
      expect(harita.daireler, hasLength(3));

      await t.tap(find.byTooltip('Geri al'));
      await t.tap(find.byTooltip('Geri al'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kaydet'));
      await t.pumpAndSettle();
      expect(sonuc!.noktalar, [a, b, c, d]);
    });

    testWidgets('kenarlar kesişirse kaydedilmiyor', (t) async {
      await ac(t);
      for (final n in [a, c, b, d]) {
        await dokun(t, n);
      }
      expect(find.text('Kenarlar birbirini kesiyor'), findsOneWidget);
      await t.tap(find.text('Kaydet'));
      await t.pumpAndSettle();
      expect(sonuc, isNull);
      expect(find.byType(HaritaAlanSeciciPage), findsOneWidget);
    });

    testWidgets('yakınlaşınca köşe daireleri ekranda aynı boyda kalıyor', (
      t,
    ) async {
      await ac(t);
      await dokun(t, a);
      final once = harita.daireler.single.radius;
      harita.kamera.add(
        CameraMoveEvent(
          1,
          const CameraPosition(target: LatLng(38, 32.5), zoom: 17),
        ),
      );
      harita.durdu.add(CameraIdleEvent(1));
      await t.pumpAndSettle();
      expect(harita.daireler.single.radius, closeTo(once / 2, 0.001));
    });
  });

  group('iPhone', () {
    late SahteApple harita;
    // Test yarıda kalırsa sonrakiler iPhone sanılmasın.
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    Future<SahteFirestore> formuAc(
      WidgetTester t,
      Map<String, dynamic> kayit,
    ) async {
      harita = SahteApple(t);
      final kayitlar = SahteFirestore({
        'name': 'Kuzey',
        'createdAt': '2027-01-01',
        'updatedAt': '2027-01-01',
        ...kayit,
      });
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            firestoreServiceProvider.overrideWithValue(kayitlar),
            activityLogServiceProvider.overrideWithValue(SahteGunluk()),
            activeFarmIdProvider.overrideWith((ref) => 'ciftlik'),
          ],
          child: MaterialApp.router(
            routerConfig: GoRouter(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const _Liste(),
                  routes: [
                    GoRoute(
                      path: 'form',
                      builder: (_, _) => const FieldFormPage(fieldId: 't1'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('düzenle'));
      await t.pumpAndSettle();
      return kayitlar;
    }

    Future<void> ciz(WidgetTester t, List<HaritaNoktasi> koseler) async {
      await t.tap(find.text('Haritadan seç'));
      await t.pumpAndSettle();
      // Çiftliğin yeri bilinmiyor: harita bütün ülkeyle açılıyor ve ilk
      // dokunuş köşe koymak yerine oraya yaklaştırıyor.
      expect(find.text('Önce yerinizi bulun'), findsOneWidget);
      await harita.dokun(a);
      await t.pumpAndSettle();
      expect(harita.cagrilar.last.method, 'camera#animate');
      expect(find.text('Önce yerinizi bulun'), findsOneWidget);
      await harita.yakinlas(17);
      await t.pumpAndSettle();
      expect(find.text('Köşelere sırayla dokunun'), findsOneWidget);
      for (final n in koseler) {
        await harita.dokun(n);
        await t.pumpAndSettle();
      }
    }

    Future<void> cizVeKaydet(WidgetTester t) async {
      await ciz(t, [a, b, c, d]);
      await t.tap(find.text('Kaydet'));
      await t.pumpAndSettle();
    }

    Future<void> kaydet(WidgetTester t) async {
      await t.ensureVisible(find.text('Güncelle'));
      await t.pumpAndSettle();
      await t.tap(find.text('Güncelle'));
      await t.pumpAndSettle();
    }

    testWidgets('çizilen alan forma yazılıp kaydediliyor', (t) async {
      final kayitlar = await formuAc(t, {});
      await cizVeKaydet(t);
      expect(find.text('9,75 dönüm ölçüldü'), findsOneWidget);
      expect(find.text('9.749'), findsOneWidget);

      // Birim değişince ölçülen alan yeni birimde yazılmalı.
      await t.ensureVisible(find.text('Hektar'));
      await t.pumpAndSettle();
      await t.tap(find.text('Hektar'));
      await t.pumpAndSettle();
      expect(find.text('0.9749'), findsOneWidget);

      await kaydet(t);
      final koseler = kayitlar.sonYazilan!['mapPoints'] as List;
      expect(koseler, hasLength(4));
      expect(koseler[2]['lat'], closeTo(38.001, 1e-9));
      expect(koseler[2]['lng'], closeTo(32.501, 1e-9));
      expect(kayitlar.sonYazilan!['areaM2'], closeTo(9749, 1));
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('elle girilmiş alan sorulmadan değişmiyor', (t) async {
      final kayitlar = await formuAc(t, {'areaM2': 12000});
      await cizVeKaydet(t);
      expect(find.text('12.000'), findsOneWidget);
      await t.tap(find.text('Ölçülen alanı kullan'));
      await t.pumpAndSettle();
      expect(find.text('9.749'), findsOneWidget);
      expect(find.text('Ölçülen alanı kullan'), findsNothing);

      await t.tap(find.text('Kaldır'));
      await t.pumpAndSettle();
      await kaydet(t);
      expect(kayitlar.sonYazilan!['mapPoints'], isNull);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('aynı ortalı alan ve yarıçap değişimi haritaya gidiyor', (
      t,
    ) async {
      // Eklentinin iOS tarafı aynı kimlikli, ortası aynı alanı
      // güncellemiyor; her değişiklik yeni kimlikle gitmeli.
      await formuAc(t, {});
      await ciz(t, [a, b, c, d]);
      expect(harita.degisen('polygons#update', 'polygonsToChange'), isEmpty);
      await harita.yakinlas(18);
      await t.pumpAndSettle();
      expect(harita.degisen('circles#update', 'circlesToChange'), isEmpty);
      final son = harita.cagrilar.lastWhere(
        (m) => m.method == 'circles#update',
      );
      expect((son.arguments as Map)['circlesToAdd'], hasLength(4));
      expect((son.arguments as Map)['circleIdsToRemove'], hasLength(4));
      debugDefaultTargetPlatformOverride = null;
    });
  });

  testWidgets('anahtarsız Android derlemesinde harita sunulmuyor', (t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          firestoreServiceProvider.overrideWithValue(SahteFirestore(null)),
          activityLogServiceProvider.overrideWithValue(SahteGunluk()),
          activeFarmIdProvider.overrideWith((ref) => 'ciftlik'),
        ],
        child: const MaterialApp(home: FieldFormPage()),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Haritadan seç'), findsNothing);
    expect(find.text('Alan Bilgisi'), findsOneWidget);
  });
}

class _Liste extends ConsumerWidget {
  const _Liste();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Form kaydı açılışta okuyor; liste sayfası gibi önceden yüklensin.
    ref.watch(fieldsNotifierProvider);
    return TextButton(
      onPressed: () => context.go('/form'),
      child: const Text('düzenle'),
    );
  }
}

class SahteFirestore implements FirestoreService {
  final Map<String, dynamic>? tarla;
  Map<String, dynamic>? sonYazilan;
  SahteFirestore(this.tarla);

  @override
  Stream<List<T>> stream<T>({
    required String farmId,
    required String collection,
    required T Function(Map<String, dynamic> data, String id) fromFirestore,
    List<List<dynamic>>? where,
    String orderBy = 'createdAt',
    bool descending = true,
  }) => Stream.value([
    if (collection == 'fields' && tarla != null) fromFirestore(tarla!, 't1'),
  ]);

  @override
  Future<void> update({
    required String farmId,
    required String collection,
    required String docId,
    required Map<String, dynamic> data,
  }) async => sonYazilan = data;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class SahteGunluk implements ActivityLogService {
  @override
  Future<void> log({
    required LogAction action,
    required String entityType,
    required String entityId,
    required String entityName,
    String? details,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// Platform arayüzünün arkasına geçip haritaya ulaşan son hâli tutar.
class SahteGoogle extends GoogleMapsFlutterPlatform {
  final dokunuslar = StreamController<MapTapEvent>.broadcast();
  final kamera = StreamController<CameraMoveEvent>.broadcast();
  final durdu = StreamController<CameraIdleEvent>.broadcast();
  final _alanlar = <PolygonId, Polygon>{};
  final _daireler = <CircleId, Circle>{};

  Iterable<Polygon> get alanlar => _alanlar.values;
  Iterable<Circle> get daireler => _daireler.values;

  @override
  Widget buildViewWithConfiguration(
    int creationId,
    PlatformViewCreatedCallback onPlatformViewCreated, {
    required MapWidgetConfiguration widgetConfiguration,
    MapConfiguration mapConfiguration = const MapConfiguration(),
    MapObjects mapObjects = const MapObjects(),
  }) => _Yer(
    onOlustu: () {
      for (final p in mapObjects.polygons) {
        _alanlar[p.polygonId] = p;
      }
      for (final d in mapObjects.circles) {
        _daireler[d.circleId] = d;
      }
      onPlatformViewCreated(1);
    },
  );

  @override
  Future<void> init(int mapId) async {}

  @override
  Future<void> updatePolygons(PolygonUpdates u, {required int mapId}) async {
    _alanlar.removeWhere((id, _) => u.polygonIdsToRemove.contains(id));
    for (final p in {...u.polygonsToAdd, ...u.polygonsToChange}) {
      _alanlar[p.polygonId] = p;
    }
  }

  @override
  Future<void> updateCircles(CircleUpdates u, {required int mapId}) async {
    _daireler.removeWhere((id, _) => u.circleIdsToRemove.contains(id));
    for (final d in {...u.circlesToAdd, ...u.circlesToChange}) {
      _daireler[d.circleId] = d;
    }
  }

  @override
  Future<void> updateMapConfiguration(
    MapConfiguration configuration, {
    required int mapId,
  }) async {}

  @override
  Stream<MapTapEvent> onTap({required int mapId}) => dokunuslar.stream;
  @override
  Stream<CameraMoveEvent> onCameraMove({required int mapId}) => kamera.stream;
  @override
  Stream<CameraIdleEvent> onCameraIdle({required int mapId}) => durdu.stream;
  @override
  void dispose({required int mapId}) {}
}

class _Yer extends StatefulWidget {
  final VoidCallback onOlustu;
  const _Yer({required this.onOlustu});
  @override
  State<_Yer> createState() => _YerState();
}

class _YerState extends State<_Yer> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.onOlustu());
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

/// Apple eklentisinin gerçek Dart kodunu, yerel tarafı taklit ederek sürer.
class SahteApple {
  final WidgetTester t;
  final cagrilar = <MethodCall>[];
  late MethodChannel _kanal;

  SahteApple(this.t) {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final mesajci = t.binding.defaultBinaryMessenger;
    mesajci.setMockMethodCallHandler(SystemChannels.platform_views, (m) async {
      if (m.method == 'create') {
        final id = (m.arguments as Map)['id'];
        _kanal = MethodChannel('apple_maps_plugin.luisthein.de/apple_maps_$id');
        mesajci.setMockMethodCallHandler(_kanal, (m) async {
          cagrilar.add(m);
          return null;
        });
      }
      return null;
    });
  }

  Iterable<dynamic> degisen(String cagri, String liste) => cagrilar
      .where((m) => m.method == cagri)
      .expand((m) => (m.arguments as Map)[liste] as List? ?? const []);

  Future<void> _gonder(String ad, Object? veri) =>
      t.binding.defaultBinaryMessenger.handlePlatformMessage(
        _kanal.name,
        _kanal.codec.encodeMethodCall(MethodCall(ad, veri)),
        (_) {},
      );

  Future<void> dokun(HaritaNoktasi n) => _gonder('map#onTap', {
    'position': [n.enlem, n.boylam],
  });

  Future<void> yakinlas(double yakinlik) async {
    await _gonder('camera#onMove', {
      'position': {
        'heading': 0.0,
        'pitch': 0.0,
        'target': [38.0, 32.5],
        'zoom': yakinlik,
      },
    });
    await _gonder('camera#onIdle', '');
  }
}
