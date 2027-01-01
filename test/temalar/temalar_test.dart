import 'dart:io';

import 'package:ciftlik_yonetim/core/services/firestore_service.dart';
import 'package:ciftlik_yonetim/core/router/app_router.dart';
import 'package:ciftlik_yonetim/core/theme/app_theme.dart';
import 'package:ciftlik_yonetim/core/theme/tema_verisi.dart';
import 'package:ciftlik_yonetim/core/theme/uygulama_temasi.dart';
import 'package:ciftlik_yonetim/features/animals/presentation/pages/animals_list_page.dart';
import 'package:ciftlik_yonetim/features/animals/presentation/providers/animals_provider.dart';
import 'package:ciftlik_yonetim/features/buildings/presentation/pages/buildings_list_page.dart';
import 'package:ciftlik_yonetim/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:ciftlik_yonetim/features/fields/presentation/pages/fields_list_page.dart';
import 'package:ciftlik_yonetim/features/fields/presentation/providers/fields_provider.dart';
import 'package:ciftlik_yonetim/features/notifications/domain/entities/app_notification.dart';
import 'package:ciftlik_yonetim/features/notifications/domain/hatirlatma_plani.dart';
import 'package:ciftlik_yonetim/features/notifications/presentation/providers/hatirlatma_provider.dart';
import 'package:ciftlik_yonetim/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:ciftlik_yonetim/features/stock/presentation/pages/stock_list_page.dart';
import 'package:ciftlik_yonetim/features/temalar/harita/harita_ana_sayfa.dart';
import 'package:ciftlik_yonetim/features/temalar/harita/harita_iskelet.dart';
import 'package:ciftlik_yonetim/features/temalar/kupe/kupe_ana_sayfa.dart';
import 'package:ciftlik_yonetim/features/temalar/kupe/kupe_iskelet.dart';
import 'package:ciftlik_yonetim/features/temalar/ortak/bolumler.dart';
import 'package:ciftlik_yonetim/features/temalar/ortak/isler.dart';
import 'package:ciftlik_yonetim/features/vehicles/presentation/pages/vehicles_list_page.dart';
import 'package:ciftlik_yonetim/shared/widgets/main_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../bildirim/sahte_kanal.dart';
import 'ornek_ciftlik.dart';

/// Test yazi tipinin her harfi kare; tasma denetimi ancak gercek yazi
/// tipiyle anlamli.
Future<void> _yaziTipleri() async {
  for (final (aile, dosyalar) in const [
    (TemaYazi.kupe, ['SofiaSans-500', 'SofiaSans-700']),
    (TemaYazi.kupeDar, ['SofiaSansCondensed-800']),
    (TemaYazi.harita, ['Gabarito-400', 'Gabarito-600', 'Gabarito-700']),
  ]) {
    final yukleyici = FontLoader(aile);
    for (final d in dosyalar) {
      final bayt = File('assets/fonts/$d.ttf').readAsBytesSync();
      yukleyici.addFont(Future.value(ByteData.sublistView(bayt)));
    }
    await yukleyici.load();
  }
}

Future<void> _bekle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(_yaziTipleri);

  group('tema secimi', () {
    test('kayit yoksa ya da taninmiyorsa klasik', () async {
      SharedPreferences.setMockInitialValues({});
      var prefs = await SharedPreferences.getInstance();
      expect(UygulamaTemasiNotifier(prefs).state, UygulamaTemasi.klasik);

      SharedPreferences.setMockInitialValues({
        UygulamaTemasiNotifier.anahtar: 'kaldirilmis_tema',
      });
      prefs = await SharedPreferences.getInstance();
      expect(UygulamaTemasiNotifier(prefs).state, UygulamaTemasi.klasik);
    });

    test('secilen tema sonraki acilista duruyor', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await UygulamaTemasiNotifier(prefs).sec(UygulamaTemasi.harita);
      expect(UygulamaTemasiNotifier(prefs).state, UygulamaTemasi.harita);
    });

    test('klasik temanin renkleri AppTheme ile ayni', () {
      // ThemeData'nin kendisi karsilastirilamiyor: dugme stillerindeki
      // fonksiyonlar her okumada yeniden olusuyor.
      final tema = temaVerisi(UygulamaTemasi.klasik);
      final eski = AppTheme.lightTheme;
      expect(tema.colorScheme, eski.colorScheme);
      expect(tema.textTheme, eski.textTheme);
      expect(tema.appBarTheme, eski.appBarTheme);
      expect(tema.inputDecorationTheme, eski.inputDecorationTheme);
      expect(tema.scaffoldBackgroundColor, eski.scaffoldBackgroundColor);
      expect(tema.floatingActionButtonTheme, eski.floatingActionButtonTheme);
    });

    testWidgets('secim ekrani temayi hemen uyguluyor', (t) async {
      final kap = await temaylaAc(t, yol: AppRoutes.tema);
      expect(kap.read(uygulamaTemasiProvider), UygulamaTemasi.klasik);

      await t.tap(find.text('Küpe'));
      await _bekle(t);
      expect(kap.read(uygulamaTemasiProvider), UygulamaTemasi.kupe);

      await t.tap(find.text('Klasik'));
      await _bekle(t);
      expect(kap.read(uygulamaTemasiProvider), UygulamaTemasi.klasik);
    });
  });

  group('klasik tema eski sayfalari aciyor', () {
    final sayfalar = <String, Type>{
      AppRoutes.dashboard: DashboardPage,
      AppRoutes.animals: AnimalsListPage,
      AppRoutes.vehicles: VehiclesListPage,
      AppRoutes.fields: FieldsListPage,
      AppRoutes.stock: StockListPage,
      AppRoutes.buildings: BuildingsListPage,
    };
    for (final MapEntry(key: yol, value: sayfa) in sayfalar.entries) {
      testWidgets(yol, (t) async {
        await temaylaAc(t, yol: yol);
        expect(find.byType(sayfa), findsOneWidget);
        expect(find.byType(MainScaffold), findsOneWidget);
        // Klasik sayfalar dar ekranda test yazi tipiyle tasabiliyor;
        // burada duzen degil, hangi sayfanin acildigi sinaniyor.
        t.takeException();
      });
    }
  });

  // Her sayfa dar, olagan ve genis telefonda; dolu ve bos ciftlikle.
  // Tasma olursa test kendiliginden dusuyor.
  for (final tema in [UygulamaTemasi.kupe, UygulamaTemasi.harita]) {
    for (final (ad, ekran, guvenli) in const [
      ('320', Size(320, 568), EdgeInsets.only(top: 20)),
      ('390', Size(390, 844), EdgeInsets.only(top: 47, bottom: 34)),
      ('430', Size(430, 932), EdgeInsets.only(top: 59, bottom: 34)),
    ]) {
      testWidgets('${tema.ad} $ad genislikte tasmiyor', (t) async {
        for (final ciftlik in [OrnekCiftlik.dolu(), OrnekCiftlik.bos]) {
          for (final yol in [
            AppRoutes.dashboard,
            for (final b in Bolum.values) b.yol,
            AppRoutes.tema,
          ]) {
            await temaylaAc(
              t,
              tema: tema,
              yol: yol,
              ciftlik: ciftlik,
              ekran: ekran,
              guvenli: guvenli,
            );
            expect(t.takeException(), isNull, reason: yol);
          }
        }
      });
    }
  }

  // Uygulama acilirken listeler bos, kayitlar sonra geliyor.
  for (final tema in [UygulamaTemasi.kupe, UygulamaTemasi.harita]) {
    testWidgets('${tema.ad}: kayitlar sonradan gelince de ciziliyor', (
      t,
    ) async {
      final kap = await temaylaAc(t, tema: tema, ciftlik: OrnekCiftlik.bos);
      final dolu = OrnekCiftlik.dolu();
      // ignore: invalid_use_of_protected_member
      kap.read(fieldsNotifierProvider.notifier).state = dolu.tarlalar;
      await _bekle(t);
      // ignore: invalid_use_of_protected_member
      kap.read(animalsNotifierProvider.notifier).state = dolu.hayvanlar;
      // ignore: invalid_use_of_protected_member
      kap.read(vaccinationsNotifierProvider.notifier).state = dolu.asilar;
      await _bekle(t);
      expect(t.takeException(), isNull);
      expect(find.text('Sarıkız'), findsOneWidget);
    });
  }

  // Her tema ana sayfasini kendi ciziyor; biri sormayi unutursa o temayi
  // secenin telefonuna hic hatirlatma gelmez.
  for (final tema in [UygulamaTemasi.kupe, UygulamaTemasi.harita]) {
    testWidgets('${tema.ad}: ana sayfa bildirim iznini soruyor', (t) async {
      final kanal = SahteKanal.kur(TargetPlatform.iOS)..izin = false;
      try {
        await temaylaAc(
          t,
          tema: tema,
          ekUstler: [
            telefonBildirimleriProvider.overrideWith((ref) => kanal.servis()),
            hatirlatmaPlaniProvider.overrideWithValue([
              PlanliBildirim(
                kimlik: 20990105,
                zaman: DateTime(2099, 1, 5, 8),
                baslik: 'Bugün aşı zamanı',
                metin: 'Sarıkız',
              ),
            ]),
          ],
        );
        await _bekle(t);
        expect(
          find.text('Hatırlatmalar telefonunuza gelsin mi?'),
          findsOneWidget,
        );
        await t.tap(find.text('İzin ver'));
        await _bekle(t);
        expect(kanal.yontemler, contains('requestPermissions'));
      } finally {
        kanal.kaldir();
      }
    });
  }

  group('isler', () {
    testWidgets('bugunun isi basta, yazilar kisa cumle', (t) async {
      final kap = await temaylaAc(t, tema: UygulamaTemasi.kupe);
      final isler = kap.read(ciftlikIsleriProvider);

      expect(isler.map((i) => i.tur), [
        IsTuru.asi,
        IsTuru.ariza,
        IsTuru.stok,
        IsTuru.stok,
        IsTuru.bakim,
        IsTuru.asi,
      ]);
      expect(isler.first.baslik, 'Sarıkız');
      expect(isler.first.aciklama, 'Bugün şap aşısı yapılacak');
      // Adinda "aşısı" gecen asida kelime tekrar etmiyor.
      expect(isler.last.aciklama, '6 gün sonra çiçek aşısı yapılacak');
      expect(islerBasligi(isler), 'Bugün 4 iş var');
      expect(islerBasligi(const []), 'Bugün iş yok');
    });

    testWidgets('is olmayan bildirim ana sayfada ayri satirda', (t) async {
      final haber = AppNotification(
        id: 'join_1',
        farmId: 'f',
        title: 'Katılma isteğiniz onaylandı',
        body: 'Komşu çiftliğine geçmek için dokunun',
        type: NotificationType.general,
        priority: NotificationPriority.high,
        entityType: 'farmRequest',
        scheduledAt: DateTime.now(),
        createdAt: DateTime.now(),
      );
      for (final tema in [UygulamaTemasi.kupe, UygulamaTemasi.harita]) {
        final kap = await temaylaAc(
          t,
          tema: tema,
          ciftlik: OrnekCiftlik.bos,
          ekUstler: [
            notificationsProvider.overrideWith((ref) => [haber]),
          ],
        );
        expect(kap.read(ciftlikIsleriProvider), isEmpty);
        await t.tap(find.text('Katılma isteğiniz onaylandı'));
        await _bekle(t);
        expect(find.text('hedef:/farm-members'), findsOneWidget);
      }
    });
  });

  group('kupe', () {
    testWidgets('kutudan listeye, kupeden detaya', (t) async {
      await temaylaAc(t, tema: UygulamaTemasi.kupe);
      expect(find.byType(KupeAnaSayfa), findsOneWidget);
      expect(find.byType(KupeIskelet), findsOneWidget);

      await t.tap(find.text('Hayvanlar'));
      await _bekle(t);
      // Alttaki dugme bulunulan bolume gore degisiyor.
      expect(find.text('Hayvan ekle'), findsOneWidget);

      await t.tap(find.text('0417'));
      await _bekle(t);
      expect(find.text('hedef:/animals/detail/h1'), findsOneWidget);
    });

    testWidgets('form acikken alt menu yok', (t) async {
      await temaylaAc(t, tema: UygulamaTemasi.kupe, yol: AppRoutes.animals);
      await t.tap(find.text('Hayvan ekle'));
      await _bekle(t);
      expect(find.text('hedef:/animals/add'), findsOneWidget);
      expect(find.text('Ana sayfa'), findsNothing);
    });

    testWidgets('grup ve arama listeyi daraltiyor', (t) async {
      await temaylaAc(t, tema: UygulamaTemasi.kupe, yol: AppRoutes.animals);
      await t.tap(find.text('Keçi 4'));
      await _bekle(t);
      expect(find.text('0417'), findsNothing);
      expect(find.text('2110'), findsOneWidget);

      await t.tap(find.text('Keçi 4'));
      await _bekle(t);
      await t.enterText(find.byType(TextField), 'SARIKIZ');
      await _bekle(t);
      expect(find.text('0417'), findsOneWidget);
      expect(find.text('0422'), findsNothing);
    });

    testWidgets('asi yapildi: yeni kayit var, hatirlatma kalkiyor', (t) async {
      final kap = await temaylaAc(t, tema: UygulamaTemasi.kupe);
      await t.tap(find.text('Aşıyı yaptım'));
      await _bekle(t);
      await t.tap(find.text('Aşıyı kaydet'));
      await _bekle(t);

      final asilar = kap
          .read(vaccinationsNotifierProvider)
          .where((a) => a.animalId == 'h1')
          .toList();
      expect(asilar, hasLength(2));
      expect(asilar.every((a) => a.nextVaccinationDate == null), isTrue);
      expect(
        kap.read(ciftlikIsleriProvider).where((i) => i.baslik == 'Sarıkız'),
        isEmpty,
      );
    });

    testWidgets('silme onay istiyor, asi kayitlarini da siliyor', (t) async {
      final kap = await temaylaAc(
        t,
        tema: UygulamaTemasi.kupe,
        yol: AppRoutes.animals,
      );
      Future<void> silmeyiSor() async {
        await t.tap(find.byTooltip('Düzenle veya sil').first);
        await _bekle(t);
        await t.tap(find.text('Sil'));
        await _bekle(t);
        expect(find.text('Sarıkız silinsin mi?'), findsOneWidget);
      }

      final depo = kap.read(firestoreServiceProvider) as SahteDepo;

      await silmeyiSor();
      await t.tap(find.text('Vazgeç'));
      await _bekle(t);
      expect(depo.silinenler, isEmpty);

      await silmeyiSor();
      await t.tap(find.text('Sil'));
      await _bekle(t);
      expect(depo.silinenler, ['animals/h1', 'vaccinations/a1']);
    });
  });

  group('harita', () {
    testWidgets('etikete ve tarlanin kendisine dokununca detay', (t) async {
      await temaylaAc(t, tema: UygulamaTemasi.harita);
      expect(find.byType(HaritaAnaSayfa), findsOneWidget);
      expect(find.byType(HaritaIskelet), findsOneWidget);

      await t.tap(find.text('Köyaltı'));
      await _bekle(t);
      expect(find.text('hedef:/fields/detail/t1'), findsOneWidget);

      await t.tap(find.text('Çiftlik'));
      await _bekle(t);
      // Etiketin altinda, topragin uzerinde bir nokta.
      final etiket = t.getCenter(find.text('Köyaltı'));
      await t.tapAt(etiket + const Offset(0, 42));
      await _bekle(t);
      expect(find.text('hedef:/fields/detail/t1'), findsOneWidget);
    });

    testWidgets('sigmayan tarlalar sayiyla, kalani listede', (t) async {
      await temaylaAc(
        t,
        tema: UygulamaTemasi.harita,
        ciftlik: OrnekCiftlik.dolu(tarlaSayisi: 15),
      );
      // On iki yerin sonuncusu etikete ayriliyor: 11 tarla + "4 daha".
      expect(find.text('4 tarla daha'), findsOneWidget);
      expect(find.textContaining('Uzun adlı ova tarlası'), findsNWidgets(7));
    });

    testWidgets('surukleyince harita kayiyor', (t) async {
      await temaylaAc(t, tema: UygulamaTemasi.harita);
      final once = t.getCenter(find.text('4 yapı'));
      await t.drag(find.text('4 yapı'), const Offset(90, 0));
      await _bekle(t);
      expect(t.getCenter(find.text('4 yapı')).dx, greaterThan(once.dx + 30));
    });

    testWidgets('bos ciftlikte ekleme dugmeleri', (t) async {
      await temaylaAc(
        t,
        tema: UygulamaTemasi.harita,
        ciftlik: OrnekCiftlik.bos,
      );
      await t.tap(find.text('Tarla ekle'));
      await _bekle(t);
      expect(find.text('hedef:/fields/add'), findsOneWidget);
    });
  });
}
