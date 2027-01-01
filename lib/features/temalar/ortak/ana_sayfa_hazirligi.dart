import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/settings_provider.dart';
import '../../../core/utils/weather_service.dart';
import '../../../shared/widgets/il_sor_dialog.dart';
import '../../notifications/presentation/providers/app_announcements_provider.dart';
import '../../notifications/presentation/widgets/bildirim_izni_dialog.dart';
import '../../transfers/presentation/providers/sale_transfer_provider.dart';

/// Ana sayfa acilinca yapilan isler: duyuru damgasi, konum ve yakit
/// fiyati, hava, bildirim izni. Klasik ana sayfanin initState'iyle ayni sira; hangi tema
/// secili olursa olsun uygulama ayni veriyi tazelemeli.
mixin AnaSayfaHazirligi<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      loadAnnouncementsLastSeen(ref);
      _konumVeYakitiTazele();
      final hava = ref.read(weatherProvider);
      if (hava.asData?.value == null) {
        ref.read(weatherProvider.notifier).loadWeather();
      }
    });
  }

  Future<void> _konumVeYakitiTazele() async {
    final ayarlar = ref.read(settingsProvider.notifier);
    await ayarlar.konumuEslestir();
    await ayarlar.yakitiIldenGuncelle();
    if (mounted) await IlSorma.gerekirseSor(context, ref);
    if (mounted) await BildirimIzniSorma.gerekirseSor(context, ref);
  }
}

/// Baslikta zilin sayisi: okunmamis duyurular ve bekleyen transferler.
final zilSayisiProvider = Provider<int>(
  (ref) =>
      ref.watch(unreadAnnouncementsCountProvider) +
      ref.watch(pendingIncomingCountProvider),
);

/// Havanin ana sayfadaki ozeti. Veri yoksa null.
class HavaOzeti {
  final int enDusuk;
  final int enYuksek;
  final bool don;
  final WeatherData veri;

  const HavaOzeti(this.enDusuk, this.enYuksek, this.don, this.veri);

  static HavaOzeti? oku(WidgetRef ref) {
    final veri = ref.watch(weatherProvider).asData?.value;
    if (veri == null) return null;
    final bugun = veri.forecast.firstOrNull;
    final dusuk = bugun?.minTemp ?? veri.temp;
    final yuksek = bugun?.maxTemp ?? veri.temp;
    return HavaOzeti(dusuk.round(), yuksek.round(), dusuk <= 0, veri);
  }

  /// Hava yokken satirda yazan: geliyorsa beklet, gelmediyse yol goster.
  static String yokYazisi(WidgetRef ref) => ref.watch(weatherProvider).isLoading
      ? 'Hava durumu alınıyor'
      : 'Hava durumu için konum seçin';

  /// "−4° / 3°". Gercek eksi isareti; tire sayiya yapisik okunmuyor.
  String get derece => '${_d(enDusuk)} / ${_d(enYuksek)}';
  static String _d(int d) => d < 0 ? '−${-d}°' : '$d°';
}
