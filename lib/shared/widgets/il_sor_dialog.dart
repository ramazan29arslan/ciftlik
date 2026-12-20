import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/di/settings_provider.dart';
import '../../core/theme/app_colors.dart';
import 'il_ilce_secici.dart';

/// Il bilgisi olmayan eski kullanicilara ili bir kez sorar.
///
/// Il/ilce kayit ekranina sonradan eklendi; daha once kaydolanlarin
/// profilinde bu alan yok ve ile bagli yakit fiyati onlarda calismiyor.
///
/// Bir kez soruluyor. "Daha sonra" denirse bir daha sorulmuyor — her
/// acilista pencere cikarmak kullaniciyi bezdirir; ayar ekranindan her
/// zaman girilebiliyor.
class IlSorma {
  const IlSorma._();

  static const _sorulduKey = 'il_soruldu';

  /// Gerekliyse pencereyi gosterir. Konum zaten varsa ya da daha once
  /// sorulduysa hicbir sey yapmaz.
  static Future<void> gerekirseSor(BuildContext context, WidgetRef ref) async {
    if (ref.read(settingsProvider).ilBiliniyor) return;

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_sorulduKey) ?? false) return;
    await prefs.setBool(_sorulduKey, true);

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => const _IlSorDialog(),
    );
  }
}

class _IlSorDialog extends ConsumerStatefulWidget {
  const _IlSorDialog();

  @override
  ConsumerState<_IlSorDialog> createState() => _IlSorDialogState();
}

class _IlSorDialogState extends ConsumerState<_IlSorDialog> {
  String? _il;
  String? _ilce;
  bool _kaydediliyor = false;

  Future<void> _kaydet() async {
    final il = _il;
    if (il == null) return;
    setState(() => _kaydediliyor = true);
    try {
      final ayarlar = ref.read(settingsProvider.notifier);
      await ayarlar.konumuAyarla(il: il, ilce: _ilce);
      await ayarlar.yakitiIldenGuncelle();
    } catch (_) {
      // Yerel deger yazildi; profile yazim sonraki acilista yeniden denenir.
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('İliniz neresi?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'İlinizi seçerseniz motorin ve benzin fiyatları her gün '
            'kendiliğinden güncellenir. Fiyatları dilediğiniz zaman elle '
            'de değiştirebilirsiniz.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          IlIlceSecici(
            il: _il,
            ilce: _ilce,
            onChanged: (il, ilce) => setState(() {
              _il = il;
              _ilce = ilce;
            }),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _kaydediliyor ? null : () => Navigator.of(context).pop(),
          child: const Text('Daha sonra'),
        ),
        FilledButton(
          onPressed: (_il == null || _kaydediliyor) ? null : _kaydet,
          child: Text(_kaydediliyor ? 'Kaydediliyor...' : 'Kaydet'),
        ),
      ],
    );
  }
}
