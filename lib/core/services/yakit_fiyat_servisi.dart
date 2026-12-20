import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../constants/turkey_locations.dart';

/// Bir ilin guncel akaryakit fiyatlari.
class YakitFiyati {
  final double? benzin;
  final double? motorin;
  final double? lpg;

  /// Panelin fiyatlari en son ne zaman cektigi. Kullaniciya "ne kadar
  /// taze" diye gosterilebilsin diye tasiniyor.
  final DateTime? guncellendi;

  /// "Petrol Ofisi" gibi. Fiyatin nereden geldigini soylemek dogrulugun
  /// bir parcasi: bunlar tavsiye fiyati, bayi farkli satabiliyor.
  final String? kaynak;

  const YakitFiyati({
    this.benzin,
    this.motorin,
    this.lpg,
    this.guncellendi,
    this.kaynak,
  });

  bool get bos => benzin == null && motorin == null && lpg == null;

  /// Fiyat bu sureden eskiyse guvenilmez sayiliyor. Panel gunde bir
  /// guncelliyor; uc gun sessizlik ayristirmanin bozuldugunu gosterir.
  bool get bayat =>
      guncellendi == null ||
      DateTime.now().difference(guncellendi!) > const Duration(days: 3);
}

/// Panelin her gun yazdigi il bazli yakit fiyatlarini okur.
///
/// Fiyati uygulama cekmiyor: panel Petrol Ofisi'nin sayfasindan alip
/// `yakitFiyatlari/guncel` belgesine yaziyor, uygulama oradan okuyor.
/// Boylece 81 ilin tamami icin gunde tek istek yetiyor ve ayristirma
/// mantigi tek yerde duruyor.
class YakitFiyatServisi {
  const YakitFiyatServisi._();

  static const _koleksiyon = 'yakitFiyatlari';
  static const _belge = 'guncel';

  /// Verilen il icin fiyatlari getirir. Bulunamazsa null.
  ///
  /// Hata yutuluyor ve null donuyor: fiyat okunamadiginda kullanicinin
  /// elindeki deger korunmali, uygulama hata vermemeli. Yakit fiyati
  /// yardimci bir bilgi, uygulamanin calismasinin sarti degil.
  static Future<YakitFiyati?> ilIcin(String il) async {
    if (il.trim().isEmpty) return null;
    try {
      final belge = await FirebaseFirestore.instance
          .collection(_koleksiyon)
          .doc(_belge)
          .get();

      final veri = belge.data();
      if (veri == null) return null;

      final iller = veri['iller'];
      if (iller is! Map) return null;

      final kayit = iller[TurkeyLocations.provinceKey(il)];
      if (kayit is! Map) return null;

      return YakitFiyati(
        benzin: _sayi(kayit['benzin']),
        motorin: _sayi(kayit['motorin']),
        lpg: _sayi(kayit['lpg']),
        guncellendi: (veri['guncellendi'] as Timestamp?)?.toDate(),
        kaynak: veri['kaynak'] as String?,
      );
    } catch (e) {
      debugPrint('Yakıt fiyatı okunamadı: $e');
      return null;
    }
  }

  /// Firestore sayilari int ya da double olarak dondurebiliyor; ikisini de
  /// kabul et, baska bir sey gelirse yok say.
  static double? _sayi(dynamic deger) {
    if (deger is num) {
      final d = deger.toDouble();
      // Panel de ayni araligi uyguluyor. Burada da bakiyoruz: bozuk bir
      // deger hesaplara girip gideri sacmalamasin.
      if (d > 0 && d < 1000) return d;
    }
    return null;
  }
}
