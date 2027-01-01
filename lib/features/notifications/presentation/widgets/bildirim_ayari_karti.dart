import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/di/settings_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/hatirlatma_plani.dart';
import '../providers/hatirlatma_provider.dart';

/// Ayarlar sayfasında telefon bildirimlerini açıp kapatan kart.
///
/// Uygulamadaki ayar ile telefonun izni ayrı şeyler; ayar açık ama izin
/// kapalıysa bunu söylüyor. Yoksa kullanıcı bildirim bekler, hiç gelmez.
class BildirimAyariKarti extends ConsumerStatefulWidget {
  const BildirimAyariKarti({super.key});

  @override
  ConsumerState<BildirimAyariKarti> createState() => _BildirimAyariKartiState();
}

class _BildirimAyariKartiState extends ConsumerState<BildirimAyariKarti>
    with WidgetsBindingObserver {
  /// null: telefona henüz sorulmadı.
  bool? _izinVar;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _izneBak();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Kullanıcı izni telefon ayarlarından açıp dönmüş olabilir.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _izneBak();
  }

  Future<void> _izneBak() async {
    final verilmis = await ref.read(telefonBildirimleriProvider).izinVarMi();
    if (mounted) setState(() => _izinVar = verilmis);
  }

  Future<void> _izinIste() async {
    final verildi = await ref.read(telefonBildirimleriProvider).izinIste();
    if (!mounted) return;
    setState(() => _izinVar = verildi);
    if (verildi) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bildirim izni telefon ayarlarından açılabilir.'),
        action: SnackBarAction(
          label: 'Ayarları aç',
          onPressed: openAppSettings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final acik = ref.watch(
      settingsProvider.select((a) => a.telefonBildirimleri),
    );
    final izinYok = acik && _izinVar == false;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Telefon bildirimleri',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              !acik
                  ? 'Kapalı — uyarılar yalnızca uygulamanın içinde görünür'
                  : izinYok
                  ? 'Telefonunuz izin vermiyor, bildirim gelmez'
                  : 'Aşı, doğum, bakım, belge ve stok · sabah '
                        '${'$bildirimSaati'.padLeft(2, '0')}:00 civarı',
              style: TextStyle(
                fontSize: 12,
                color: izinYok ? AppColors.error : AppColors.textTertiary,
              ),
            ),
            value: acik,
            onChanged: (yeni) async {
              await ref
                  .read(settingsProvider.notifier)
                  .update(telefonBildirimleri: yeni);
              if (yeni && _izinVar == false) await _izinIste();
            },
          ),
          if (izinYok)
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: _izinIste,
                icon: const Icon(Icons.notifications_active_rounded, size: 18),
                label: const Text('İzin ver'),
              ),
            ),
          const SizedBox(height: 4),
          // Sınırı baştan söylemek dürüstlük: bildirimler bu telefonda,
          // uygulamanın son gördüğü verilerle kuruluyor.
          const Text(
            'Bildirimler bu telefonda kurulur. Çiftliğin başka bir üyesinin '
            'girdiği kayıtlar, siz uygulamayı açınca hesaba katılır.',
            style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}
