import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../di/providers.dart';

/// Kullanicinin secebildigi gorunumler.
///
/// Yalniz renk degil: her tema kendi ana sayfasini, listelerini ve alt
/// menusunu getiriyor. [klasik] uygulamanin ilk gunden beri kullandigi
/// tasarim; varsayilan o ve diger temalar onun kodunu degistirmiyor.
enum UygulamaTemasi {
  klasik('Klasik', 'Alıştığınız yeşil tasarım'),
  kupe('Küpe', 'Kulak küpesi sarısı, iri yazılar, büyük düğmeler'),
  harita('Çiftlik haritası', 'Tarla, yapı ve hayvanlar çiftliğinizin resminde');

  final String ad;
  final String aciklama;
  const UygulamaTemasi(this.ad, this.aciklama);

  /// Diskteki degerden tema. Taninmayan ya da bos deger klasige duser:
  /// ileride bir tema kaldirilirsa uygulama acilmaya devam etmeli.
  static UygulamaTemasi oku(String? deger) => values.firstWhere(
    (t) => t.name == deger,
    orElse: () => UygulamaTemasi.klasik,
  );
}

class UygulamaTemasiNotifier extends StateNotifier<UygulamaTemasi> {
  final SharedPreferences _prefs;
  static const anahtar = 'uygulama_temasi';

  /// Tema es zamanli okunuyor. Asenkron okunsaydi uygulama her acilista
  /// bir an klasik gorunup sonra secilen temaya atlardi.
  UygulamaTemasiNotifier(this._prefs)
    : super(UygulamaTemasi.oku(_prefs.getString(anahtar)));

  Future<void> sec(UygulamaTemasi tema) async {
    state = tema;
    await _prefs.setString(anahtar, tema.name);
  }
}

final uygulamaTemasiProvider =
    StateNotifierProvider<UygulamaTemasiNotifier, UygulamaTemasi>(
      (ref) => UygulamaTemasiNotifier(ref.watch(sharedPreferencesProvider)),
    );
