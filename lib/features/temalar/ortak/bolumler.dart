import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/animal_icon_helper.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/farm_icons.dart';
import '../../../core/utils/vehicle_icon_helper.dart';
import '../../../shared/utils/turkish_text.dart';
import '../../animals/domain/entities/animal.dart';
import '../../animals/presentation/pages/animals_list_page.dart'
    show hayvanSuzgeciniAc;
import '../../animals/presentation/providers/animals_provider.dart';
import '../../buildings/presentation/providers/buildings_provider.dart';
import '../../fields/presentation/providers/fields_provider.dart';
import '../../stock/presentation/pages/stock_list_page.dart'
    show stokKalemiEkle;
import '../../stock/presentation/providers/stock_provider.dart';
import '../../vehicles/domain/entities/vehicle.dart';
import '../../vehicles/presentation/providers/vehicles_provider.dart';
import 'isler.dart';

const _demoFarmId = 'demo';

/// Listesi olan bolumler. Yeni temalar bes listeyi de ayni govdeyle
/// ciziyor; bolume ozel olan her sey burada.
enum Bolum {
  hayvan('Hayvanlar', 'Hayvan ekle', 'Küpe no veya isim ara'),
  arac('Araçlar', 'Araç ekle', 'Plaka veya model ara'),
  tarla('Tarlalar', 'Tarla ekle', 'Tarla veya ürün ara'),
  stok('Stok', 'Stok ekle', 'Stok ara'),
  yapi('Yapılar', 'Yapı ekle', 'Yapı ara');

  final String baslik;
  final String ekleYazisi;
  final String aramaYazisi;
  const Bolum(this.baslik, this.ekleYazisi, this.aramaYazisi);

  String get yol => switch (this) {
    hayvan => AppRoutes.animals,
    arac => AppRoutes.vehicles,
    tarla => AppRoutes.fields,
    stok => AppRoutes.stock,
    yapi => AppRoutes.buildings,
  };

  String get gorsel => switch (this) {
    hayvan => 'assets/icons/koyun.webp',
    arac => 'assets/icons/traktor.webp',
    tarla => 'assets/icons/tarla.webp',
    stok => 'assets/icons/yem.webp',
    yapi => 'assets/icons/ahir.webp',
  };

  /// Liste bosken gosterilen cumle.
  String get bosYazisi => switch (this) {
    hayvan => 'Henüz hayvan eklemediniz',
    arac => 'Henüz araç eklemediniz',
    tarla => 'Henüz tarla eklemediniz',
    stok => 'Henüz stok eklemediniz',
    yapi => 'Henüz yapı eklemediniz',
  };

  static Bolum? yoldan(String konum) =>
      values.where((b) => konum.startsWith(b.yol)).firstOrNull;
}

/// Listedeki tek kayit: hayvan, arac, tarla, stok kalemi ya da yapi.
class ListeOgesi {
  final String id;

  /// Kupe uzerindeki iri yazi: kupe no, plaka, donum, miktar.
  final String buyuk;
  final String ad;

  /// Kaydi tek basina anlatan ad: silme sorusunda ve satir basliginda.
  /// [ad] turu yazan kayitlarda ("Sığır", "Ahır") ayrica veriliyor.
  final String? isim;
  final List<String> ayrintilar;
  final String? gorsel;
  final IconData yedekIkon;
  final String? foto;

  /// Dikkat isteyen kayitta kisa etiket; yoksa null.
  final String? rozet;
  final bool acil;

  /// Ustteki secimde hangi grupta: "Sığır", "Ekili", "Yem".
  final String grup;

  const ListeOgesi({
    required this.id,
    required this.buyuk,
    required this.ad,
    required this.ayrintilar,
    required this.gorsel,
    required this.yedekIkon,
    required this.grup,
    this.isim,
    this.foto,
    this.rozet,
    this.acil = false,
  });

  String get tamAd => isim ?? ad;

  bool eslesir(String arama) =>
      arama.isEmpty ||
      trContains(buyuk, arama) ||
      trContains(ad, arama) ||
      trContains(grup, arama) ||
      ayrintilar.any((a) => trContains(a, arama));
}

/// Dönüm yazisi: "46 dönüm", kucukse "650 m²".
String alanYazisi(double? m2) {
  if (m2 == null || m2 <= 0) return '';
  return m2 < 1000 ? '${m2.toStringAsFixed(0)} m²' : '${sade(m2 / 1000)} dönüm';
}

final bolumOgeleriProvider = Provider.family<List<ListeOgesi>, Bolum>((
  ref,
  bolum,
) {
  final isler = ref.watch(ciftlikIsleriProvider);

  CiftlikIsi? is_(String id, Set<IsTuru> turler) => isler
      .where((i) => turler.contains(i.tur) && i.varlikId == id)
      .firstOrNull;

  switch (bolum) {
    case Bolum.hayvan:
      return [
        for (final h in ref.watch(filteredAnimalsProvider(_demoFarmId)))
          () {
            final isi = is_(h.id, {IsTuru.asi, IsTuru.dogum});
            final pasif = h.status != AnimalStatus.active;
            return ListeOgesi(
              id: h.id,
              buyuk: h.tagNumber,
              ad: h.name ?? h.breed ?? h.type,
              isim: h.name ?? 'Küpe ${h.tagNumber}',
              ayrintilar: [
                if (h.gender != null) h.genderLabel,
                if (h.birthDate != null) AppDateUtils.formatAge(h.birthDate!),
              ],
              gorsel: FarmIcons.animal(
                h.type,
                cinsiyet: h.gender,
                dogum: h.birthDate,
              ),
              yedekIkon: AnimalIconHelper.getIcon(h.type),
              foto: h.photoUrl,
              rozet: pasif ? h.statusLabel : isi?.rozet,
              acil: !pasif && (isi?.bugun ?? false),
              grup: h.type,
            );
          }(),
      ];

    case Bolum.arac:
      final bakimlar = {
        for (final i in isler)
          if (i.tur == IsTuru.bakim) i.bildirim.farmId: i,
      };
      return [
        for (final a in ref.watch(vehiclesNotifierProvider))
          ListeOgesi(
            id: a.id,
            buyuk: a.plate ?? a.type,
            ad: a.displayName.trim(),
            ayrintilar: [
              if (a.plate != null) a.type,
              if (a.currentKm != null) '${sade(a.currentKm!)} km',
            ],
            gorsel: FarmIcons.vehicle(a.type, model: a.model),
            yedekIkon: VehicleIconHelper.getTypeIcon(a.type),
            rozet: a.status != VehicleStatus.active
                ? a.statusLabel
                : bakimlar[a.id]?.rozet,
            acil:
                a.status == VehicleStatus.broken ||
                (a.status == VehicleStatus.active &&
                    (bakimlar[a.id]?.bugun ?? false)),
            grup: a.type,
          ),
      ];

    case Bolum.tarla:
      return [
        for (final t in ref.watch(fieldsProvider))
          ListeOgesi(
            id: t.id,
            buyuk: alanYazisi(t.areaM2).isEmpty ? t.name : alanYazisi(t.areaM2),
            ad: t.name,
            ayrintilar: [
              tarlaUrunu(t) ?? 'Boş',
              if (t.location?.trim().isNotEmpty ?? false) t.location!.trim(),
            ],
            gorsel: tarlaGorseli(t),
            yedekIkon: Icons.grass_rounded,
            grup: t.isPlanted ? 'Ekili' : 'Boş',
          ),
      ];

    case Bolum.stok:
      return [
        for (final s in ref.watch(stockNotifierProvider))
          ListeOgesi(
            id: s.id,
            buyuk: '${sade(s.currentQuantity)} ${s.unit}',
            ad: s.name,
            ayrintilar: [
              s.category,
              if (s.minimumQuantity > 0) 'En az ${sade(s.minimumQuantity)}',
            ],
            gorsel: FarmIcons.stock(s.category),
            yedekIkon: Icons.inventory_2_rounded,
            rozet: s.isOutOfStock ? 'Bitti' : (s.isLowStock ? 'Azaldı' : null),
            acil: s.isLowStock,
            grup: s.category,
          ),
      ];

    case Bolum.yapi:
      return [
        for (final y in ref.watch(buildingsProvider))
          ListeOgesi(
            id: y.id,
            buyuk: y.name,
            ad: y.type,
            isim: y.name,
            ayrintilar: [if (y.area != null) '${sade(y.area!)} m²'],
            gorsel: FarmIcons.building(y.type),
            yedekIkon: Icons.home_work_rounded,
            grup: y.type,
          ),
      ];
  }
});

/// Ekili tarlanin urunu. Bos tarlada null.
String? tarlaUrunu(FieldData t) {
  if (!t.isPlanted) return null;
  final urun = t.currentCropName?.trim() ?? '';
  return urun.isEmpty ? 'Ekili' : urun;
}

String? tarlaGorseli(FieldData t) =>
    t.isPlanted ? FarmIcons.crop(t.currentCropName) : FarmIcons.path('tarla');

/// Gruplar ve sayilari, kalabalik olan basta: {"Koyun": 26, "Sığır": 18}.
Map<String, int> grupla(List<ListeOgesi> ogeler) {
  final sayim = <String, int>{};
  for (final o in ogeler) {
    sayim[o.grup] = (sayim[o.grup] ?? 0) + 1;
  }
  final sirali = sayim.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return Map.fromEntries(sirali);
}

void bolumeEkle(BuildContext context, WidgetRef ref, Bolum bolum) {
  // Stok kalemi klasik tasarimda da sayfa degil, alttan acilan form.
  if (bolum == Bolum.stok) {
    stokKalemiEkle(context, ref);
  } else {
    context.go('${bolum.yol}/add');
  }
}

/// Hayvan disinda ayrintili suzgec yok; null donen bolumde dugme cikmaz.
VoidCallback? bolumSuzgeci(BuildContext context, WidgetRef ref, Bolum bolum) =>
    bolum == Bolum.hayvan ? () => hayvanSuzgeciniAc(context, ref) : null;

/// Kartin uc nokta menusu: duzenle, sil.
class OgeMenusu extends ConsumerWidget {
  final Bolum bolum;
  final ListeOgesi oge;
  final Color renk;

  const OgeMenusu({
    super.key,
    required this.bolum,
    required this.oge,
    required this.renk,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: 'Düzenle veya sil',
      icon: Icon(Icons.more_vert_rounded, color: renk, size: 22),
      onSelected: (secim) => secim == 'duzenle'
          ? context.go('${bolum.yol}/edit/${oge.id}')
          : _silmeyiOnayla(context, ref),
      itemBuilder: (_) => [
        // Stok kaleminin duzenleme sayfasi yok; detayindan duzenleniyor.
        if (bolum != Bolum.stok)
          const PopupMenuItem(value: 'duzenle', child: Text('Düzenle')),
        const PopupMenuItem(
          value: 'sil',
          child: Text('Sil', style: TextStyle(color: AppColors.error)),
        ),
      ],
    );
  }

  void _silmeyiOnayla(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${oge.tamAd} silinsin mi?'),
        content: const Text('Bu kayıt silinecek, geri alınamaz.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () {
              _sil(ref);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${oge.tamAd} silindi'),
                  backgroundColor: AppColors.error,
                ),
              );
            },
            child: const Text('Sil', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  void _sil(WidgetRef ref) {
    switch (bolum) {
      case Bolum.hayvan:
        ref.read(animalsNotifierProvider.notifier).delete(oge.id);
        // Klasik listeyle ayni: hayvanla birlikte asi ve sut kayitlari da.
        ref.read(vaccinationsNotifierProvider.notifier).deleteByAnimal(oge.id);
        ref.read(milkRecordsNotifierProvider.notifier).deleteByAnimal(oge.id);
      case Bolum.arac:
        ref.read(vehiclesNotifierProvider.notifier).delete(oge.id);
      case Bolum.tarla:
        ref.read(fieldsNotifierProvider.notifier).delete(oge.id);
      case Bolum.stok:
        ref.read(stockNotifierProvider.notifier).delete(oge.id);
      case Bolum.yapi:
        ref.read(buildingsNotifierProvider.notifier).delete(oge.id);
    }
  }
}
