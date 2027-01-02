import 'package:ciftlik_yonetim/core/theme/tema_verisi.dart';
import 'package:ciftlik_yonetim/core/theme/uygulama_temasi.dart';
import 'package:ciftlik_yonetim/features/stock/presentation/pages/stock_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'temalar/ornek_ciftlik.dart';

/// Dugmenin zemini, dugmenin sol ust kosesine gore.
Path _zemin(WidgetTester t, Finder dugme) {
  final sekil = t
      .widget<Material>(
        find.descendant(of: dugme, matching: find.byType(Material)).first,
      )
      .shape!;
  return sekil.getOuterPath(Offset.zero & t.getSize(dugme));
}

void main() {
  for (final tema in UygulamaTemasi.values) {
    testWidgets('${tema.ad}: Hareket Ekle yazisi dugmenin icinde', (t) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await t.pumpWidget(
        ProviderScope(
          overrides: OrnekCiftlik.dolu().ustler(prefs),
          child: MaterialApp(
            theme: temaVerisi(tema),
            home: const StockDetailPage(stockId: 'st1'),
          ),
        ),
      );
      await t.pump();

      final dugme = find.byType(FloatingActionButton);
      final kose = t.getTopLeft(dugme);
      final zemin = _zemin(t, dugme);
      final yazi = t.getRect(find.text('Hareket Ekle')).shift(-kose);
      final simge = t
          .getRect(find.descendant(of: dugme, matching: find.byType(Icon)))
          .shift(-kose);
      expect(zemin.contains(yazi.centerLeft), isTrue);
      expect(zemin.contains(yazi.centerRight), isTrue);
      expect(zemin.contains(simge.centerLeft), isTrue);
    });
  }

  testWidgets('klasik temada yazisiz ekleme dugmesi yuvarlak kaliyor', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: temaVerisi(UygulamaTemasi.klasik),
        home: Scaffold(
          floatingActionButton: FloatingActionButton(
            onPressed: () {},
            child: const Icon(Icons.add),
          ),
        ),
      ),
    );
    final zemin = _zemin(t, find.byType(FloatingActionButton));
    expect(zemin.getBounds(), const Rect.fromLTWH(0, 0, 56, 56));
    // Dairenin tam ustunde ve hemen disinda.
    const kose45 = 28 - 28 * 0.7071;
    expect(zemin.contains(const Offset(kose45 + .5, kose45 + .5)), isTrue);
    expect(zemin.contains(const Offset(kose45 - .5, kose45 - .5)), isFalse);
  });
}
