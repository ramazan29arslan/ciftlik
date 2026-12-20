import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ciftlik_yonetim/shared/widgets/il_ilce_secici.dart';

void main() {
  /// Secici kendi durumunu tutmuyor; cagiran taraf tutuyor. Test de oyle
  /// sararak gercek kullanimi taklit ediyor.
  Widget sar({
    String? il,
    String? ilce,
    required void Function(String?, String?) onChanged,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: IlIlceSecici(
          il: il,
          ilce: ilce,
          onChanged: onChanged,
          zorunlu: true,
        ),
      ),
    );
  }

  testWidgets('il secilmeden ilce listesi kapali', (t) async {
    await t.pumpWidget(sar(onChanged: (_, _) {}));
    expect(find.text('Önce il seçin'), findsOneWidget);
  });

  testWidgets('il secilince o ilin ilceleri geliyor', (t) async {
    await t.pumpWidget(sar(il: 'Bayburt', onChanged: (_, _) {}));
    await t.tap(find.byType(DropdownButtonFormField<String>).last);
    await t.pumpAndSettle();
    // Bayburt buyuksehir degil: Merkez secilebilmeli.
    expect(find.text('Merkez'), findsWidgets);
    expect(find.text('Aydıntepe'), findsWidgets);
  });

  testWidgets('il degisince ilce temizleniyor', (t) async {
    String? il = 'Adana';
    String? ilce = 'Ceyhan';
    await t.pumpWidget(
      StatefulBuilder(
        builder: (c, setState) => sar(
          il: il,
          ilce: ilce,
          onChanged: (y, d) => setState(() {
            il = y;
            ilce = d;
          }),
        ),
      ),
    );
    expect(find.text('Ceyhan'), findsOneWidget);

    // Il'i degistir: Ceyhan yeni ilin ilcesi degil, gorunmemeli.
    // Adiyaman listede Adana'nin hemen ardinda — 81 illik acilir menu
    // kaydirmali, uzaktaki bir il test ortaminda cizilmiyor.
    await t.tap(find.byType(DropdownButtonFormField<String>).first);
    await t.pumpAndSettle();
    await t.tap(find.text('Adıyaman').last);
    await t.pumpAndSettle();

    expect(il, 'Adıyaman');
    expect(ilce, isNull);
    expect(find.text('Ceyhan'), findsNothing);
  });

  testWidgets('zorunluyken il secilmeden dogrulama kaliyor', (t) async {
    final anahtar = GlobalKey<FormState>();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: anahtar,
            child: IlIlceSecici(
              il: null,
              ilce: null,
              onChanged: (_, _) {},
              zorunlu: true,
            ),
          ),
        ),
      ),
    );
    expect(anahtar.currentState!.validate(), isFalse);
    await t.pump();
    expect(find.text('İl seçin'), findsOneWidget);
  });
}
