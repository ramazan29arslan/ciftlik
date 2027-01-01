import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/models/harita_alani.dart';
import '../../../core/services/konum_paylasimi.dart';
import '../../../core/theme/app_colors.dart';
import '../app_button.dart';
import '../app_card.dart';
import 'harita_alan_secici_page.dart';
import 'harita_gorunumu.dart';

/// Ekleme/düzenleme formlarındaki "haritadan seç" bölümü.
class KonumSecimKarti extends StatelessWidget {
  final HaritaAlani? deger;
  final HaritaNoktasi? yakinNokta;
  final ValueChanged<HaritaAlani?> onChanged;

  /// Formdaki alan haritada ölçülenden farklıysa onu forma yazar; aynıysa
  /// null verilir ve düğme görünmez.
  final VoidCallback? onAlaniKullan;

  const KonumSecimKarti({
    super.key,
    required this.deger,
    required this.onChanged,
    this.yakinNokta,
    this.onAlaniKullan,
  });

  Future<void> _sec(BuildContext context) async {
    final secilen = await HaritaAlanSeciciPage.ac(
      context,
      baslangic: deger,
      yakinNokta: yakinNokta,
    );
    if (secilen != null) onChanged(secilen);
  }

  @override
  Widget build(BuildContext context) {
    final yer = deger;
    if (yer == null && !haritaKullanilabilir) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: yer == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Köşelerini haritada işaretleyin, alanı kendiliğinden '
                  'hesaplansın. Sonra konumunu paylaşabilirsiniz.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                AppButton.outlined(
                  label: 'Haritadan seç',
                  icon: Icons.map_rounded,
                  onPressed: () => _sec(context),
                ),
              ],
            )
          : Column(
              children: [
                _YerOzeti(yer: yer),
                const SizedBox(height: 8),
                if (onAlaniKullan != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: onAlaniKullan,
                      child: const Text('Ölçülen alanı kullan'),
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => onChanged(null),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.error,
                      ),
                      child: const Text('Kaldır'),
                    ),
                    if (haritaKullanilabilir)
                      TextButton(
                        onPressed: () => _sec(context),
                        child: const Text('Haritada düzenle'),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}

/// Ayrıntı sayfalarındaki konum kartı: paylaş ve haritada aç.
class KonumKarti extends StatelessWidget {
  final String ad;
  final HaritaAlani yer;

  /// Kayıttaki alan; verilirse paylaşılan metinde ölçülen yerine bu yazar.
  final double? alanM2;

  const KonumKarti({
    super.key,
    required this.ad,
    required this.yer,
    this.alanM2,
  });

  Future<void> _ac(BuildContext context) async {
    final mesajlar = ScaffoldMessenger.of(context);
    if (await KonumPaylasimi.haritadaAc(ad: ad, yer: yer)) return;
    mesajlar.showSnackBar(
      const SnackBar(
        content: Text('Harita uygulaması açılamadı'),
        backgroundColor: AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          _YerOzeti(yer: yer),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Builder(
                  builder: (dugme) => AppButton(
                    label: 'Paylaş',
                    icon: Icons.share_rounded,
                    onPressed: () => KonumPaylasimi.paylas(
                      dugme,
                      ad: ad,
                      yer: yer,
                      alanM2: alanM2,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton.outlined(
                  label: 'Haritada aç',
                  icon: Icons.map_rounded,
                  onPressed: () => _ac(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _YerOzeti extends StatelessWidget {
  final HaritaAlani yer;
  const _YerOzeti({required this.yer});

  @override
  Widget build(BuildContext context) {
    final m2 = yer.metrekare;
    return Row(
      children: [
        Container(
          width: 64,
          height: 64,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primarySurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: yer.alanMi
              ? CustomPaint(painter: _AlanCizimi(yer))
              : const Icon(Icons.location_on_rounded, color: AppColors.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Haritadaki yeri',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 2),
              Text(
                m2 == null
                    ? 'Konum işaretli'
                    : '${KonumPaylasimi.alanMetni(m2)} ölçüldü',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Alanın küçük taslağı. Listeler ve formlar içinde harita açmadan,
/// çevrimdışıyken de görünür.
class _AlanCizimi extends CustomPainter {
  final HaritaAlani yer;
  const _AlanCizimi(this.yer);

  @override
  void paint(Canvas canvas, Size size) {
    // Boylam dereceleri kutuplara doğru daralıyor; şekil basık çıkmasın.
    final daralma = math.cos(yer.merkez.enlem * math.pi / 180);
    final noktalar = [
      for (final n in yer.noktalar) Offset(n.boylam * daralma, -n.enlem),
    ];
    var kutu = Rect.fromPoints(noktalar.first, noktalar.first);
    for (final n in noktalar) {
      kutu = kutu.expandToInclude(Rect.fromPoints(n, n));
    }
    if (kutu.longestSide == 0) return;
    final olcek = size.shortestSide / kutu.longestSide;
    final yol = Path()
      ..addPolygon([
        for (final n in noktalar)
          (n - kutu.center) * olcek + size.center(Offset.zero),
      ], true);
    canvas
      ..drawPath(yol, Paint()..color = AppColors.primaryPale)
      ..drawPath(
        yol,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_AlanCizimi eski) => eski.yer != yer;
}
