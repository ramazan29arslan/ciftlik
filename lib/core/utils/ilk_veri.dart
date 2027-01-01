import 'dart:async';

import 'package:flutter/foundation.dart';

/// Firestore'dan beslenen listelere "ilk veri geldi mi" bilgisini ekler.
///
/// Listeler boş başlıyor; yalnız içeriğe bakan biri "henüz yüklenmedi" ile
/// "gerçekten boş"u ayıramaz. Telefon bildirimlerinde bu fark önemli: boş
/// sanılan liste kurulu hatırlatmaları sildirirdi.
mixin IlkVeri {
  final _ilkVeri = Completer<void>();

  /// İlk veri gelene (ya da okunamayacağı anlaşılana) kadar bekler.
  Future<void> get hazir => _ilkVeri.future;

  @protected
  void ilkVeriGeldi() {
    if (!_ilkVeri.isCompleted) _ilkVeri.complete();
  }

  /// Firestore bağlantı sorununu hata olarak bildirmiyor, kendisi yeniden
  /// deniyor. Hata geldiyse ya okuma izni yok ya kayıt bozuk; iki durumda da
  /// beklemenin anlamı yok, liste olduğu gibi kalıyor.
  @protected
  void veriOkunamadi(Object hata) {
    debugPrint('$runtimeType okunamadı: $hata');
    ilkVeriGeldi();
  }
}
