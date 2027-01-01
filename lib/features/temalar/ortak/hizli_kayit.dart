import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import 'bolumler.dart';

/// Ana sayfadan acilan kayit secenegi.
class HizliKayit {
  final String yazi;
  final String? gorsel;
  final IconData ikon;
  final void Function(BuildContext, WidgetRef) ac;

  const HizliKayit(this.yazi, this.gorsel, this.ikon, this.ac);
}

/// Klasik ana sayfadaki dort hizli islem. Yakit, klasikte oldugu gibi
/// arac listesine gidiyor: hangi araca girilecegi orada seciliyor.
final List<HizliKayit> temelKayitlar = [
  HizliKayit(
    'Hayvan ekle',
    'assets/icons/buzagi.webp',
    Icons.pets_rounded,
    (c, _) => c.go('${AppRoutes.animals}/add'),
  ),
  HizliKayit(
    'Yakıt gir',
    'assets/icons/yakit.webp',
    Icons.local_gas_station_rounded,
    (c, _) => c.go(AppRoutes.vehicles),
  ),
  HizliKayit(
    'Stok gir',
    'assets/icons/cuval.webp',
    Icons.inventory_2_rounded,
    (c, _) => c.go(AppRoutes.stock),
  ),
  HizliKayit(
    'Belge ekle',
    null,
    Icons.description_rounded,
    (c, _) => c.go(AppRoutes.documents),
  ),
];

final List<HizliKayit> tumKayitlar = [
  ...temelKayitlar,
  for (final b in [Bolum.arac, Bolum.tarla, Bolum.yapi])
    HizliKayit(
      b.ekleYazisi,
      b.gorsel,
      Icons.add_rounded,
      (c, ref) => bolumeEkle(c, ref, b),
    ),
  HizliKayit(
    'İlan ver',
    null,
    Icons.storefront_rounded,
    (c, _) => c.push(AppRoutes.marketAdd),
  ),
];

/// "Kayıt gir" dugmesinin actigi secim.
void hizliKayitAc(BuildContext context, WidgetRef ref) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 12),
              child: Text(
                'Ne kaydedeceksiniz?',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.5,
              children: [
                for (final k in tumKayitlar)
                  Material(
                    color: const Color(0xFFEFF1EC),
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        k.ac(context, ref);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            KayitGorseli(k, boyut: 40),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                k.yazi,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class KayitGorseli extends StatelessWidget {
  final HizliKayit kayit;
  final double boyut;

  /// Cizimi olmayan secenegin ikon rengi.
  final Color? renk;
  const KayitGorseli(this.kayit, {super.key, required this.boyut, this.renk});

  @override
  Widget build(BuildContext context) => kayit.gorsel == null
      ? SizedBox.square(
          dimension: boyut,
          child: Icon(kayit.ikon, size: boyut * 0.82, color: renk),
        )
      : Image.asset(
          kayit.gorsel!,
          width: boyut,
          height: boyut,
          cacheWidth: 160,
          excludeFromSemantics: true,
        );
}
