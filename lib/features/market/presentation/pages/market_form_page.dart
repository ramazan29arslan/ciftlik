import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/turkey_locations.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../animals/presentation/providers/animals_provider.dart';
import '../../../farms/presentation/providers/farm_provider.dart';
import '../../../fields/presentation/providers/fields_provider.dart';
import '../../../stock/presentation/providers/stock_provider.dart';
import '../../../vehicles/presentation/providers/vehicles_provider.dart';
import '../../data/models/listing_model.dart';
import '../../domain/entities/listing.dart';
import '../../domain/market_catalog.dart';
import '../providers/market_provider.dart';

const _uuid = Uuid();
const _maxPhotos = 5;

const _prefsCity = 'market_last_city';
const _prefsDistrict = 'market_last_district';
const _prefsPhone = 'market_last_phone';

class MarketFormPage extends ConsumerStatefulWidget {
  const MarketFormPage({
    super.key,
    this.listingId,
    this.presetSourceType,
    this.presetSourceId,
  });

  final String? listingId;

  /// Envanter detay sayfasindaki "Pazara koy" kisayolundan gelir:
  /// 'animal' | 'vehicle' | 'field' | 'stock'.
  final String? presetSourceType;
  final String? presetSourceId;

  @override
  ConsumerState<MarketFormPage> createState() => _MarketFormPageState();
}

class _MarketFormPageState extends ConsumerState<MarketFormPage> {
  final _formKey = GlobalKey<FormState>();

  // Ortak
  final _title = TextEditingController();
  final _price = TextEditingController();
  final _district = TextEditingController();
  final _phone = TextEditingController();
  final _description = TextEditingController();

  // Hayvan
  final _animalTypeOther = TextEditingController();
  final _breed = TextEditingController();
  final _ageMonths = TextEditingController();
  final _weight = TextEditingController();

  // Araç
  final _brandOther = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _km = TextEditingController();
  final _hours = TextEditingController();
  final _enginePower = TextEditingController();

  // Tarla
  final _areaDonum = TextEditingController();

  // Ürün / miktar
  final _productNameOther = TextEditingController();
  final _quantity = TextEditingController();

  ListingCategory _category = ListingCategory.animal;
  ListingDealType _dealType = ListingDealType.sale;
  bool _negotiable = false;
  String? _city;
  String? _unit = 'adet';

  String? _animalTypeSel;
  ListingGender? _gender;
  bool? _isPregnant;

  String? _vehicleTypeSel;
  String? _brandSel;
  String? _fuelType;

  bool? _irrigated;

  String? _productCategorySel;
  String? _productNameSel;

  /// Yayindaki fotograflarin URL'leri (duzenlemede dolu gelir).
  final List<String> _existingPhotos = [];

  /// Bu oturumda secilen, henuz yuklenmemis fotograflar.
  final List<XFile> _newPhotos = [];

  String? _sourceType;
  String? _sourceId;

  bool _sourceChosen = false;
  bool _loaded = false;
  bool _presetTried = false;
  bool _saving = false;
  String _listingId = _uuid.v4();
  ListingStatus _status = ListingStatus.active;
  int _viewCount = 0;
  DateTime? _createdAt;

  bool get _isEditing => widget.listingId != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _sourceChosen = true;
    } else {
      final prefs = ref.read(sharedPreferencesProvider);
      _city = prefs.getString(_prefsCity);
      _district.text = prefs.getString(_prefsDistrict) ?? '';
      _phone.text = prefs.getString(_prefsPhone) ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _price,
      _district,
      _phone,
      _description,
      _animalTypeOther,
      _breed,
      _ageMonths,
      _weight,
      _brandOther,
      _model,
      _year,
      _km,
      _hours,
      _enginePower,
      _areaDonum,
      _productNameOther,
      _quantity,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Duzenleme modunda ilanin degerlerini forma yazar.
  ///
  /// `build` icinde, ilan akistan ilk geldiginde bir kez cagrilir —
  /// `initState`'te cagirmak ise yaramiyor, o anda stream henuz bos.
  void _applyListing(ListingModel l) {
    _listingId = l.id;
    _status = l.status;
    _viewCount = l.viewCount;
    _createdAt = l.createdAt;
    _category = l.category;
    _dealType = l.dealType;
    _negotiable = l.priceNegotiable;
    _title.text = l.title;
    _price.text = _numText(l.price);
    _city = TurkeyLocations.provinces.contains(l.city) ? l.city : null;
    _district.text = l.district ?? '';
    _phone.text = l.contactPhone ?? '';
    _description.text = l.description ?? '';
    _existingPhotos
      ..clear()
      ..addAll(l.photoUrls);
    _sourceType = l.sourceType;
    _sourceId = l.sourceId;
    // Birim acilir listede yoksa DropdownButton hata verir.
    _unit = kListingUnits.contains(l.unit) ? l.unit : 'adet';
    _quantity.text = _numText(l.quantity);

    _setCatalogValue(
      MarketCatalog.animalTypes,
      l.animalType,
      (sel) => _animalTypeSel = sel,
      _animalTypeOther,
    );
    _breed.text = l.breed ?? '';
    _gender = l.gender;
    _ageMonths.text = l.ageMonths?.toString() ?? '';
    _weight.text = _numText(l.weightKg);
    _isPregnant = l.isPregnant;

    _vehicleTypeSel = MarketCatalog.vehicleTypes.contains(l.vehicleType)
        ? l.vehicleType
        : null;
    _setCatalogValue(
      MarketCatalog.brandsOf(_vehicleTypeSel),
      l.brand,
      (sel) => _brandSel = sel,
      _brandOther,
    );
    _model.text = l.model ?? '';
    _year.text = l.year?.toString() ?? '';
    _km.text = _numText(l.km);
    _hours.text = _numText(l.workingHours);
    _enginePower.text = l.enginePower?.toString() ?? '';
    _fuelType = MarketCatalog.fuelTypes.contains(l.fuelType)
        ? l.fuelType
        : null;

    _areaDonum.text = _numText(l.areaDonum);
    _irrigated = l.irrigated;

    _productCategorySel =
        MarketCatalog.productCategories.contains(l.productCategory)
        ? l.productCategory
        : null;
    _setCatalogValue(
      MarketCatalog.productsOf(_productCategorySel),
      l.productName,
      (sel) => _productNameSel = sel,
      _productNameOther,
    );
  }

  /// Envanter detay sayfasindan gelen kayit varsa formu onunla doldurur.
  ///
  /// Kayit bulunamazsa (ör. silinmisse) hicbir sey yapilmaz ve kullanici
  /// normal secim ekranini gorur.
  void _applyPreset() {
    final category = switch (widget.presetSourceType) {
      'animal' => ListingCategory.animal,
      'vehicle' => ListingCategory.vehicle,
      'field' => ListingCategory.field,
      'stock' => ListingCategory.product,
      _ => null,
    };
    if (category == null) return;

    for (final item in _inventoryItems(category)) {
      if (item.id != widget.presetSourceId) continue;
      _category = category;
      _sourceChosen = true;
      item.apply(this);
      return;
    }
  }

  /// Katalog degeri listede varsa secili yapar, yoksa "Diğer" + serbest metin.
  void _setCatalogValue(
    List<String> items,
    String? value,
    void Function(String? sel) setSel,
    TextEditingController other,
  ) {
    if (value == null || value.isEmpty) {
      setSel(null);
      other.clear();
      return;
    }
    if (items.contains(value)) {
      setSel(value);
      other.clear();
    } else {
      setSel(kMarketOther);
      other.text = value;
    }
  }

  static String _numText(double? v) {
    if (v == null) return '';
    return v == v.truncateToDouble() ? v.toInt().toString() : v.toString();
  }

  double? _d(TextEditingController c) {
    final t = c.text.trim().replaceAll('.', '').replaceAll(',', '.');
    if (t.isEmpty) return null;
    return double.tryParse(t);
  }

  int? _i(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : int.tryParse(t);
  }

  /// Secili katalog degeri, "Diğer" secildiginde (veya katalog bos
  /// oldugunda) serbest metin alani.
  String? _effective(String? sel, TextEditingController other) {
    if (sel == null || sel == kMarketOther) {
      final t = other.text.trim();
      return t.isEmpty ? null : t;
    }
    return sel;
  }

  // ── Envanterden doldurma ──────────────────────────────────

  Future<void> _pickFromInventory(ListingCategory category) async {
    final items = _inventoryItems(category);
    if (items.isEmpty) {
      _toast('Envanterinizde ${category.shortLabel.toLowerCase()} kaydı yok');
      return;
    }

    final chosen = await showModalBottomSheet<_InventoryItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, controller) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Envanterden seç',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: controller,
                itemCount: items.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) => ListTile(
                  leading: Icon(category.icon, color: category.color),
                  title: Text(items[i].title),
                  subtitle: items[i].subtitle == null
                      ? null
                      : Text(items[i].subtitle!),
                  onTap: () => Navigator.pop(context, items[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (chosen == null) return;
    setState(() {
      _category = category;
      _sourceChosen = true;
      chosen.apply(this);
    });
  }

  List<_InventoryItem> _inventoryItems(ListingCategory category) {
    switch (category) {
      case ListingCategory.animal:
        return ref.read(animalsNotifierProvider).map((a) {
          final label = [a.name, a.tagNumber].whereType<String>().join(' · ');
          return _InventoryItem(
            id: a.id,
            title: label.isEmpty ? a.type : label,
            subtitle: [a.type, a.breed].whereType<String>().join(' · '),
            apply: (s) {
              s._sourceType = 'animal';
              s._sourceId = a.id;
              s._title.text = [
                a.breed ?? a.type,
                a.name ?? a.tagNumber,
              ].where((e) => e.trim().isNotEmpty).join(' — ');
              s._setCatalogValue(
                MarketCatalog.animalTypes,
                a.type,
                (sel) => s._animalTypeSel = sel,
                s._animalTypeOther,
              );
              s._breed.text = a.breed ?? '';
              // AnimalGender'i pazara bagimli hale getirmemek icin
              // enum adi uzerinden esleniyor.
              s._gender = a.gender == null
                  ? null
                  : (a.gender!.name == 'male'
                        ? ListingGender.male
                        : ListingGender.female);
              s._ageMonths.text = a.birthDate == null
                  ? ''
                  : _monthsSince(a.birthDate!).toString();
              s._weight.text = _numText(a.weight);
              s._quantity.text = '1';
              s._unit = 'adet';
              if (a.photoUrl != null && a.photoUrl!.isNotEmpty) {
                s._existingPhotos
                  ..clear()
                  ..add(a.photoUrl!);
              }
            },
          );
        }).toList();

      case ListingCategory.vehicle:
        return ref.read(vehiclesNotifierProvider).map((v) {
          return _InventoryItem(
            id: v.id,
            title: '${v.brand} ${v.model}'.trim(),
            subtitle: [
              v.type,
              v.plate,
              if (v.year != null) '${v.year}',
            ].whereType<String>().join(' · '),
            apply: (s) {
              s._sourceType = 'vehicle';
              s._sourceId = v.id;
              s._title.text = [
                if (v.year != null) '${v.year}',
                v.brand,
                v.model,
              ].join(' ').trim();
              s._vehicleTypeSel = MarketCatalog.vehicleTypes.contains(v.type)
                  ? v.type
                  : null;
              s._setCatalogValue(
                MarketCatalog.brandsOf(s._vehicleTypeSel),
                v.brand,
                (sel) => s._brandSel = sel,
                s._brandOther,
              );
              s._model.text = v.model;
              s._year.text = v.year?.toString() ?? '';
              s._km.text = _numText(v.currentKm);
              s._hours.text = _numText(v.workingHours);
              s._enginePower.text = v.enginePower?.toString() ?? '';
              s._fuelType = MarketCatalog.fuelTypes.contains(v.fuelType)
                  ? v.fuelType
                  : null;
              if (v.photoUrl != null && v.photoUrl!.isNotEmpty) {
                s._existingPhotos
                  ..clear()
                  ..add(v.photoUrl!);
              }
            },
          );
        }).toList();

      case ListingCategory.field:
        return ref.read(fieldsNotifierProvider).map((f) {
          return _InventoryItem(
            id: f.id,
            title: f.name,
            subtitle: [
              if (f.areaM2 != null) '${_numText(f.areaM2! / 1000)} dönüm',
              if (f.location != null && f.location!.isNotEmpty) f.location!,
            ].join(' · '),
            apply: (s) {
              s._sourceType = 'field';
              s._sourceId = f.id;
              s._title.text = f.name;
              s._areaDonum.text = f.areaM2 == null
                  ? ''
                  : _numText(f.areaM2! / 1000);
              final parts = <String>[];
              if (f.location != null && f.location!.isNotEmpty) {
                parts.add('Konum: ${f.location}');
              }
              if (f.isPlanted && f.currentCropName != null) {
                parts.add('Ekili ürün: ${f.currentCropName}');
              }
              if (f.notes != null && f.notes!.isNotEmpty) parts.add(f.notes!);
              s._description.text = parts.join('\n');
            },
          );
        }).toList();

      case ListingCategory.product:
        return ref.read(stockNotifierProvider).map((item) {
          return _InventoryItem(
            id: item.id,
            title: item.name,
            subtitle:
                '${item.category} · ${_numText(item.currentQuantity)} ${item.unit}',
            apply: (s) {
              s._sourceType = 'stock';
              s._sourceId = item.id;
              s._title.text = item.name;
              s._productCategorySel =
                  MarketCatalog.productCategories.contains(item.category)
                  ? item.category
                  : null;
              s._setCatalogValue(
                MarketCatalog.productsOf(s._productCategorySel),
                item.name,
                (sel) => s._productNameSel = sel,
                s._productNameOther,
              );
              s._quantity.text = _numText(item.currentQuantity);
              s._unit = kListingUnits.contains(item.unit) ? item.unit : 'kg';
            },
          );
        }).toList();

      case ListingCategory.other:
        return const [];
    }
  }

  static int _monthsSince(DateTime from) {
    final now = DateTime.now();
    var months = (now.year - from.year) * 12 + (now.month - from.month);
    if (now.day < from.day) months -= 1;
    return months < 0 ? 0 : months;
  }

  // ── Fotograf ──────────────────────────────────────────────

  Future<void> _addPhoto() async {
    if (_existingPhotos.length + _newPhotos.length >= _maxPhotos) {
      _toast('En fazla $_maxPhotos fotoğraf ekleyebilirsiniz');
      return;
    }
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Kamera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Galeri'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (picked == null) return;
    setState(() => _newPhotos.add(picked));
  }

  // ── Kaydet ────────────────────────────────────────────────

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_city == null) {
      _toast('İl seçmelisiniz');
      return;
    }

    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      _toast('Oturum bulunamadı');
      return;
    }

    setState(() => _saving = true);
    try {
      final service = ref.read(marketServiceProvider);

      // Yeni fotograflar once Storage'a gider; URL'ler sonra ilana yazilir.
      final urls = <String>[..._existingPhotos];
      final stamp = DateTime.now().millisecondsSinceEpoch;
      for (var i = 0; i < _newPhotos.length; i++) {
        final url = await service.uploadPhoto(
          userId: userId,
          listingId: _listingId,
          fileName: '${stamp}_$i.jpg',
          file: File(_newPhotos[i].path),
        );
        urls.add(url);
      }

      final profile = ref.read(userProfileStreamProvider).value;
      final user = ref.read(currentUserProvider);
      final sellerName = profile?.displayName?.trim().isNotEmpty == true
          ? profile!.displayName!
          : (user?.displayName ?? user?.email ?? 'Satıcı');

      final phone = _phone.text.trim();
      final district = _district.text.trim();

      final listing = ListingModel(
        id: _listingId,
        sellerUserId: userId,
        sellerName: sellerName,
        sellerFarmId: ref.read(activeFarmIdProvider),
        contactPhone: phone.isEmpty ? null : phone,
        category: _category,
        dealType: _dealType,
        status: _status,
        title: _title.text.trim(),
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        price: _d(_price),
        priceNegotiable: _negotiable,
        city: _city!,
        district: district.isEmpty ? null : district,
        photoUrls: urls,
        sourceType: _sourceType,
        sourceId: _sourceId,
        viewCount: _viewCount,
        animalType: _category == ListingCategory.animal
            ? _effective(_animalTypeSel, _animalTypeOther)
            : null,
        breed: _category == ListingCategory.animal
            ? _nullIfEmpty(_breed.text)
            : null,
        gender: _category == ListingCategory.animal ? _gender : null,
        ageMonths: _category == ListingCategory.animal ? _i(_ageMonths) : null,
        weightKg: _category == ListingCategory.animal ? _d(_weight) : null,
        isPregnant: _category == ListingCategory.animal ? _isPregnant : null,
        quantity: _showsQuantity ? _d(_quantity) : null,
        unit: _showsQuantity ? _unit : null,
        vehicleType: _category == ListingCategory.vehicle
            ? _vehicleTypeSel
            : null,
        brand: _category == ListingCategory.vehicle
            ? _effective(_brandSel, _brandOther)
            : null,
        model: _category == ListingCategory.vehicle
            ? _nullIfEmpty(_model.text)
            : null,
        year: _category == ListingCategory.vehicle ? _i(_year) : null,
        km: _category == ListingCategory.vehicle ? _d(_km) : null,
        workingHours: _category == ListingCategory.vehicle ? _d(_hours) : null,
        fuelType: _category == ListingCategory.vehicle ? _fuelType : null,
        enginePower: _category == ListingCategory.vehicle
            ? _i(_enginePower)
            : null,
        areaM2: _category == ListingCategory.field
            ? (_d(_areaDonum) == null ? null : _d(_areaDonum)! * 1000)
            : null,
        irrigated: _category == ListingCategory.field ? _irrigated : null,
        productCategory: _category == ListingCategory.product
            ? _productCategorySel
            : null,
        productName: _category == ListingCategory.product
            ? _effective(_productNameSel, _productNameOther)
            : null,
        createdAt: _createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (_isEditing) {
        await service.update(listing);
      } else {
        await service.create(listing);
      }

      // Sonraki ilanda tekrar yazmasin.
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(_prefsCity, _city!);
      await prefs.setString(_prefsDistrict, district);
      await prefs.setString(_prefsPhone, phone);

      if (!mounted) return;
      Navigator.of(context).pop();
      _toast(_isEditing ? 'İlan güncellendi' : 'İlan yayınlandı');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _toast('İlan kaydedilemedi: $e');
    }
  }

  String? _nullIfEmpty(String s) => s.trim().isEmpty ? null : s.trim();

  bool get _showsQuantity =>
      _category == ListingCategory.animal ||
      _category == ListingCategory.product ||
      _category == ListingCategory.other;

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // ── Arayuz ────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (!_isEditing && !_presetTried && widget.presetSourceId != null) {
      _presetTried = true;
      _applyPreset();
    }

    if (_isEditing && !_loaded) {
      final existing = ref.watch(marketListingProvider(widget.listingId!));
      if (existing != null) {
        _loaded = true;
        _applyListing(existing);
      }
    }

    if (_isEditing && !_loaded) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('İlanı Düzenle')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'İlanı Düzenle' : 'İlan Ver'),
        actions: [
          if (_sourceChosen)
            TextButton(
              onPressed: _saving ? null : _save,
              child: Text(_isEditing ? 'Kaydet' : 'Yayınla'),
            ),
        ],
      ),
      body: _saving
          ? const Center(child: CircularProgressIndicator())
          : _sourceChosen
          ? _form()
          : _sourcePicker(),
    );
  }

  Widget _sourcePicker() {
    // Sayilar envanter yuklendikce guncellensin: `_inventoryItems` icinde
    // `ref.read` kullanildigi icin izleme burada yapiliyor.
    ref.watch(animalsNotifierProvider);
    ref.watch(vehiclesNotifierProvider);
    ref.watch(fieldsNotifierProvider);
    ref.watch(stockNotifierProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'İlanı envanterinizden oluşturun',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Seçtiğiniz kaydın bilgileri ilana otomatik aktarılır; '
          'sonra düzenleyebilirsiniz.',
          style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        for (final c in [
          ListingCategory.animal,
          ListingCategory.vehicle,
          ListingCategory.field,
          ListingCategory.product,
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SourceTile(
              category: c,
              count: _inventoryItems(c).length,
              onTap: () => _pickFromInventory(c),
            ),
          ),
        const Divider(height: 32),
        OutlinedButton.icon(
          onPressed: () => setState(() {
            _sourceChosen = true;
            _category = ListingCategory.other;
          }),
          icon: const Icon(Icons.edit_note_rounded),
          label: const Text('Envanterde olmayan bir şey sat'),
        ),
      ],
    );
  }

  Widget _form() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _photoStrip(),
          const SizedBox(height: 16),
          _FieldGroup(
            title: 'İlan',
            children: [
              DropdownButtonFormField<ListingCategory>(
                value: _category,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  prefixIcon: Icon(Icons.category_rounded),
                ),
                items: [
                  for (final c in ListingCategory.values)
                    DropdownMenuItem(value: c, child: Text(c.label)),
                ],
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 12),
              _SegmentedRow<ListingDealType>(
                value: _dealType,
                options: [for (final d in ListingDealType.values) (d, d.label)],
                onChanged: (v) => setState(() => _dealType = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Başlık *',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
                validator: (v) =>
                    (v == null || v.trim().length < 3) ? 'Başlık girin' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _price,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: InputDecoration(
                  labelText: _dealType == ListingDealType.rent
                      ? 'Kira bedeli (₺)'
                      : 'Fiyat (₺)',
                  prefixIcon: const Icon(Icons.payments_rounded),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Pazarlık payı var',
                  style: TextStyle(fontSize: 14),
                ),
                value: _negotiable,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _negotiable = v),
              ),
            ],
          ),
          _FieldGroup(
            title: 'Yer ve iletişim',
            children: [
              DropdownButtonFormField<String>(
                value: _city,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'İl *',
                  prefixIcon: Icon(Icons.location_city_rounded),
                ),
                items: [
                  for (final p in TurkeyLocations.provinces)
                    DropdownMenuItem(value: p, child: Text(p)),
                ],
                onChanged: (v) => setState(() => _city = v),
                validator: (v) => v == null ? 'İl seçin' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _district,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'İlçe / Köy',
                  prefixIcon: Icon(Icons.place_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'İletişim telefonu',
                  helperText: 'İlanı görenler bu numarayı görür',
                  prefixIcon: Icon(Icons.call_rounded),
                ),
              ),
            ],
          ),
          if (_category == ListingCategory.animal) _animalGroup(),
          if (_category == ListingCategory.vehicle) _vehicleGroup(),
          if (_category == ListingCategory.field) _fieldGroup(),
          if (_category == ListingCategory.product) _productGroup(),
          if (_showsQuantity) _quantityGroup(),
          _FieldGroup(
            title: 'Açıklama',
            children: [
              TextFormField(
                controller: _description,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Durumu, geçmişi, teslim şekli...',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _save,
              child: Text(_isEditing ? 'Kaydet' : 'İlanı Yayınla'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoStrip() {
    final total = _existingPhotos.length + _newPhotos.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fotoğraflar ($total/$_maxPhotos)',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 92,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (var i = 0; i < _existingPhotos.length; i++)
                _photoTile(
                  child: CachedNetworkImage(
                    imageUrl: _existingPhotos[i],
                    fit: BoxFit.cover,
                    width: 92,
                    height: 92,
                  ),
                  onRemove: () => setState(() => _existingPhotos.removeAt(i)),
                ),
              for (var i = 0; i < _newPhotos.length; i++)
                _photoTile(
                  child: Image.file(
                    File(_newPhotos[i].path),
                    fit: BoxFit.cover,
                    width: 92,
                    height: 92,
                  ),
                  onRemove: () => setState(() => _newPhotos.removeAt(i)),
                ),
              if (total < _maxPhotos)
                GestureDetector(
                  onTap: _addPhoto,
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_a_photo_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Ekle',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _photoTile({required Widget child, required VoidCallback onRemove}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: child),
          Positioned(
            top: 2,
            right: 2,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 13,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _animalGroup() => _FieldGroup(
    title: 'Hayvan bilgileri',
    children: [
      _PickerWithOther(
        label: 'Tür',
        icon: Icons.category_rounded,
        items: MarketCatalog.animalTypes,
        selected: _animalTypeSel,
        otherController: _animalTypeOther,
        onChanged: (v) => setState(() => _animalTypeSel = v),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _breed,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Cins',
          prefixIcon: Icon(Icons.pets_rounded),
        ),
      ),
      const SizedBox(height: 12),
      _SegmentedRow<ListingGender?>(
        value: _gender,
        options: const [
          (null, 'Belirtilmedi'),
          (ListingGender.female, 'Dişi'),
          (ListingGender.male, 'Erkek'),
        ],
        onChanged: (v) => setState(() => _gender = v),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _ageMonths,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Yaş (ay)'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: _weight,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(labelText: 'Ağırlık (kg)'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      _SegmentedRow<bool?>(
        value: _isPregnant,
        options: const [
          (null, 'Gebelik belirtilmedi'),
          (true, 'Gebe'),
          (false, 'Gebe değil'),
        ],
        onChanged: (v) => setState(() => _isPregnant = v),
      ),
    ],
  );

  Widget _vehicleGroup() => _FieldGroup(
    title: 'Araç bilgileri',
    children: [
      DropdownButtonFormField<String>(
        value: _vehicleTypeSel,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Tür',
          prefixIcon: Icon(Icons.agriculture_rounded),
        ),
        items: [
          for (final t in MarketCatalog.vehicleTypes)
            DropdownMenuItem(value: t, child: Text(t)),
        ],
        onChanged: (v) => setState(() {
          _vehicleTypeSel = v;
          _brandSel = null;
          _brandOther.clear();
        }),
      ),
      const SizedBox(height: 12),
      _PickerWithOther(
        label: 'Marka',
        icon: Icons.branding_watermark_rounded,
        items: MarketCatalog.brandsOf(_vehicleTypeSel),
        selected: _brandSel,
        otherController: _brandOther,
        onChanged: (v) => setState(() => _brandSel = v),
        // Katalogda markasi olmayan turler var (ör. Kamyonet);
        // o zaman kullanici markayi elle yazar.
        emptyIsFreeText: true,
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _model,
        decoration: const InputDecoration(labelText: 'Model'),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _year,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Yıl'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: _enginePower,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Güç (HP)'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _km,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(labelText: 'Kilometre'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: _hours,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(labelText: 'Çalışma saati'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: _fuelType,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Yakıt',
          prefixIcon: Icon(Icons.local_gas_station_rounded),
        ),
        items: [
          for (final f in MarketCatalog.fuelTypes)
            DropdownMenuItem(value: f, child: Text(f)),
        ],
        onChanged: (v) => setState(() => _fuelType = v),
      ),
    ],
  );

  Widget _fieldGroup() => _FieldGroup(
    title: 'Tarla bilgileri',
    children: [
      TextFormField(
        controller: _areaDonum,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
        decoration: const InputDecoration(
          labelText: 'Alan (dönüm)',
          prefixIcon: Icon(Icons.square_foot_rounded),
        ),
      ),
      const SizedBox(height: 12),
      _SegmentedRow<bool?>(
        value: _irrigated,
        options: const [
          (null, 'Belirtilmedi'),
          (true, 'Sulu'),
          (false, 'Kuru'),
        ],
        onChanged: (v) => setState(() => _irrigated = v),
      ),
    ],
  );

  Widget _productGroup() => _FieldGroup(
    title: 'Ürün bilgileri',
    children: [
      DropdownButtonFormField<String>(
        value: _productCategorySel,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Ürün cinsi',
          prefixIcon: Icon(Icons.category_rounded),
        ),
        items: [
          for (final c in MarketCatalog.productCategories)
            DropdownMenuItem(value: c, child: Text(c)),
        ],
        onChanged: (v) => setState(() {
          _productCategorySel = v;
          _productNameSel = null;
          _productNameOther.clear();
        }),
      ),
      const SizedBox(height: 12),
      _PickerWithOther(
        label: 'Ürün',
        icon: Icons.grass_rounded,
        items: MarketCatalog.productsOf(_productCategorySel),
        selected: _productNameSel,
        otherController: _productNameOther,
        onChanged: (v) => setState(() => _productNameSel = v),
        emptyIsFreeText: true,
      ),
    ],
  );

  Widget _quantityGroup() => _FieldGroup(
    title: 'Miktar',
    children: [
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _quantity,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(labelText: 'Miktar'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<String>(
              value: _unit,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Birim'),
              items: [
                for (final u in kListingUnits)
                  DropdownMenuItem(value: u, child: Text(u)),
              ],
              onChanged: (v) => setState(() => _unit = v),
            ),
          ),
        ],
      ),
    ],
  );
}

// ── Yardimci parcalar ───────────────────────────────────────

class _InventoryItem {
  _InventoryItem({
    required this.id,
    required this.title,
    this.subtitle,
    required this.apply,
  });

  final String id;
  final String title;
  final String? subtitle;
  final void Function(_MarketFormPageState state) apply;
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.category,
    required this.count,
    required this.onTap,
  });

  final ListingCategory category;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: category.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(category.icon, color: category.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      count == 0 ? 'Kayıt yok' : '$count kayıt',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldGroup extends StatelessWidget {
  const _FieldGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Katalogdan secim + "Diğer" secilince serbest metin.
class _PickerWithOther extends StatelessWidget {
  const _PickerWithOther({
    required this.label,
    required this.items,
    required this.selected,
    required this.otherController,
    required this.onChanged,
    this.icon,
    this.emptyIsFreeText = false,
  });

  final String label;
  final List<String> items;
  final String? selected;
  final TextEditingController otherController;
  final ValueChanged<String?> onChanged;
  final IconData? icon;

  /// Katalog bos oldugunda (ör. "Yem" kategorisinin urun listesi yok)
  /// dogrudan serbest metin alani goster.
  final bool emptyIsFreeText;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      if (!emptyIsFreeText) {
        return InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: icon == null ? null : Icon(icon),
          ),
          child: const Text(
            'Önce tür seçin',
            style: TextStyle(fontSize: 13, color: AppColors.textTertiary),
          ),
        );
      }
      return TextFormField(
        controller: otherController,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: icon == null ? null : Icon(icon),
        ),
      );
    }

    final all = <String>[...items];
    if (!all.contains(kMarketOther)) all.add(kMarketOther);
    if (selected != null && !all.contains(selected)) all.insert(0, selected!);

    return Column(
      children: [
        DropdownButtonFormField<String>(
          value: selected,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: icon == null ? null : Icon(icon),
          ),
          items: [
            for (final i in all) DropdownMenuItem(value: i, child: Text(i)),
          ],
          onChanged: onChanged,
        ),
        if (selected == kMarketOther) ...[
          const SizedBox(height: 10),
          TextFormField(
            controller: otherController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: '$label (elle yazın)'),
          ),
        ],
      ],
    );
  }
}

/// Kucuk secim satiri — 2-3 secenek icin acilir liste yerine.
class _SegmentedRow<T> extends StatelessWidget {
  const _SegmentedRow({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (v, label) in options)
          ChoiceChip(
            label: Text(label),
            selected: v == value,
            showCheckmark: false,
            backgroundColor: AppColors.white,
            selectedColor: AppColors.primarySurface,
            side: BorderSide(
              color: v == value ? AppColors.primary : AppColors.border,
            ),
            labelStyle: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: v == value ? AppColors.primary : AppColors.textSecondary,
            ),
            onSelected: (_) => onChanged(v),
          ),
      ],
    );
  }
}
