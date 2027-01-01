import 'package:ciftlik_yonetim/core/di/providers.dart';
import 'package:ciftlik_yonetim/core/models/farm_models.dart';
import 'package:ciftlik_yonetim/core/models/feedback_model.dart';
import 'package:ciftlik_yonetim/core/services/farm_service.dart';
import 'package:ciftlik_yonetim/core/services/feedback_service.dart';
import 'package:ciftlik_yonetim/core/services/update_service.dart';
import 'package:ciftlik_yonetim/core/utils/hata_mesaji.dart';
import 'package:ciftlik_yonetim/features/auth/data/repositories/auth_repository.dart';
import 'package:ciftlik_yonetim/features/auth/domain/entities/app_user.dart';
import 'package:ciftlik_yonetim/features/auth/presentation/pages/feedback_page.dart';
import 'package:ciftlik_yonetim/features/auth/presentation/pages/settings_page.dart';
import 'package:ciftlik_yonetim/features/farms/presentation/pages/farm_members_page.dart';
import 'package:ciftlik_yonetim/features/farms/presentation/providers/farm_provider.dart';
import 'package:ciftlik_yonetim/features/notifications/presentation/providers/hatirlatma_provider.dart';
import 'package:ciftlik_yonetim/shared/widgets/app_button.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bildirim/sahte_kanal.dart';

/// Hesap silme, üye çıkarma ve geri bildirim sunucuda reddedilince
/// kullanıcı ekranda Türkçe bir açıklama görmeli.
///
/// İlk ikisinde hata yakalanmıyordu: pencere kapanıyor, hiçbir şey
/// olmuyor, kullanıcı hesabının silindiğini ya da üyenin çıktığını
/// sanıyordu.
final _yetkiYok = FirebaseException(
  plugin: 'cloud_firestore',
  code: 'permission-denied',
  message: 'The caller does not have permission to execute the operation.',
);

final _baglantiYok = FirebaseException(
  plugin: 'cloud_firestore',
  code: 'unavailable',
);

const _sahip = AppUser(uid: 'sahip', email: 'sahip@ornek.com');

class _SahteAuth implements AuthRepository {
  _SahteAuth(this.hata);
  final Object hata;
  int cagri = 0;

  @override
  Future<void> requestAccountDeletion(String uid) async {
    cagri++;
    throw hata;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Ayarlar sayfasının altındaki sürüm satırı için.
class _SahteGuncelleme implements UpdateService {
  @override
  Future<int?> currentPatchNumber() async => null;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _SahteCiftlik implements FarmService {
  _SahteCiftlik({this.hata});
  final Object? hata;
  final cikarilan = <String>[];

  @override
  Future<void> removeMember(String farmId, String userId) async {
    if (hata != null) throw hata!;
    cikarilan.add('$farmId/$userId');
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _SahteGeriBildirim implements FeedbackService {
  _SahteGeriBildirim(this.hata);
  final Object hata;

  @override
  Future<void> sendFeedback({
    required String userId,
    required String userEmail,
    required String userName,
    required FeedbackType type,
    required String message,
  }) async => throw hata;

  @override
  Stream<List<FeedbackModel>> userFeedbackStream(String userId) =>
      Stream.error(hata);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<void> _ac(
  WidgetTester tester,
  Widget sayfa,
  List<Override> overrides,
) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        currentUserProvider.overrideWithValue(_sahip),
        ...overrides,
      ],
      child: MaterialApp(home: sayfa),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _uyeSayfasi(WidgetTester tester, FarmService servis) =>
    _ac(tester, const FarmMembersPage(), [
      farmServiceProvider.overrideWithValue(servis),
      activeFarmProvider.overrideWith(
        (ref) => Stream.value(
          FarmInfo(
            id: 'ciftlik-123',
            name: 'Yayla',
            ownerId: 'sahip',
            createdAt: DateTime(2026),
          ),
        ),
      ),
      farmInvitesProvider.overrideWith((ref) => Stream.value(const [])),
      farmMembersProvider.overrideWith(
        (ref) => Stream.value([
          FarmMember(
            userId: 'sahip',
            displayName: 'Sahip',
            email: 'sahip@ornek.com',
            role: FarmRole.owner,
            joinedAt: DateTime(2026),
          ),
          FarmMember(
            userId: 'uye',
            displayName: 'Ayşe',
            email: 'ayse@ornek.com',
            role: FarmRole.member,
            joinedAt: DateTime(2026),
          ),
        ]),
      ),
    ]);

Future<void> _ayseyiCikar(WidgetTester tester) async {
  await tester.tap(find.byType(PopupMenuButton<String>).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Çıkar'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ElevatedButton, 'Çıkar'));
  await tester.pumpAndSettle();
}

void main() {
  group('Hesap silme', () {
    testWidgets('reddedilince Türkçe hata görünür', (tester) async {
      final auth = _SahteAuth(_yetkiYok);
      // Sayfadaki bildirim kartı açılırken telefonun iznine bakıyor.
      final kanal = SahteKanal.kur(TargetPlatform.android);
      await _ac(tester, const SettingsPage(), [
        authRepositoryProvider.overrideWithValue(auth),
        updateServiceProvider.overrideWithValue(_SahteGuncelleme()),
        telefonBildirimleriProvider.overrideWithValue(kanal.servis()),
      ]);

      await tester.tap(find.text('Hesabı Sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Hesabı Sil'));
      await tester.pumpAndSettle();

      expect(auth.cagri, 1);
      expect(
        find.text('Hesabınız silinemedi. Bu işlem için yetkiniz yok.'),
        findsOneWidget,
      );
      expect(find.byType(SettingsPage), findsOneWidget);
      kanal.kaldir();
    });
  });

  group('Üye çıkarma', () {
    testWidgets('reddedilince Türkçe hata görünür', (tester) async {
      await _uyeSayfasi(tester, _SahteCiftlik(hata: _yetkiYok));
      await _ayseyiCikar(tester);

      expect(
        find.text('Ayşe çıkarılamadı. Bu işlem için yetkiniz yok.'),
        findsOneWidget,
      );
    });

    testWidgets('başarılı olunca bilgi verilir', (tester) async {
      final servis = _SahteCiftlik();
      await _uyeSayfasi(tester, servis);
      await _ayseyiCikar(tester);

      expect(servis.cikarilan, ['ciftlik-123/uye']);
      expect(find.text('Ayşe çiftlikten çıkarıldı'), findsOneWidget);
    });
  });

  group('Geri bildirim', () {
    testWidgets('gönderilemezse Türkçe hata görünür, metin kaybolmaz', (
      tester,
    ) async {
      await _ac(tester, const FeedbackPage(), [
        feedbackServiceProvider.overrideWithValue(
          _SahteGeriBildirim(_baglantiYok),
        ),
      ]);

      await tester.enterText(find.byType(TextField), 'Süt kaydı eklenemiyor');
      await tester.tap(find.widgetWithText(AppButton, 'Gönder'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Mesajınız gönderilemedi. İnternet bağlantınızı kontrol edip '
          'tekrar deneyin.',
        ),
        findsOneWidget,
      );
      expect(find.text('Süt kaydı eklenemiyor'), findsOneWidget);
    });

    testWidgets('geçmiş açılamazsa Türkçe hata görünür', (tester) async {
      await _ac(tester, const FeedbackPage(), [
        feedbackServiceProvider.overrideWithValue(
          _SahteGeriBildirim(_yetkiYok),
        ),
      ]);

      await tester.tap(find.text('Geçmişim'));
      await tester.pumpAndSettle();

      expect(
        find.text('Mesajlarınız açılamadı. Bu işlem için yetkiniz yok.'),
        findsOneWidget,
      );
    });
  });

  group('hataMesaji', () {
    test('bilinmeyen hatada ham metin gösterilmez', () {
      final m = hataMesaji('Olmadı.', StateError('null check operator'));
      expect(m, 'Olmadı. Lütfen biraz sonra tekrar deneyin.');
    });
  });

  group('Geçerli çiftlik', () {
    test('çıkarılan üyenin eski çiftliği etkin sayılmaz', () {
      // Yönetici, çıkardığı kişinin profilinden yalnızca farmIds kaydını
      // silebiliyor; activeFarmId orada kalıyor.
      const p = UserProfile(userId: 'uye', activeFarmId: 'A');
      expect(p.gecerliCiftlikId, isNull);
    });

    test('üyesi olunan çiftlik etkin kalır', () {
      const p = UserProfile(
        userId: 'uye',
        activeFarmId: 'A',
        farmIds: ['A', 'B'],
      );
      expect(p.gecerliCiftlikId, 'A');
    });
  });
}
