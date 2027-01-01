import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/models/farm_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/widgets/app_card.dart';
import '../providers/farm_provider.dart';

/// Kullanıcının üye olduğu çiftlikler ve aralarında geçiş.
///
/// Onaylanan istek kullanıcıyı ikinci çiftliğe üye yapıyor ama açık çiftliği
/// değiştirmiyor; geçiş buradan yapılıyor.
class Ciftliklerim extends ConsumerWidget {
  /// Verilirse başlığın yanında "Koda Katıl" düğmesi çıkar.
  final VoidCallback? onKatil;

  const Ciftliklerim({super.key, this.onKatil});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ciftlikler = ref.watch(userFarmsProvider).valueOrNull ?? const [];
    final acikId = ref.watch(activeFarmProvider).valueOrNull?.id;
    if (ciftlikler.isEmpty && onKatil == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Çiftliklerim',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              if (onKatil != null)
                TextButton.icon(
                  onPressed: onKatil,
                  icon: const Icon(Icons.key_rounded, size: 18),
                  label: const Text('Koda Katıl'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (final c in ciftlikler)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.agriculture_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        c.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (c.id == acikId)
                      const _Etiket('Açık', AppColors.success)
                    else
                      TextButton(
                        onPressed: () => _gec(context, ref, c),
                        child: const Text('Geç'),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _gec(BuildContext context, WidgetRef ref, FarmInfo c) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final mesaj = ScaffoldMessenger.of(context);
    try {
      await ref.read(farmServiceProvider).setActiveFarm(userId, c.id);
      mesaj.showSnackBar(
        SnackBar(
          content: Text('${c.name} açıldı'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (_) {
      mesaj.showSnackBar(
        const SnackBar(
          content: Text('Çiftliğe geçilemedi, tekrar deneyin'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}

/// Kullanıcının çiftliğe katılma istekleri ve yöneticinin kararı.
class KatilmaIsteklerim extends ConsumerWidget {
  const KatilmaIsteklerim({super.key});

  /// Sonuçlanan istekler bu kadar gün listede kalır.
  static const _sonucGunu = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final simdi = DateTime.now();
    final istekler = (ref.watch(myRequestsProvider).valueOrNull ?? const [])
        .where((i) {
          final karar = i.reviewedAt;
          return i.isPending ||
              (karar != null && simdi.difference(karar).inDays < _sonucGunu);
        })
        .toList();
    if (istekler.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Katılma İsteklerim',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final i in istekler)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _IstekKarti(istek: i),
            ),
        ],
      ),
    );
  }
}

class _IstekKarti extends StatelessWidget {
  final MultiFarmRequest istek;

  const _IstekKarti({required this.istek});

  @override
  Widget build(BuildContext context) {
    final (etiket, renk, aciklama) = istek.isPending
        ? (
            'Bekliyor',
            AppColors.warning,
            'Yönetici onayı bekleniyor. '
                '${AppDateUtils.formatDate(istek.requestedAt)} tarihinde '
                'istediniz.',
          )
        : istek.isApproved
        ? (
            'Onaylandı',
            AppColors.success,
            'Çiftliğe katıldınız. Çiftliklerim bölümünden geçebilirsiniz.',
          )
        : (
            'Reddedildi',
            AppColors.error,
            istek.rejectReason ?? 'Gerekçe belirtilmedi.',
          );

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  istek.farmName.isNotEmpty ? istek.farmName : 'Çiftlik',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _Etiket(etiket, renk),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            aciklama,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _Etiket extends StatelessWidget {
  final String metin;
  final Color renk;

  const _Etiket(this.metin, this.renk);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: renk.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        metin,
        style: TextStyle(
          fontSize: 11,
          color: renk,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
