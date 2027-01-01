import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/tema_verisi.dart';

TextStyle haritaYazi(
  double boyut, {
  FontWeight kalinlik = FontWeight.w600,
  Color renk = HaritaRenk.yazi,
}) => TextStyle(
  fontFamily: TemaYazi.harita,
  fontSize: boyut,
  fontWeight: kalinlik,
  color: renk,
  height: 1.2,
  letterSpacing: 0,
);

/// Koyu yesil baslik; altinda istege bagli ikinci satir (hava).
class HaritaBasligi extends StatelessWidget {
  final String baslik;
  final Widget? alt;
  final VoidCallback? geri;
  final List<Widget> dugmeler;

  const HaritaBasligi({
    super.key,
    required this.baslik,
    this.alt,
    this.geri,
    this.dugmeler = const [],
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: HaritaRenk.koyu,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(geri == null ? 20 : 6, 0, 12, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      if (geri != null)
                        IconButton(
                          tooltip: 'Geri',
                          onPressed: geri,
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                            size: 27,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          baslik,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: haritaYazi(
                            27,
                            kalinlik: FontWeight.w700,
                            renk: Colors.white,
                          ),
                        ),
                      ),
                      ...dugmeler,
                    ],
                  ),
                ),
                ?alt,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Haritanin uzerindeki etiket: tarla adi, sayi, uyari.
class HaritaEtiketi extends StatelessWidget {
  final String yazi;
  final String? altYazi;
  final String? gorsel;
  final IconData? ikon;
  final Color zemin;
  final Color renk;

  /// Altta, gosterdigi yere inen uc. Uyari ignelerinde.
  final bool uclu;
  final double enFazla;
  final bool? secili;
  final VoidCallback? onTap;

  const HaritaEtiketi(
    this.yazi, {
    super.key,
    this.altYazi,
    this.gorsel,
    this.ikon,
    this.zemin = Colors.white,
    this.renk = HaritaRenk.yazi,
    this.uclu = false,
    this.enFazla = 220,
    this.secili,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sekil = uclu ? const _UcluKenar() : const StadiumBorder();
    return Semantics(
      button: onTap != null,
      selected: secili,
      child: Material(
        color: zemin,
        elevation: 3,
        shadowColor: const Color(0xFF14320F),
        shape: sekil,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: altYazi == null ? 36 : 44,
              maxWidth: enFazla,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                gorsel == null && ikon == null ? 13 : 7,
                3,
                gorsel == null && ikon == null ? 13 : 11,
                3,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (gorsel != null) ...[
                    Image.asset(
                      gorsel!,
                      width: 25,
                      height: 25,
                      cacheWidth: 100,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 4),
                  ] else if (ikon != null) ...[
                    Icon(ikon, size: 22, color: renk),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          yazi,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: haritaYazi(
                            15.5,
                            renk: renk,
                          ).copyWith(height: 1.15),
                        ),
                        if (altYazi != null)
                          Text(
                            altYazi!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: haritaYazi(
                              13.5,
                              kalinlik: FontWeight.w400,
                              renk: HaritaRenk.ikincil,
                            ).copyWith(height: 1.15),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UcluKenar extends ShapeBorder {
  const _UcluKenar();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final x = rect.center.dx, y = rect.bottom;
    return Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
      )
      ..moveTo(x - 8, y - .5)
      ..lineTo(x, y + 7)
      ..lineTo(x + 8, y - .5)
      ..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// Zemine basan cizim: hayvan, arac, yapi. [yer] ayaginin bastigi nokta.
class HaritaFiguru {
  final String gorsel;
  final Offset yer;
  final double boy;
  final bool ters;
  final VoidCallback? onTap;

  const HaritaFiguru(
    this.gorsel,
    this.yer,
    this.boy, {
    this.ters = false,
    this.onTap,
  });
}

/// Figurleri arkadan one dogru dizer, golgeleriyle.
List<Widget> figurleriDiz(List<HaritaFiguru> figurler) {
  final sirali = [...figurler]..sort((a, b) => a.yer.dy.compareTo(b.yer.dy));
  return [
    for (final f in sirali) ...[
      Positioned(
        left: f.yer.dx - f.boy * .40,
        top: f.yer.dy - f.boy * .25,
        width: f.boy * .86,
        height: f.boy * .27,
        child: const IgnorePointer(
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: Color(0x4214320F),
              shape: OvalBorder(),
            ),
          ),
        ),
      ),
      Positioned(
        left: f.yer.dx - f.boy / 2,
        top: f.yer.dy - f.boy,
        width: f.boy,
        height: f.boy,
        child: GestureDetector(
          onTap: f.onTap,
          excludeFromSemantics: true,
          child: Transform.flip(
            flipX: f.ters,
            child: Image.asset(
              f.gorsel,
              cacheWidth: 360,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    ],
  ];
}

/// Harita uzerinde merkezinden konumlanan parca.
Widget ortala(Offset yer, Widget child) => Positioned(
  left: yer.dx,
  top: yer.dy,
  child: FractionalTranslation(
    translation: const Offset(-.5, -.5),
    child: child,
  ),
);
