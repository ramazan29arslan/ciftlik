import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/tema_verisi.dart';

TextStyle kupeDar(double boyut, {Color renk = KupeRenk.siyah}) => TextStyle(
  fontFamily: TemaYazi.kupeDar,
  fontSize: boyut,
  fontWeight: FontWeight.w800,
  color: renk,
  height: 1,
  letterSpacing: -boyut * 0.012,
);

TextStyle kupeYazi(
  double boyut, {
  bool kalin = true,
  Color renk = KupeRenk.siyah,
}) => TextStyle(
  fontFamily: TemaYazi.kupe,
  fontSize: boyut,
  fontWeight: kalin ? FontWeight.w700 : FontWeight.w500,
  color: renk,
  height: 1.2,
  letterSpacing: 0,
);

/// Kulak kupesi: ustte boynu olan, koseleri yuvarlak plaka.
class KupeKenari extends ShapeBorder {
  /// Boynun ust genisligi ve yuksekligi.
  final double boyun;
  final double boyunYuksekligi;
  final double yaricap;

  const KupeKenari({
    required this.boyun,
    required this.boyunYuksekligi,
    required this.yaricap,
  });

  /// Ana sayfadaki buyuk kupe.
  static const buyuk = KupeKenari(boyun: 104, boyunYuksekligi: 46, yaricap: 20);

  /// Listedeki kupeler.
  static const kucuk = KupeKenari(boyun: 60, boyunYuksekligi: 31, yaricap: 13);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final w = rect.width, h = rect.height, x = w / 2;
    final b = boyun / 2, n = boyunYuksekligi, r = yaricap;
    final k = n * 0.32; // boyun kosesinin yumusakligi
    final a = n * 0.12; // boynun asagi dogru acilmasi
    final yol = Path()
      ..moveTo(x - b + k, 0)
      ..lineTo(x + b - k, 0)
      ..quadraticBezierTo(x + b, 0, x + b + a * 0.4, k)
      ..lineTo(x + b + a, n - k)
      ..quadraticBezierTo(x + b + a * 1.6, n, x + b + a + k, n)
      ..lineTo(w - r, n)
      ..quadraticBezierTo(w, n, w, n + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, n + r)
      ..quadraticBezierTo(0, n, r, n)
      ..lineTo(x - b - a - k, n)
      ..quadraticBezierTo(x - b - a * 1.6, n, x - b - a, n - k)
      ..lineTo(x - b - a * 0.4, k)
      ..quadraticBezierTo(x - b, 0, x - b + k, 0)
      ..close();
    return yol.shift(rect.topLeft);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      getOuterPath(rect),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = KupeRenk.sariKoyu,
    );
    // Kupeyi kulaga tutan pim.
    final m = Offset(rect.left + rect.width / 2, rect.top + boyun * 0.27);
    final p = boyun * 0.14;
    canvas
      ..drawCircle(m, p, Paint()..color = KupeRenk.sariKoyu)
      ..drawCircle(m, p * 0.77, Paint()..color = KupeRenk.sariAcik)
      ..drawCircle(m, p * 0.27, Paint()..color = KupeRenk.siyah);
  }

  @override
  ShapeBorder scale(double t) => KupeKenari(
    boyun: boyun * t,
    boyunYuksekligi: boyunYuksekligi * t,
    yaricap: yaricap * t,
  );
}

/// Basligin altindaki siyah beyaz inek postu.
///
/// Lekeler 412 genislik icin cizildi, yatayda ekrana yayiliyor.
class PostBoyaci extends CustomPainter {
  const PostBoyaci();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = KupeRenk.post)
      ..scale(size.width / 412, 1);
    final siyah = Paint()..color = KupeRenk.siyah;

    final ust = Path()
      ..moveTo(0, -2)
      ..lineTo(412, -2)
      ..lineTo(412, -12)
      ..cubicTo(404, 15, 372, 10, 348, 2)
      ..cubicTo(318, -8, 300, 10, 286, 42)
      ..cubicTo(272, 74, 232, 72, 222, 40)
      ..cubicTo(214, 13, 190, 2, 160, 6)
      ..cubicTo(128, 11, 120, 32, 92, 34)
      ..cubicTo(58, 36, 54, 6, 30, 6)
      ..cubicTo(14, 6, 6, 14, 0, 18)
      ..close();
    final sol = Path()
      ..moveTo(0, 90)
      ..cubicTo(22, 82, 46, 98, 44, 128)
      ..cubicTo(42, 154, 66, 176, 58, 204)
      ..cubicTo(50, 230, 20, 232, 0, 220)
      ..close();
    final sag = Path()
      ..moveTo(412, 102)
      ..cubicTo(394, 98, 372, 110, 374, 136)
      ..cubicTo(376, 162, 352, 176, 360, 206)
      ..cubicTo(368, 232, 396, 226, 412, 234)
      ..close();
    canvas
      ..drawPath(ust, siyah)
      ..drawPath(sol, siyah)
      ..drawPath(sag, siyah);

    // Alttaki iki leke postun alt kenarina oturuyor; yukseklik degisse
    // de kesik gorunmesin diye konumu yukseklikten hesaplaniyor.
    final y = size.height;
    final altSol = Path()
      ..moveTo(92, y)
      ..cubicTo(90, y - 30, 118, y - 44, 148, y - 40)
      ..cubicTo(182, y - 35, 196, y - 52, 226, y - 46)
      ..cubicTo(262, y - 39, 262, y, 262, y)
      ..close();
    final altSag = Path()
      ..moveTo(330, y)
      ..cubicTo(326, y - 16, 342, y - 30, 360, y - 26)
      ..cubicTo(376, y - 22, 384, y - 12, 382, y)
      ..close();
    canvas
      ..drawPath(altSol, siyah)
      ..drawPath(altSag, siyah);
  }

  @override
  bool shouldRepaint(PostBoyaci oldDelegate) => false;
}

/// Sabit siyah baslik. Kaydirinca yerinde kaliyor ki durum cubugundaki
/// beyaz yazilar her zaman siyah ustunde dursun.
class KupeBasligi extends StatelessWidget {
  final String baslik;
  final VoidCallback? geri;
  final List<Widget> dugmeler;

  const KupeBasligi({
    super.key,
    required this.baslik,
    this.geri,
    this.dugmeler = const [],
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: KupeRenk.siyah,
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: EdgeInsets.fromLTRB(geri == null ? 20 : 6, 0, 12, 0),
              child: Row(
                children: [
                  if (geri != null)
                    IconButton(
                      tooltip: 'Geri',
                      onPressed: geri,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  Expanded(
                    child: Text(
                      baslik,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kupeDar(
                        geri == null ? 27 : 32,
                        renk: Colors.white,
                      ).copyWith(height: 1.2),
                    ),
                  ),
                  ...dugmeler,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Baslik ve menudeki ikon uzerinde sayi.
class SayiRozeti extends StatelessWidget {
  final int sayi;
  final Color renk;
  final Widget child;
  const SayiRozeti({
    super.key,
    required this.sayi,
    required this.renk,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Badge(
    isLabelVisible: sayi > 0,
    label: Text(sayi > 99 ? '99+' : '$sayi'),
    backgroundColor: renk,
    textColor: Colors.white,
    textStyle: kupeYazi(12.5),
    largeSize: 19,
    child: child,
  );
}

class KupeEtiketi extends StatelessWidget {
  final String yazi;
  final Color zemin;
  final Color renk;
  const KupeEtiketi(
    this.yazi, {
    super.key,
    this.zemin = KupeRenk.sari,
    this.renk = KupeRenk.siyah,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: zemin,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      yazi,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: kupeYazi(15, renk: renk).copyWith(height: 1.1),
    ),
  );
}
