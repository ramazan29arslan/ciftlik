import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Bildirimin telefon tarafindaki ayarlari.
///
/// Bunlardan biri eksilirse derleme gecer, uygulama calisir, hata cikmaz;
/// yalnizca bildirim gelmez. Dart testleri de telefonu gormuyor.
void main() {
  String oku(String yol) => File(yol).readAsStringSync();

  group('Android', () {
    final manifest = oku('android/app/src/main/AndroidManifest.xml');

    test('zamanı gelen bildirimi gösterecek alıcılar kayıtlı', () {
      const paket = 'com.dexterous.flutterlocalnotifications';
      expect(manifest, contains('$paket.ScheduledNotificationReceiver"'));
      expect(manifest, contains('$paket.ScheduledNotificationBootReceiver"'));
    });

    test('telefon yeniden başlayınca bildirimler geri kurulur', () {
      expect(manifest, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
      expect(manifest, contains('android.intent.action.BOOT_COMPLETED'));
      expect(manifest, contains('android.intent.action.MY_PACKAGE_REPLACED'));
    });

    test('Android 13 bildirim izni istenebilir', () {
      expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
    });

    test('Play onayı gerektiren kesin alarm izni istenmez', () {
      expect(manifest, isNot(contains('android.permission.USE_EXACT_ALARM')));
      expect(
        manifest,
        isNot(contains('android.permission.SCHEDULE_EXACT_ALARM')),
      );
    });

    test('bildirim simgesi var ve yayın derlemesinde atılmaz', () {
      final servis = oku(
        'lib/features/notifications/data/telefon_bildirimleri.dart',
      );
      final ad = RegExp(
        r"AndroidInitializationSettings\('(\w+)'\)",
      ).firstMatch(servis)!.group(1);
      const res = 'android/app/src/main/res';
      expect(File('$res/drawable/$ad.xml').existsSync(), isTrue);
      expect(oku('$res/raw/keep.xml'), contains('@drawable/$ad'));
    });
  });

  test('iOS bildirime dokunmayı uygulamaya iletir', () {
    expect(
      oku('ios/Runner/AppDelegate.swift'),
      contains('UNUserNotificationCenter.current().delegate = self'),
    );
  });
}
