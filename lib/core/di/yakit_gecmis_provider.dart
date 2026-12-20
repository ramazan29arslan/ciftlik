import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/yakit_fiyat_servisi.dart';
import 'settings_provider.dart';

/// Kullanicinin ilindeki gunluk yakit fiyati gecmisi.
///
/// Hem baslitaki ozet hem de gecmis sayfasi bunu kullaniyor: ikisi de ayni
/// ilin ayni belgesini istiyor, Riverpod tek okumayi paylastiriyor.
///
/// Il secili degilse bos liste donuyor; cagiran taraf "veri yok" ile
/// "il yok" arasinda ayrim yapmak zorunda kalmasin diye hata atmiyor.
final yakitGecmisiProvider = FutureProvider<List<GunlukYakit>>((ref) async {
  final il = ref.watch(settingsProvider.select((a) => a.il));
  if (il.trim().isEmpty) return const [];
  return YakitGecmisServisi.ilIcin(il);
});

/// Baslikta gosterilen ozet: her yakit turu icin son fiyat ve bir onceki
/// kayda gore degisim.
class YakitOzeti {
  /// Kaydin ait oldugu gun. Baslikta gosterilmiyor ama bayatligi
  /// anlamak icin gerekiyor.
  final DateTime? gun;

  /// Karsilastirmanin dayandigi onceki kayit gunu. Tek gunluk kayit
  /// varken null — o zaman degisim de gosterilmiyor.
  final DateTime? oncekiGun;

  final Map<YakitTuru, double?> fiyat;
  final Map<YakitTuru, YakitDegisim?> degisim;

  const YakitOzeti({
    this.gun,
    this.oncekiGun,
    this.fiyat = const {},
    this.degisim = const {},
  });

  bool get bos => fiyat.values.every((f) => f == null);
}

/// Gecmisin son iki kaydindan ozet uretir.
///
/// "Bir gun oncesi" yerine "bir onceki kayit": panel gunde bir yaziyor ama
/// bir gun atlanirsa (dagitim, kaynak sayfasi coktu) onceki kayitla
/// karsilastirmak, hic karsilastirmamaktan dogru.
final yakitOzetiProvider = Provider<AsyncValue<YakitOzeti>>((ref) {
  return ref.watch(yakitGecmisiProvider).whenData((liste) {
    if (liste.isEmpty) return const YakitOzeti();

    final son = liste.last;
    final onceki = liste.length >= 2 ? liste[liste.length - 2] : null;

    return YakitOzeti(
      gun: son.gun,
      oncekiGun: onceki?.gun,
      fiyat: {for (final t in YakitTuru.values) t: son.tur(t)},
      degisim: {
        for (final t in YakitTuru.values)
          t: onceki == null
              ? null
              : YakitDegisim.arasinda(onceki.tur(t), son.tur(t)),
      },
    );
  });
});
