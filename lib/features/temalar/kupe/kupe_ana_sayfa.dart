import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/settings_provider.dart';
import '../../../core/di/yakit_gecmis_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/yakit_fiyat_servisi.dart';
import '../../../core/theme/tema_verisi.dart';
import '../../animals/presentation/providers/animals_provider.dart';
import '../../buildings/presentation/providers/buildings_provider.dart';
import '../../dashboard/presentation/pages/dashboard_page.dart'
    show havaAciklamasi, havaDetayiniAc, havaSehriSec, profilMenusuDugmesi;
import '../../farms/presentation/providers/farm_provider.dart';
import '../../fields/presentation/providers/fields_provider.dart';
import '../../stock/presentation/providers/stock_provider.dart';
import '../../transfers/presentation/providers/sale_transfer_provider.dart';
import '../../vehicles/presentation/providers/vehicles_provider.dart';
import '../ortak/ana_sayfa_hazirligi.dart';
import '../ortak/bolumler.dart';
import '../ortak/hizli_kayit.dart';
import '../ortak/isler.dart';
import 'kupe_parcalari.dart';

class KupeAnaSayfa extends ConsumerStatefulWidget {
  const KupeAnaSayfa({super.key});

  @override
  ConsumerState<KupeAnaSayfa> createState() => _KupeAnaSayfaState();
}

class _KupeAnaSayfaState extends ConsumerState<KupeAnaSayfa>
    with AnaSayfaHazirligi {
  @override
  Widget build(BuildContext context) {
    final ayarlar = ref.watch(settingsProvider);
    final transferler = ref.watch(pendingIncomingCountProvider);
    final ciftlikAdi =
        ref.watch(activeFarmProvider).asData?.value?.name ?? ayarlar.farmName;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          KupeBasligi(
            baslik: ciftlikAdi,
            dugmeler: [
              IconButton(
                tooltip: 'Duyurular',
                onPressed: () => context.push(AppRoutes.announcements),
                icon: SayiRozeti(
                  sayi: ref.watch(zilSayisiProvider),
                  renk: KupeRenk.acil,
                  child: const Icon(
                    Icons.campaign_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              profilMenusuDugmesi(ayarlar),
              const SizedBox(width: 4),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 20),
              children: [
                const _GununKupeleri(),
                const _HavaSatiri(),
                for (final b in ref.watch(digerBildirimlerProvider).take(2))
                  _HaberSatiri(
                    ikon: Icons.notifications_rounded,
                    yazi: b.title,
                    onTap: () => context.push(AppRoutes.notifications),
                  ),
                if (transferler > 0)
                  _HaberSatiri(
                    ikon: Icons.swap_horiz_rounded,
                    yazi: '$transferler transfer talebi bekliyor',
                    onTap: () => context.push(AppRoutes.saleTransfers),
                  ),
                const _Kutular(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Postun uzerinde, yana kaydirilan is kupeleri.
class _GununKupeleri extends ConsumerStatefulWidget {
  const _GununKupeleri();

  @override
  ConsumerState<_GununKupeleri> createState() => _GununKupeleriState();
}

class _GununKupeleriState extends ConsumerState<_GununKupeleri> {
  // Yandaki kupenin kenari gorunsun: kaydirilabildigi baska turlu
  // anlasilmiyor.
  final _sayfa = PageController(viewportFraction: .93);

  @override
  void dispose() {
    _sayfa.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isler = ref.watch(ciftlikIsleriProvider);
    return SizedBox(
      height: 312,
      child: CustomPaint(
        painter: const PostBoyaci(),
        child: isler.length < 2
            ? Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: isler.isEmpty
                    ? const _IsYokKupesi()
                    : _IsKupesi(isi: isler.first),
              )
            : PageView.builder(
                controller: _sayfa,
                itemCount: isler.length,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.fromLTRB(7, 4, 7, 20),
                  child: _IsKupesi(
                    isi: isler[i],
                    sira: '${i + 1}/${isler.length}',
                  ),
                ),
              ),
      ),
    );
  }
}

class _IsKupesi extends ConsumerWidget {
  final CiftlikIsi isi;
  final String? sira;
  const _IsKupesi({required this.isi, this.sira});

  @override
  Widget build(BuildContext context, WidgetRef ref) => _BuyukKupe(
    baslik: isi.baslik,
    aciklama: isi.aciklama,
    gorsel: isi.gorsel,
    dugme: isi.dugme,
    sira: sira,
    dugmeIkonu: isi.tur == IsTuru.belge || isi.tur == IsTuru.ariza
        ? Icons.arrow_forward_rounded
        : Icons.check_circle_outline_rounded,
    onDokun: () => isinSahibiniAc(context, isi),
    onDugme: () => isiBitir(context, ref, isi),
  );
}

class _IsYokKupesi extends ConsumerWidget {
  const _IsYokKupesi();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _BuyukKupe(
    baslik: 'İş yok',
    aciklama: 'Aşı, doğum ve bakımlar burada görünür',
    gorsel: 'assets/icons/inek.webp',
    dugme: 'Kayıt gir',
    dugmeIkonu: Icons.add_rounded,
    onDugme: () => hizliKayitAc(context, ref),
  );
}

class _BuyukKupe extends StatelessWidget {
  final String baslik;
  final String aciklama;
  final String? gorsel;
  final String dugme;
  final String? sira;
  final IconData dugmeIkonu;
  final VoidCallback? onDokun;
  final VoidCallback onDugme;

  const _BuyukKupe({
    required this.baslik,
    required this.aciklama,
    required this.gorsel,
    required this.dugme,
    required this.dugmeIkonu,
    required this.onDugme,
    this.onDokun,
    this.sira,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KupeRenk.sari,
      elevation: 7,
      shadowColor: Colors.black,
      shape: KupeKenari.buyuk,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onDokun,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 54, 22, 20),
          child: Column(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 11,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 62,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.bottomLeft,
                              child: Text(baslik, style: kupeDar(64)),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Flexible(
                            child: Text(
                              aciklama,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: kupeYazi(20),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      flex: 10,
                      child: Stack(
                        children: [
                          if (gorsel != null)
                            Positioned.fill(
                              child: Image.asset(
                                gorsel!,
                                fit: BoxFit.contain,
                                alignment: Alignment.bottomRight,
                                excludeFromSemantics: true,
                              ),
                            ),
                          if (sira != null)
                            Positioned(
                              right: 0,
                              top: 4,
                              child: Text(sira!, style: kupeYazi(15)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: FilledButton.icon(
                  onPressed: onDugme,
                  style: FilledButton.styleFrom(
                    backgroundColor: KupeRenk.siyah,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: kupeYazi(21),
                  ),
                  icon: Icon(dugmeIkonu, size: 28, color: KupeRenk.sari),
                  label: Text(dugme),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HavaSatiri extends ConsumerWidget {
  const _HavaSatiri();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hava = HavaOzeti.oku(ref);
    return InkWell(
      onTap: () => hava == null
          ? havaSehriSec(context, ref)
          : havaDetayiniAc(context, hava.veri),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: Row(
          children: [
            Icon(
              hava == null
                  ? Icons.place_rounded
                  : (hava.don ? Icons.ac_unit_rounded : Icons.wb_sunny_rounded),
              color: (hava?.don ?? true) ? KupeRenk.soguk : KupeRenk.sariKoyu,
              size: 30,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hava == null
                    ? HavaOzeti.yokYazisi(ref)
                    : (hava.don
                          ? 'Bugün don var'
                          : havaAciklamasi(hava.veri.weatherCode)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kupeYazi(18),
              ),
            ),
            if (hava != null)
              Text(hava.derece, style: kupeDar(26))
            else
              const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}

class _HaberSatiri extends StatelessWidget {
  final IconData ikon;
  final String yazi;
  final VoidCallback onTap;
  const _HaberSatiri({
    required this.ikon,
    required this.yazi,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: Material(
      color: KupeRenk.siyah,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(ikon, color: KupeRenk.sari),
              const SizedBox(width: 10),
              Expanded(
                child: Text(yazi, style: kupeYazi(17, renk: Colors.white)),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Kutular extends ConsumerWidget {
  const _Kutular();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isler = ref.watch(ciftlikIsleriProvider);
    final ariza = isler.where((i) => i.tur == IsTuru.ariza).length;
    final bakim = isler.where((i) => i.tur == IsTuru.bakim).length;
    final azalan = ref.watch(lowStockCountProvider('demo'));
    final motorin = ref
        .watch(yakitOzetiProvider)
        .asData
        ?.value
        ?.bugun[YakitTuru.motorin];

    void git(Bolum b) => context.go(b.yol);

    final kutular = [
      _Kutu(
        sayi: '${ref.watch(animalCountProvider('demo'))}',
        ad: 'Hayvanlar',
        gorsel: Bolum.hayvan.gorsel,
        onTap: () => git(Bolum.hayvan),
      ),
      _Kutu(
        sayi: '${ref.watch(fieldsProvider).length}',
        ad: 'Tarlalar',
        gorsel: Bolum.tarla.gorsel,
        onTap: () => git(Bolum.tarla),
      ),
      _Kutu(
        sayi: '${ref.watch(vehiclesNotifierProvider).length}',
        ad: 'Araçlar',
        gorsel: Bolum.arac.gorsel,
        etiket: ariza > 0
            ? '$ariza arızalı'
            : (bakim > 0 ? '$bakim bakım' : null),
        onTap: () => git(Bolum.arac),
      ),
      _Kutu(
        sayi: '${ref.watch(stockNotifierProvider).length}',
        ad: 'Stok',
        gorsel: Bolum.stok.gorsel,
        etiket: azalan > 0 ? '$azalan azaldı' : null,
        onTap: () => git(Bolum.stok),
      ),
      _Kutu(
        sayi: '${ref.watch(buildingsProvider).length}',
        ad: 'Yapılar',
        gorsel: Bolum.yapi.gorsel,
        onTap: () => git(Bolum.yapi),
      ),
      _Kutu(
        sayi: motorin?.toStringAsFixed(2).replaceAll('.', ','),
        // Lira isareti yazi tipinde yok; "TL" her telefonda ayni gorunuyor.
        birim: motorin == null ? null : 'TL',
        ad: motorin == null ? 'Yakıt fiyatları' : 'Mazot',
        gorsel: 'assets/icons/yakit.webp',
        gorselOrani: .34,
        onTap: () => context.push(AppRoutes.fuelPrices),
      ),
      _Kutu(
        ad: 'Pazar',
        ikon: Icons.storefront_rounded,
        onTap: () => context.push(AppRoutes.market),
      ),
      _Kutu(
        ad: 'Belgeler',
        ikon: Icons.description_rounded,
        onTap: () => context.go(AppRoutes.documents),
      ),
      _Kutu(
        ad: 'Raporlar',
        ikon: Icons.bar_chart_rounded,
        onTap: () => context.go(AppRoutes.reports),
      ),
      _Kutu(
        ad: 'Ayarlar',
        ikon: Icons.settings_rounded,
        onTap: () => context.push(AppRoutes.settings),
      ),
    ];

    return LayoutBuilder(
      builder: (context, olcu) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: olcu.maxWidth >= 600 ? 3 : 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: 112,
        ),
        itemCount: kutular.length,
        itemBuilder: (_, i) => kutular[i],
      ),
    );
  }
}

class _Kutu extends StatelessWidget {
  final String? sayi;
  final String? birim;
  final String ad;
  final String? gorsel;
  final IconData? ikon;

  /// Cizimin kutu enine orani.
  final double gorselOrani;
  final String? etiket;
  final VoidCallback onTap;

  const _Kutu({
    required this.ad,
    required this.onTap,
    this.sayi,
    this.birim,
    this.gorsel,
    this.ikon,
    this.gorselOrani = .42,
    this.etiket,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KupeRenk.kutu,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned.fill(
              right: 4,
              bottom: 2,
              child: gorsel != null
                  ? FractionallySizedBox(
                      widthFactor: gorselOrani,
                      heightFactor: .8,
                      alignment: Alignment.bottomRight,
                      child: Image.asset(
                        gorsel!,
                        cacheWidth: 320,
                        alignment: Alignment.bottomRight,
                        excludeFromSemantics: true,
                      ),
                    )
                  : Container(
                      alignment: Alignment.bottomRight,
                      padding: const EdgeInsets.all(10),
                      child: Icon(ikon, size: 54, color: KupeRenk.siyah),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (sayi != null)
                    Text.rich(
                      TextSpan(
                        text: sayi,
                        style: kupeDar(42),
                        children: [
                          if (birim != null)
                            TextSpan(text: ' $birim', style: kupeYazi(18)),
                        ],
                      ),
                      maxLines: 1,
                    ),
                  Text(
                    ad,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: kupeYazi(sayi == null ? 21 : 19),
                  ),
                  if (etiket != null) ...[const Spacer(), KupeEtiketi(etiket!)],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
