import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/tema_verisi.dart';
import '../../core/theme/uygulama_temasi.dart';
import '../animals/presentation/providers/animals_provider.dart';
import 'harita/harita_parcalari.dart';
import 'harita/izo_cizici.dart';
import 'kupe/kupe_parcalari.dart';

/// Ayarlar > Tema. Secim aninda uygulaniyor ve telefonda saklaniyor.
class TemaSecimiPage extends ConsumerWidget {
  const TemaSecimiPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final secili = ref.watch(uygulamaTemasiProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Tema')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          const Text(
            'Dokunduğunuz tema hemen uygulanır. Kayıtlarınız değişmez.',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          for (final tema in UygulamaTemasi.values) ...[
            _TemaKarti(
              tema: tema,
              secili: tema == secili,
              onSec: () {
                ref.read(uygulamaTemasiProvider.notifier).sec(tema);
                // Listelerin arama alani farkli; bir temada yazilan arama
                // digerinde gorunmeden listeyi daraltmasin.
                ref.invalidate(animalsFilterProvider);
              },
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _TemaKarti extends StatelessWidget {
  final UygulamaTemasi tema;
  final bool secili;
  final VoidCallback onSec;

  const _TemaKarti({
    required this.tema,
    required this.secili,
    required this.onSec,
  });

  @override
  Widget build(BuildContext context) {
    final ana = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: secili,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: secili ? ana : AppColors.divider,
            width: secili ? 3 : 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onSec,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 148,
                child: ExcludeSemantics(
                  child: IgnorePointer(
                    child: switch (tema) {
                      UygulamaTemasi.klasik => const _KlasikOrnek(),
                      UygulamaTemasi.kupe => const _KupeOrnek(),
                      UygulamaTemasi.harita => const _HaritaOrnek(),
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 14, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tema.ad,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tema.aciklama,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      secili
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 30,
                      color: secili ? ana : AppColors.textTertiary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _resim(String ad, double boy) =>
    Image.asset('assets/icons/$ad.webp', width: boy, height: boy);

class _KlasikOrnek extends StatelessWidget {
  const _KlasikOrnek();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.background,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 44,
          width: double.infinity,
          color: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          child: const Text(
            'Çiftliğim',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                for (final (i, r) in ['inek', 'traktor', 'tarla'].indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      alignment: Alignment.center,
                      child: _resim(r, 50),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _KupeOrnek extends StatelessWidget {
  const _KupeOrnek();

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const PostBoyaci(),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(30, 10, 30, 12),
        child: Material(
          color: KupeRenk.sari,
          elevation: 5,
          shape: KupeKenari.kucuk,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 34, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('0417', style: kupeDar(44)),
                      Text('Sarıkız', style: kupeYazi(18)),
                    ],
                  ),
                ),
                _resim('inek', 84),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _HaritaOrnek extends StatelessWidget {
  const _HaritaOrnek();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, olcu) {
      final orta = Offset(olcu.maxWidth / 2, 74);
      return CustomPaint(
        painter: const _HaritaOrnekBoyaci(),
        child: Stack(
          children: [
            ...figurleriDiz([
              HaritaFiguru(
                'assets/icons/ahir.webp',
                orta + const Offset(0, 50),
                92,
              ),
              HaritaFiguru(
                'assets/icons/koyun.webp',
                orta + const Offset(-96, 62),
                44,
              ),
              HaritaFiguru(
                'assets/icons/koyun.webp',
                orta + const Offset(-128, 48),
                42,
                ters: true,
              ),
              HaritaFiguru(
                'assets/icons/traktor.webp',
                orta + const Offset(112, 62),
                62,
              ),
            ]),
          ],
        ),
      );
    },
  );
}

class _HaritaOrnekBoyaci extends CustomPainter {
  const _HaritaOrnekBoyaci();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = HaritaRenk.cayir);
    final c = IzoCizici(canvas, a: 24, merkez: Offset(size.width / 2, 110));
    c.otlar(30, Offset.zero & size, const Color(0xFF79B043));
    const yol = Color(0xFFE4CF9F);
    for (final k in const [-2.3, 2.3]) {
      c.alan(-20, k - .27, 20, k + .27, yol);
      c.alan(k - .27, -20, k + .27, 20, yol);
    }
    c.ekiliTarla(-6.55, -1.95, -2.65, 1.95, EkinDeseni.bul('arpa'));
    c.ekiliTarla(-1.95, -6.55, 1.95, -2.65, EkinDeseni.bul('yonca'));
    c.ekiliTarla(-6.55, -6.55, -2.65, -2.65, EkinDeseni.bul('buğday'));
  }

  @override
  bool shouldRepaint(_HaritaOrnekBoyaci eski) => false;
}
