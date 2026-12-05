import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../domain/entities/listing.dart';
import '../providers/market_provider.dart';
import '../widgets/listing_card.dart';

class MyListingsPage extends ConsumerWidget {
  const MyListingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myListingsProvider);
    final listings = async.value ?? const [];

    final active = listings
        .where((l) => l.status == ListingStatus.active)
        .toList();
    final closed = listings
        .where((l) => l.status != ListingStatus.active)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('İlanlarım')),
      body: async.isLoading && listings.isEmpty
          ? const AppLoadingState()
          : listings.isEmpty
          ? AppEmptyState(
              icon: Icons.sell_rounded,
              title: 'Henüz ilan vermediniz',
              subtitle:
                  'Envanterinizdeki bir kaydı seçip '
                  'dakikalar içinde ilana koyabilirsiniz',
              actionLabel: 'İlan Ver',
              onAction: () => context.push(AppRoutes.marketAdd),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                if (active.isNotEmpty) ...[
                  _header('Yayında (${active.length})'),
                  for (final l in active)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ListingCard(
                        listing: l,
                        showStatus: true,
                        onTap: () =>
                            context.push('${AppRoutes.market}/detail/${l.id}'),
                      ),
                    ),
                ],
                if (closed.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _header('Kapanmış (${closed.length})'),
                  for (final l in closed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Opacity(
                        opacity: 0.65,
                        child: ListingCard(
                          listing: l,
                          showStatus: true,
                          onTap: () => context.push(
                            '${AppRoutes.market}/detail/${l.id}',
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.marketAdd),
        icon: const Icon(Icons.add_rounded),
        label: const Text('İlan Ver'),
      ),
    );
  }

  Widget _header(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.textSecondary,
      ),
    ),
  );
}
