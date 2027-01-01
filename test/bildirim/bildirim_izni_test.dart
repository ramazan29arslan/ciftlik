import 'package:ciftlik_yonetim/core/di/settings_provider.dart';
import 'package:ciftlik_yonetim/features/notifications/domain/hatirlatma_plani.dart';
import 'package:ciftlik_yonetim/features/notifications/presentation/providers/hatirlatma_provider.dart';
import 'package:ciftlik_yonetim/features/notifications/presentation/widgets/bildirim_ayari_karti.dart';
import 'package:ciftlik_yonetim/features/notifications/presentation/widgets/bildirim_izni_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sahte_kanal.dart';

final _plan = [
  PlanliBildirim(
    kimlik: 20990105,
    zaman: DateTime(2099, 1, 5, 8),
    baslik: 'Bugün aşı zamanı',
    metin: 'Sarıkız — Şap',
  ),
];

void main() {
  late SahteKanal kanal;

  // Eklenti platformu debugDefaultTargetPlatformOverride'dan okuyor ve
  // widget testi, test govdesi bitmeden geri alinmasini istiyor.
  void izinTesti(String ad, Future<void> Function(WidgetTester) govde) {
    testWidgets(ad, (tester) async {
      SharedPreferences.setMockInitialValues({});
      kanal = SahteKanal.kur(TargetPlatform.iOS)..izin = false;
      try {
        await govde(tester);
      } finally {
        kanal.kaldir();
      }
    });
  }

  Future<void> ciz(
    WidgetTester tester,
    Widget icerik, {
    List<PlanliBildirim>? plan,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          telefonBildirimleriProvider.overrideWith((ref) => kanal.servis()),
          hatirlatmaPlaniProvider.overrideWithValue(plan),
        ],
        child: MaterialApp(home: Scaffold(body: icerik)),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('İzin sorusu', () {
    Widget dugme() => Consumer(
      builder: (context, ref, _) => TextButton(
        onPressed: () => BildirimIzniSorma.gerekirseSor(context, ref),
        child: const Text('sor'),
      ),
    );
    Future<void> sor(WidgetTester tester) async {
      await tester.tap(find.text('sor'));
      await tester.pumpAndSettle();
    }

    final pencere = find.byType(AlertDialog);

    izinTesti('kabul edilince telefondan izin istenir', (tester) async {
      await ciz(tester, dugme(), plan: _plan);
      await sor(tester);
      expect(pencere, findsOneWidget);
      expect(kanal.yontemler, isNot(contains('requestPermissions')));

      await tester.tap(find.text('İzin ver'));
      await tester.pumpAndSettle();
      expect(kanal.yontemler, contains('requestPermissions'));
      expect(pencere, findsNothing);
    });

    izinTesti('reddedilince telefona sorulmaz, bir daha da çıkmaz', (
      tester,
    ) async {
      await ciz(tester, dugme(), plan: _plan);
      await sor(tester);
      await tester.tap(find.text('Daha sonra'));
      await tester.pumpAndSettle();
      expect(kanal.yontemler, isNot(contains('requestPermissions')));

      await sor(tester);
      expect(pencere, findsNothing);
    });

    izinTesti('hatırlatılacak bir şey yoksa sormaz ama hakkı da yanmaz', (
      tester,
    ) async {
      await ciz(tester, dugme(), plan: const []);
      await sor(tester);
      expect(pencere, findsNothing);

      await tester.pumpWidget(const SizedBox());
      await ciz(tester, dugme(), plan: _plan);
      await sor(tester);
      expect(pencere, findsOneWidget);
    });

    izinTesti('izin zaten varsa sormaz', (tester) async {
      kanal.izin = true;
      await ciz(tester, dugme(), plan: _plan);
      await sor(tester);
      expect(pencere, findsNothing);
    });
  });

  group('Ayar kartı', () {
    izinTesti('izin yoksa uyarır, izin verilince uyarı kalkar', (tester) async {
      await ciz(tester, const BildirimAyariKarti());
      expect(find.textContaining('izin vermiyor'), findsOneWidget);

      await tester.tap(find.text('İzin ver'));
      await tester.pumpAndSettle();
      expect(find.textContaining('izin vermiyor'), findsNothing);
      expect(find.textContaining('08:00'), findsOneWidget);
    });

    izinTesti('telefon izni reddederse ayarlara yönlendirir', (tester) async {
      final izinKanali = <String>[];
      const ad = MethodChannel('flutter.baseflow.com/permissions/methods');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(ad, (
        c,
      ) async {
        izinKanali.add(c.method);
        return true;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          ad,
          null,
        ),
      );

      kanal.izinCevabi = false;
      await ciz(tester, const BildirimAyariKarti());
      await tester.tap(find.text('İzin ver'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ayarları aç'));
      await tester.pumpAndSettle();
      expect(izinKanali, ['openAppSettings']);

      // Kullanici telefon ayarindan acip donuyor.
      kanal.izin = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.textContaining('izin vermiyor'), findsNothing);
    });

    izinTesti('kapatılınca ayar kaydedilir, açılınca izin istenir', (
      tester,
    ) async {
      await ciz(tester, const BildirimAyariKarti());
      final kap = ProviderScope.containerOf(
        tester.element(find.byType(BildirimAyariKarti)),
      );

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(kap.read(settingsProvider).telefonBildirimleri, isFalse);
      expect(find.textContaining('izin vermiyor'), findsNothing);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(kap.read(settingsProvider).telefonBildirimleri, isTrue);
      expect(kanal.yontemler, contains('requestPermissions'));
    });
  });
}
