import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/router/app_router.dart' show rootNavigatorKey;
import '../../../core/theme/app_colors.dart';
import '../../animals/data/models/animal_model.dart';
import '../../animals/presentation/providers/animals_provider.dart';

/// "Aşıyı yaptım": asiyi bugun yapilmis olarak kaydeder.
///
/// Bakim tamamlama formuyla ayni kural: eski kaydin sonraki tarihi
/// siliniyor (hatirlatma kalksin), yapilan asi icin yeni kayit aciliyor
/// (gecmis kaybolmasin). Sonraki tarih istege bagli; her asi tekrarlanmiyor.
void asiTamamlaAc(
  BuildContext context,
  WidgetRef ref,
  AnimalVaccinationModel asi,
  String hayvanAdi,
) {
  final asilar = ref.read(vaccinationsNotifierProvider.notifier);
  final mesajlar = ScaffoldMessenger.of(context);
  DateTime? sonraki;

  showModalBottomSheet<void>(
    context: rootNavigatorKey.currentContext ?? context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, yenile) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hayvanAdi,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${asi.vaccineName} bugün yapıldı olarak kaydedilecek.',
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_rounded),
                title: Text(
                  sonraki == null
                      ? 'Sonraki aşı tarihi ekle (isteğe bağlı)'
                      : 'Sonraki aşı: '
                            '${sonraki!.day}.${sonraki!.month}.${sonraki!.year}',
                ),
                trailing: sonraki == null
                    ? const Icon(Icons.add_rounded)
                    : IconButton(
                        tooltip: 'Tarihi kaldır',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => yenile(() => sonraki = null),
                      ),
                onTap: () async {
                  final bugun = DateTime.now();
                  final secilen = await showDatePicker(
                    context: ctx,
                    initialDate: bugun.add(const Duration(days: 180)),
                    firstDate: bugun.add(const Duration(days: 1)),
                    lastDate: DateTime(bugun.year + 10),
                  );
                  if (secilen != null) yenile(() => sonraki = secilen);
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      // Once yeni kayit: ikinci yazma basarisiz olursa asi
                      // kaydi durur, yalniz hatirlatma bir kez daha cikar.
                      await asilar.add(
                        AnimalVaccinationModel(
                          id: const Uuid().v4(),
                          animalId: asi.animalId,
                          vaccineName: asi.vaccineName,
                          vaccinationDate: DateTime.now(),
                          nextVaccinationDate: sonraki,
                          veterinarian: asi.veterinarian,
                        ),
                      );
                      await asilar.update(asi.copyWith(clearNextDate: true));
                      mesajlar.showSnackBar(
                        SnackBar(
                          content: Text('$hayvanAdi: aşı kaydedildi'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    } catch (_) {
                      mesajlar.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Aşı kaydedilemedi. İnternet bağlantınızı '
                            'kontrol edip yeniden deneyin.',
                          ),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  },
                  child: const Text('Aşıyı kaydet'),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Vazgeç'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
