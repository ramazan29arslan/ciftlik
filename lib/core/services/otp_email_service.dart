import 'dart:convert';
import 'package:http/http.dart' as http;

/// Kayıt doğrulama kodu — üretim, gönderim ve doğrulama panelde.
///
/// Önceden kod bu dosyada üretiliyor, Riverpod durumunda tutuluyor ve
/// yine burada karşılaştırılıyordu. Kodu bilen taraf ile denetleyen taraf
/// aynı olunca doğrulama bir güvenlik denetimi değil, bir nezaket adımı
/// oluyordu. Brevo anahtarı da `--dart-define` ile derlemeye gömülüydü;
/// IPA'yı açan herkes okuyup o hesaptan mail atabilirdi.
///
/// Şimdi uygulama kodu hiç görmüyor: panele "şu adrese kod yolla" diyor,
/// sonra kullanıcının yazdığını panele sorup evet/hayır alıyor.
class OtpEmailService {
  /// Panel adresi derleme sırasında verilir:
  ///   flutter run --dart-define-from-file=env.json
  static const String _panelUrl = String.fromEnvironment(
    'PANEL_URL',
    defaultValue: 'https://ciftlik-swart.vercel.app',
  );

  /// Son hata mesajı (arayüzde gösteriliyor).
  static String lastError = '';

  static Uri _uc(String yol) => Uri.parse('$_panelUrl/api/otp/$yol');

  /// Panelden bu adrese kod göndermesini ister.
  ///
  /// Kod dönmez ve dönmemeli: uygulama kodu bilirse doğrulamayı atlayabilir.
  static Future<bool> sendOtp({
    required String toEmail,
    required String toName,
  }) async {
    return _istek(
      _uc('gonder'),
      {'email': toEmail, 'ad': toName},
      'Kod gönderilemedi.',
    );
  }

  /// Kullanıcının girdiği kodu panele doğrulatır.
  static Future<bool> verifyOtp({
    required String email,
    required String code,
  }) async {
    return _istek(
      _uc('dogrula'),
      {'email': email, 'kod': code},
      'Doğrulanamadı.',
    );
  }

  static Future<bool> _istek(
    Uri uc,
    Map<String, String> govde,
    String genelHata,
  ) async {
    try {
      final yanit = await http
          .post(
            uc,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(govde),
          )
          .timeout(const Duration(seconds: 20));

      if (yanit.statusCode == 200) {
        lastError = '';
        return true;
      }

      // Panel hatayı Türkçe ve kullanıcıya gösterilebilir biçimde
      // yolluyor; olduğu gibi aktarıyoruz.
      lastError = _hataOku(yanit.body) ?? genelHata;
      return false;
    } catch (e) {
      lastError = 'Bağlantı kurulamadı. İnternetinizi kontrol edin.';
      return false;
    }
  }

  static String? _hataOku(String govde) {
    try {
      final j = jsonDecode(govde);
      if (j is Map && j['hata'] is String) return j['hata'] as String;
    } catch (_) {
      // Gövde JSON değilse ham metni göstermeyelim; sunucu izleri sızabilir.
    }
    return null;
  }
}
