import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../domain/entities/listing.dart';
import '../providers/market_provider.dart';
import '../widgets/listing_card.dart';
import '../widgets/market_filter_sheet.dart';

class MarketListPage extends ConsumerStatefulWidget {
  const MarketListPage({super.key});

  @override
  ConsumerState<MarketListPage> createState() => _MarketListPageState();
}

class _MarketListPageState extends ConsumerState<MarketListPage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(marketFilterProvider).query;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _mutate(void Function(MarketFilter f) change) {
    final next = ref.read(marketFilterProvider).copy();
    change(next);
    ref.read(marketFilterProvider.notifier).state = next;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(marketListingsProvider);
    final filter = ref.watch(marketFilterProvider);
    final listings = ref.watch(filteredListingsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Pazar'),
        actions: [
          IconButton(
            tooltip: 'İlanlarım',
            icon: const Icon(Icons.inventory_rounded),
            onPressed: () => context.push(AppRoutes.myListings),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: (v) => _mutate((f) => f.query = v),
                    decoration: InputDecoration(
                      hintText: 'İlan ara...',
                      isDense: true,
                      filled: true,
                      fillColor: AppColors.white,
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                _mutate((f) => f.query = '');
                              },
                            ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _FilterButton(
                  count: filter.activeCount,
                  onTap: () => MarketFilterSheet.show(context),
                ),
              ],
            ),
          ),
          _CategoryBar(
            selected: filter.category,
            onSelected: (c) => _mutate((f) {
              f.category = c;
              f.clearCategorySpecific();
            }),
          ),
          if (filter.activeCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Row(
                children: [
                  Text(
                    '${listings.length} ilan',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _mutate((f) {
                      final q = f.query;
                      final sort = f.sort;
                      f
                        ..category = null
                        ..dealType = null
                        ..city = null
                        ..district = null
                        ..minPrice = null
                        ..maxPrice = null
                        ..onlyWithPhoto = false
                        ..query = q
                        ..sort = sort;
                      f.clearCategorySpecific();
                    }),
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                    label: const Text(
                      'Filtreleri temizle',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: switch (async) {
              AsyncError(:final error) => AppErrorState(message: '$error'),
              AsyncLoading() when async.value == null => const AppLoadingState(
                message: 'İlanlar yükleniyor...',
              ),
              _ =>
                listings.isEmpty
                    ? AppEmptyState(
                        icon: Icons.storefront_rounded,
                        title: filter.activeCount > 0 || filter.query.isNotEmpty
                            ? 'Aramanıza uygun ilan yok'
                            : 'Henüz ilan yok',
                        subtitle:
                            filter.activeCount > 0 || filter.query.isNotEmpty
                            ? 'Filtreleri gevşetip tekrar deneyin'
                            : 'Envanterinizdeki hayvan, araç, tarla veya '
                                  'ürünleri ilana koyarak başlayın',
                        actionLabel: 'İlan Ver',
                        onAction: () => context.push(AppRoutes.marketAdd),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                        itemCount: listings.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final l = listings[i];
                          return ListingCard(
                            listing: l,
                            onTap: () => context.push(
                              '${AppRoutes.market}/detail/${l.id}',
                            ),
                          );
                        },
                      ),
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.marketAdd),
        icon: const Icon(Icons.add_rounded),
        label: const Text('İlan Ver'),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: count > 0 ? AppColors.primary : AppColors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: count > 0 ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.tune_rounded,
                size: 20,
                color: count > 0 ? AppColors.white : AppColors.textSecondary,
              ),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({required this.selected, required this.onSelected});

  final ListingCategory? selected;
  final ValueChanged<ListingCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    final items = <(ListingCategory?, String, IconData)>[
      (null, 'Tümü', Icons.grid_view_rounded),
      for (final c in ListingCategory.values) (c, c.shortLabel, c.icon),
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (value, label, icon) = items[i];
          final isSelected = value == selected;
          return GestureDetector(
            onTap: () => onSelected(value),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 15,
                    color: isSelected
                        ? AppColors.white
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppColors.white
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
