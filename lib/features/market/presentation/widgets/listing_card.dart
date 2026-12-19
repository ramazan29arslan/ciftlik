import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/utils/date_utils.dart';
import '../../data/models/listing_model.dart';
import '../../domain/entities/listing.dart';
import '../../../../core/utils/farm_icons.dart';

class ListingCard extends StatelessWidget {
  const ListingCard({
    super.key,
    required this.listing,
    required this.onTap,
    this.showStatus = false,
  });

  final ListingModel listing;
  final VoidCallback onTap;

  /// "Kendi ilanlarim" ekraninda satildi/kaldirildi rozetini goster.
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    final highlights = listing.highlights;

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderLight),
          ),
          // IntrinsicHeight olmadan Row dikeyde sinirsiz kaliyor ve
          // CrossAxisAlignment.stretch cocuklara h=Infinity veriyor.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Thumb(listing: listing),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                listing.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            if (showStatus &&
                                listing.status != ListingStatus.active) ...[
                              const SizedBox(width: 6),
                              _StatusBadge(status: listing.status),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (highlights.isNotEmpty)
                          Text(
                            highlights.join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                              height: 1.3,
                            ),
                          ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                CurrencyUtils.formatPrice(listing.price),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: listing.price == null ? 11.5 : 15,
                                  fontWeight: FontWeight.w700,
                                  color: listing.price == null
                                      ? AppColors.textTertiary
                                      : AppColors.primary,
                                ),
                              ),
                            ),
                            if (listing.priceNegotiable)
                              const Padding(
                                padding: EdgeInsets.only(left: 6),
                                child: Text(
                                  'Pazarlıklı',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.place_rounded,
                              size: 12,
                              color: AppColors.textTertiary,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                listing.locationText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ),
                            Text(
                              AppDateUtils.formatRelative(listing.createdAt),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.listing});

  final ListingModel listing;

  @override
  Widget build(BuildContext context) {
    final url = listing.photoUrls.isNotEmpty ? listing.photoUrls.first : null;
    final color = listing.category.color;

    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
      child: SizedBox(
        width: 104,
        height: 116,
        child: url == null
            ? Container(
                color: color.withOpacity(0.10),
                child: Center(
                  child: FarmIconImage(
                    asset: listing.iconAsset,
                    yedek: listing.category.icon,
                    size: 64,
                    yedekRenk: color,
                  ),
                ),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    placeholder: (_, __) =>
                        Container(color: AppColors.surfaceVariant),
                    errorWidget: (_, __, ___) => Container(
                      color: color.withOpacity(0.10),
                      child: Center(
                        child: FarmIconImage(
                          asset: listing.iconAsset,
                          yedek: listing.category.icon,
                          size: 64,
                          yedekRenk: color,
                        ),
                      ),
                    ),
                  ),
                  if (listing.photoUrls.length > 1)
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.photo_library_rounded,
                              size: 9,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${listing.photoUrls.length}',
                              style: const TextStyle(
                                fontSize: 9,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final ListingStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      ListingStatus.active => (AppColors.successLight, AppColors.success),
      ListingStatus.sold => (AppColors.infoLight, AppColors.info),
      ListingStatus.removed => (AppColors.errorLight, AppColors.error),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.label,
        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
