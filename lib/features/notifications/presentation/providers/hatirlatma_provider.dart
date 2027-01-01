import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/settings_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../animals/presentation/providers/animals_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../documents/presentation/providers/documents_provider.dart';
import '../../../farms/presentation/providers/farm_provider.dart';
import '../../../stock/presentation/providers/stock_provider.dart';
import '../../../vehicles/presentation/providers/vehicles_provider.dart';
import '../../data/telefon_bildirimleri.dart';
import '../../domain/hatirlatma_plani.dart';

final simdiProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final telefonBildirimleriProvider = Provider<TelefonBildirimleri>(
  (ref) => TelefonBildirimleri(
    FlutterLocalNotificationsPlugin(),
    dokununca: () => ref.read(routerProvider).push(AppRoutes.notifications),
  ),
);

/// Hatırlatmaya giren bütün veriler ve ayar yüklenince tamamlanır.
///
/// Aktif çiftlik değişince listeler sıfırdan kuruluyor; bu da yeniden
/// beklemeye başlıyor.
final _verilerHazirProvider = FutureProvider<void>((ref) async {
  await Future.wait([
    ref.watch(settingsProvider.notifier).hazir,
    ref.watch(animalsNotifierProvider.notifier).hazir,
    ref.watch(vaccinationsNotifierProvider.notifier).hazir,
    ref.watch(vehiclesNotifierProvider.notifier).hazir,
    ref.watch(maintenanceNotifierProvider.notifier).hazir,
    ref.watch(stockNotifierProvider.notifier).hazir,
    ref.watch(documentsNotifierProvider.notifier).hazir,
  ]);
});

/// Telefonda kurulu olması gereken bildirimler.
///
/// `null`: henüz bilinmiyor, telefondakilere dokunma. Boş liste: bilinen bir
/// boşluk (çıkış yapılmış, ayar kapalı ya da yaklaşan iş yok), hepsini sil.
/// İkisi karışırsa her açılışta kurulu hatırlatmalar silinir ve uygulama
/// veriler gelmeden kapatılırsa geri gelmez.
final hatirlatmaPlaniProvider = Provider<List<PlanliBildirim>?>((ref) {
  final oturum = ref.watch(authStateProvider);
  if (!oturum.hasValue) return null;
  if (oturum.value == null) return const [];

  // Profil gelene kadar aktif çiftlik kişisel alan sayılıyor; oradaki boş
  // liste gerçek çiftliğin durumu değil.
  final profil = ref.watch(userProfileStreamProvider);
  final veriler = ref.watch(_verilerHazirProvider);
  if (!profil.hasValue || profil.isLoading) return null;
  if (!veriler.hasValue || veriler.isLoading) return null;

  if (!ref.watch(settingsProvider.select((a) => a.telefonBildirimleri))) {
    return const [];
  }
  return hatirlatmaPlani(
    simdi: ref.watch(simdiProvider)(),
    hayvanlar: ref.watch(animalsNotifierProvider),
    asilar: ref.watch(vaccinationsNotifierProvider),
    araclar: ref.watch(vehiclesNotifierProvider),
    bakimlar: ref.watch(maintenanceNotifierProvider),
    stoklar: ref.watch(stockNotifierProvider),
    belgeler: ref.watch(documentsNotifierProvider),
  );
});

/// Plan değiştikçe telefondaki bildirimleri ona eşitler.
final bildirimEsitleyiciProvider = Provider<void>((ref) {
  final servis = ref.watch(telefonBildirimleriProvider);
  Timer? bekleyen;
  var sira = Future<void>.value();
  ref.onDispose(() => bekleyen?.cancel());

  ref.listen(hatirlatmaPlaniProvider, (_, plan) {
    bekleyen?.cancel();
    if (plan == null) return;
    // Arka arkaya gelen değişiklikleri (toplu aşı kaydı gibi) tek seferde
    // işle. Süre kısa: kullanıcı kaydedip hemen uygulamadan çıkabilir.
    bekleyen = Timer(const Duration(milliseconds: 500), () {
      sira = sira.then((_) => servis.esitle(plan));
    });
  }, fireImmediately: true);
});
