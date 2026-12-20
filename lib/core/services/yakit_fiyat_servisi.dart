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

  /// Ana sayfa basligi icin: guncel fiyat ve bir onceki gune gore degisim.
  ///
  /// Gecmis belgesinden hesaplamiyoruz. Basligin tek ihtiyaci son iki gun;
  /// ilin 10 yillik serisi ~260 KB ve her soguk acilista inerdi. Panel bir
  /// onceki gunu de `guncel` belgesine yaziyor, yani bu okuma zaten
  /// yapilan okuma — ek maliyet yok.
  static Future<YakitGunlukOzet?> ozetIcin(String il) async {
    if (il.trim().isEmpty) return null;
    try {
      final belge = await FirebaseFirestore.instance
          .collection(_koleksiyon)
          .doc(_belge)
          .get();

      final veri = belge.data();
      if (veri == null) return null;

      final anahtar = TurkeyLocations.provinceKey(il);
      final bugun = _ilKaydi(veri['iller'], anahtar);
      if (bugun == null) return null;

      return YakitGunlukOzet(
        gun: veri['gun'] as String?,
        oncekiGun: veri['oncekiGun'] as String?,
        bugun: bugun,
        onceki: _ilKaydi(veri['oncekiIller'], anahtar),
      );
    } catch (e) {
      debugPrint('Yakıt özeti okunamadı: $e');
      return null;
    }
  }

  /// `iller` / `oncekiIller` haritasindan bir ilin kaydi.
  static Map<YakitTuru, double?>? _ilKaydi(dynamic harita, String anahtar) {
    if (harita is! Map) return null;
    final kayit = harita[anahtar];
    if (kayit is! Map) return null;
    return {
      YakitTuru.motorin: _sayi(kayit['motorin']),
      YakitTuru.benzin: _sayi(kayit['benzin']),
      YakitTuru.lpg: _sayi(kayit['lpg']),
    };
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

/// Bir gunun fiyatlari. Gecmis kayitlarda alan adlari kisa tutuluyor
/// (b/m/l), cunku ayni belgede yillarca gunluk kayit birikiyor.
class GunlukYakit {
  final DateTime gun;
  final double? benzin;
  final double? motorin;
  final double? lpg;

  const GunlukYakit({
    required this.gun,
    this.benzin,
    this.motorin,
    this.lpg,
  });

  double? tur(YakitTuru t) => switch (t) {
    YakitTuru.motorin => motorin,
    YakitTuru.benzin => benzin,
    YakitTuru.lpg => lpg,
  };
}

enum YakitTuru { motorin, benzin, lpg }

extension YakitTuruAd on YakitTuru {
  String get kisa => switch (this) {
    YakitTuru.motorin => 'Dizel',
    YakitTuru.benzin => 'Benzin',
    YakitTuru.lpg => 'LPG',
  };

  String get uzun => switch (this) {
    YakitTuru.motorin => 'Motorin (Dizel)',
    YakitTuru.benzin => 'Benzin',
    YakitTuru.lpg => 'LPG (Otogaz)',
  };
}

/// Iki fiyat arasindaki degisim.
class YakitDegisim {
  /// Eski fiyattan yeniye mutlak fark (TL). Negatifse dusmus.
  final double fark;

  /// Yuzde degisim. Eski fiyat 0 ya da yoksa hesaplanmaz.
  final double yuzde;

  const YakitDegisim({required this.fark, required this.yuzde});

  bool get artti => fark > 0;
  bool get degismedi => fark.abs() < 0.005;

  /// Iki fiyattan degisim uretir. Biri eksikse null — "0%" yazmak
  /// "veri yok" ile "fiyat ayni" arasindaki farki gizlerdi.
  static YakitDegisim? arasinda(double? eski, double? yeni) {
    if (eski == null || yeni == null || eski <= 0) return null;
    return YakitDegisim(fark: yeni - eski, yuzde: (yeni - eski) / eski * 100);
  }
}

/// Il bazli gunluk fiyat gecmisi.
///
/// Panel her gun `yakitFiyatlari/gecmis/iller/{IL}` belgesine o gunun
/// fiyatini ekliyor. Il basina tek belge: uygulamanin iki sorusu da tek
/// il icin ("dune gore ne oldu", "sectigim tarihten bugune ne oldu"),
/// dolayisiyla aralik ne kadar genis olursa olsun tek okuma yetiyor.
class YakitGecmisServisi {
  const YakitGecmisServisi._();

  static const _koleksiyon = 'yakitFiyatlari';
  static const _belge = 'gecmis';
  static const _altKoleksiyon = 'iller';

  /// Verilen ilin butun gunluk kayitlari, eskiden yeniye sirali.
  ///
  /// Hata yutuluyor ve bos liste donuyor: gecmis yardimci bir bilgi,
  /// okunamamasi uygulamayi durdurmamali.
  static Future<List<GunlukYakit>> ilIcin(String il) async {
    if (il.trim().isEmpty) return const [];
    try {
      final belge = await FirebaseFirestore.instance
          .collection(_koleksiyon)
          .doc(_belge)
          .collection(_altKoleksiyon)
          .doc(TurkeyLocations.provinceKey(il))
          .get();

      final gunler = belge.data()?['gunler'];
      if (gunler is! Map) return const [];

      final liste = <GunlukYakit>[];
      for (final girdi in gunler.entries) {
        final tarih = DateTime.tryParse('${girdi.key}');
        final deger = girdi.value;
        if (tarih == null || deger is! Map) continue;
        liste.add(
          GunlukYakit(
            gun: tarih,
            benzin: YakitFiyatServisi._sayi(deger['b']),
            motorin: YakitFiyatServisi._sayi(deger['m']),
            lpg: YakitFiyatServisi._sayi(deger['l']),
          ),
        );
      }

      liste.sort((a, b) => a.gun.compareTo(b.gun));
      return liste;
    } catch (e) {
      debugPrint('Yakıt geçmişi okunamadı: $e');
      return const [];
    }
  }

  /// Listede verilen tarihe en yakin ve ondan **sonraki olmayan** kayit.
  ///
  /// Kullanici takvimden fiyat kaydi olmayan bir gun secebiliyor (hafta
  /// sonu, kaydin baslamadigi tarih). O gunun bilinen son fiyati dogru
  /// cevap; "kayit yok" demek kullaniciyi bos ekrana goturur.
  static GunlukYakit? guneEnYakin(List<GunlukYakit> liste, DateTime gun) {
    GunlukYakit? bulunan;
    for (final k in liste) {
      if (k.gun.isAfter(gun)) break;
      bulunan = k;
    }
    return bulunan;
  }
}

/// Guncel fiyat ve bir onceki gun — ana sayfa basligi icin.
class YakitGunlukOzet {
  /// Fiyatin ait oldugu gun (YYYY-MM-DD). Panel yazmadiysa null.
  final String? gun;

  /// Karsilastirilan onceki gun. Yoksa degisim de gosterilmiyor.
  final String? oncekiGun;

  final Map<YakitTuru, double?> bugun;
  final Map<YakitTuru, double?>? onceki;

  const YakitGunlukOzet({
    required this.bugun,
    this.onceki,
    this.gun,
    this.oncekiGun,
  });

  bool get bos => bugun.values.every((f) => f == null);

  /// Bir yakit turunun bir onceki gune gore degisimi. Onceki gun yoksa
  /// null — "%0" yazmak "veri yok" ile "fiyat ayni"yi karistirirdi.
  YakitDegisim? degisim(YakitTuru t) =>
      YakitDegisim.arasinda(onceki?[t], bugun[t]);
}
