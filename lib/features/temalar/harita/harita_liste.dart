import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/tema_verisi.dart';
import '../../animals/presentation/providers/animals_provider.dart';
import '../ortak/arama_kutusu.dart';
import '../ortak/bolumler.dart';
import '../ortak/oge_gorseli.dart';
import 'ciftlik_haritasi.dart' show figurBoyu;
import 'harita_parcalari.dart';
import 'izo_cizici.dart';

/// Harita temasinda bolum listesi: ustte bolumun sahnesi, altta kayitlar.
class HaritaListe extends ConsumerStatefulWidget {
  final Bolum bolum;
  const HaritaListe(this.bolum, {super.key});

  @override
  ConsumerState<HaritaListe> createState() => _HaritaListeState();
}

class _HaritaListeState extends ConsumerState<HaritaListe> {
  String _arama = '';
  String? _grup;

  @override
  Widget build(BuildContext context) {
    final bolum = widget.bolum;
    final hepsi = ref.watch(bolumOgeleriProvider(bolum));
    final gruplar = grupla(hepsi);
    final grup = gruplar.containsKey(_grup) ? _grup : null;
    final gorunen = hepsi
        .where((o) => (grup == null || o.grup == grup) && o.eslesir(_arama))
        .toList();
    final suzgec = bolumSuzgeci(context, ref, bolum);
    final suzgecAcik =
        bolum == Bolum.hayvan &&
        ref.watch(animalsFilterProvider).hasActiveFilters;
    // Bu ikisi alt menude yok; ciftlikten acildiklari icin geri donus var.
    final menudeYok = bolum == Bolum.tarla || bolum == Bolum.yapi;

    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: FloatingActionButton.extended(
        // Dort bolumun dugmesi ayni anda agacta olabiliyor; ortak etiket
        // gecis animasyonunda hata veriyor.
        heroTag: 'harita_${bolum.name}',
        onPressed: () => bolumeEkle(context, ref, bolum),
        backgroundColor: HaritaRenk.yazi,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add_rounded, size: 26),
        label: Text(
          bolum.ekleYazisi,
          style: haritaYazi(18, renk: Colors.white),
        ),
      ),
      body: Column(
        children: [
          HaritaBasligi(
            baslik: bolum.baslik,
            geri: menudeYok ? () => context.go(AppRoutes.dashboard) : null,
            dugmeler: [
              if (suzgec != null)
                IconButton(
                  tooltip: 'Filtrele',
                  onPressed: suzgec,
                  icon: Badge(
                    isLabelVisible: suzgecAcik,
                    backgroundColor: HaritaRenk.acil,
                    child: const Icon(
                      Icons.tune_rounded,
                      color: Colors.white,
                      size: 27,
                    ),
                  ),
                ),
            ],
          ),
          Expanded(
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: _Sahne(
                    bolum: bolum,
                    ogeler: hepsi,
                    gruplar: gruplar,
                    secili: grup,
                    onSec: (g) => setState(() => _grup = g == grup ? null : g),
                  ),
                ),
                SliverToBoxAdapter(
                  child: ColoredBox(
                    color: HaritaRenk.cayir,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(26),
                        ),
                      ),
                      child: AramaKutusu(
                        ipucu: bolum.aramaYazisi,
                        onDegisti: (s) => setState(() => _arama = s.trim()),
                        yazi: haritaYazi(17, kalinlik: FontWeight.w400),
                        ipucuRengi: HaritaRenk.ikincil,
                        kenar: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(26),
                          borderSide: BorderSide.none,
                        ),
                        dolgu: HaritaRenk.acik,
                      ),
                    ),
                  ),
                ),
                if (gorunen.isEmpty)
                  SliverToBoxAdapter(
                    child: _Bos(bolum: bolum, hicYok: hepsi.isEmpty),
                  )
                else
                  SliverPadding(
                    // Son satir ekleme dugmesinin altinda kalmasin.
                    padding: const EdgeInsets.only(bottom: 92),
                    sliver: SliverList.builder(
                      itemCount: gorunen.length,
                      itemBuilder: (_, i) =>
                          _Satir(bolum: bolum, oge: gorunen[i]),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bolumun resmi: gruplar kumeler halinde, altlarinda sayilari.
class _Sahne extends StatelessWidget {
  final Bolum bolum;
  final List<ListeOgesi> ogeler;
  final Map<String, int> gruplar;
  final String? secili;
  final ValueChanged<String> onSec;

  const _Sahne({
    required this.bolum,
    required this.ogeler,
    required this.gruplar,
    required this.secili,
    required this.onSec,
  });

  static const _boy = 246.0;
  static const _etiketBoyu = 52.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _boy,
      child: LayoutBuilder(
        builder: (context, olcu) {
          final en = olcu.maxWidth;
          // Kalabalik grup ortada, ikincisi sagda, ucuncusu solda.
          final ilk = gruplar.keys.take(3).toList();
          final sira = ilk.length == 3 ? [ilk[2], ilk[0], ilk[1]] : ilk;
          final etiketler = [for (final g in sira) _etiket(g)];

          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _SahneBoyaci(bolum, [
                      if (bolum == Bolum.tarla && sira.isEmpty) 'Boş',
                      if (bolum == Bolum.tarla)
                        for (final g in sira)
                          ogeler
                              .firstWhere((o) => o.grup == g)
                              .ayrintilar
                              .first,
                    ]),
                  ),
                ),
              ),
              ...figurleriDiz([
                if (bolum == Bolum.hayvan)
                  HaritaFiguru(
                    'assets/icons/ahir.webp',
                    Offset(en * .74, 92),
                    en * .27,
                  ),
                if (ilk.isEmpty && bolum != Bolum.tarla)
                  HaritaFiguru(bolum.gorsel, Offset(en / 2, 190), 130),
                // Tarlalar cizim degil, zeminin kendisi.
                if (bolum != Bolum.tarla)
                  for (final (i, g) in sira.indexed)
                    ..._kume(
                      g,
                      Offset(
                        en * (i + .5) / sira.length,
                        _boy - _etiketBoyu - (g == ilk.first ? 14 : 4),
                      ),
                      en / sira.length,
                    ),
              ]),
              if (gruplar.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: _etiketBoyu,
                  child: gruplar.length <= 3
                      ? Row(
                          children: [
                            for (final e in etiketler)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Center(child: e),
                                ),
                              ),
                          ],
                        )
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: gruplar.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, i) =>
                              Center(child: _etiket(gruplar.keys.elementAt(i))),
                        ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _etiket(String grup) => HaritaEtiketi(
    '$grup ${gruplar[grup]}',
    secili: grup == secili,
    zemin: grup == secili ? HaritaRenk.yazi : Colors.white,
    renk: grup == secili ? Colors.white : HaritaRenk.yazi,
    onTap: () => onSec(grup),
  );

  /// Gruptan en fazla uc ornek; birbirinden farkli cizimler once.
  List<HaritaFiguru> _kume(String grup, Offset yer, double en) {
    final gorseller = ogeler
        .where((o) => o.grup == grup)
        .map((o) => o.gorsel)
        .nonNulls
        .toList();
    if (gorseller.isEmpty) return const [];
    final farkli = gorseller.toSet().take(3).toList();
    final adet = min(gorseller.length, 3);
    final secilen = [for (var i = 0; i < adet; i++) farkli[i % farkli.length]];

    final azami = bolum == Bolum.hayvan ? figurBoyu(grup) * 1.05 : 96.0;
    final boy = min(azami, en * (adet == 1 ? .86 : .66));
    final dx = min(boy * .62, en * .28);
    final yerler = switch (adet) {
      1 => const [Offset.zero],
      2 => [Offset(-dx * .62, -14), Offset(dx * .62, 0)],
      _ => [const Offset(0, -44), Offset(-dx, -8), Offset(dx, 0)],
    };
    return [
      for (final (i, g) in secilen.indexed)
        HaritaFiguru(
          g,
          yer + yerler[i],
          g.endsWith('buzagi.webp') ? boy * .74 : boy,
          ters: i.isOdd,
          onTap: () => onSec(grup),
        ),
    ];
  }
}

class _SahneBoyaci extends CustomPainter {
  final Bolum bolum;

  /// Yan yana cizilecek tarlalarin urunu; "Boş" surulmus toprak.
  final List<String> urunler;
  const _SahneBoyaci(this.bolum, this.urunler);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = HaritaRenk.cayir);
    // Sahne 412 genislik icin olculdu; genis ekranda zemin de buyusun.
    final c = IzoCizici(
      canvas,
      a: max(62, size.width / 6.6),
      merkez: Offset(size.width / 2, 168),
    );
    c.otlar(46, Offset.zero & size, const Color(0xFF79B043));
    c.alan(-14, -2.95, 14, -2.35, const Color(0xFFE4CF9F));

    const k = 2.15;
    switch (bolum) {
      case Bolum.hayvan:
        c.alan(-k, -k, k, k, HaritaRenk.cayirAcik, kenar: 3);
        c.otlar(
          24,
          Rect.fromLTWH(size.width * .1, 110, size.width * .8, 120),
          const Color(0xFF86BD4A),
        );
        c.cit(-k, -k, -k, k, 7);
        c.cit(-k, -k, k, -k, 7);
      case Bolum.tarla:
        for (final (i, urun) in urunler.indexed) {
          final en = size.width / urunler.length;
          final t = IzoCizici(
            canvas,
            a: min(36, en / 8.1),
            merkez: Offset(en * (i + .5), 112),
          );
          urun == 'Boş'
              ? t.bosTarla(-1.95, -1.95, 1.95, 1.95)
              : t.ekiliTarla(-1.95, -1.95, 1.95, 1.95, EkinDeseni.bul(urun));
        }
      case Bolum.arac:
        c.alan(-k, -k, k, k, const Color(0xFFD9CBA3), kenar: 3);
      case Bolum.stok || Bolum.yapi:
        c.alan(-k, -k, k, k, const Color(0xFFCBDC8E), kenar: 3);
    }
    if (bolum != Bolum.tarla) c.agac(-3.3, 1.05, 22);
  }

  @override
  bool shouldRepaint(_SahneBoyaci eski) =>
      eski.bolum != bolum || !listEquals(eski.urunler, urunler);
}

class _Satir extends StatelessWidget {
  final Bolum bolum;
  final ListeOgesi oge;
  const _Satir({required this.bolum, required this.oge});

  @override
  Widget build(BuildContext context) {
    final a = oge.ayrintilar;
    final ayrinti = switch (bolum) {
      Bolum.hayvan when oge.tamAd == oge.ad => [...a, 'küpe ${oge.buyuk}'],
      Bolum.hayvan || Bolum.yapi => [oge.ad, ...a],
      Bolum.arac || Bolum.tarla => [...a, if (oge.buyuk != oge.ad) oge.buyuk],
      Bolum.stok => [oge.buyuk, ...a.skip(1).map((s) => s.toLowerCase())],
    }.join(', ');

    return InkWell(
      onTap: () => context.go('${bolum.yol}/detail/${oge.id}'),
      child: Container(
        constraints: const BoxConstraints(minHeight: 86),
        margin: const EdgeInsets.only(left: 18, right: 6),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: HaritaRenk.cizgi)),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: HaritaRenk.daire,
                shape: BoxShape.circle,
              ),
              child: OgeGorseli(oge, boyut: 58),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            oge.tamAd,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: haritaYazi(19, kalinlik: FontWeight.w700),
                          ),
                        ),
                        if (oge.rozet != null) ...[
                          const SizedBox(width: 8),
                          _Rozet(oge.rozet!, acil: oge.acil),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ayrinti,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: haritaYazi(
                        15.5,
                        kalinlik: FontWeight.w400,
                        renk: HaritaRenk.ikincil,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            OgeMenusu(bolum: bolum, oge: oge, renk: HaritaRenk.ikincil),
          ],
        ),
      ),
    );
  }
}

class _Rozet extends StatelessWidget {
  final String yazi;
  final bool acil;
  const _Rozet(this.yazi, {required this.acil});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: ShapeDecoration(
      color: acil ? HaritaRenk.acil : const Color(0xFFDDEFD0),
      shape: const StadiumBorder(),
    ),
    child: Text(
      yazi,
      style: haritaYazi(14.5, renk: acil ? Colors.white : HaritaRenk.yazi),
    ),
  );
}

class _Bos extends StatelessWidget {
  final Bolum bolum;
  final bool hicYok;
  const _Bos({required this.bolum, required this.hicYok});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(32, 30, 32, 110),
    child: Column(
      children: [
        Text(
          hicYok ? bolum.bosYazisi : 'Aramanıza uyan kayıt yok',
          textAlign: TextAlign.center,
          style: haritaYazi(20, kalinlik: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          hicYok
              ? '"${bolum.ekleYazisi}" düğmesiyle başlayın'
              : 'Aramayı silin veya filtreyi değiştirin',
          textAlign: TextAlign.center,
          style: haritaYazi(
            16.5,
            kalinlik: FontWeight.w400,
            renk: HaritaRenk.ikincil,
          ),
        ),
      ],
    ),
  );
}
