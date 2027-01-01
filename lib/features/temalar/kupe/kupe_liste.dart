import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/tema_verisi.dart';
import '../../animals/presentation/providers/animals_provider.dart';
import '../ortak/arama_kutusu.dart';
import '../ortak/bolumler.dart';
import '../ortak/oge_gorseli.dart';
import 'kupe_parcalari.dart';

/// Kupe temasinda bes bolumun listesi: her kayit bir kulak kupesi.
class KupeListe extends ConsumerStatefulWidget {
  final Bolum bolum;
  const KupeListe(this.bolum, {super.key});

  @override
  ConsumerState<KupeListe> createState() => _KupeListeState();
}

class _KupeListeState extends ConsumerState<KupeListe> {
  String _arama = '';
  String? _grup;

  @override
  Widget build(BuildContext context) {
    final bolum = widget.bolum;
    final hepsi = ref.watch(bolumOgeleriProvider(bolum));
    final gruplar = grupla(hepsi);
    // Secili gruptaki son kayit silinirse liste bos kalmasin.
    final grup = gruplar.containsKey(_grup) ? _grup : null;
    final gorunen = hepsi
        .where((o) => (grup == null || o.grup == grup) && o.eslesir(_arama))
        .toList();
    final suzgec = bolumSuzgeci(context, ref, bolum);
    final suzgecAcik =
        bolum == Bolum.hayvan &&
        ref.watch(animalsFilterProvider).hasActiveFilters;
    final genis = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          KupeBasligi(
            baslik: bolum.baslik,
            geri: () => context.go(AppRoutes.dashboard),
            dugmeler: [
              if (suzgec != null)
                IconButton(
                  tooltip: 'Filtrele',
                  onPressed: suzgec,
                  icon: Badge(
                    isLabelVisible: suzgecAcik,
                    backgroundColor: KupeRenk.sari,
                    child: const Icon(
                      Icons.tune_rounded,
                      color: Colors.white,
                      size: 28,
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
                  child: gruplar.length < 2
                      ? const SizedBox(
                          height: 62,
                          width: double.infinity,
                          child: CustomPaint(painter: PostBoyaci()),
                        )
                      : _GrupSecimi(
                          ogeler: hepsi,
                          gruplar: gruplar,
                          secili: grup,
                          onSec: (g) =>
                              setState(() => _grup = g == grup ? null : g),
                        ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  sliver: SliverToBoxAdapter(
                    child: AramaKutusu(
                      ipucu: bolum.aramaYazisi,
                      onDegisti: (s) => setState(() => _arama = s.trim()),
                      yazi: kupeYazi(18, kalin: false),
                      ipucuRengi: KupeRenk.ikincil,
                      kenar: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: KupeRenk.siyah,
                          width: 2.5,
                        ),
                      ),
                      dolgu: Colors.white,
                    ),
                  ),
                ),
                if (gorunen.isEmpty)
                  SliverToBoxAdapter(
                    child: _Bos(bolum: bolum, hicYok: hepsi.isEmpty),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: (genis / 210).round().clamp(2, 6),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 236,
                      ),
                      itemCount: gorunen.length,
                      itemBuilder: (_, i) =>
                          _OgeKupesi(bolum: bolum, oge: gorunen[i]),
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

class _GrupSecimi extends StatelessWidget {
  final List<ListeOgesi> ogeler;
  final Map<String, int> gruplar;
  final String? secili;
  final ValueChanged<String> onSec;

  const _GrupSecimi({
    required this.ogeler,
    required this.gruplar,
    required this.secili,
    required this.onSec,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 128,
      child: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 108,
            child: CustomPaint(painter: PostBoyaci()),
          ),
          LayoutBuilder(
            builder: (context, olcu) {
              // Uc gruba kadar esit paylasilir, fazlasi yana kayar.
              final adet = gruplar.length.clamp(2, 3);
              final en = gruplar.length <= 3
                  ? (olcu.maxWidth - 32 - 10 * (adet - 1)) / adet
                  : 112.0;
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                itemCount: gruplar.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final ad = gruplar.keys.elementAt(i);
                  final ornek = ogeler.firstWhere((o) => o.grup == ad);
                  final acik = ad == secili;
                  return Semantics(
                    button: true,
                    selected: acik,
                    child: Material(
                      color: acik ? KupeRenk.sari : Colors.white,
                      elevation: 4,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onSec(ad),
                        child: SizedBox(
                          width: en,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                            child: Column(
                              children: [
                                Expanded(
                                  child: ornek.gorsel == null
                                      ? Icon(ornek.yedekIkon, size: 44)
                                      : Image.asset(
                                          ornek.gorsel!,
                                          cacheWidth: 220,
                                          excludeFromSemantics: true,
                                        ),
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '$ad ${gruplar[ad]}',
                                    style: kupeYazi(18),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _OgeKupesi extends StatelessWidget {
  final Bolum bolum;
  final ListeOgesi oge;
  const _OgeKupesi({required this.bolum, required this.oge});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KupeRenk.sari,
      shape: KupeKenari.kucuk,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('${bolum.yol}/detail/${oge.id}'),
        child: Stack(
          children: [
            Positioned(right: 8, bottom: 8, child: OgeGorseli(oge, boyut: 82)),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 42, 0, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(oge.buyuk, style: kupeDar(46)),
                          ),
                        ),
                      ),
                      OgeMenusu(bolum: bolum, oge: oge, renk: KupeRenk.siyah),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Text(
                      oge.ad,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kupeYazi(20),
                    ),
                  ),
                  if (oge.rozet != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3, right: 14),
                      child: KupeEtiketi(
                        oge.rozet!,
                        zemin: oge.acil ? KupeRenk.acil : KupeRenk.siyah,
                        renk: Colors.white,
                      ),
                    ),
                  const Spacer(),
                  for (final a in oge.ayrintilar)
                    Padding(
                      padding: const EdgeInsets.only(right: 88),
                      child: Text(
                        a,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: kupeYazi(16, kalin: false),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bos extends StatelessWidget {
  final Bolum bolum;
  final bool hicYok;
  const _Bos({required this.bolum, required this.hicYok});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(32, 28, 32, 24),
    child: Column(
      children: [
        Image.asset(
          bolum.gorsel,
          height: 130,
          cacheWidth: 320,
          excludeFromSemantics: true,
        ),
        const SizedBox(height: 12),
        Text(
          hicYok ? bolum.bosYazisi : 'Aramanıza uyan kayıt yok',
          textAlign: TextAlign.center,
          style: kupeYazi(21),
        ),
        const SizedBox(height: 4),
        Text(
          hicYok
              ? 'Aşağıdaki "${bolum.ekleYazisi}" düğmesiyle başlayın'
              : 'Aramayı silin veya filtreyi değiştirin',
          textAlign: TextAlign.center,
          style: kupeYazi(17, kalin: false, renk: KupeRenk.ikincil),
        ),
      ],
    ),
  );
}
