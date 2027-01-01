import 'package:ciftlik_yonetim/core/di/providers.dart';
import 'package:ciftlik_yonetim/core/models/farm_models.dart';
import 'package:ciftlik_yonetim/core/services/farm_service.dart';
import 'package:ciftlik_yonetim/features/farms/presentation/pages/farm_members_page.dart';
import 'package:ciftlik_yonetim/features/farms/presentation/providers/farm_provider.dart';
import 'package:ciftlik_yonetim/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Firebase'e dokunmadan sayfanin cagirdigi metotlari kaydeder.
class _SahteServis implements FarmService {
  String? gecilen;

  @override
  Future<void> setActiveFarm(String userId, String farmId) async =>
      gecilen = farmId;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

FarmInfo _ciftlik(String id, String ad) =>
    FarmInfo(id: id, name: ad, ownerId: 'baskasi', createdAt: DateTime(2026));

MultiFarmRequest _istek(
  String durum, {
  String id = 'i1',
  DateTime? karar,
  String? neden,
}) => MultiFarmRequest(
  id: id,
  userId: 'ben',
  userEmail: 'ben@ornek.com',
  userName: 'Ben',
  farmId: 'ikinciCiftlik',
  farmName: 'Yılmaz Çiftliği',
  role: FarmRole.member,
  status: durum,
  requestedAt: DateTime.now().subtract(const Duration(days: 1)),
  reviewedAt: karar,
  rejectReason: neden,
);

Future<_SahteServis> _ac(
  WidgetTester tester, {
  FarmInfo? acik,
  List<FarmInfo> ciftlikler = const [],
  List<MultiFarmRequest> istekler = const [],
}) async {
  final servis = _SahteServis();
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserIdProvider.overrideWithValue('ben'),
        farmServiceProvider.overrideWithValue(servis),
        activeFarmProvider.overrideWith((ref) => Stream.value(acik)),
        userFarmsProvider.overrideWith((ref) async => ciftlikler),
        myRequestsProvider.overrideWith((ref) => Stream.value(istekler)),
        farmMembersProvider.overrideWith((ref) => Stream.value(const [])),
        farmInvitesProvider.overrideWith((ref) => Stream.value(const [])),
      ],
      child: const MaterialApp(home: FarmMembersPage()),
    ),
  );
  await tester.pumpAndSettle();
  return servis;
}

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  final birinci = _ciftlik('birinciCiftlik', 'Demir Besi');
  final ikinci = _ciftlik('ikinciCiftlik', 'Yılmaz Çiftliği');

  testWidgets('ciftligi olan kullanici davet kodu girebiliyor', (t) async {
    await _ac(t, acik: birinci, ciftlikler: [birinci]);

    await t.tap(find.text('Koda Katıl'));
    await t.pumpAndSettle();

    expect(find.text('Başka Çiftliğe Katıl'), findsOneWidget);
    expect(find.text('İstek Gönder'), findsOneWidget);
  });

  testWidgets('bekleyen istek sayfada gorunuyor', (t) async {
    await _ac(
      t,
      acik: birinci,
      ciftlikler: [birinci],
      istekler: [_istek('pending')],
    );

    expect(find.text('Yılmaz Çiftliği'), findsOneWidget);
    expect(find.text('Bekliyor'), findsOneWidget);
  });

  testWidgets('reddedilen istekte yoneticinin gerekcesi gorunuyor', (t) async {
    await _ac(
      t,
      acik: birinci,
      ciftlikler: [birinci],
      istekler: [
        _istek('rejected', karar: DateTime.now(), neden: 'Sahibi onaylamadı.'),
      ],
    );

    expect(find.text('Reddedildi'), findsOneWidget);
    expect(find.text('Sahibi onaylamadı.'), findsOneWidget);
  });

  testWidgets('onaylanan ciftlige gecilebiliyor', (t) async {
    final servis = await _ac(
      t,
      acik: birinci,
      ciftlikler: [birinci, ikinci],
      istekler: [_istek('approved', karar: DateTime.now())],
    );

    expect(find.text('Onaylandı'), findsOneWidget);
    // Acik olan ciftlikte "Geç" yok, yalnizca otekinde var.
    await t.tap(find.text('Geç'));
    await t.pumpAndSettle();

    expect(servis.gecilen, 'ikinciCiftlik');
  });

  testWidgets('acik ciftligi kalmayan kullanici otekine gecebiliyor', (
    t,
  ) async {
    final servis = await _ac(t, ciftlikler: [ikinci]);

    await t.tap(find.text('Geç'));
    await t.pumpAndSettle();

    expect(servis.gecilen, 'ikinciCiftlik');
  });

  group('Bildirim', () {
    final simdi = DateTime(2027, 1, 10);

    test('bekleyen istek bildirim uretmiyor', () {
      expect(katilmaBildirimleri([_istek('pending')], simdi), isEmpty);
    });

    test('onay ve ret bildirime donusuyor', () {
      final b = katilmaBildirimleri([
        _istek('approved', id: 'a', karar: DateTime(2027, 1, 9)),
        _istek(
          'rejected',
          id: 'b',
          karar: DateTime(2027, 1, 8),
          neden: 'Sahibi onaylamadı.',
        ),
      ], simdi);

      expect(b.map((n) => n.title), [
        'Katılma isteğiniz onaylandı',
        'Katılma isteğiniz reddedildi',
      ]);
      expect(b.last.body, contains('Sahibi onaylamadı.'));
    });

    test('bir haftadan eski sonuc bildirimlerde kalmiyor', () {
      expect(
        katilmaBildirimleri([
          _istek('approved', karar: DateTime(2027, 1, 3)),
        ], simdi),
        isEmpty,
      );
    });
  });
}
