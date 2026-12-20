import 'package:ciftlik_yonetim/core/di/settings_provider.dart';
import 'package:ciftlik_yonetim/core/di/yakit_gecmis_provider.dart';
import 'package:ciftlik_yonetim/core/services/yakit_fiyat_servisi.dart';
import 'package:ciftlik_yonetim/features/dashboard/presentation/pages/yakit_fiyatlari_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 60 gunluk, her gun biraz zamlanan ornek kayit.
List<GunlukYakit> _ornekGecmis({int gun = 60}) {
  final bugun = DateTime(2026, 12, 20);
  return List.generate(gun, (i) {
    final t = bugun.subtract(Duration(days: gun - 1 - i));
    return GunlukYakit(
      gun: t,
      motorin: 80 + i * 0.12,
      benzin: 70 + i * 0.1,
      lpg: 44 + i * 0.04,
    );
  });
}

Future<void> _ac(
  WidgetTester tester, {
  required List<GunlukYakit> gecmis,
  String il = 'Konya',
  Size boyut = const Size(375, 812),
}) async {
  SharedPreferences.setMockInitialValues({'kullanici_il': il});
  tester.view.physicalSize = boyut;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        yakitGecmisiProvider.overrideWith((ref) async => gecmis),
      ],
      child: const MaterialApp(
        locale: Locale('tr', 'TR'),
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: [Locale('tr', 'TR')],
        home: YakitFiyatlariPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('kayitlar yuklenince fiyat tablosu cizilir', (tester) async {
    await _ac(tester, gecmis: _ornekGecmis());

    expect(find.text('Yakıt Fiyatları'), findsOneWidget);
    expect(find.text('Değişim'), findsOneWidget);
    expect(find.text('Günlük kayıtlar'), findsOneWidget);
    // Uc yakit turu de degisim kartiyla geliyor.
    expect(find.text('Motorin (Dizel)'), findsOneWidget);
    expect(find.text('LPG (Otogaz)'), findsOneWidget);
    // 'Benzin' hem degisim kartinin basligi hem tablo sutunu: ikisi de olmali.
    expect(find.text('Benzin'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  // Asil risk tasma: uc fiyat sutunu + tarih dar ekranda sigmali.
  for (final boyut in const [
    Size(320, 640), // en dar desteklenen
    Size(375, 812),
    Size(430, 932),
  ]) {
    testWidgets('${boyut.width.toInt()}px genislikte tasma yok', (
      tester,
    ) async {
      await _ac(tester, gecmis: _ornekGecmis(), boyut: boyut);
      expect(
        tester.takeException(),
        isNull,
        reason: '${boyut.width}px genislikte tasma',
      );
    });
  }

  testWidgets('il secilmemisse il secmeye yonlendirir', (tester) async {
    await _ac(tester, gecmis: const [], il: '');
    expect(find.text('Önce il seçin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('il var ama kayit yoksa bos durum gosterir', (tester) async {
    await _ac(tester, gecmis: const []);
    expect(find.text('Kayıt yok'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // Tek gunluk kayitta karsilastiracak bir sey yok: sayfa yine de
  // acilmali, yuzde uydurmamali.
  testWidgets('tek gunluk kayitta karsilastirma yapmaz', (tester) async {
    await _ac(tester, gecmis: _ornekGecmis(gun: 1));
    expect(find.text('Günlük kayıtlar'), findsOneWidget);
    expect(find.textContaining('Değişmedi'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  // 10 yillik kayit ~3650 satir. Hepsini birden cizen bir Column acilisi
  // kilitlerdi; sliver listesi yalnizca gorunenleri cizmeli.
  testWidgets('10 yillik kayit acilir ve yalnizca gorunen satirlar cizilir', (
    tester,
  ) async {
    await _ac(tester, gecmis: _ornekGecmis(gun: 3650));

    expect(find.text('3650 gün'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Ekrana sigandan cok daha azi cizilmis olmali.
    final cizilen = tester.widgetList(find.byType(ListTile)).length +
        tester.widgetList(find.textContaining('Ara 2026')).length;
    expect(cizilen, lessThan(100),
        reason: 'tembel cizim calismiyor, $cizilen oge cizildi');
  });

  testWidgets('tarih secici 10 yil geriye acilir', (tester) async {
    await _ac(tester, gecmis: _ornekGecmis(gun: 3650));
    // Baslangic en eski kayit: 3650 gun once.
    expect(find.textContaining('Karşılaştır:'), findsOneWidget);
    expect(find.textContaining('2016'), findsWidgets);
  });

  testWidgets('kaynak ve kayit baslangici yaziyor', (tester) async {
    // Not listenin en altinda; ListView tembel cizdigi icin once oraya in.
    await _ac(tester, gecmis: _ornekGecmis(gun: 5));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();

    expect(find.textContaining('Petrol Ofisi'), findsOneWidget);
    expect(find.textContaining('Kayıt 16 Ara 2026 tarihinde başladı'),
        findsOneWidget);
  });
}
