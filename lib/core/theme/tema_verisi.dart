import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'uygulama_temasi.dart';

/// Kupe temasinin renkleri: kulak kupesi sarisi, siyah, beyaz.
class KupeRenk {
  KupeRenk._();

  static const sari = Color(0xFFFFC60A);
  static const sariKoyu = Color(0xFFE0A800);
  static const sariAcik = Color(0xFFFFD64A);
  static const siyah = Color(0xFF171717);
  static const post = Color(0xFFFBFAF6);
  static const kutu = Color(0xFFEDEFEA);
  static const cizgi = Color(0xFFD9DCD4);
  static const ikincil = Color(0xFF50534B);
  static const acil = Color(0xFFD32014);
  static const soguk = Color(0xFF2361A8);
}

/// Harita temasinin renkleri: cayir, toprak yol, koyu yesil yazi.
class HaritaRenk {
  HaritaRenk._();

  static const koyu = Color(0xFF123A21);
  static const yazi = Color(0xFF173F26);
  static const ikincil = Color(0xFF4F6655);
  static const cayir = Color(0xFF8FC255);
  static const cayirAcik = Color(0xFFA9D56B);
  static const acik = Color(0xFFEAF3E5);
  static const daire = Color(0xFFCBE5AE);
  static const acil = Color(0xFFC9430F);
  static const cizgi = Color(0xFFDDE8DA);
}

/// Yeni temalarin yazi tipleri. Dosyalar assets/fonts altinda; internet
/// olmadan da ayni gorunsun diye paketle geliyor.
class TemaYazi {
  TemaYazi._();

  static const kupe = 'SofiaSans';
  static const kupeDar = 'SofiaSansCondensed';
  static const harita = 'Gabarito';
}

/// Secilen temanin [ThemeData]'si.
///
/// Klasik icin [AppTheme.lightTheme] oldugu gibi donuyor. Diger temalar
/// ondan turuyor: kendi tasarimi olmayan ic sayfalar (detay, form, rapor)
/// duzenini koruyup yalniz ust cubuk ve dugme rengini degistiriyor.
ThemeData temaVerisi(UygulamaTemasi tema) => switch (tema) {
  UygulamaTemasi.klasik => AppTheme.lightTheme,
  UygulamaTemasi.kupe => _turet(
    ana: KupeRenk.siyah,
    vurgu: KupeRenk.sari,
    cubuk: KupeRenk.sari,
    cubukYazi: KupeRenk.siyah,
    baslikTipi: TemaYazi.kupeDar,
  ),
  UygulamaTemasi.harita => _turet(
    ana: HaritaRenk.yazi,
    vurgu: HaritaRenk.daire,
    cubuk: HaritaRenk.daire,
    cubukYazi: HaritaRenk.yazi,
    baslikTipi: TemaYazi.harita,
  ),
};

ThemeData _turet({
  required Color ana,
  required Color vurgu,
  required Color cubuk,
  required Color cubukYazi,
  required String baslikTipi,
}) {
  final temel = AppTheme.lightTheme;
  ButtonStyle renk(ButtonStyle? s, ButtonStyle yeni) =>
      yeni.merge(s ?? const ButtonStyle());

  return temel.copyWith(
    colorScheme: temel.colorScheme.copyWith(
      primary: ana,
      onPrimary: Colors.white,
      primaryContainer: vurgu,
      onPrimaryContainer: ana,
    ),
    // Ust cubuk acik zeminli: ic sayfalarin cubuktaki ikon ve yazilari
    // koyu yazilmis, koyu zemin uzerinde okunmazlardi.
    appBarTheme: temel.appBarTheme.copyWith(
      backgroundColor: cubuk,
      foregroundColor: cubukYazi,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontFamily: baslikTipi,
        fontSize: 23,
        fontWeight: FontWeight.w700,
        color: cubukYazi,
      ),
      systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: renk(
        temel.elevatedButtonTheme.style,
        ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (d) => d.contains(WidgetState.disabled)
                ? ana.withValues(alpha: 0.25)
                : ana,
          ),
          foregroundColor: const WidgetStatePropertyAll(Colors.white),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: renk(
        temel.outlinedButtonTheme.style,
        ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(ana),
          side: WidgetStatePropertyAll(BorderSide(color: ana, width: 1.5)),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: renk(
        temel.textButtonTheme.style,
        ButtonStyle(foregroundColor: WidgetStatePropertyAll(ana)),
      ),
    ),
    floatingActionButtonTheme: temel.floatingActionButtonTheme.copyWith(
      backgroundColor: ana,
      foregroundColor: Colors.white,
      // Klasik daire sekli yazili dugmede ("Hareket Ekle") yaziyi disarida
      // birakiyor; bu sekil iki dugme turune de uyuyor.
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    tabBarTheme: temel.tabBarTheme.copyWith(
      labelColor: ana,
      indicatorColor: ana,
    ),
    inputDecorationTheme: temel.inputDecorationTheme.copyWith(
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: ana, width: 2),
      ),
    ),
  );
}
