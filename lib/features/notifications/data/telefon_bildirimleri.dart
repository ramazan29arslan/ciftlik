import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/hatirlatma_plani.dart';

/// Hatırlatmaları telefonun kendi zamanlayıcısına kurar.
///
/// Bildirimi uygulama değil işletim sistemi gösteriyor; uygulama kapalıyken
/// ve internet yokken de çalıyor. Sunucu, APNs anahtarı ya da ücretli plan
/// gerekmiyor (neden böyle: docs/bildirimler.md).
class TelefonBildirimleri {
  TelefonBildirimleri(this._eklenti, {required VoidCallback dokununca})
    : _dokununca = dokununca;

  final FlutterLocalNotificationsPlugin _eklenti;
  final VoidCallback _dokununca;

  /// Eklenti hazır olana kadar bekler; ilk çağrıda başlatır.
  late final Future<void> hazir = _baslat();

  Future<void> _baslat() async {
    await _eklenti.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_bildirim'),
        // İzni açılışta değil, ne için olduğunu anlattıktan sonra istiyoruz:
        // iOS izin penceresini yalnızca bir kez gösteriyor.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (_) => _dokununca(),
    );
    final acilis = await _eklenti.getNotificationAppLaunchDetails();
    if (acilis?.didNotificationLaunchApp ?? false) _dokununca();
  }

  /// Telefondaki bekleyen bildirimleri [plan] ile aynı hâle getirir.
  ///
  /// Hata uygulamayı durdurmuyor: bir sonraki eşitlemede yeniden denenir.
  Future<void> esitle(List<PlanliBildirim> plan) async {
    try {
      await hazir;
      if (plan.isEmpty) {
        await _eklenti.cancelAll();
        return;
      }

      final gecerli = {for (final b in plan) b.kimlik};
      for (final b in await _eklenti.pendingNotificationRequests()) {
        if (!gecerli.contains(b.id)) await _eklenti.cancel(b.id);
      }

      // Değişmeyenler de yeniden kuruluyor. Android'de "uygulamayı durdur"
      // alarmları siliyor ama eklentinin bekleyenler listesi duruyor; listeye
      // güvenip atlasaydık o bildirim bir daha hiç çalmazdı.
      for (final b in plan) {
        if (b.zaman.isAfter(DateTime.now())) await _kur(b);
      }
    } catch (e) {
      debugPrint('Bildirimler kurulamadı: $e');
    }
  }

  Future<void> _kur(PlanliBildirim b) => _eklenti.zonedSchedule(
    b.kimlik,
    b.baslik,
    b.metin,
    // Tek seferlik bildirimde önemli olan "an"; UTC'ye çevirmek aynı anı
    // gösteriyor ve saat dilimi veritabanını yüklemeyi gereksiz kılıyor.
    tz.TZDateTime.from(b.zaman, tz.UTC),
    NotificationDetails(
      android: AndroidNotificationDetails(
        'hatirlatmalar',
        'Hatırlatmalar',
        channelDescription: 'Aşı, doğum, bakım, belge ve stok hatırlatmaları',
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(b.metin),
      ),
      iOS: const DarwinNotificationDetails(),
    ),
    // Kesin alarm Android 14'te ayrı izin istiyor ve Play onu yalnızca alarm
    // ve takvim uygulamalarına veriyor. Sabah hatırlatmasının birkaç dakika
    // oynaması sorun değil.
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
  );

  Future<bool> izinVarMi() async {
    final android = _android;
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    return (await _ios?.checkPermissions())?.isEnabled ?? false;
  }

  /// Sistemin izin penceresini açar.
  ///
  /// Kullanıcı daha önce reddettiyse telefon pencereyi göstermeden false
  /// dönüyor; o durumda izin yalnızca telefon ayarlarından açılabiliyor.
  Future<bool> izinIste() async {
    final android = _android;
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _eklenti.resolvePlatformSpecificImplementation();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _eklenti.resolvePlatformSpecificImplementation();
}
