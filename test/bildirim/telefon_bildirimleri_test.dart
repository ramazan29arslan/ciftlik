import 'package:ciftlik_yonetim/features/notifications/domain/hatirlatma_plani.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sahte_kanal.dart';

void main() {
  late SahteKanal kanal;
  tearDown(() => kanal.kaldir());

  // Eklenti gecmis zamana kurmayi reddediyor; testler gercek saate
  // bagli kalmasin diye uzak bir yil.
  PlanliBildirim bildirim(int gun, {String metin = 'Sarıkız — Şap'}) =>
      PlanliBildirim(
        kimlik: 20990100 + gun,
        zaman: DateTime(2099, 1, gun, 8),
        baslik: 'Bugün aşı zamanı',
        metin: metin,
      );

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    group(platform.name, () {
      setUp(() => kanal = SahteKanal.kur(platform));

      test('plandaki bildirimleri telefona doğru ana kurar', () async {
        await kanal.servis().esitle([bildirim(5), bildirim(9)]);

        expect(kanal.kurulu.keys, [20990105, 20990109]);
        final ilk = kanal.kurulu[20990105]!;
        expect(ilk['title'], 'Bugün aşı zamanı');
        expect(ilk['body'], 'Sarıkız — Şap');

        // Telefona giden saat + bolge, yerel 08:00 ile ayni an olmali.
        expect(ilk['timeZoneName'], 'UTC');
        final an = DateTime.parse('${ilk['scheduledDateTime']}Z');
        expect(an.toLocal(), DateTime(2099, 1, 5, 8));
      });

      test('planda kalmayan bildirimi siler, kalanı günceller', () async {
        final servis = kanal.servis();
        await servis.esitle([bildirim(5), bildirim(9)]);
        await servis.esitle([bildirim(9, metin: 'Karakız — Şap')]);

        expect(kanal.kurulu.keys, [20990109]);
        expect(kanal.kurulu[20990109]!['body'], 'Karakız — Şap');
      });

      // "Uygulamayi durdur" Android'de alarmlari siliyor ama eklentinin
      // listesi durmaya devam ediyor. Degismemis bildirimi "zaten kurulu"
      // diye atlarsak bir daha hic calmaz.
      test('değişmemiş bildirimi de yeniden kurar', () async {
        final servis = kanal.servis();
        await servis.esitle([bildirim(5)]);
        kanal.cagrilar.clear();
        await servis.esitle([bildirim(5)]);
        expect(kanal.yontemler, contains('zonedSchedule'));
      });

      test('boş plan telefondaki her şeyi temizler', () async {
        final servis = kanal.servis();
        await servis.esitle([bildirim(5)]);
        await servis.esitle(const []);
        expect(kanal.kurulu, isEmpty);
        expect(kanal.yontemler, contains('cancelAll'));
      });

      test('zamanı geçmiş bildirimi atlar, kalanını kurar', () async {
        await kanal.servis().esitle([
          PlanliBildirim(
            kimlik: 20200101,
            zaman: DateTime(2020, 1, 1, 8),
            baslik: 'eski',
            metin: '',
          ),
          bildirim(5),
        ]);
        expect(kanal.kurulu.keys, [20990105]);
      });

      test('telefon hata verirse uygulama çökmez', () async {
        kanal.kurmaHatasi = true;
        await expectLater(kanal.servis().esitle([bildirim(5)]), completes);
      });

      test('izin durumu ve isteği telefondan okunur', () async {
        kanal.izin = false;
        final servis = kanal.servis();
        expect(await servis.izinVarMi(), isFalse);

        kanal.izinCevabi = false;
        expect(await servis.izinIste(), isFalse);
        kanal.izinCevabi = true;
        expect(await servis.izinIste(), isTrue);
        expect(await servis.izinVarMi(), isTrue);
      });

      test('açılışta kendiliğinden izin istemez', () async {
        await kanal.servis().hazir;
        final ilk = kanal.cagrilar.firstWhere((c) => c.method == 'initialize');
        final veri = ilk.arguments as Map;
        for (final izin in [
          'requestAlertPermission',
          'requestSoundPermission',
          'requestBadgePermission',
        ]) {
          expect(veri[izin] ?? false, isFalse, reason: izin);
        }
        expect(kanal.yontemler, isNot(contains('requestPermissions')));
      });

      test('açıkken dokunulan bildirim haber verir', () async {
        var dokunuldu = 0;
        await kanal.servis(dokununca: () => dokunuldu++).hazir;
        expect(dokunuldu, 0);
        await kanal.dokun();
        expect(dokunuldu, 1);
      });

      test('kapalıyken dokunulan bildirim açılışta haber verir', () async {
        kanal.bildirimdenAcildi = true;
        var dokunuldu = 0;
        await kanal.servis(dokununca: () => dokunuldu++).hazir;
        expect(dokunuldu, 1);
      });
    });
  }

  test('Android de kesin alarm izni gerektirmeyen kip kullanılır', () async {
    kanal = SahteKanal.kur(TargetPlatform.android);
    await kanal.servis().esitle([bildirim(5)]);
    final ayar = kanal.kurulu[20990105]!['platformSpecifics'] as Map;
    expect(ayar['scheduleMode'], 'inexactAllowWhileIdle');
    // Cok satirli ozet acilinca tamami okunabilmeli.
    expect((ayar['styleInformation'] as Map)['bigText'], 'Sarıkız — Şap');
  });
}
