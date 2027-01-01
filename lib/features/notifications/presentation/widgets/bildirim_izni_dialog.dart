import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/hatirlatma_plani.dart';
import '../providers/hatirlatma_provider.dart';

/// Telefon bildirimi iznini bir kez, nedenini anlatarak sorar.
///
/// iOS kendi izin penceresini yalnızca bir kez gösteriyor; orada "hayır"
/// denirse izin ancak telefon ayarlarından açılabiliyor. Önce kendi
/// penceremizle soruyoruz ki o tek hak boşa gitmesin.
class BildirimIzniSorma {
  const BildirimIzniSorma._();

  static const _sorulduKey = 'bildirim_izni_soruldu';

  /// Hatırlatılacak bir iş varsa ve izin yoksa pencereyi gösterir.
  ///
  /// Yeni kullanıcıya boş çiftlikte sormuyoruz: henüz ne için bildirim
  /// geleceği belli değil. İlk aşı, gebelik ya da bakım tarihi girilince
  /// plan doluyor ve ana sayfaya dönüldüğünde soruluyor.
  static Future<void> gerekirseSor(BuildContext context, WidgetRef ref) async {
    // Ayar kapalıysa plan da boş.
    if (ref.read(hatirlatmaPlaniProvider)?.isEmpty ?? true) return;
    final servis = ref.read(telefonBildirimleriProvider);

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_sorulduKey) ?? false) return;
    if (await servis.izinVarMi()) return;
    if (!context.mounted) return;
    await prefs.setBool(_sorulduKey, true);

    if (!context.mounted) return;
    final kabul = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hatırlatmalar telefonunuza gelsin mi?'),
        content: const Text(
          'Aşı, doğum, bakım, belge ve stok uyarılarını uygulama kapalıyken '
          'de sabah $bildirimSaati:00 civarında bildirim olarak '
          'gönderebiliriz. Günde en fazla bir bildirim gelir.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Daha sonra'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('İzin ver'),
          ),
        ],
      ),
    );
    if (kabul ?? false) await servis.izinIste();
  }
}
