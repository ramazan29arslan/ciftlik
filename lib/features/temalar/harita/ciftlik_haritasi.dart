import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/tema_verisi.dart';
import '../../../core/utils/farm_icons.dart';
import '../../animals/domain/entities/animal.dart';
import '../../animals/presentation/providers/animals_provider.dart';
import '../../buildings/presentation/providers/buildings_provider.dart';
import '../../fields/presentation/providers/fields_provider.dart';
import '../../stock/presentation/providers/stock_provider.dart';
import '../../vehicles/presentation/providers/vehicles_provider.dart';
import '../ortak/bolumler.dart';
import '../ortak/isler.dart';
import 'harita_parcalari.dart';
import 'izo_cizici.dart';

typedef _Hucre = ({int x, int y});

const _Hucre _avlu = (x: 0, y: 0);
const _Hucre _mera = (x: 0, y: 1);
const _Hucre _park = (x: 1, y: 0);
const _Hucre _ambar = (x: 1, y: 1);

/// Tarlalarin yerlesme sirasi, avluya yakin olandan uzaga.
///
/// Yerler temsili: kayitlarda koordinat yok. Tarlaya konum eklenirse bu
/// siralama gercek yonlere gore yapilabilir.
const _tarlaYerleri = <_Hucre>[
  (x: -1, y: -1),
  (x: -1, y: 0),
  (x: 0, y: -1),
  (x: -1, y: 1),
  (x: 1, y: -1),
  (x: -2, y: -1),
  (x: -1, y: -2),
  (x: -2, y: 0),
  (x: 0, y: -2),
  (x: -2, y: 1),
  (x: 1, y: -2),
  (x: -2, y: -2),
];

/// Iki yer arasi ve bir yerin yarisi, zemin birimiyle. Aradaki bosluk yol.
const _adim = 4.6;
const _yari = 1.95;

/// Ciftligin parmakla gezilen cizimi.
class CiftlikHaritasi extends ConsumerWidget {
  /// Haritanin altindan, listenin kapattigi yukseklik.
  final double altKapali;
  const CiftlikHaritasi({super.key, required this.altKapali});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tarlalar = ref.watch(fieldsProvider);
    final yer = _tarlaYerleri.length;
    final sigan = tarlalar.length <= yer ? tarlalar.length : yer - 1;

    return LayoutBuilder(
      builder: (context, olcu) {
        final ekran = olcu.biggest;
        final acik = ekran.height - altKapali;
        // Ilk acilista avlu ve cevresindeki uc tarla birlikte gorunsun.
        final a = min(ekran.width / 12.2, acik / 10.4).clamp(25.0, 40.0);

        final dolu = [
          _avlu,
          _mera,
          _park,
          _ambar,
          ..._tarlaYerleri.take(tarlalar.length.clamp(1, yer)),
        ];
        Offset yerel(_Hucre h) =>
            Offset((h.x - h.y) * _adim * a, (h.x + h.y) * _adim * a / 2);
        const pay = _yari * 2 + .6;
        final yanlar = dolu.map((h) => yerel(h).dx.abs()).reduce(max) + pay * a;
        final ust = -dolu.map((h) => yerel(h).dy).reduce(min) + pay * a / 2;
        final alt = yerel(_ambar).dy + pay * a / 2 + altKapali;

        // Ustteki tarlanin etiketi avludan 4.85, alttaki etiketler 3.6
        // birim uzakta; ikisi de gorunsun diye aradaki fark kadar asagida.
        final ilkY = (acik + 1.25 * a) / 2 + 2;
        final boyut = Size(
          max(ekran.width, yanlar * 2),
          max(ust, ilkY) + max(alt, ekran.height - ilkY),
        );
        final avlu = Offset(boyut.width / 2, max(ust, ilkY));

        return _Gezinti(
          // Ekran ya da tarla sayisi degisince avlu yine ortaya gelsin;
          // baska her durumda kullanicinin baktigi yer korunuyor.
          key: ValueKey((ekran, avlu)),
          ekran: ekran,
          boyut: boyut,
          ilkKayma: Offset(ekran.width / 2 - avlu.dx, ilkY - avlu.dy),
          child: _Sahne(
            a: a,
            avlu: avlu,
            tarlalar: tarlalar.take(sigan).toList(),
            fazlaTarla: tarlalar.length - sigan,
            etiketEni: min(168, ekran.width * .42),
          ),
        );
      },
    );
  }
}

/// Surukleme ve yakinlastirma. Ilk bakilan yer kurulurken veriliyor.
class _Gezinti extends StatefulWidget {
  final Size ekran;
  final Size boyut;
  final Offset ilkKayma;
  final Widget child;

  const _Gezinti({
    super.key,
    required this.ekran,
    required this.boyut,
    required this.ilkKayma,
    required this.child,
  });

  @override
  State<_Gezinti> createState() => _GezintiState();
}

class _GezintiState extends State<_Gezinti> {
  late final _gorunum = TransformationController(
    Matrix4.translationValues(widget.ilkKayma.dx, widget.ilkKayma.dy, 0),
  );

  @override
  void dispose() {
    _gorunum.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InteractiveViewer(
    transformationController: _gorunum,
    constrained: false,
    // En uzakta bile haritanin disi gorunmesin.
    minScale: max(
      .45,
      max(
        widget.ekran.width / widget.boyut.width,
        widget.ekran.height / widget.boyut.height,
      ),
    ),
    maxScale: 1.8,
    child: SizedBox.fromSize(size: widget.boyut, child: widget.child),
  );
}

class _Sahne extends ConsumerWidget {
  final double a;
  final Offset avlu;
  final List<FieldData> tarlalar;
  final int fazlaTarla;
  final double etiketEni;

  const _Sahne({
    required this.a,
    required this.avlu,
    required this.tarlalar,
    required this.fazlaTarla,
    required this.etiketEni,
  });

  Offset _orta(_Hucre h) =>
      avlu + Offset((h.x - h.y) * _adim * a, (h.x + h.y) * _adim * a / 2);

  /// Avlunun hemen yanindaki yerlerde etiket avluya dogru kayar; dar
  /// ekranda kenardan tasmasin.
  Offset _etiketYeri(_Hucre h, [double dy = 0]) {
    final fark = h.x - h.y;
    final yan = fark.abs() == 1 ? fark : 0;
    return _orta(h) + Offset(-yan * a * 1.1, dy);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yapilar = ref.watch(buildingsProvider);
    final hayvanlar = ref
        .watch(animalsNotifierProvider)
        .where((h) => h.status == AnimalStatus.active)
        .toList();
    final araclar = ref.watch(vehiclesNotifierProvider);
    final stoklar = ref.watch(stockNotifierProvider);
    final azalan = ref.watch(lowStockCountProvider('demo'));
    final isler = ref.watch(ciftlikIsleriProvider).where((i) => i.bugun);
    final canliIsleri = isler
        .where((i) => i.tur == IsTuru.asi || i.tur == IsTuru.dogum)
        .toList();
    final aracIsleri = isler
        .where((i) => i.tur == IsTuru.bakim || i.tur == IsTuru.ariza)
        .toList();

    void git(Bolum b) => context.go(b.yol);
    void tarlayiAc(FieldData t) =>
        context.go('${AppRoutes.fields}/detail/${t.id}');

    // Cizim olcusu: taslak 34 piksellik birimle yapildi.
    final o = a / 34;
    HaritaFiguru figur(
      _Hucre h,
      String gorsel,
      double dx,
      double dy,
      double boy, {
      bool ters = false,
      VoidCallback? onTap,
    }) => HaritaFiguru(
      gorsel,
      _orta(h) + Offset(dx * o, dy * o),
      boy * o,
      ters: ters,
      onTap: onTap,
    );

    final figurler = <HaritaFiguru>[
      ..._yapiFigurleri(context, yapilar, figur),
      ..._hayvanFigurleri(hayvanlar, figur, () => git(Bolum.hayvan)),
      ..._aracFigurleri(
        araclar
            .map((v) {
              return FarmIcons.vehicle(v.type, model: v.model);
            })
            .nonNulls
            .toList(),
        figur,
        () => git(Bolum.arac),
      ),
      figur(
        _ambar,
        'assets/icons/cuval.webp',
        -34,
        8,
        64,
        onTap: () => git(Bolum.stok),
      ),
      figur(
        _ambar,
        'assets/icons/yem.webp',
        26,
        16,
        72,
        onTap: () => git(Bolum.stok),
      ),
    ];

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            excludeFromSemantics: true,
            onTapUp: (d) {
              final hucre = _hucreBul(d.localPosition);
              if (hucre == null) return;
              final sira = _tarlaYerleri.indexOf(hucre);
              if (sira >= 0 && sira < tarlalar.length) {
                tarlayiAc(tarlalar[sira]);
              } else if (hucre == _mera) {
                git(Bolum.hayvan);
              } else if (hucre == _park) {
                git(Bolum.arac);
              } else if (hucre == _ambar) {
                git(Bolum.stok);
              }
            },
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _ZeminBoyaci(
                  a: a,
                  avlu: avlu,
                  urunler: [for (final t in tarlalar) tarlaUrunu(t) ?? ''],
                ),
              ),
            ),
          ),
        ),
        ...figurleriDiz(figurler),

        for (final (i, t) in tarlalar.indexed)
          ortala(
            _etiketYeri(_tarlaYerleri[i], -a * .25),
            HaritaEtiketi(
              t.name,
              altYazi: [
                tarlaUrunu(t) ?? 'Boş',
                if (alanYazisi(t.areaM2).isNotEmpty) alanYazisi(t.areaM2),
              ].join(', '),
              gorsel: tarlaGorseli(t),
              enFazla: etiketEni,
              onTap: () => tarlayiAc(t),
            ),
          ),
        if (tarlalar.isEmpty)
          ortala(
            _orta(_tarlaYerleri.first),
            HaritaEtiketi(
              'Tarla ekle',
              ikon: Icons.add_rounded,
              onTap: () => bolumeEkle(context, ref, Bolum.tarla),
            ),
          ),
        if (fazlaTarla > 0)
          ortala(
            _orta(_tarlaYerleri.last),
            HaritaEtiketi(
              '$fazlaTarla tarla daha',
              onTap: () => git(Bolum.tarla),
            ),
          ),

        ortala(
          _orta(_avlu) + Offset(0, a * (yapilar.isEmpty ? 0 : 1.05)),
          yapilar.isEmpty
              ? HaritaEtiketi(
                  'Yapı ekle',
                  ikon: Icons.add_rounded,
                  onTap: () => bolumeEkle(context, ref, Bolum.yapi),
                )
              : HaritaEtiketi(
                  yapilar.length == 1
                      ? yapilar.first.name
                      : '${yapilar.length} yapı',
                  enFazla: etiketEni,
                  onTap: () => git(Bolum.yapi),
                ),
        ),

        ortala(
          _etiketYeri(_mera, a * (hayvanlar.isEmpty ? 0 : 1.3)),
          hayvanlar.isEmpty
              ? HaritaEtiketi(
                  'Hayvan ekle',
                  ikon: Icons.add_rounded,
                  onTap: () => bolumeEkle(context, ref, Bolum.hayvan),
                )
              : HaritaEtiketi(
                  '${hayvanlar.length} hayvan',
                  onTap: () => git(Bolum.hayvan),
                ),
        ),
        ortala(
          _etiketYeri(_park, a * (araclar.isEmpty ? 0 : 1.3)),
          araclar.isEmpty
              ? HaritaEtiketi(
                  'Araç ekle',
                  ikon: Icons.add_rounded,
                  onTap: () => bolumeEkle(context, ref, Bolum.arac),
                )
              : HaritaEtiketi(
                  '${araclar.length} araç',
                  onTap: () => git(Bolum.arac),
                ),
        ),
        ortala(
          _orta(_ambar) + Offset(0, a * 1.2),
          HaritaEtiketi(
            azalan > 0
                ? 'Stok, $azalan azaldı'
                : (stoklar.isEmpty ? 'Stok gir' : 'Stok, ${stoklar.length}'),
            onTap: () => git(Bolum.stok),
          ),
        ),

        if (canliIsleri.isNotEmpty)
          ortala(
            _etiketYeri(_mera, -a * 2.05) - Offset(a * .5, 0),
            _IsIgnesi(
              canliIsleri,
              canliIsleri.every((i) => i.tur == IsTuru.asi)
                  ? 'Bugün ${canliIsleri.length} aşı'
                  : 'Bugün ${canliIsleri.length} iş',
            ),
          ),
        if (aracIsleri.isNotEmpty)
          ortala(
            _etiketYeri(_park, -a * 2.15) + Offset(a * .5, 0),
            _IsIgnesi(
              aracIsleri,
              aracIsleri.every((i) => i.tur == IsTuru.ariza)
                  ? '${aracIsleri.length} arızalı'
                  : 'Bugün ${aracIsleri.length} bakım',
            ),
          ),
      ],
    );
  }

  _Hucre? _hucreBul(Offset p) {
    final dx = (p.dx - avlu.dx) / a;
    final dy = (p.dy - avlu.dy) * 2 / a;
    final x = (dx + dy) / 2, y = (dy - dx) / 2;
    final h = (x: (x / _adim).round(), y: (y / _adim).round());
    // Yolun uzerine dokunulduysa hicbir yer secilmesin.
    final yerinde =
        (x - h.x * _adim).abs() <= _yari && (y - h.y * _adim).abs() <= _yari;
    return yerinde ? h : null;
  }
}

typedef _Figur =
    HaritaFiguru Function(
      _Hucre,
      String,
      double,
      double,
      double, {
      bool ters,
      VoidCallback? onTap,
    });

List<HaritaFiguru> _yapiFigurleri(
  BuildContext context,
  List<BuildingData> yapilar,
  _Figur figur,
) {
  const yerler = [(0.0, 8.0, 112.0), (-78.0, 28.0, 80.0), (80.0, 30.0, 84.0)];
  return [
    for (final (i, y) in yapilar.take(yerler.length).indexed)
      figur(
        _avlu,
        FarmIcons.building(y.type) ?? 'assets/icons/depo.webp',
        yerler[i].$1,
        yerler[i].$2,
        yerler[i].$3,
        onTap: () => context.go('${AppRoutes.buildings}/detail/${y.id}'),
      ),
  ];
}

/// Merada en fazla bes hayvan: turler sirayla, kalabalik olan basta.
List<HaritaFiguru> _hayvanFigurleri(
  List<Animal> hayvanlar,
  _Figur figur,
  VoidCallback onTap,
) {
  final turler = <String, List<Animal>>{};
  for (final h in hayvanlar) {
    (turler[h.type] ??= []).add(h);
  }
  final sirali = turler.values.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  final secilen = <Animal>[];
  for (var tur = 0; secilen.length < min(5, hayvanlar.length); tur++) {
    for (final grup in sirali) {
      if (tur < grup.length && secilen.length < 5) secilen.add(grup[tur]);
    }
  }
  const yerler = [
    (18.0, -6.0),
    (62.0, 8.0),
    (-28.0, 8.0),
    (12.0, 28.0),
    (62.0, 36.0),
  ];
  return [
    for (final (i, h) in secilen.indexed)
      figur(
        _mera,
        FarmIcons.animal(h.type, cinsiyet: h.gender, dogum: h.birthDate) ??
            'assets/icons/diger_hayvan.webp',
        yerler[i].$1,
        yerler[i].$2,
        // Cizimlerin hepsi kareyi dolduruyor; kucukbas inek boyunda olmasin.
        figurBoyu(h.type, hayvan: h) * .62,
        ters: i.isOdd,
        onTap: onTap,
      ),
  ];
}

List<HaritaFiguru> _aracFigurleri(
  List<String> gorseller,
  _Figur figur,
  VoidCallback onTap,
) {
  const yerler = [(-12.0, 20.0, 84.0), (-66.0, 18.0, 56.0), (30.0, 28.0, 52.0)];
  return [
    for (final (i, g) in gorseller.take(yerler.length).indexed)
      figur(_park, g, yerler[i].$1, yerler[i].$2, yerler[i].$3, onTap: onTap),
  ];
}

/// Hayvanin sahnedeki boyu: sigir 104, koyun 66, tavuk 48.
double figurBoyu(String tur, {Animal? hayvan}) {
  final ad = (FarmIcons.animal(tur) ?? '').split('/').last;
  final yetiskin = switch (ad) {
    'inek.webp' ||
    'boga.webp' ||
    'manda.webp' ||
    'at.webp' ||
    'deve.webp' => 104.0,
    'tavuk.webp' ||
    'horoz.webp' ||
    'ordek.webp' ||
    'kaz.webp' ||
    'hindi.webp' ||
    'kedi.webp' => 52.0,
    _ => 70.0,
  };
  final dogum = hayvan?.birthDate;
  final yavru = dogum != null && DateTime.now().difference(dogum).inDays < 300;
  return yavru ? yetiskin * .72 : yetiskin;
}

/// Bugun isi olan yerin uzerindeki turuncu igne.
class _IsIgnesi extends StatelessWidget {
  final List<CiftlikIsi> isler;
  final String yazi;
  const _IsIgnesi(this.isler, this.yazi);

  @override
  Widget build(BuildContext context) => HaritaEtiketi(
    yazi,
    zemin: HaritaRenk.acil,
    renk: Colors.white,
    uclu: true,
    onTap: () => isler.length == 1
        ? isinSahibiniAc(context, isler.first)
        : context.push(AppRoutes.notifications),
  );
}

class _ZeminBoyaci extends CustomPainter {
  final double a;
  final Offset avlu;

  /// Tarlalardaki urunler, yerlesme sirasiyla. Bos tarla bos metin.
  final List<String> urunler;

  const _ZeminBoyaci({
    required this.a,
    required this.avlu,
    required this.urunler,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = HaritaRenk.cayir);
    final c = IzoCizici(canvas, a: a, merkez: avlu);
    c.otlar(
      (size.width * size.height / 3600).round(),
      Offset.zero & size,
      const Color(0xFF79B043),
    );

    // Yollar tarlalarin arasindaki izgaradan geciyor.
    const yol = Color(0xFFE4CF9F);
    const uzak = 40.0;
    for (var i = -3; i <= 2; i++) {
      final k = (i + .5) * _adim;
      if (i == -3 || i == 2) continue;
      c.alan(-uzak, k - .27, uzak, k + .27, yol);
      c.alan(k - .27, -uzak, k + .27, uzak, yol);
    }

    void yer(_Hucre h, void Function(double, double, double, double) ciz) {
      final x = h.x * _adim, y = h.y * _adim;
      ciz(x - _yari, y - _yari, x + _yari, y + _yari);
    }

    yer(_avlu, (x0, y0, x1, y1) {
      c.alan(x0, y0, x1, y1, const Color(0xFFCBDC8E), kenar: 3);
    });
    yer(_park, (x0, y0, x1, y1) {
      c.alan(x0, y0, x1, y1, const Color(0xFFD9CBA3), kenar: 3);
    });
    yer(_ambar, (x0, y0, x1, y1) {
      c.alan(x0, y0, x1, y1, const Color(0xFFCBDC8E), kenar: 3);
    });

    // Arkadaki tarla once: one dogru olanin kenari ustte kalmali.
    final sirali = [for (final (i, u) in urunler.indexed) (i, u)]
      ..sort((p, q) {
        final a = _tarlaYerleri[p.$1], b = _tarlaYerleri[q.$1];
        return (a.x + a.y).compareTo(b.x + b.y);
      });
    for (final (i, urun) in sirali) {
      yer(_tarlaYerleri[i], (x0, y0, x1, y1) {
        urun.isEmpty
            ? c.bosTarla(x0, y0, x1, y1)
            : c.ekiliTarla(x0, y0, x1, y1, EkinDeseni.bul(urun));
      });
    }

    yer(_mera, (x0, y0, x1, y1) {
      c.alan(x0, y0, x1, y1, HaritaRenk.cayirAcik, kenar: 3);
      c.otlar(
        22,
        Rect.fromCenter(
          center: c.nokta((x0 + x1) / 2, (y0 + y1) / 2),
          width: a * 4.4,
          height: a * 2.2,
        ),
        const Color(0xFF86BD4A),
      );
      c.cit(x0, y0, x0, y1, 7);
      c.cit(x0, y0, x1, y0, 7);
    });

    // Bos kalan tarla yerlerinde agac.
    for (final (i, h) in _tarlaYerleri.indexed) {
      if (i < urunler.length || (urunler.isEmpty && i == 0)) continue;
      c.agac(h.x * _adim - .9, h.y * _adim + .2, a * .4);
      if (i.isEven) c.agac(h.x * _adim + .8, h.y * _adim - .7, a * .34);
    }
  }

  @override
  bool shouldRepaint(_ZeminBoyaci eski) =>
      eski.a != a || eski.avlu != avlu || !listEquals(eski.urunler, urunler);
}
