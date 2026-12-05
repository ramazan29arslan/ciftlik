import '../../../core/constants/app_constants.dart';
import '../../../core/constants/crop_catalog.dart';
import '../../../core/constants/vehicle_brands.dart';

/// Pazar formlarindaki acilir listelerin kaynagi.
///
/// Listeler uygulamanin mevcut kataloglarindan turetiliyor; pazar icin
/// ayri bir katalog tutulmuyor ki envanterden gelen degerler ile ilan
/// degerleri her zaman ayni kumeden olsun.
class MarketCatalog {
  const MarketCatalog._();

  static const other = kMarketOther;

  static List<String> get animalTypes => AppConstants.animalTypes;

  /// Araç türleri: iki katalogun birlesimi — envanterdeki eski kayitlar
  /// `VehicleBrands`, yeni kayitlar `AppConstants` listesinden gelebiliyor.
  static List<String> get vehicleTypes {
    final seen = <String>{};
    final out = <String>[];
    for (final t in [
      ...VehicleBrands.getTypes(),
      ...AppConstants.vehicleTypes,
    ]) {
      if (seen.add(t)) out.add(t);
    }
    return out;
  }

  static List<String> brandsOf(String? vehicleType) =>
      vehicleType == null ? const [] : VehicleBrands.getBrands(vehicleType);

  static List<String> modelsOf(String? vehicleType, String? brand) =>
      (vehicleType == null || brand == null)
      ? const []
      : VehicleBrands.getModels(vehicleType, brand);

  static List<String> get fuelTypes => kFuelTypes;

  /// Ürün kategorileri: tarla ürünleri + stok kategorileri.
  static List<String> get productCategories {
    final seen = <String>{};
    final out = <String>[];
    for (final c in [
      ...CropCatalog.byCategory.keys,
      ...AppConstants.stockCategories,
    ]) {
      if (c == CropCatalog.other) continue;
      if (seen.add(c)) out.add(c);
    }
    out.add(CropCatalog.other);
    return out;
  }

  /// Kategoriye bagli ürün adlari. Stok kategorilerinin (Yem, İlaç...)
  /// sabit bir ürün listesi yok — o zaman bos doner, kullanici elle yazar.
  static List<String> productsOf(String? category) {
    if (category == null) return const [];
    final items = CropCatalog.byCategory[category];
    if (items == null) return const [];
    return [...items, CropCatalog.other];
  }
}

/// Listede olmayan deger icin secenek.
const kMarketOther = 'Diğer';
