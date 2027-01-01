import 'package:ciftlik_yonetim/core/router/app_router.dart';
import 'package:ciftlik_yonetim/features/notifications/domain/hatirlatma_plani.dart';
import 'package:ciftlik_yonetim/features/notifications/presentation/providers/hatirlatma_provider.dart';
import 'package:ciftlik_yonetim/features/notifications/presentation/widgets/bildirim_kapisi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'sahte_kanal.dart';

void main() {
  late SahteKanal kanal;

  void kapiTesti(String ad, Future<void> Function(WidgetTester) govde) {
    testWidgets(ad, (tester) async {
      kanal = SahteKanal.kur(TargetPlatform.android);
      try {
        await govde(tester);
      } finally {
        kanal.kaldir();
      }
    });
  }

  /// Uygulamanin gercek baglantisi; yalnizca sayfalar yerine metin var.
  Future<void> uygulamayiAc(
    WidgetTester tester, {
    List<PlanliBildirim>? plan,
  }) async {
    final router = GoRouter(
      initialLocation: AppRoutes.dashboard,
      routes: [
        GoRoute(
          path: AppRoutes.dashboard,
          builder: (_, _) => const Text('ana sayfa'),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (_, _) => const Text('bildirimler'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          routerProvider.overrideWithValue(router),
          hatirlatmaPlaniProvider.overrideWithValue(plan),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) => BildirimKapisi(child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  kapiTesti('normal açılışta ana sayfa kalır', (tester) async {
    await uygulamayiAc(tester);
    expect(find.text('ana sayfa'), findsOneWidget);
  });

  kapiTesti('bildirime dokunarak açılınca Bildirimler sayfası gelir', (
    tester,
  ) async {
    kanal.bildirimdenAcildi = true;
    await uygulamayiAc(tester);
    expect(find.text('bildirimler'), findsOneWidget);
  });

  kapiTesti('uygulama açıkken dokununca Bildirimler sayfası gelir', (
    tester,
  ) async {
    await uygulamayiAc(tester);
    await kanal.dokun();
    await tester.pumpAndSettle();
    expect(find.text('bildirimler'), findsOneWidget);
  });

  kapiTesti('açılınca plan telefona kurulur', (tester) async {
    await uygulamayiAc(
      tester,
      plan: [
        PlanliBildirim(
          kimlik: 20990105,
          zaman: DateTime(2099, 1, 5, 8),
          baslik: 'Bugün aşı zamanı',
          metin: 'Sarıkız — Şap',
        ),
      ],
    );
    await tester.pump(const Duration(seconds: 1));
    expect(kanal.kurulu.keys, [20990105]);
  });
}
