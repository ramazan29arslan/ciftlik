import 'dart:async';

import 'package:ciftlik_yonetim/core/di/settings_provider.dart';
import 'package:ciftlik_yonetim/core/models/activity_log_model.dart';
import 'package:ciftlik_yonetim/core/models/farm_models.dart';
import 'package:ciftlik_yonetim/core/services/activity_log_service.dart';
import 'package:ciftlik_yonetim/core/services/firestore_service.dart';
import 'package:ciftlik_yonetim/features/auth/domain/entities/app_user.dart';
import 'package:ciftlik_yonetim/features/auth/presentation/providers/auth_provider.dart';
import 'package:ciftlik_yonetim/features/farms/presentation/providers/farm_provider.dart';
import 'package:ciftlik_yonetim/features/notifications/presentation/providers/hatirlatma_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sahte_kanal.dart';

/// Hangi ciftligin hangi koleksiyonunun ne zaman geldigini test belirliyor.
class _SahteFirestore implements FirestoreService {
  final _akislar = <String, StreamController<List<Map<String, dynamic>>>>{};

  StreamController<List<Map<String, dynamic>>> akis(
    String ciftlik,
    String koleksiyon,
  ) => _akislar.putIfAbsent(
    '$ciftlik/$koleksiyon',
    () => StreamController.broadcast(),
  );

  @override
  Stream<List<T>> stream<T>({
    required String farmId,
    required String collection,
    required T Function(Map<String, dynamic> data, String id) fromFirestore,
    List<List<dynamic>>? where,
    String orderBy = 'createdAt',
    bool descending = true,
  }) => akis(
    farmId,
    collection,
  ).stream.map((l) => [for (final v in l) fromFirestore(v, v['id'] as String)]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SahteLog implements ActivityLogService {
  @override
  Future<void> log({
    required LogAction action,
    required String entityType,
    required String entityId,
    required String entityName,
    String? details,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _koleksiyonlar = [
  'animals',
  'vaccinations',
  'vehicles',
  'maintenanceRecords',
  'stockItems',
  'documents',
];

void main() {
  late SahteKanal kanal;
  late _SahteFirestore firestore;
  late StreamController<AppUser?> oturum;
  late StreamController<UserProfile?> profil;
  late ProviderContainer kap;

  Future<void> bekle([int ms = 0]) =>
      Future<void>.delayed(Duration(milliseconds: ms + 20));

  /// Bir ciftligin verisini yollar; [haric] tutulanlar hic gelmez.
  Future<void> veriGelsin(
    String ciftlik, {
    String hayvan = 'Sarıkız',
    Set<String> haric = const {},
  }) async {
    for (final k in _koleksiyonlar) {
      if (haric.contains(k)) continue;
      firestore.akis(ciftlik, k).add(switch (k) {
        'animals' => [
          {'id': 'h1', 'tagNumber': 'TR-1', 'name': hayvan, 'type': 'Sığır'},
        ],
        'vaccinations' => [
          {
            'id': 'a1',
            'animalId': 'h1',
            'vaccineName': 'Şap',
            'vaccinationDate': '2098-07-01T00:00:00.000',
            'nextVaccinationDate': '2099-01-05T00:00:00.000',
          },
        ],
        _ => <Map<String, dynamic>>[],
      });
    }
    await bekle();
  }

  Future<void> girisYap({String? ciftlik = 'c1'}) async {
    oturum.add(const AppUser(uid: 'u1'));
    await bekle();
    profil.add(
      UserProfile(userId: 'u1', activeFarmId: ciftlik, farmIds: [?ciftlik]),
    );
    await bekle();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    kanal = SahteKanal.kur(TargetPlatform.iOS);
    firestore = _SahteFirestore();
    oturum = StreamController.broadcast();
    profil = StreamController.broadcast();
    kap = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => oturum.stream),
        userProfileStreamProvider.overrideWith((ref) {
          if (ref.watch(currentUserIdProvider) == null) {
            return const Stream.empty();
          }
          return profil.stream;
        }),
        firestoreServiceProvider.overrideWithValue(firestore),
        activityLogServiceProvider.overrideWithValue(_SahteLog()),
        telefonBildirimleriProvider.overrideWith((ref) => kanal.servis()),
        simdiProvider.overrideWithValue(() => DateTime(2099, 1, 1, 12)),
      ],
    );
    // Uygulamadaki gibi: plani esitleyici dinliyor.
    kap.listen(bildirimEsitleyiciProvider, (_, _) {});
    await bekle();
  });

  tearDown(() {
    kap.dispose();
    kanal.kaldir();
  });

  test('bütün veriler gelmeden plan bilinmiyor sayılır', () async {
    await girisYap();
    await veriGelsin('c1', haric: {'vaccinations'});
    expect(kap.read(hatirlatmaPlaniProvider), isNull);

    await veriGelsin('c1');
    final plan = kap.read(hatirlatmaPlaniProvider)!;
    expect(plan, hasLength(2));
    expect(plan.last.metin, 'Sarıkız — Şap');
  });

  // Asil tehlike bu: listeler bos basliyor. Yuklenmeden esitlenseydi her
  // acilista kurulu bildirimler silinir, kullanici uygulamayi hemen
  // kapatirsa geri gelmezdi.
  test('veri yüklenirken telefonda kurulu bildirimlere dokunmaz', () async {
    kanal.kurulu[20990105] = {'id': 20990105, 'title': 'önceki', 'body': ''};
    await girisYap();
    await veriGelsin('c1', haric: {'documents'});
    await bekle(700);
    expect(kanal.kurulu[20990105]!['title'], 'önceki');

    await veriGelsin('c1');
    await bekle(700);
    expect(kanal.kurulu.keys, unorderedEquals([20990104, 20990105]));
    expect(kanal.kurulu[20990105]!['title'], 'Bugün aşı zamanı');
  });

  test('profil gelmeden kişisel alanın boş verisiyle plan kurmaz', () async {
    oturum.add(const AppUser(uid: 'u1'));
    await bekle();
    await veriGelsin('u1');
    expect(kap.read(hatirlatmaPlaniProvider), isNull);
  });

  test('çıkış yapılınca telefondaki bildirimler silinir', () async {
    await girisYap();
    await veriGelsin('c1');
    await bekle(700);
    expect(kanal.kurulu, isNotEmpty);

    oturum.add(null);
    await bekle(700);
    expect(kanal.kurulu, isEmpty);
  });

  test('ayar kapatılınca silinir, açılınca yeniden kurulur', () async {
    await girisYap();
    await veriGelsin('c1');
    final ayar = kap.read(settingsProvider.notifier);

    await ayar.update(telefonBildirimleri: false);
    await bekle(700);
    expect(kanal.kurulu, isEmpty);

    await ayar.update(telefonBildirimleri: true);
    await bekle(700);
    expect(kanal.kurulu, hasLength(2));
  });

  test('ayar telefonda saklanır', () async {
    final ayar = kap.read(settingsProvider.notifier);
    await ayar.hazir;
    await ayar.update(telefonBildirimleri: false);
    final yeni = SettingsNotifier();
    await yeni.hazir;
    expect(yeni.state.telefonBildirimleri, isFalse);
  });

  test('çiftlik değişince yenisinin verisi gelene kadar bekler', () async {
    await girisYap();
    await veriGelsin('c1');
    profil.add(
      const UserProfile(
        userId: 'u1',
        activeFarmId: 'c2',
        farmIds: ['c1', 'c2'],
      ),
    );
    await bekle();
    expect(kap.read(hatirlatmaPlaniProvider), isNull);

    await veriGelsin('c2', hayvan: 'Karakız');
    expect(kap.read(hatirlatmaPlaniProvider)!.last.metin, 'Karakız — Şap');
  });

  // Ciftlikten cikarilan uye: Firestore okumayi reddediyor. Eski ciftligin
  // bildirimleri telefonda calmaya devam etmemeli.
  test('veriye erişim kalkmışsa eski bildirimler silinir', () async {
    kanal.kurulu[20990105] = {'id': 20990105, 'title': 'önceki', 'body': ''};
    await girisYap();
    for (final k in _koleksiyonlar) {
      firestore.akis('c1', k).addError(Exception('permission-denied'));
    }
    await bekle(700);
    expect(kanal.kurulu, isEmpty);
  });
}
