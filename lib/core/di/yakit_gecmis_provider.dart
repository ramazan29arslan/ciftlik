import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/yakit_fiyat_servisi.dart';
import 'settings_provider.dart';

/// Ana sayfa basligindaki yakit ozeti: guncel fiyat ve dune gore degisim.
///
/// `yakitFiyatlari/guncel` belgesinden geliyor — panel bir onceki gunu de
/// oraya yaziyor. Belge ~9 KB ve uygulamanin zaten okudugu belge.
///
/// Gecmis serisinden hesaplanmiyor: ilin 10 yillik kaydi ~260 KB ve her
/// acilista inmesi gerekirdi. Basligin tek ihtiyaci son iki gun.
final yakitOzetiProvider = FutureProvider<YakitGunlukOzet?>((ref) async {
  final il = ref.watch(settingsProvider.select((a) => a.il));
  if (il.trim().isEmpty) return null;
  return YakitFiyatServisi.ozetIcin(il);
});

/// Kullanicinin ilindeki gunluk yakit fiyati gecmisi — 10 yila kadar.
///
/// **Yalnizca Yakit Fiyatlari sayfasi kullaniyor.** FutureProvider tembel:
/// ilk izlenene kadar calismiyor, dolayisiyla bu ~260 KB uygulama
/// acilisinda degil, kullanici sayfayi actiginda iniyor. Basliga baglamak
/// her acilisi bu indirmeye bagimli hale getirirdi.
///
/// Il secili degilse bos liste donuyor; cagiran taraf "veri yok" ile
/// "il yok" arasinda ayrim yapmak zorunda kalmasin diye hata atmiyor.
final yakitGecmisiProvider = FutureProvider<List<GunlukYakit>>((ref) async {
  final il = ref.watch(settingsProvider.select((a) => a.il));
  if (il.trim().isEmpty) return const [];
  return YakitGecmisServisi.ilIcin(il);
});
