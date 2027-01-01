import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/tema_verisi.dart';
import '../ortak/bolumler.dart';
import 'harita_parcalari.dart';

/// Harita temasinin alt menusu. Tarlalar ve yapilar haritadan aciliyor;
/// onlarin yerinde Pazar var.
class HaritaIskelet extends StatelessWidget {
  final Widget child;
  const HaritaIskelet({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final bolum = Bolum.yoldan(GoRouterState.of(context).uri.path);
    final ciftlikte =
        bolum == null || bolum == Bolum.tarla || bolum == Bolum.yapi;

    Widget oge(IconData ikon, String yazi, bool secili, VoidCallback onTap) =>
        Expanded(
          child: Semantics(
            button: true,
            selected: secili,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.only(top: 9, bottom: 7),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      ikon,
                      size: 27,
                      color: secili ? HaritaRenk.yazi : HaritaRenk.ikincil,
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        yazi,
                        style: haritaYazi(
                          14,
                          kalinlik: secili ? FontWeight.w700 : FontWeight.w400,
                          renk: secili ? HaritaRenk.yazi : HaritaRenk.ikincil,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

    return Scaffold(
      body: child,
      bottomNavigationBar: Material(
        color: Colors.white,
        shape: const Border(top: BorderSide(color: HaritaRenk.cizgi)),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                oge(
                  ciftlikte ? Icons.map_rounded : Icons.map_outlined,
                  'Çiftlik',
                  ciftlikte,
                  () => context.go(AppRoutes.dashboard),
                ),
                oge(
                  Icons.pets_rounded,
                  'Hayvanlar',
                  bolum == Bolum.hayvan,
                  () => context.go(AppRoutes.animals),
                ),
                oge(
                  Icons.agriculture_rounded,
                  'Araçlar',
                  bolum == Bolum.arac,
                  () => context.go(AppRoutes.vehicles),
                ),
                oge(
                  Icons.storefront_outlined,
                  'Pazar',
                  false,
                  () => context.push(AppRoutes.market),
                ),
                oge(
                  bolum == Bolum.stok
                      ? Icons.inventory_2_rounded
                      : Icons.inventory_2_outlined,
                  'Stok',
                  bolum == Bolum.stok,
                  () => context.go(AppRoutes.stock),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
