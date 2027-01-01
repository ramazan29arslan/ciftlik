import 'dart:math' as math;

/// Haritada işaretlenen tek bir nokta.
class HaritaNoktasi {
  final double enlem;
  final double boylam;

  const HaritaNoktasi(this.enlem, this.boylam);

  /// İki nokta arası mesafe, metre. Tarla ölçeğinde düzlem hesabı yeterli.
  double uzaklik(HaritaNoktasi diger) {
    final (x, y) = diger._yerel(this);
    return math.sqrt(x * x + y * y);
  }

  /// Noktanın [merkez]'e göre metre cinsinden doğu/kuzey uzaklığı.
  ///
  /// Derece başına metre WGS84 elipsoidinden geliyor: küre kabulü alanda
  /// binde bir kadar sapma yapıyor, tapu alanıyla karşılaştırılan bir
  /// sayıda o sapmaya gerek yok.
  (double, double) _yerel(HaritaNoktasi merkez) {
    final f = merkez.enlem * math.pi / 180;
    final enlemMetre =
        111132.92 - 559.82 * math.cos(2 * f) + 1.175 * math.cos(4 * f);
    final boylamMetre =
        111412.84 * math.cos(f) -
        93.5 * math.cos(3 * f) +
        0.118 * math.cos(5 * f);
    return (
      (boylam - merkez.boylam) * boylamMetre,
      (enlem - merkez.enlem) * enlemMetre,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HaritaNoktasi && other.enlem == enlem && other.boylam == boylam;

  @override
  int get hashCode => Object.hash(enlem, boylam);

  @override
  String toString() => 'HaritaNoktasi($enlem, $boylam)';
}

/// Haritada işaretlenen yer: tek nokta (yalnızca konum) ya da köşeleri
/// sırayla verilmiş bir alan.
class HaritaAlani {
  /// En az bir nokta içerir; köşeler çizim sırasında.
  final List<HaritaNoktasi> noktalar;

  HaritaAlani(List<HaritaNoktasi> noktalar)
    : assert(noktalar.isNotEmpty),
      noktalar = List.unmodifiable(noktalar);

  /// Firestore'daki `mapPoints` listesi. Bozuk kayıt uygulamayı
  /// düşürmesin diye okunamayan noktalar atlanıyor.
  static HaritaAlani? fromJson(dynamic json) {
    if (json is! List) return null;
    final noktalar = <HaritaNoktasi>[];
    for (final n in json) {
      if (n is! Map) continue;
      final enlem = n['lat'];
      final boylam = n['lng'];
      if (enlem is! num || boylam is! num) continue;
      if (enlem.abs() > 90 || boylam.abs() > 180) continue;
      noktalar.add(HaritaNoktasi(enlem.toDouble(), boylam.toDouble()));
    }
    return noktalar.isEmpty ? null : HaritaAlani(noktalar);
  }

  List<Map<String, double>> toJson() => [
    for (final n in noktalar) {'lat': n.enlem, 'lng': n.boylam},
  ];

  bool get alanMi => noktalar.length >= 3;

  /// Çevrelenen alan; üçten az köşede null.
  double? get metrekare => alanMi ? _isaretliAlan.abs() : null;

  double get _isaretliAlan {
    final k = _yerelKoseler;
    var toplam = 0.0;
    for (var i = 0; i < k.length; i++) {
      final (x1, y1) = k[i];
      final (x2, y2) = k[(i + 1) % k.length];
      toplam += x1 * y2 - x2 * y1;
    }
    return toplam / 2;
  }

  List<(double, double)> get _yerelKoseler {
    final orta = _ortalama;
    return [for (final n in noktalar) n._yerel(orta)];
  }

  HaritaNoktasi get _ortalama => HaritaNoktasi(
    noktalar.map((n) => n.enlem).reduce((a, b) => a + b) / noktalar.length,
    noktalar.map((n) => n.boylam).reduce((a, b) => a + b) / noktalar.length,
  );

  /// Konum olarak paylaşılan nokta: alanın ağırlık merkezi.
  HaritaNoktasi get merkez {
    final alan = alanMi ? _isaretliAlan : 0.0;
    // Tek nokta ya da hepsi bir doğru üzerinde.
    if (alan.abs() < 1e-6) return _ortalama;
    // Hesap ilk köşeye göre farklarla yapılıyor: ham dereceler birbirine
    // çok yakın olduğu için doğrudan çarpımları hassasiyet kaybettiriyor.
    final ilk = noktalar.first;
    var capraz = 0.0, enlem = 0.0, boylam = 0.0;
    for (var i = 0; i < noktalar.length; i++) {
      final a = noktalar[i];
      final b = noktalar[(i + 1) % noktalar.length];
      final ax = a.boylam - ilk.boylam, ay = a.enlem - ilk.enlem;
      final bx = b.boylam - ilk.boylam, by = b.enlem - ilk.enlem;
      final c = ax * by - bx * ay;
      capraz += c;
      boylam += (ax + bx) * c;
      enlem += (ay + by) * c;
    }
    return HaritaNoktasi(
      ilk.enlem + enlem / (3 * capraz),
      ilk.boylam + boylam / (3 * capraz),
    );
  }

  /// Köşeler sırayla işaretlenmediyse kenarlar birbirini keser ve
  /// hesaplanan alan anlamsız olur.
  bool get kenarlarKesisiyor {
    if (noktalar.length < 4) return false;
    final k = _yerelKoseler;
    double yon((double, double) a, (double, double) b, (double, double) c) =>
        (b.$1 - a.$1) * (c.$2 - a.$2) - (b.$2 - a.$2) * (c.$1 - a.$1);

    for (var i = 0; i < k.length; i++) {
      for (var j = i + 2; j < k.length; j++) {
        // İlk ve son kenar ilk köşede zaten birleşiyor.
        if (i == 0 && j == k.length - 1) continue;
        final a = k[i], b = k[i + 1];
        final c = k[j], d = k[(j + 1) % k.length];
        if (yon(a, b, c) * yon(a, b, d) < 0 &&
            yon(c, d, a) * yon(c, d, b) < 0) {
          return true;
        }
      }
    }
    return false;
  }
}

/// Google ve Apple haritalarında ekrandaki bir pikselin kaç metre olduğu.
/// İkisi de aynı yakınlık ölçeğini kullanıyor (0. düzeyde dünya 256 piksel).
double pikselBasinaMetre(double enlem, double yakinlik) =>
    156543.03392 * math.cos(enlem * math.pi / 180) / math.pow(2, yakinlik);

/// [alan]'ı verilen ekran boyutuna sığdıran yakınlık düzeyi.
double sigdiranYakinlik(
  HaritaAlani alan, {
  required double genislik,
  required double yukseklik,
}) {
  final merkez = alan.merkez;
  var yatay = 0.0, dikey = 0.0;
  for (final n in alan.noktalar) {
    final (x, y) = n._yerel(merkez);
    yatay = math.max(yatay, x.abs());
    dikey = math.max(dikey, y.abs());
  }
  // Kenarlarda ve alttaki panelin üstünde pay kalsın diye yarısı kullanılıyor.
  final metre = math.max(
    yatay * 2 / (genislik / 2),
    dikey * 2 / (yukseklik / 2),
  );
  if (metre <= 0) return 17;
  final yakinlik =
      math.log(pikselBasinaMetre(merkez.enlem, 0) / metre) / math.ln2;
  return yakinlik.clamp(5, 19).toDouble();
}
