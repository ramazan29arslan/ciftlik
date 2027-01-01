import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/tema_verisi.dart';
import '../../notifications/presentation/providers/notifications_provider.dart';
import '../ortak/bolumler.dart';
import '../ortak/hizli_kayit.dart';
import 'kupe_parcalari.dart';

/// Kupe temasinin alt menusu: ana sayfa, kayit dugmesi, bildirimler.
///
/// Bolumlere gecis ana sayfadaki buyuk kutulardan; menude tekrar
/// edilmiyor. Ortadaki dugme bulunulan listeye gore degisiyor.
class KupeIskelet extends ConsumerWidget {
  final Widget child;
  const KupeIskelet({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final konum = GoRouterState.of(context).uri.path;
    final bolum = Bolum.values.where((b) => b.yol == konum).firstOrNull;
    final anaSayfada = konum.startsWith(AppRoutes.dashboard);
    // Form doldururken altta ikinci bir "ekle" dugmesi kafa karistiriyor;
    // formun kendi kaydet dugmesi ve ustte geri oku var.
    final formda = konum.endsWith('/add') || konum.contains('/edit/');

    return Scaffold(
      body: child,
      bottomNavigationBar: formda
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: KupeRenk.cizgi)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
                  child: Row(
                    children: [
                      _Dugme(
                        ikon: anaSayfada
                            ? Icons.home_rounded
                            : Icons.home_outlined,
                        yazi: 'Ana sayfa',
                        secili: anaSayfada,
                        onTap: () => context.go(AppRoutes.dashboard),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: SizedBox(
                          height: 60,
                          child: FilledButton.icon(
                            onPressed: () => bolum == null
                                ? hizliKayitAc(context, ref)
                                : bolumeEkle(context, ref, bolum),
                            style: FilledButton.styleFrom(
                              backgroundColor: KupeRenk.siyah,
                              foregroundColor: Colors.white,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              textStyle: kupeYazi(20),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 28),
                            // Dar telefonda yazi kesilmesin, kuculsun.
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(bolum?.ekleYazisi ?? 'Kayıt gir'),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _Dugme(
                        ikon: Icons.notifications_outlined,
                        yazi: 'Bildirim',
                        sayi: ref.watch(notificationsProvider).length,
                        onTap: () => context.push(AppRoutes.notifications),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _Dugme extends StatelessWidget {
  final IconData ikon;
  final String yazi;
  final int sayi;
  final bool secili;
  final VoidCallback onTap;

  const _Dugme({
    required this.ikon,
    required this.yazi,
    required this.onTap,
    this.sayi = 0,
    this.secili = false,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: secili,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 78,
        height: 60,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SayiRozeti(
              sayi: sayi,
              renk: KupeRenk.acil,
              child: Icon(ikon, size: 28, color: KupeRenk.siyah),
            ),
            const SizedBox(height: 3),
            Text(yazi, maxLines: 1, style: kupeYazi(14)),
          ],
        ),
      ),
    ),
  );
}
