import 'package:ciftlik_yonetim/features/notifications/data/telefon_bildirimleri.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

/// Telefonun bildirim merkezinin yerine gecer.
///
/// Eklentinin kendisi gercek; yalnizca telefona giden mesajlar burada
/// karsilaniyor. Boylece testler eklentinin telefona GERCEKTEN ne
/// yolladigina bakiyor.
class SahteKanal {
  static const _kanal = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );

  final cagrilar = <MethodCall>[];

  /// Telefonda kurulu bekleyen bildirimler: kimlik → gonderilen veri.
  final kurulu = <int, Map<Object?, Object?>>{};

  bool izin = true;

  /// Kullanici izin penceresinde neye basacak.
  bool izinCevabi = true;
  bool bildirimdenAcildi = false;

  /// Doluysa kurma istekleri hata veriyor.
  bool kurmaHatasi = false;

  SahteKanal.kur(TargetPlatform platform) {
    TestWidgetsFlutterBinding.ensureInitialized();
    debugDefaultTargetPlatformOverride = platform;
    if (platform == TargetPlatform.iOS) {
      IOSFlutterLocalNotificationsPlugin.registerWith();
    } else {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_kanal, _cevapla);
  }

  void kaldir() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_kanal, null);
  }

  TelefonBildirimleri servis({void Function()? dokununca}) =>
      TelefonBildirimleri(
        FlutterLocalNotificationsPlugin(),
        dokununca: dokununca ?? () {},
      );

  List<String> get yontemler => [for (final c in cagrilar) c.method];

  /// Kullanici, uygulama acikken bildirime dokunur.
  Future<void> dokun() => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .handlePlatformMessage(
        _kanal.name,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('didReceiveNotificationResponse', {
            'notificationId': 1,
            'payload': '',
            'notificationResponseType': 0,
          }),
        ),
        (_) {},
      );

  Future<Object?> _cevapla(MethodCall c) async {
    cagrilar.add(c);
    switch (c.method) {
      case 'initialize':
        return true;
      case 'zonedSchedule':
        if (kurmaHatasi) throw PlatformException(code: 'hata');
        final veri = c.arguments as Map<Object?, Object?>;
        kurulu[veri['id'] as int] = veri;
        return null;
      case 'cancel':
        final v = c.arguments;
        kurulu.remove(v is Map ? v['id'] : v);
        return null;
      case 'cancelAll':
        kurulu.clear();
        return null;
      case 'pendingNotificationRequests':
        return [
          for (final v in kurulu.values)
            {
              'id': v['id'],
              'title': v['title'],
              'body': v['body'],
              'payload': v['payload'],
            },
        ];
      case 'getNotificationAppLaunchDetails':
        return {'notificationLaunchedApp': bildirimdenAcildi};
      case 'areNotificationsEnabled':
        return izin;
      case 'checkPermissions':
        return {'isEnabled': izin};
      case 'requestNotificationsPermission':
      case 'requestPermissions':
        return izin = izinCevabi;
    }
    return null;
  }
}
