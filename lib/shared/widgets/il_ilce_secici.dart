import 'package:flutter/material.dart';

import '../../core/constants/turkey_locations.dart';

/// Il ve ilce secimi: iki bagli acilir liste.
///
/// Il degisince ilce sifirlaniyor — Adana secip Ceyhan isaretleyip sonra
/// Konya'ya gecen biri "Konya / Ceyhan" gibi olmayan bir yerde kalmasin.
///
/// Ilce il secilene kadar kapali. Il yoksa gosterilecek ilce de yok.
class IlIlceSecici extends StatelessWidget {
  final String? il;
  final String? ilce;

  /// Il ya da ilce degistiginde cagriliyor. Il degistiginde ilce null
  /// gelir; cagiran taraf ikisini birden saklamali.
  final void Function(String? il, String? ilce) onChanged;

  /// Form dogrulamasina katilsin mi. Kayit ekraninda true.
  final bool zorunlu;

  /// Ilce de zorunlu olsun mu. Ayar ekraninda ilce serbest: yakit fiyati
  /// il bazli geliyor, ilce bilgisi icin kullanici zorlanmamali.
  final bool ilceZorunlu;

  const IlIlceSecici({
    super.key,
    required this.il,
    required this.ilce,
    required this.onChanged,
    this.zorunlu = false,
    this.ilceZorunlu = false,
  });

  @override
  Widget build(BuildContext context) {
    final ilceler = il == null
        ? const <String>[]
        : TurkeyLocations.districtsOf(il!);

    return Column(
      children: [
        DropdownButtonFormField<String>(
          // FormField'in initialValue'su yeniden cizimde gosterilen degeri
          // degistirmiyor; disaridan gelen degisiklik yansisin diye anahtar
          // degere bagli. Anahtar degisince alan sifirdan kuruluyor.
          key: ValueKey('il-$il'),
          initialValue: il,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'İl',
            prefixIcon: Icon(Icons.location_city_rounded),
          ),
          items: [
            for (final p in TurkeyLocations.provinces)
              DropdownMenuItem(value: p, child: Text(p)),
          ],
          onChanged: (secilen) => onChanged(secilen, null),
          validator: zorunlu
              ? (v) => (v == null || v.isEmpty) ? 'İl seçin' : null
              : null,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: ValueKey('ilce-$il-$ilce'),
          // Il degisince eski ilce listede olmayabilir; Dropdown listede
          // olmayan bir degerle patliyor, o yuzden once kontrol ediliyor.
          initialValue: ilceler.contains(ilce) ? ilce : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'İlçe',
            prefixIcon: const Icon(Icons.map_outlined),
            hintText: il == null ? 'Önce il seçin' : null,
          ),
          items: [
            for (final d in ilceler) DropdownMenuItem(value: d, child: Text(d)),
          ],
          onChanged: il == null ? null : (secilen) => onChanged(il, secilen),
          validator: (zorunlu && ilceZorunlu)
              ? (v) => (v == null || v.isEmpty) ? 'İlçe seçin' : null
              : null,
        ),
      ],
    );
  }
}
