import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/settings_provider.dart';
import '../../../core/di/yakit_gecmis_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/yakit_fiyat_servisi.dart';
import '../../../core/theme/tema_verisi.dart';
import '../../buildings/presentation/providers/buildings_provider.dart';
import '../../dashboard/presentation/pages/dashboard_page.dart'
    show havaAciklamasi, havaDetayiniAc, havaSehriSec, profilMenusuDugmesi;
import '../../farms/presentation/providers/farm_provider.dart';
import '../../fields/presentation/providers/fields_provider.dart';
import '../../notifications/presentation/providers/notifications_provider.dart';
import '../../transfers/presentation/providers/sale_transfer_provider.dart';
import '../ortak/ana_sayfa_hazirligi.dart';
import '../ortak/bolumler.dart';
import '../ortak/hizli_kayit.dart';
import '../ortak/isler.dart';
import 'ciftlik_haritasi.dart';
import 'harita_parcalari.dart';

class HaritaAnaSayfa extends ConsumerStatefulWidget {
  const HaritaAnaSayfa({super.key});

  @override
  ConsumerState<HaritaAnaSayfa> createState() => _HaritaAnaSayfaState();
}

class _HaritaAnaSayfaState extends ConsumerState<HaritaAnaSayfa>
    with AnaSayfaHazirligi {
  @override
  Widget build(BuildContext context) {
    final ayarlar = ref.watch(settingsProvider);
    final ciftlikAdi =
        ref.watch(activeFarmProvider).asData?.value?.name ?? ayarlar.farmName;

    return Scaffold(
      backgroundColor: HaritaRenk.cayir,
      body: Column(
        children: [
          HaritaBasligi(
            baslik: ciftlikAdi,
            alt: const _HavaSatiri(),
            dugmeler: [
              IconButton(
                tooltip: 'Duyurular',
                onPressed: () => context.push(AppRoutes.announcements),
                icon: Badge(
                  isLabelVisible: ref.watch(zilSayisiProvider) > 0,
                  label: Text('${ref.watch(zilSayisiProvider)}'),
                  backgroundColor: HaritaRenk.acil,
                  textColor: Colors.white,
                  textStyle: haritaYazi(12.5),
                  largeSize: 19,
                  child: const Icon(
                    Icons.notifications_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Raporlar',
                onPressed: () => context.go(AppRoutes.reports),
                icon: const Icon(
                  Icons.bar_chart_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              profilMenusuDugmesi(ayarlar),
              const SizedBox(width: 4),
            ],
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, olcu) {
                final boy = olcu.maxHeight;
                final ilk = (292 / boy).clamp(.3, .52);
                final enAz = (86 / boy).clamp(.1, .28);
                return Stack(
                  children: [
                    Positioned.fill(
                      // Kosesi yuvarlak listenin arkasinda da harita olsun.
                      child: CiftlikHaritasi(altKapali: ilk * boy),
                    ),
                    DraggableScrollableSheet(
                      initialChildSize: ilk,
                      minChildSize: enAz,
                      maxChildSize: .94,
                      snap: true,
                      snapSizes: [ilk],
                      builder: (context, kaydirma) => _AltListe(kaydirma),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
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
        padding: const EdgeInsets.only(top: 2, bottom: 12),
        child: Row(
          children: [
            Icon(
              hava == null
                  ? Icons.place_rounded
                  : (hava.don ? Icons.ac_unit_rounded : Icons.wb_sunny_rounded),
              color: Colors.white,
              size: 23,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                hava == null
                    ? HavaOzeti.yokYazisi(ref)
                    : '${hava.derece}, ${hava.don ? 'bugün don var' : havaAciklamasi(hava.veri.weatherCode).toLowerCase()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: haritaYazi(
                  17,
                  kalinlik: FontWeight.w400,
                  renk: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AltListe extends ConsumerWidget {
  final ScrollController kaydirma;
  const _AltListe(this.kaydirma);

  /// Kisayollar ilk acilista gorunur kalsin diye listede iki is var;
  /// kalani bildirimlerde.
  static const _gosterilenIs = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isler = ref.watch(ciftlikIsleriProvider);
    final transferler = ref.watch(pendingIncomingCountProvider);
    final motorin = ref
        .watch(yakitOzetiProvider)
        .asData
        ?.value
        ?.bugun[YakitTuru.motorin];
    final kalan = isler.length - _gosterilenIs;

    return Material(
      color: Colors.white,
      elevation: 12,
      shadowColor: const Color(0xFF14320F),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: ListView(
        controller: kaydirma,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFBFD0BE),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            child: SizedBox(
              height: 46,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      islerBasligi(isler),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: haritaYazi(22, kalinlik: FontWeight.w700),
                    ),
                  ),
                  if (kalan > 0)
                    TextButton(
                      onPressed: () => context.push(AppRoutes.notifications),
                      child: Text('$kalan iş daha', style: haritaYazi(16)),
                    ),
                ],
              ),
            ),
          ),
          for (final b in ref.watch(digerBildirimlerProvider).take(2))
            _Satir(
              ikon: Icons.notifications_rounded,
              yazi: b.title,
              onTap: () => context.push(AppRoutes.notifications),
            ),
          if (transferler > 0)
            _Satir(
              ikon: Icons.swap_horiz_rounded,
              yazi: '$transferler transfer talebi bekliyor',
              onTap: () => context.push(AppRoutes.saleTransfers),
            ),
          if (isler.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Text(
                'Yaklaşan aşı, doğum ve bakımlar burada görünür.',
                style: haritaYazi(
                  16,
                  kalinlik: FontWeight.w400,
                  renk: HaritaRenk.ikincil,
                ),
              ),
            ),
          for (final isi in isler.take(_gosterilenIs)) _IsSatiri(isi),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                for (final k in temelKayitlar)
                  Expanded(
                    child: InkWell(
                      onTap: () => k.ac(context, ref),
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          children: [
                            KayitGorseli(
                              k,
                              boyut: 46,
                              renk: const Color(0xFF6D4BB0),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(k.yazi, style: haritaYazi(15)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _Satir(
            gorsel: Bolum.tarla.gorsel,
            yazi: 'Tarlalar',
            deger: '${ref.watch(fieldsProvider).length}',
            onTap: () => context.go(AppRoutes.fields),
          ),
          _Satir(
            gorsel: Bolum.yapi.gorsel,
            yazi: 'Yapılar',
            deger: '${ref.watch(buildingsProvider).length}',
            onTap: () => context.go(AppRoutes.buildings),
          ),
          _Satir(
            gorsel: 'assets/icons/yakit.webp',
            yazi: 'Yakıt fiyatları',
            deger: motorin == null
                ? null
                : 'Mazot ${motorin.toStringAsFixed(2).replaceAll('.', ',')} TL',
            onTap: () => context.push(AppRoutes.fuelPrices),
          ),
          _Satir(
            ikon: Icons.description_rounded,
            yazi: 'Belgeler',
            onTap: () => context.go(AppRoutes.documents),
          ),
          _Satir(
            ikon: Icons.notifications_rounded,
            yazi: 'Bildirimler',
            deger: '${ref.watch(notificationsProvider).length}',
            onTap: () => context.push(AppRoutes.notifications),
          ),
        ],
      ),
    );
  }
}

class _IsSatiri extends ConsumerWidget {
  final CiftlikIsi isi;
  const _IsSatiri(this.isi);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tamamlanir = isi.tur != IsTuru.belge && isi.tur != IsTuru.ariza;
    return InkWell(
      onTap: () => isinSahibiniAc(context, isi),
      child: Container(
        constraints: const BoxConstraints(minHeight: 66),
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: HaritaRenk.cizgi)),
        ),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 50,
              child: isi.gorsel == null
                  ? const Icon(
                      Icons.description_rounded,
                      size: 38,
                      color: HaritaRenk.yazi,
                    )
                  : Image.asset(
                      isi.gorsel!,
                      cacheWidth: 180,
                      excludeFromSemantics: true,
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isi.baslik,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: haritaYazi(18),
                    ),
                    Text(
                      isi.aciklama,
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
            IconButton(
              tooltip: isi.dugme,
              padding: EdgeInsets.zero,
              onPressed: () => isiBitir(context, ref, isi),
              icon: Icon(
                tamamlanir
                    ? Icons.check_circle_outline_rounded
                    : Icons.chevron_right_rounded,
                size: tamamlanir ? 38 : 30,
                color: const Color(0xFF3F7F4A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Satir extends StatelessWidget {
  final String yazi;
  final String? deger;
  final String? gorsel;
  final IconData? ikon;
  final VoidCallback onTap;

  const _Satir({
    required this.yazi,
    required this.onTap,
    this.deger,
    this.gorsel,
    this.ikon,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      height: 58,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: HaritaRenk.cizgi)),
      ),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 40,
            child: gorsel == null
                ? Icon(ikon, size: 30, color: HaritaRenk.yazi)
                : Image.asset(
                    gorsel!,
                    cacheWidth: 150,
                    excludeFromSemantics: true,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              yazi,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: haritaYazi(18),
            ),
          ),
          if (deger != null)
            Text(deger!, style: haritaYazi(16, renk: HaritaRenk.ikincil)),
          const Icon(Icons.chevron_right_rounded, color: HaritaRenk.ikincil),
        ],
      ),
    ),
  );
}
