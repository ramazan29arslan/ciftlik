import 'dart:math';
import 'dart:ui';

import '../../../shared/utils/turkish_text.dart';

/// Ekinin haritadaki gorunumu: uc ton yaprak, varsa cicek ya da meyve.
class EkinDeseni {
  final Color koyu;
  final Color orta;
  final Color acik;
  final List<Color> benek;
  const EkinDeseni(this.koyu, this.orta, this.acik, [this.benek = const []]);

  static const _yesil = EkinDeseni(
    Color(0xFF4E8F2A),
    Color(0xFF79BD3E),
    Color(0xFFA8DA62),
  );
  static const _sari = EkinDeseni(
    Color(0xFF8C9A2B),
    Color(0xFFC5C746),
    Color(0xFFE6E07A),
  );
  static const _yonca = EkinDeseni(
    Color(0xFF2C6F30),
    Color(0xFF4FA348),
    Color(0xFF7CC566),
    [Color(0xFFA471D6), Color(0xFFC9A2EE)],
  );
  static const _sariCicek = EkinDeseni(
    Color(0xFF3C7A2A),
    Color(0xFF5FA53B),
    Color(0xFF8CC95A),
    [Color(0xFFF6C324), Color(0xFFFFDE5C)],
  );
  static const _beyazBenek = EkinDeseni(
    Color(0xFF3F7A38),
    Color(0xFF659F52),
    Color(0xFF93C47C),
    [Color(0xFFFFFFFF), Color(0xFFF1F4EC)],
  );
  static const _kirmiziBenek = EkinDeseni(
    Color(0xFF2F7434),
    Color(0xFF55A04A),
    Color(0xFF86C46E),
    [Color(0xFFD9372B), Color(0xFFF06A4E)],
  );

  static const _sozluk = <String, EkinDeseni>{
    'arpa': _sari,
    'yulaf': _sari,
    'misir': _sari,
    'cavdar': _sari,
    'yonca': _yonca,
    'korunga': _yonca,
    'fig': _yonca,
    'aycicek': _sariCicek,
    'aycicegi': _sariCicek,
    'kanola': _sariCicek,
    'pamuk': _beyazBenek,
    'sarimsak': _beyazBenek,
    'domates': _kirmiziBenek,
    'biber': _kirmiziBenek,
    'karpuz': _kirmiziBenek,
  };

  /// Taninmayan urun duz yesil: harita urun listesinden geri kalabilir.
  static EkinDeseni bul(String? urun) {
    final ad = trNormalize(urun ?? '');
    for (final e in _sozluk.entries) {
      if (ad.contains(e.key)) return e.value;
    }
    return _yesil;
  }
}

/// Izometrik (30°) ciftlik cizimi. Zemin duzlemi x/y, yukseklik z.
///
/// Ekran: x saga asagi, y sola asagi gidiyor; bir birim [a] piksel.
class IzoCizici {
  final Canvas tuval;
  final double a;
  final Offset merkez;
  final Random _rastgele;

  /// Tohum sabit: otlar her cizimde ayni yerde kalsin, harita titremesin.
  IzoCizici(this.tuval, {required this.a, required this.merkez})
    : _rastgele = Random(7);

  Offset nokta(double x, double y, [double z = 0]) =>
      merkez + Offset((x - y) * a, (x + y) * a / 2 - z);

  void cokgen(List<Offset> n, Color renk, {double kenar = 0}) {
    final yol = Path()..addPolygon(n, true);
    tuval.drawPath(yol, Paint()..color = renk);
    if (kenar > 0) {
      tuval.drawPath(
        yol,
        Paint()
          ..color = renk
          ..style = PaintingStyle.stroke
          ..strokeWidth = kenar
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  void alan(
    double x0,
    double y0,
    double x1,
    double y1,
    Color renk, {
    double kenar = 0,
  }) => cokgen(
    [nokta(x0, y0), nokta(x1, y0), nokta(x1, y1), nokta(x0, y1)],
    renk,
    kenar: kenar,
  );

  void _cizgi(Offset p, Offset q, Color renk, double kalinlik) =>
      tuval.drawLine(
        p,
        q,
        Paint()
          ..color = renk
          ..strokeWidth = kalinlik
          ..strokeCap = StrokeCap.round,
      );

  void _toprak(
    double x0,
    double y0,
    double x1,
    double y1, {
    required bool surulmus,
  }) {
    const d = 9.0;
    cokgen(
      [nokta(x0, y1), nokta(x1, y1), nokta(x1, y1, -d), nokta(x0, y1, -d)],
      surulmus ? const Color(0xFF5F3A1F) : const Color(0xFF6B4325),
      kenar: 3,
    );
    cokgen(
      [nokta(x1, y0), nokta(x1, y1), nokta(x1, y1, -d), nokta(x1, y0, -d)],
      surulmus ? const Color(0xFF6E4527) : const Color(0xFF7A4E2D),
      kenar: 3,
    );
    alan(x0, y0, x1, y1, const Color(0xFF8A5B36), kenar: 3);
  }

  void bosTarla(double x0, double y0, double x1, double y1) {
    _toprak(x0, y0, x1, y1, surulmus: true);
    const sira = 11;
    for (var i = 0; i < sira; i++) {
      final y = y0 + (y1 - y0) * (i + .5) / sira;
      final p = nokta(x0 + .13, y), q = nokta(x1 - .13, y);
      _cizgi(p, q, const Color(0xFF6A4224), a * .16);
      final yukari = Offset(0, -a * .06);
      _cizgi(p + yukari, q + yukari, const Color(0xFFA5744A), a * .07);
    }
  }

  void ekiliTarla(
    double x0,
    double y0,
    double x1,
    double y1,
    EkinDeseni desen,
  ) {
    _toprak(x0, y0, x1, y1, surulmus: false);
    const sira = 9;
    final w = a * .22;
    for (var i = 0; i < sira; i++) {
      final y = y0 + (y1 - y0) * (i + .5) / sira;
      final p = nokta(x0 + .18, y), q = nokta(x1 - .18, y);
      _cizgi(p, q, desen.koyu, w);
      final adet = ((q - p).distance / (w * .95)).floor();
      final noktalar = [
        for (var k = 0; k <= adet; k++) Offset.lerp(p, q, k / adet)!,
      ];
      _noktalar(noktalar, Offset(0, -a * .07), desen.orta, w * .9);
      _noktalar(noktalar, Offset(1, -a * .13), desen.acik, w * .38);
    }
    if (desen.benek.isEmpty) return;
    for (final renk in desen.benek) {
      _noktalar(
        [
          for (var i = 0; i < 34; i++)
            nokta(
              x0 + .25 + _rastgele.nextDouble() * (x1 - x0 - .5),
              y0 + .25 + _rastgele.nextDouble() * (y1 - y0 - .5),
              a * .12,
            ),
        ],
        Offset.zero,
        renk,
        a * .12,
      );
    }
  }

  void _noktalar(List<Offset> n, Offset kay, Color renk, double cap) =>
      tuval.drawPoints(
        PointMode.points,
        [for (final o in n) o + kay],
        Paint()
          ..color = renk
          ..strokeWidth = cap
          ..strokeCap = StrokeCap.round,
      );

  void otlar(int adet, Rect yer, Color renk) {
    final yol = Path();
    for (var i = 0; i < adet; i++) {
      final x = yer.left + _rastgele.nextDouble() * yer.width;
      final y = yer.top + _rastgele.nextDouble() * yer.height;
      yol
        ..moveTo(x - 4, y - 5)
        ..relativeLineTo(2.5, 5)
        ..relativeLineTo(1.5, -7)
        ..relativeLineTo(1.5, 7)
        ..relativeLineTo(3, -5);
    }
    tuval.drawPath(
      yol,
      Paint()
        ..color = renk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void agac(double x, double y, double r) {
    final p = nokta(x, y);
    void daire(double dx, double dy, double cap, Color renk) => tuval
        .drawCircle(p + Offset(dx * r, dy * r), cap * r, Paint()..color = renk);
    golge(p + Offset(r * .25, 0), r * 2, r * .84);
    tuval.drawRect(
      Rect.fromLTWH(p.dx - r * .13, p.dy - r * .8, r * .26, r * .85),
      Paint()..color = const Color(0xFF6B4325),
    );
    daire(0, -1.5, 1, const Color(0xFF2F7A35));
    daire(-.25, -1.72, .68, const Color(0xFF47994A));
    daire(-.38, -1.95, .32, const Color(0xFF6CBB63));
  }

  void golge(Offset orta, double en, double boy) => tuval.drawOval(
    Rect.fromCenter(center: orta, width: en, height: boy),
    Paint()..color = const Color(0x4214320F),
  );

  void cit(double x0, double y0, double x1, double y1, int aralik) {
    final h = a * .34;
    final p = nokta(x0, y0), q = nokta(x1, y1);
    for (final k in const [.45, .9]) {
      _cizgi(
        p + Offset(0, -h * k),
        q + Offset(0, -h * k),
        const Color(0xFFFFF8E6),
        a * .07,
      );
    }
    for (var i = 0; i <= aralik; i++) {
      final n = Offset.lerp(p, q, i / aralik)!;
      _cizgi(n, n + Offset(0, -h * 1.15), const Color(0xFFE8DCC0), a * .1);
    }
  }
}
