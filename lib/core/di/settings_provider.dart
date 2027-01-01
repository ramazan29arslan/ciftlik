import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/konum_profili.dart';
import '../services/yakit_fiyat_servisi.dart';

class AppSettings {
  final double dieselPricePerLiter; // ₺/litre — motorin
  final double benzinPricePerLiter; // ₺/litre — benzin
  final double milkPricePerLiter; // ₺/litre
  final double electricityRate; // ₺/kWh
  final String farmName;
  final String ownerName;

  /// Kullanicinin ili. Yakit fiyati buna gore aliniyor.
  final String il;

  /// Kullanicinin ilcesi. Simdilik yalniz bilgi: fiyat il bazli geliyor.
  final String ilce;

  /// Yakit fiyatini panelin verisinden otomatik guncelle.
  ///
  /// Varsayilan acik — kullanici "sistem kendisi guncellesin" istedi. Ama
  /// gelen fiyatlar Petrol Ofisi'nin TAVSIYE fiyati; bayi farkli
  /// satabiliyor. Kendi fiyatini giren kullanicinin degeri her acilista
  /// ezilmesin diye bu kapatilabiliyor.
  final bool yakitOtomatik;

  /// Yakit fiyatinin uygulamaya en son ne zaman cekildigi.
  final DateTime? yakitGuncellendi;

  /// Hatirlatmalar telefon bildirimi olarak da gelsin mi.
  ///
  /// Varsayilan acik; telefonun kendi izni yine gerekiyor.
  final bool telefonBildirimleri;

  const AppSettings({
    this.dieselPricePerLiter = 42.5,
    this.benzinPricePerLiter = 45.0,
    this.milkPricePerLiter = 18.0,
    this.electricityRate = 3.5,
    this.farmName = 'Çiftliğim',
    this.ownerName = '',
    this.il = '',
    this.ilce = '',
    this.yakitOtomatik = true,
    this.yakitGuncellendi,
    this.telefonBildirimleri = true,
  });

  bool get ilBiliniyor => il.trim().isNotEmpty;

  AppSettings copyWith({
    double? dieselPricePerLiter,
    double? benzinPricePerLiter,
    double? milkPricePerLiter,
    double? electricityRate,
    String? farmName,
    String? ownerName,
    String? il,
    String? ilce,
    bool? yakitOtomatik,
    DateTime? yakitGuncellendi,
    bool? telefonBildirimleri,
  }) => AppSettings(
    dieselPricePerLiter: dieselPricePerLiter ?? this.dieselPricePerLiter,
    benzinPricePerLiter: benzinPricePerLiter ?? this.benzinPricePerLiter,
    milkPricePerLiter: milkPricePerLiter ?? this.milkPricePerLiter,
    electricityRate: electricityRate ?? this.electricityRate,
    farmName: farmName ?? this.farmName,
    ownerName: ownerName ?? this.ownerName,
    il: il ?? this.il,
    ilce: ilce ?? this.ilce,
    yakitOtomatik: yakitOtomatik ?? this.yakitOtomatik,
    yakitGuncellendi: yakitGuncellendi ?? this.yakitGuncellendi,
    telefonBildirimleri: telefonBildirimleri ?? this.telefonBildirimleri,
  );
}

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier() : super(const AppSettings()) {
    _yuklendi = _load();
  }

  late final Future<void> _yuklendi;

  /// Ayarlar diskten okunana kadar bekler.
  ///
  /// Kurucu yuklemeyi asenkron baslatiyor; hemen ardindan state'e bakan
  /// biri hentz bos degerleri gorur. Il'e bakip karar veren her yer once
  /// bunu beklemeli — yoksa ili olan kullaniciya "ilin yok" muamelesi
  /// yapilir.
  Future<void> get hazir => _yuklendi;

  static const _dieselKey = 'diesel_price';
  static const _benzinKey = 'benzin_price';
  static const _milkKey = 'milk_price';
  static const _elecKey = 'electricity_rate';
  static const _farmNameKey = 'farm_name';
  static const _ownerNameKey = 'owner_name';
  static const _ilKey = 'kullanici_il';
  static const _ilceKey = 'kullanici_ilce';
  static const _yakitOtomatikKey = 'yakit_otomatik';
  static const _yakitGuncellendiKey = 'yakit_guncellendi';
  static const _telefonBildirimleriKey = 'telefon_bildirimleri';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    // Eski 'fuel_price' anahtarını motorin için fallback olarak kullan
    final legacyFuel = prefs.getDouble('fuel_price');
    final damga = prefs.getInt(_yakitGuncellendiKey);
    state = AppSettings(
      dieselPricePerLiter: prefs.getDouble(_dieselKey) ?? legacyFuel ?? 42.5,
      benzinPricePerLiter: prefs.getDouble(_benzinKey) ?? 45.0,
      milkPricePerLiter: prefs.getDouble(_milkKey) ?? 18.0,
      electricityRate: prefs.getDouble(_elecKey) ?? 3.5,
      farmName: prefs.getString(_farmNameKey) ?? 'Çiftliğim',
      ownerName: prefs.getString(_ownerNameKey) ?? '',
      il: prefs.getString(_ilKey) ?? '',
      ilce: prefs.getString(_ilceKey) ?? '',
      yakitOtomatik: prefs.getBool(_yakitOtomatikKey) ?? true,
      yakitGuncellendi: damga == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(damga),
      telefonBildirimleri: prefs.getBool(_telefonBildirimleriKey) ?? true,
    );
  }

  Future<void> update({
    double? dieselPricePerLiter,
    double? benzinPricePerLiter,
    double? milkPricePerLiter,
    double? electricityRate,
    String? farmName,
    String? ownerName,
    String? il,
    String? ilce,
    bool? yakitOtomatik,
    bool? telefonBildirimleri,
  }) async {
    state = state.copyWith(
      dieselPricePerLiter: dieselPricePerLiter,
      benzinPricePerLiter: benzinPricePerLiter,
      milkPricePerLiter: milkPricePerLiter,
      electricityRate: electricityRate,
      farmName: farmName,
      ownerName: ownerName,
      il: il,
      ilce: ilce,
      yakitOtomatik: yakitOtomatik,
      telefonBildirimleri: telefonBildirimleri,
    );
    await _yaz();
  }

  Future<void> _yaz() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_dieselKey, state.dieselPricePerLiter);
    await prefs.setDouble(_benzinKey, state.benzinPricePerLiter);
    await prefs.setDouble(_milkKey, state.milkPricePerLiter);
    await prefs.setDouble(_elecKey, state.electricityRate);
    await prefs.setString(_farmNameKey, state.farmName);
    await prefs.setString(_ownerNameKey, state.ownerName);
    await prefs.setString(_ilKey, state.il);
    await prefs.setString(_ilceKey, state.ilce);
    await prefs.setBool(_yakitOtomatikKey, state.yakitOtomatik);
    await prefs.setBool(_telefonBildirimleriKey, state.telefonBildirimleri);
    final damga = state.yakitGuncellendi;
    if (damga != null) {
      await prefs.setInt(_yakitGuncellendiKey, damga.millisecondsSinceEpoch);
    }
  }

  /// Konumu hem cihaza hem profile yazar.
  ///
  /// Profil yazimi basarisiz olursa hata yukari gidiyor, ama yerel deger
  /// yine de kaydedilmis oluyor: kullanici cevrimdisiyken bile ayar
  /// ekraninda sectigi il kaybolmasin.
  Future<void> konumuAyarla({required String il, String? ilce}) async {
    await update(il: il, ilce: ilce ?? '');
    await KonumProfili.kaydet(il: il, ilce: ilce);
  }

  /// Ile gore yakit fiyatini ceker ve uygular.
  ///
  /// [zorla] true ise otomatik guncelleme kapali olsa da uygular —
  /// kullanici ayar ekranindan "simdi guncelle" dediginde boyle cagriliyor.
  ///
  /// Fiyat okunamazsa eldeki deger korunuyor ve false donuyor.
  Future<bool> yakitiIldenGuncelle({bool zorla = false}) async {
    await hazir;
    if (!state.ilBiliniyor) return false;
    if (!state.yakitOtomatik && !zorla) return false;

    // Panel gunde bir guncelliyor; her acilista yeniden cekmenin anlami
    // yok. Kullanicinin mobil verisini ve pilini bosa harcamasin.
    // "Simdi guncelle" bunu atliyor (zorla).
    final son = state.yakitGuncellendi;
    if (!zorla &&
        son != null &&
        DateTime.now().difference(son) < const Duration(hours: 12)) {
      return false;
    }

    final fiyat = await YakitFiyatServisi.ilIcin(state.il);
    if (fiyat == null || fiyat.bos) return false;

    state = state.copyWith(
      dieselPricePerLiter: fiyat.motorin,
      benzinPricePerLiter: fiyat.benzin,
      yakitGuncellendi: DateTime.now(),
    );
    await _yaz();
    return true;
  }

  /// Profildeki konumu cihaza indirir; cihazdaki konumu profile cikarir.
  ///
  /// Kullanici baska bir cihazdan girdiginde ili yeniden sormamak icin.
  /// Iki taraf da doluysa profil kazaniyor: cihazlar arasi tek dogru
  /// kaynak o.
  Future<void> konumuEslestir() async {
    await hazir;
    final uzak = await KonumProfili.oku();
    if (!uzak.eksik) {
      if (uzak.il != state.il || (uzak.ilce ?? '') != state.ilce) {
        await update(il: uzak.il, ilce: uzak.ilce ?? '');
      }
      return;
    }
    if (state.ilBiliniyor) {
      try {
        await KonumProfili.kaydet(il: state.il, ilce: state.ilce);
      } catch (_) {
        // Profile yazilamadi; yerel deger duruyor, sonraki acilista yine denenir.
      }
    }
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>(
  (ref) => SettingsNotifier(),
);
