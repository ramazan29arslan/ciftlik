import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../shared/utils/turkish_text.dart';
import '../../data/models/listing_model.dart';
import '../../data/services/market_service.dart';
import '../../domain/entities/listing.dart';

enum MarketSort { newest, priceAsc, priceDesc }

extension MarketSortX on MarketSort {
  String get label => switch (this) {
    MarketSort.newest => 'En yeni',
    MarketSort.priceAsc => 'En ucuz',
    MarketSort.priceDesc => 'En pahalı',
  };
}

/// Pazar filtresi.
///
/// Alanlar bilerek degistirilebilir (final degil): filtre ekrani
/// `copy()` ile bir kopya uzerinde calisir, "Uygula" deyince kopyayi
/// provider'a yazar. Boylece 30 parametreli bir `copyWith` gerekmez.
class MarketFilter {
  MarketFilter();

  String query = '';
  ListingCategory? category;
  ListingDealType? dealType;
  String? city;
  String? district;
  double? minPrice;
  double? maxPrice;
  bool onlyWithPhoto = false;
  MarketSort sort = MarketSort.newest;

  // Hayvan
  String? animalType;
  String? breed;
  ListingGender? gender;
  int? minAgeMonths;
  int? maxAgeMonths;

  // Araç & makine
  String? vehicleType;
  String? brand;
  String? fuelType;
  int? minYear;
  int? maxYear;
  double? minKm;
  double? maxKm;
  double? minHours;
  double? maxHours;

  // Tarla
  double? minAreaDonum;
  double? maxAreaDonum;
  bool? irrigated;

  // Ürün
  String? productCategory;
  String? productName;

  MarketFilter copy() => MarketFilter()
    ..query = query
    ..category = category
    ..dealType = dealType
    ..city = city
    ..district = district
    ..minPrice = minPrice
    ..maxPrice = maxPrice
    ..onlyWithPhoto = onlyWithPhoto
    ..sort = sort
    ..animalType = animalType
    ..breed = breed
    ..gender = gender
    ..minAgeMonths = minAgeMonths
    ..maxAgeMonths = maxAgeMonths
    ..vehicleType = vehicleType
    ..brand = brand
    ..fuelType = fuelType
    ..minYear = minYear
    ..maxYear = maxYear
    ..minKm = minKm
    ..maxKm = maxKm
    ..minHours = minHours
    ..maxHours = maxHours
    ..minAreaDonum = minAreaDonum
    ..maxAreaDonum = maxAreaDonum
    ..irrigated = irrigated
    ..productCategory = productCategory
    ..productName = productName;

  /// Kategori degisince o kategoriye ozel filtreler anlamsiz kalir.
  void clearCategorySpecific() {
    animalType = null;
    breed = null;
    gender = null;
    minAgeMonths = null;
    maxAgeMonths = null;
    vehicleType = null;
    brand = null;
    fuelType = null;
    minYear = null;
    maxYear = null;
    minKm = null;
    maxKm = null;
    minHours = null;
    maxHours = null;
    minAreaDonum = null;
    maxAreaDonum = null;
    irrigated = null;
    productCategory = null;
    productName = null;
  }

  /// Filtre dugmesindeki sayi — arama metni ve siralama sayilmaz.
  int get activeCount {
    final values = <Object?>[
      category,
      dealType,
      city,
      (district != null && district!.trim().isNotEmpty) ? district : null,
      minPrice,
      maxPrice,
      onlyWithPhoto ? true : null,
      animalType,
      breed,
      gender,
      minAgeMonths,
      maxAgeMonths,
      vehicleType,
      brand,
      fuelType,
      minYear,
      maxYear,
      minKm,
      maxKm,
      minHours,
      maxHours,
      minAreaDonum,
      maxAreaDonum,
      irrigated,
      productCategory,
      productName,
    ];
    return values.where((v) => v != null).length;
  }

  bool matches(ListingModel l) {
    if (l.status != ListingStatus.active) return false;

    if (query.trim().isNotEmpty) {
      final q = query.trim();
      final hit =
          trContains(l.title, q) ||
          trContains(l.description, q) ||
          trContains(l.breed, q) ||
          trContains(l.brand, q) ||
          trContains(l.model, q) ||
          trContains(l.animalType, q) ||
          trContains(l.vehicleType, q) ||
          trContains(l.productName, q) ||
          trContains(l.city, q) ||
          trContains(l.district, q);
      if (!hit) return false;
    }

    if (category != null && l.category != category) return false;
    if (dealType != null && l.dealType != dealType) return false;
    if (city != null && !trEquals(l.city, city)) return false;
    if (district != null && district!.trim().isNotEmpty) {
      if (!trContains(l.district, district!)) return false;
    }
    if (onlyWithPhoto && l.photoUrls.isEmpty) return false;

    // Fiyat: fiyati olmayan ilan, fiyat araligi verildiginde listelenmez.
    if (minPrice != null || maxPrice != null) {
      final p = l.price;
      if (p == null) return false;
      if (minPrice != null && p < minPrice!) return false;
      if (maxPrice != null && p > maxPrice!) return false;
    }

    if (!_inRange(
      l.ageMonths?.toDouble(),
      minAgeMonths?.toDouble(),
      maxAgeMonths?.toDouble(),
    )) {
      return false;
    }
    if (!_inRange(
      l.year?.toDouble(),
      minYear?.toDouble(),
      maxYear?.toDouble(),
    )) {
      return false;
    }
    if (!_inRange(l.km, minKm, maxKm)) return false;
    if (!_inRange(l.workingHours, minHours, maxHours)) return false;
    if (!_inRange(l.areaDonum, minAreaDonum, maxAreaDonum)) return false;

    if (animalType != null && !trEquals(l.animalType, animalType)) return false;
    if (breed != null && !trContains(l.breed, breed!)) return false;
    if (gender != null && l.gender != gender) return false;

    if (vehicleType != null && !trEquals(l.vehicleType, vehicleType))
      return false;
    if (brand != null && !trEquals(l.brand, brand)) return false;
    if (fuelType != null && !trEquals(l.fuelType, fuelType)) return false;

    if (irrigated != null && l.irrigated != irrigated) return false;

    if (productCategory != null &&
        !trEquals(l.productCategory, productCategory)) {
      return false;
    }
    if (productName != null && !trContains(l.productName, productName!)) {
      return false;
    }

    return true;
  }

  /// Deger yoksa filtre uygulanmaz; filtre varsa degeri olmayan ilan duser.
  static bool _inRange(double? value, double? min, double? max) {
    if (min == null && max == null) return true;
    if (value == null) return false;
    if (min != null && value < min) return false;
    if (max != null && value > max) return false;
    return true;
  }
}

// ── Providers ───────────────────────────────────────────────

final marketServiceProvider = Provider<MarketService>((ref) => MarketService());

/// Butun kullanicilarin ilanlari (en yeni 400 kayit).
final marketListingsProvider = StreamProvider<List<ListingModel>>((ref) {
  return ref.watch(marketServiceProvider).streamRecent();
});

/// Kullanicinin kendi ilanlari — satilmis/kaldirilmis olanlar dahil.
final myListingsProvider = StreamProvider<List<ListingModel>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(const []);
  return ref.watch(marketServiceProvider).streamMine(userId);
});

final marketFilterProvider = StateProvider<MarketFilter>(
  (ref) => MarketFilter(),
);

final filteredListingsProvider = Provider<List<ListingModel>>((ref) {
  final all = ref.watch(marketListingsProvider).value ?? const <ListingModel>[];
  final filter = ref.watch(marketFilterProvider);

  final list = all.where(filter.matches).toList();
  switch (filter.sort) {
    case MarketSort.newest:
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    case MarketSort.priceAsc:
      list.sort(
        (a, b) => _priceKey(a, asc: true).compareTo(_priceKey(b, asc: true)),
      );
    case MarketSort.priceDesc:
      list.sort(
        (a, b) => _priceKey(b, asc: false).compareTo(_priceKey(a, asc: false)),
      );
  }
  return list;
});

/// Fiyati olmayan ilanlar her iki siralamada da en sona gider.
double _priceKey(ListingModel l, {required bool asc}) =>
    l.price ?? (asc ? double.infinity : double.negativeInfinity);

final marketListingProvider = Provider.family<ListingModel?, String>((ref, id) {
  final all = ref.watch(marketListingsProvider).value ?? const <ListingModel>[];
  final mine = ref.watch(myListingsProvider).value ?? const <ListingModel>[];
  for (final l in [...all, ...mine]) {
    if (l.id == id) return l;
  }
  return null;
});

/// Secili ildeki ilanlarda gercekten gecen ilce adlari — filtre ekranindaki
/// oneri listesi bundan besleniyor.
final marketDistrictsProvider = Provider.family<List<String>, String?>((
  ref,
  city,
) {
  if (city == null) return const [];
  final all = ref.watch(marketListingsProvider).value ?? const <ListingModel>[];
  final set = <String, String>{};
  for (final l in all) {
    final d = l.district?.trim();
    if (d == null || d.isEmpty) continue;
    if (!trEquals(l.city, city)) continue;
    set[trNormalize(d)] = d;
  }
  final list = set.values.toList()..sort();
  return list;
});
