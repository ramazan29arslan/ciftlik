import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/farm_icons.dart';

/// Ilanin hangi envanter turune ait oldugu.
enum ListingCategory { animal, vehicle, field, product, other }

/// Satilik mi kiralik mi.
enum ListingDealType { sale, rent }

enum ListingStatus { active, sold, removed }

enum ListingGender { male, female }

extension ListingCategoryX on ListingCategory {
  String get label => switch (this) {
    ListingCategory.animal => 'Hayvan',
    ListingCategory.vehicle => 'Araç & Makine',
    ListingCategory.field => 'Tarla & Arazi',
    ListingCategory.product => 'Ürün & Yem',
    ListingCategory.other => 'Diğer',
  };

  String get shortLabel => switch (this) {
    ListingCategory.animal => 'Hayvan',
    ListingCategory.vehicle => 'Araç',
    ListingCategory.field => 'Tarla',
    ListingCategory.product => 'Ürün',
    ListingCategory.other => 'Diğer',
  };

  IconData get icon => switch (this) {
    ListingCategory.animal => Icons.pets_rounded,
    ListingCategory.vehicle => Icons.agriculture_rounded,
    ListingCategory.field => Icons.grass_rounded,
    ListingCategory.product => Icons.inventory_2_rounded,
    ListingCategory.other => Icons.sell_rounded,
  };

  Color get color => switch (this) {
    ListingCategory.animal => AppColors.animalColor,
    ListingCategory.vehicle => AppColors.vehicleColor,
    ListingCategory.field => AppColors.primaryMedium,
    ListingCategory.product => AppColors.stockColor,
    ListingCategory.other => AppColors.secondary,
  };
}

extension ListingDealTypeX on ListingDealType {
  String get label => this == ListingDealType.sale ? 'Satılık' : 'Kiralık';
}

extension ListingStatusX on ListingStatus {
  String get label => switch (this) {
    ListingStatus.active => 'Yayında',
    ListingStatus.sold => 'Satıldı',
    ListingStatus.removed => 'Kaldırıldı',
  };
}

extension ListingGenderX on ListingGender {
  String get label => this == ListingGender.male ? 'Erkek' : 'Dişi';
}

/// Katalogda olmayan bir deger icin kullanilan secenek.
const kListingOther = 'Diğer';

/// Urun/hayvan miktari icin birimler.
const kListingUnits = [
  'adet',
  'kg',
  'ton',
  'balya',
  'çuval',
  'teneke',
  'römork',
  'litre',
  'dönüm',
];

/// Pazar ilani.
///
/// Ciftlik verilerinin aksine `listings` koleksiyonu **global**:
/// butun kullanicilar birbirinin ilanini gorur. Bu yuzden ilan, kaynak
/// envanter kaydinin kopyasidir — envanterdeki kayit silinse veya
/// degistirilse bile ilan oldugu gibi kalir.
class Listing extends Equatable {
  const Listing({
    required this.id,
    required this.sellerUserId,
    required this.sellerName,
    this.sellerFarmId,
    this.contactPhone,
    required this.category,
    this.dealType = ListingDealType.sale,
    this.status = ListingStatus.active,
    required this.title,
    this.description,
    this.price,
    this.priceNegotiable = false,
    required this.city,
    this.district,
    this.photoUrls = const [],
    this.sourceType,
    this.sourceId,
    this.viewCount = 0,
    // Hayvan
    this.animalType,
    this.breed,
    this.gender,
    this.ageMonths,
    this.weightKg,
    this.isPregnant,
    // Miktar (hayvan: adet, ürün: kg/ton/balya...)
    this.quantity,
    this.unit,
    // Araç
    this.vehicleType,
    this.brand,
    this.model,
    this.year,
    this.km,
    this.workingHours,
    this.fuelType,
    this.enginePower,
    // Tarla
    this.areaM2,
    this.irrigated,
    // Ürün
    this.productCategory,
    this.productName,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String sellerUserId;
  final String sellerName;
  final String? sellerFarmId;
  final String? contactPhone;

  final ListingCategory category;
  final ListingDealType dealType;
  final ListingStatus status;

  final String title;
  final String? description;
  final double? price;
  final bool priceNegotiable;

  final String city;
  final String? district;
  final List<String> photoUrls;

  /// Ilanin uretildigi envanter kaydi — 'animal' | 'vehicle' | 'field' | 'stock'
  final String? sourceType;
  final String? sourceId;

  final int viewCount;

  final String? animalType;
  final String? breed;
  final ListingGender? gender;
  final int? ageMonths;
  final double? weightKg;
  final bool? isPregnant;

  final double? quantity;
  final String? unit;

  final String? vehicleType;
  final String? brand;
  final String? model;
  final int? year;
  final double? km;
  final double? workingHours;
  final String? fuelType;
  final int? enginePower;

  final double? areaM2;
  final bool? irrigated;

  final String? productCategory;
  final String? productName;

  final DateTime createdAt;
  final DateTime updatedAt;

  String get locationText => (district == null || district!.trim().isEmpty)
      ? city
      : '$city / $district';

  /// Donum cinsinden alan (1 donum = 1000 m2).
  double? get areaDonum => areaM2 == null ? null : areaM2! / 1000;

  @override
  List<Object?> get props => [id, updatedAt];
}

/// Ilan kartinda ve detay sayfasinda gosterilen kisa oznitelik etiketleri.
extension ListingHighlightsX on Listing {
  List<String> get highlights {
    final out = <String>[];
    switch (category) {
      case ListingCategory.animal:
        if (animalType != null) out.add(animalType!);
        if (breed != null && breed!.isNotEmpty) out.add(breed!);
        if (gender != null) out.add(gender!.label);
        if (ageMonths != null) out.add(_ageText(ageMonths!));
        if (weightKg != null) out.add('${_num(weightKg!)} kg');
        if (isPregnant == true) out.add('Gebe');
        if (quantity != null && quantity! > 1) {
          out.add('${_num(quantity!)} ${unit ?? 'adet'}');
        }
      case ListingCategory.vehicle:
        if (year != null) out.add('$year');
        if (brand != null) out.add(brand!);
        if (model != null) out.add(model!);
        if (km != null) out.add('${_num(km!)} km');
        if (workingHours != null) out.add('${_num(workingHours!)} saat');
        if (enginePower != null) out.add('$enginePower HP');
        if (fuelType != null) out.add(fuelType!);
      case ListingCategory.field:
        if (areaDonum != null) out.add('${_num(areaDonum!)} dönüm');
        if (irrigated != null) out.add(irrigated! ? 'Sulu' : 'Kuru');
      case ListingCategory.product:
        if (productCategory != null) out.add(productCategory!);
        if (productName != null) out.add(productName!);
        if (quantity != null)
          out.add('${_num(quantity!)} ${unit ?? ''}'.trim());
      case ListingCategory.other:
        if (quantity != null)
          out.add('${_num(quantity!)} ${unit ?? ''}'.trim());
    }
    return out;
  }
}

String _ageText(int months) {
  if (months < 12) return '$months aylık';
  final years = months ~/ 12;
  final rest = months % 12;
  return rest == 0 ? '$years yaşında' : '$years yıl $rest ay';
}

String _num(double v) =>
    v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// Ilan icin gercek ikon gorseli.
///
/// Fotograf yoksa kart ve detay sayfasi bunu gosteriyor; boylece
/// fotografsiz ilan da ne sattigini belli ediyor.
extension ListingIconX on Listing {
  String? get iconAsset {
    switch (category) {
      case ListingCategory.animal:
        if (animalType == null) return FarmIcons.path('diger_hayvan');
        return FarmIcons.animalBy(
          animalType!,
          erkek: gender == null ? null : gender == ListingGender.male,
          ayYas: ageMonths,
        );
      case ListingCategory.vehicle:
        if (vehicleType == null) return FarmIcons.path('diger_arac');
        return FarmIcons.vehicle(vehicleType!, model: model);
      case ListingCategory.field:
        return FarmIcons.path('tarla');
      case ListingCategory.product:
        return FarmIcons.cropExact(productName) ??
            FarmIcons.crop(null, kategori: productCategory);
      case ListingCategory.other:
        return FarmIcons.path('diger_urun');
    }
  }
}
