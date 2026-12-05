import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/turkey_locations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/listing.dart';
import '../../domain/market_catalog.dart';
import '../providers/market_provider.dart';

/// Pazar filtre ekrani. Kullanici "Uygula" diyene kadar hicbir degisiklik
/// listeye yansimaz: butun duzenleme filtrenin bir kopyasi uzerinde yapilir.
class MarketFilterSheet extends ConsumerStatefulWidget {
  const MarketFilterSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const MarketFilterSheet(),
    );
  }

  @override
  ConsumerState<MarketFilterSheet> createState() => _MarketFilterSheetState();
}

class _MarketFilterSheetState extends ConsumerState<MarketFilterSheet> {
  late MarketFilter _f;

  final _district = TextEditingController();
  final _minPrice = TextEditingController();
  final _maxPrice = TextEditingController();
  final _breed = TextEditingController();
  final _minAge = TextEditingController();
  final _maxAge = TextEditingController();
  final _minYear = TextEditingController();
  final _maxYear = TextEditingController();
  final _minKm = TextEditingController();
  final _maxKm = TextEditingController();
  final _minHours = TextEditingController();
  final _maxHours = TextEditingController();
  final _minArea = TextEditingController();
  final _maxArea = TextEditingController();
  final _productName = TextEditingController();

  @override
  void initState() {
    super.initState();
    _f = ref.read(marketFilterProvider).copy();
    _district.text = _f.district ?? '';
    _minPrice.text = _numText(_f.minPrice);
    _maxPrice.text = _numText(_f.maxPrice);
    _breed.text = _f.breed ?? '';
    _minAge.text = _intText(_f.minAgeMonths);
    _maxAge.text = _intText(_f.maxAgeMonths);
    _minYear.text = _intText(_f.minYear);
    _maxYear.text = _intText(_f.maxYear);
    _minKm.text = _numText(_f.minKm);
    _maxKm.text = _numText(_f.maxKm);
    _minHours.text = _numText(_f.minHours);
    _maxHours.text = _numText(_f.maxHours);
    _minArea.text = _numText(_f.minAreaDonum);
    _maxArea.text = _numText(_f.maxAreaDonum);
    _productName.text = _f.productName ?? '';
  }

  @override
  void dispose() {
    for (final c in [
      _district,
      _minPrice,
      _maxPrice,
      _breed,
      _minAge,
      _maxAge,
      _minYear,
      _maxYear,
      _minKm,
      _maxKm,
      _minHours,
      _maxHours,
      _minArea,
      _maxArea,
      _productName,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _numText(double? v) {
    if (v == null) return '';
    return v == v.truncateToDouble() ? v.toInt().toString() : v.toString();
  }

  static String _intText(int? v) => v?.toString() ?? '';

  double? _d(TextEditingController c) {
    final t = c.text.trim().replaceAll('.', '').replaceAll(',', '.');
    if (t.isEmpty) return null;
    return double.tryParse(t);
  }

  int? _i(TextEditingController c) {
    final t = c.text.trim();
    if (t.isEmpty) return null;
    return int.tryParse(t);
  }

  void _apply() {
    final d = _district.text.trim();
    _f.district = d.isEmpty ? null : d;
    _f.minPrice = _d(_minPrice);
    _f.maxPrice = _d(_maxPrice);

    final breed = _breed.text.trim();
    _f.breed = breed.isEmpty ? null : breed;
    _f.minAgeMonths = _i(_minAge);
    _f.maxAgeMonths = _i(_maxAge);

    _f.minYear = _i(_minYear);
    _f.maxYear = _i(_maxYear);
    _f.minKm = _d(_minKm);
    _f.maxKm = _d(_maxKm);
    _f.minHours = _d(_minHours);
    _f.maxHours = _d(_maxHours);

    _f.minAreaDonum = _d(_minArea);
    _f.maxAreaDonum = _d(_maxArea);

    final pn = _productName.text.trim();
    _f.productName = pn.isEmpty ? null : pn;

    ref.read(marketFilterProvider.notifier).state = _f;
    Navigator.pop(context);
  }

  void _clearAll() {
    setState(() {
      final sort = _f.sort;
      final query = _f.query;
      _f = MarketFilter()
        ..sort = sort
        ..query = query;
      for (final c in [
        _district,
        _minPrice,
        _maxPrice,
        _breed,
        _minAge,
        _maxAge,
        _minYear,
        _maxYear,
        _minKm,
        _maxKm,
        _minHours,
        _maxHours,
        _minArea,
        _maxArea,
        _productName,
      ]) {
        c.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final districts = ref.watch(marketDistrictsProvider(_f.city));

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Column(
          children: [
            _handle(),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  _Section(
                    title: 'Kategori',
                    child: _ChipWrap<ListingCategory?>(
                      value: _f.category,
                      options: [
                        const _Opt(null, 'Tümü'),
                        for (final c in ListingCategory.values)
                          _Opt(c, c.shortLabel),
                      ],
                      onChanged: (v) => setState(() {
                        _f.category = v;
                        _f.clearCategorySpecific();
                        _breed.clear();
                        _minAge.clear();
                        _maxAge.clear();
                        _minYear.clear();
                        _maxYear.clear();
                        _minKm.clear();
                        _maxKm.clear();
                        _minHours.clear();
                        _maxHours.clear();
                        _minArea.clear();
                        _maxArea.clear();
                        _productName.clear();
                      }),
                    ),
                  ),
                  _Section(
                    title: 'İlan Tipi',
                    child: _ChipWrap<ListingDealType?>(
                      value: _f.dealType,
                      options: [
                        const _Opt(null, 'Tümü'),
                        for (final d in ListingDealType.values)
                          _Opt(d, d.label),
                      ],
                      onChanged: (v) => setState(() => _f.dealType = v),
                    ),
                  ),
                  _Section(
                    title: 'Yer',
                    child: Column(
                      children: [
                        _Dropdown<String>(
                          label: 'İl',
                          icon: Icons.location_city_rounded,
                          value: _f.city,
                          items: TurkeyLocations.provinces,
                          nullLabel: 'Tüm iller',
                          onChanged: (v) => setState(() {
                            _f.city = v;
                            _f.district = null;
                            _district.clear();
                          }),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _district,
                          decoration: const InputDecoration(
                            labelText: 'İlçe / Köy',
                            prefixIcon: Icon(Icons.place_rounded),
                          ),
                        ),
                        if (districts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final d in districts.take(12))
                                  ActionChip(
                                    label: Text(
                                      d,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    backgroundColor: AppColors.white,
                                    side: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                    onPressed: () =>
                                        setState(() => _district.text = d),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _Section(
                    title: 'Fiyat (₺)',
                    child: _RangeRow(
                      minController: _minPrice,
                      maxController: _maxPrice,
                      minLabel: 'En az',
                      maxLabel: 'En çok',
                    ),
                  ),
                  if (_f.category == ListingCategory.animal) _animalSection(),
                  if (_f.category == ListingCategory.vehicle) _vehicleSection(),
                  if (_f.category == ListingCategory.field) _fieldSection(),
                  if (_f.category == ListingCategory.product) _productSection(),
                  _Section(
                    title: 'Sıralama',
                    child: _ChipWrap<MarketSort>(
                      value: _f.sort,
                      options: [
                        for (final s in MarketSort.values) _Opt(s, s.label),
                      ],
                      onChanged: (v) => setState(() => _f.sort = v),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Sadece fotoğraflı ilanlar',
                      style: TextStyle(fontSize: 14),
                    ),
                    value: _f.onlyWithPhoto,
                    activeColor: AppColors.primary,
                    onChanged: (v) => setState(() => _f.onlyWithPhoto = v),
                  ),
                ],
              ),
            ),
            _footer(),
          ],
        ),
      ),
    );
  }

  Widget _handle() => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 6),
    child: Column(
      children: [
        Container(
          width: 42,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Text(
                'Filtrele',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              TextButton(onPressed: _clearAll, child: const Text('Temizle')),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _footer() => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(onPressed: _apply, child: const Text('Uygula')),
      ),
    ),
  );

  Widget _animalSection() => _Section(
    title: 'Hayvan',
    child: Column(
      children: [
        _Dropdown<String>(
          label: 'Tür',
          icon: Icons.category_rounded,
          value: _f.animalType,
          items: MarketCatalog.animalTypes,
          nullLabel: 'Tüm türler',
          onChanged: (v) => setState(() => _f.animalType = v),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _breed,
          decoration: const InputDecoration(
            labelText: 'Cins (ör. Simental)',
            prefixIcon: Icon(Icons.pets_rounded),
          ),
        ),
        const SizedBox(height: 10),
        _ChipWrap<ListingGender?>(
          value: _f.gender,
          options: [
            const _Opt(null, 'Tümü'),
            for (final g in ListingGender.values) _Opt(g, g.label),
          ],
          onChanged: (v) => setState(() => _f.gender = v),
        ),
        const SizedBox(height: 10),
        _RangeRow(
          minController: _minAge,
          maxController: _maxAge,
          minLabel: 'En az yaş (ay)',
          maxLabel: 'En çok yaş (ay)',
          integerOnly: true,
        ),
      ],
    ),
  );

  Widget _vehicleSection() => _Section(
    title: 'Araç & Makine',
    child: Column(
      children: [
        _Dropdown<String>(
          label: 'Tür',
          icon: Icons.agriculture_rounded,
          value: _f.vehicleType,
          items: MarketCatalog.vehicleTypes,
          nullLabel: 'Tüm türler',
          onChanged: (v) => setState(() {
            _f.vehicleType = v;
            _f.brand = null;
          }),
        ),
        const SizedBox(height: 10),
        _Dropdown<String>(
          label: 'Marka',
          icon: Icons.branding_watermark_rounded,
          value: _f.brand,
          items: MarketCatalog.brandsOf(_f.vehicleType),
          nullLabel: 'Tüm markalar',
          emptyHint: 'Önce tür seçin',
          onChanged: (v) => setState(() => _f.brand = v),
        ),
        const SizedBox(height: 10),
        _Dropdown<String>(
          label: 'Yakıt',
          icon: Icons.local_gas_station_rounded,
          value: _f.fuelType,
          items: MarketCatalog.fuelTypes,
          nullLabel: 'Tümü',
          onChanged: (v) => setState(() => _f.fuelType = v),
        ),
        const SizedBox(height: 10),
        _RangeRow(
          minController: _minYear,
          maxController: _maxYear,
          minLabel: 'En eski yıl',
          maxLabel: 'En yeni yıl',
          integerOnly: true,
        ),
        const SizedBox(height: 10),
        _RangeRow(
          minController: _minKm,
          maxController: _maxKm,
          minLabel: 'En az km',
          maxLabel: 'En çok km',
        ),
        const SizedBox(height: 10),
        _RangeRow(
          minController: _minHours,
          maxController: _maxHours,
          minLabel: 'En az saat',
          maxLabel: 'En çok saat',
        ),
      ],
    ),
  );

  Widget _fieldSection() => _Section(
    title: 'Tarla & Arazi',
    child: Column(
      children: [
        _RangeRow(
          minController: _minArea,
          maxController: _maxArea,
          minLabel: 'En az dönüm',
          maxLabel: 'En çok dönüm',
        ),
        const SizedBox(height: 10),
        _ChipWrap<bool?>(
          value: _f.irrigated,
          options: const [
            _Opt(null, 'Tümü'),
            _Opt(true, 'Sulu'),
            _Opt(false, 'Kuru'),
          ],
          onChanged: (v) => setState(() => _f.irrigated = v),
        ),
      ],
    ),
  );

  Widget _productSection() => _Section(
    title: 'Ürün & Yem',
    child: Column(
      children: [
        _Dropdown<String>(
          label: 'Ürün cinsi',
          icon: Icons.category_rounded,
          value: _f.productCategory,
          items: MarketCatalog.productCategories,
          nullLabel: 'Tümü',
          onChanged: (v) => setState(() => _f.productCategory = v),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _productName,
          decoration: const InputDecoration(
            labelText: 'Ürün adı (ör. Buğday)',
            prefixIcon: Icon(Icons.grass_rounded),
          ),
        ),
      ],
    ),
  );
}

// ── Yardimci parcalar ───────────────────────────────────────

class _Opt<T> {
  const _Opt(this.value, this.label);
  final T value;
  final String label;
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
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
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _ChipWrap<T> extends StatelessWidget {
  const _ChipWrap({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<_Opt<T>> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          ChoiceChip(
            label: Text(o.label),
            selected: o.value == value,
            labelStyle: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: o.value == value
                  ? AppColors.primary
                  : AppColors.textSecondary,
            ),
            backgroundColor: AppColors.white,
            selectedColor: AppColors.primarySurface,
            side: BorderSide(
              color: o.value == value ? AppColors.primary : AppColors.border,
            ),
            showCheckmark: false,
            onSelected: (_) => onChanged(o.value),
          ),
      ],
    );
  }
}

/// `null` secenegi olan acilir liste. Mevcut deger listede yoksa
/// (eski kayitlardan gelen bir deger olabilir) listeye eklenir, aksi halde
/// `DropdownButton` hata verir.
class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.icon,
    this.nullLabel = 'Seçiniz',
    this.emptyHint,
  });

  final String label;
  final T? value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final IconData? icon;
  final String nullLabel;
  final String? emptyHint;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty && emptyHint != null) {
      return InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: icon == null ? null : Icon(icon),
        ),
        child: Text(
          emptyHint!,
          style: const TextStyle(fontSize: 13, color: AppColors.textTertiary),
        ),
      );
    }

    final all = <T>[...items];
    if (value != null && !all.contains(value)) all.insert(0, value as T);

    return DropdownButtonFormField<T?>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon),
      ),
      items: [
        DropdownMenuItem<T?>(
          value: null,
          child: Text(
            nullLabel,
            style: const TextStyle(color: AppColors.textTertiary),
          ),
        ),
        for (final i in all)
          DropdownMenuItem<T?>(value: i, child: Text(i.toString())),
      ],
      onChanged: onChanged,
    );
  }
}

class _RangeRow extends StatelessWidget {
  const _RangeRow({
    required this.minController,
    required this.maxController,
    required this.minLabel,
    required this.maxLabel,
    this.integerOnly = false,
  });

  final TextEditingController minController;
  final TextEditingController maxController;
  final String minLabel;
  final String maxLabel;
  final bool integerOnly;

  @override
  Widget build(BuildContext context) {
    final formatters = <TextInputFormatter>[
      FilteringTextInputFormatter.allow(
        integerOnly ? RegExp(r'[0-9]') : RegExp(r'[0-9.,]'),
      ),
    ];
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: minController,
            keyboardType: TextInputType.number,
            inputFormatters: formatters,
            decoration: InputDecoration(labelText: minLabel),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: maxController,
            keyboardType: TextInputType.number,
            inputFormatters: formatters,
            decoration: InputDecoration(labelText: maxLabel),
          ),
        ),
      ],
    );
  }
}
