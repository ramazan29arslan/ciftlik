import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/harita_alani.dart';
import '../utils/currency_utils.dart';

/// İşaretli bir yerin konumunu paylaşır ve telefonun haritasında açar.
///
/// Yalnızca düz harita bağlantısı kullanıyor; API anahtarı gerekmiyor.
class KonumPaylasimi {
  KonumPaylasimi._();

  static String _koordinat(HaritaNoktasi n) =>
      '${n.enlem.toStringAsFixed(6)},${n.boylam.toStringAsFixed(6)}';

  static Uri googleBaglantisi(HaritaNoktasi nokta) => Uri.https(
    'www.google.com',
    '/maps/search/',
    {'api': '1', 'query': _koordinat(nokta)},
  );

  static Uri appleBaglantisi(HaritaNoktasi nokta, String ad) =>
      Uri.https('maps.apple.com', '/', {'ll': _koordinat(nokta), 'q': ad});

  /// Bir dönümün altı m², üstü dönüm: "312 m²", "12,45 dönüm".
  static String alanMetni(double m2) => m2 < 1000
      ? '${CurrencyUtils.formatNumber(m2.roundToDouble())} m²'
      : '${CurrencyUtils.formatNumber(m2 / 1000)} dönüm';

  /// Alıcının telefonu bilinmediği için iki bağlantı da yazılıyor:
  /// iPhone'u olan Apple'ı, Android'i olan Google'ı açsın. Gönderenin
  /// kendi haritası üstte.
  static String metin({
    required String ad,
    required HaritaAlani yer,
    double? alanM2,
  }) {
    final m2 = alanM2 ?? yer.metrekare;
    final google = 'Google Haritalar: ${googleBaglantisi(yer.merkez)}';
    final apple = 'Apple Haritalar: ${appleBaglantisi(yer.merkez, ad)}';
    return [
      m2 == null ? '📍 $ad' : '📍 $ad (${alanMetni(m2)})',
      '',
      ..._iOS ? [apple, google] : [google, apple],
    ].join('\n');
  }

  /// [context] paylaş düğmesinin kendisi olmalı: iPad paylaşım penceresini
  /// o düğmeden açıyor, yer verilmezse hata veriyor.
  static Future<void> paylas(
    BuildContext context, {
    required String ad,
    required HaritaAlani yer,
    double? alanM2,
  }) async {
    final kutu = context.findRenderObject() as RenderBox?;
    await Share.share(
      metin(ad: ad, yer: yer, alanM2: alanM2),
      subject: ad,
      sharePositionOrigin: kutu == null
          ? null
          : kutu.localToGlobal(Offset.zero) & kutu.size,
    );
  }

  /// iPhone'da Apple Haritalar'ı, Android'de Google Haritalar'ı açar.
  static Future<bool> haritadaAc({
    required String ad,
    required HaritaAlani yer,
  }) async {
    try {
      return await launchUrl(
        _iOS ? appleBaglantisi(yer.merkez, ad) : googleBaglantisi(yer.merkez),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  static bool get _iOS => defaultTargetPlatform == TargetPlatform.iOS;
}
