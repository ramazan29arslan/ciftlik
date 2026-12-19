import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/utils/date_utils.dart';
import '../../data/models/listing_model.dart';
import '../../domain/entities/listing.dart';
import '../providers/market_provider.dart';
import '../../../../core/utils/farm_icons.dart';
import '../../domain/entities/report.dart';
import '../widgets/report_sheet.dart';

class MarketDetailPage extends ConsumerStatefulWidget {
  const MarketDetailPage({super.key, required this.listingId});

  final String listingId;

  @override
  ConsumerState<MarketDetailPage> createState() => _MarketDetailPageState();
}

class _MarketDetailPageState extends ConsumerState<MarketDetailPage> {
  int _photoIndex = 0;
  bool _viewCounted = false;

  @override
  Widget build(BuildContext context) {
    final listing = ref.watch(marketListingProvider(widget.listingId));
    final myUserId = ref.watch(currentUserIdProvider);

    if (listing == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('İlan')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'İlan bulunamadı. Kaldırılmış olabilir.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      );
    }

    final isMine = myUserId != null && listing.sellerUserId == myUserId;

    // Goruntulenme sayacini sayfa acilisinda bir kez artir. Yazma islemi
    // build icinde baslatilmasin diye ilk kareden sonraya birakiliyor.
    if (!_viewCounted && !isMine) {
      _viewCounted = true;
      final id = listing.id;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.read(marketServiceProvider).incrementView(id),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(listing.category.label),
        actions: [
          if (isMine)
            PopupMenuButton<String>(
              onSelected: (v) => _onAction(v, listing),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                if (listing.status == ListingStatus.active)
                  const PopupMenuItem(
                    value: 'sold',
                    child: Text('Satıldı olarak işaretle'),
                  ),
                if (listing.status != ListingStatus.active)
                  const PopupMenuItem(
                    value: 'activate',
                    child: Text('Yeniden yayınla'),
                  ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    'İlanı sil',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          // Kendi ilanini sikayet etmek anlamsiz; baskasininkinde
          // sikayet secenegi gorunuyor.
          if (!isMine)
            IconButton(
              tooltip: 'Şikayet et',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => ReportSheet.goster(
                context,
                targetType: ReportTargetType.listing,
                targetId: listing.id,
                targetOwnerId: listing.sellerUserId,
                baslik: listing.title,
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 100),
        children: [
          _photos(listing),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Tag(
                      text: listing.dealType.label,
                      color: listing.dealType == ListingDealType.rent
                          ? AppColors.info
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    _Tag(
                      text: listing.category.shortLabel,
                      color: listing.category.color,
                    ),
                    if (listing.status != ListingStatus.active) ...[
                      const SizedBox(width: 6),
                      _Tag(text: listing.status.label, color: AppColors.error),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  listing.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      CurrencyUtils.formatPrice(listing.price),
                      style: TextStyle(
                        fontSize: listing.price == null ? 14 : 24,
                        fontWeight: FontWeight.w800,
                        color: listing.price == null
                            ? AppColors.textTertiary
                            : AppColors.primary,
                      ),
                    ),
                    if (listing.dealType == ListingDealType.rent &&
                        listing.price != null)
                      const Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 3),
                        child: Text(
                          '/ kira',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (listing.priceNegotiable)
                      const _Tag(text: 'Pazarlıklı', color: AppColors.accent),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.place_rounded,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      listing.locationText,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Icon(
                      Icons.schedule_rounded,
                      size: 15,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      AppDateUtils.formatRelative(listing.createdAt),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Icon(
                      Icons.visibility_rounded,
                      size: 15,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${listing.viewCount}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _detailsCard(listing),
                if (listing.description != null &&
                    listing.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _card(
                    title: 'Açıklama',
                    child: Text(
                      listing.description!,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                _sellerCard(listing, isMine),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: isMine ? null : _contactBar(listing),
    );
  }

  // ── Fotograflar ───────────────────────────────────────────

  Widget _photos(ListingModel l) {
    if (l.photoUrls.isEmpty) {
      return Container(
        height: 180,
        color: l.category.color.withOpacity(0.10),
        child: Center(
          child: FarmIconImage(
            asset: l.iconAsset,
            yedek: l.category.icon,
            size: 120,
            yedekRenk: l.category.color,
          ),
        ),
      );
    }
    return SizedBox(
      height: 260,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: l.photoUrls.length,
            onPageChanged: (i) => setState(() => _photoIndex = i),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => _openFullScreen(l.photoUrls, i),
              child: CachedNetworkImage(
                imageUrl: l.photoUrls[i],
                fit: BoxFit.cover,
                width: double.infinity,
                placeholder: (_, __) =>
                    Container(color: AppColors.surfaceVariant),
                errorWidget: (_, __, ___) => Container(
                  color: AppColors.surfaceVariant,
                  child: const Center(
                    child: Icon(
                      Icons.broken_image_rounded,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (l.photoUrls.length > 1)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < l.photoUrls.length; i++)
                    Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _photoIndex
                            ? AppColors.white
                            : Colors.white.withOpacity(0.45),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _openFullScreen(List<String> urls, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          body: PageView.builder(
            controller: PageController(initialPage: index),
            itemCount: urls.length,
            itemBuilder: (_, i) => InteractiveViewer(
              child: Center(
                child: CachedNetworkImage(
                  imageUrl: urls[i],
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Kartlar ───────────────────────────────────────────────

  Widget _card({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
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
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _detailsCard(ListingModel l) {
    final rows = <(String, String)>[];

    void add(String label, Object? value, {String suffix = ''}) {
      if (value == null) return;
      final text = value is double
          ? CurrencyUtils.formatNumber(value)
          : value.toString();
      if (text.trim().isEmpty) return;
      rows.add((label, '$text$suffix'));
    }

    switch (l.category) {
      case ListingCategory.animal:
        add('Tür', l.animalType);
        add('Cins', l.breed);
        add('Cinsiyet', l.gender?.label);
        if (l.ageMonths != null) add('Yaş', '${l.ageMonths} ay');
        add('Ağırlık', l.weightKg, suffix: ' kg');
        if (l.isPregnant != null) {
          add('Gebelik', l.isPregnant! ? 'Gebe' : 'Gebe değil');
        }
        add('Adet', l.quantity, suffix: ' ${l.unit ?? 'adet'}');
      case ListingCategory.vehicle:
        add('Tür', l.vehicleType);
        add('Marka', l.brand);
        add('Model', l.model);
        add('Yıl', l.year);
        add('Kilometre', l.km, suffix: ' km');
        add('Çalışma saati', l.workingHours, suffix: ' saat');
        add('Motor gücü', l.enginePower, suffix: ' HP');
        add('Yakıt', l.fuelType);
      case ListingCategory.field:
        if (l.areaDonum != null) {
          add('Alan', l.areaDonum, suffix: ' dönüm');
          add('Alan (m²)', l.areaM2, suffix: ' m²');
        }
        if (l.irrigated != null) {
          add('Su durumu', l.irrigated! ? 'Sulu' : 'Kuru');
        }
      case ListingCategory.product:
        add('Ürün cinsi', l.productCategory);
        add('Ürün', l.productName);
        add('Miktar', l.quantity, suffix: ' ${l.unit ?? ''}');
      case ListingCategory.other:
        add('Miktar', l.quantity, suffix: ' ${l.unit ?? ''}');
    }

    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }

    return _card(
      title: 'İlan Bilgileri',
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    rows[i].$1,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    rows[i].$2,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _sellerCard(ListingModel l, bool isMine) {
    return _card(
      title: isMine ? 'Bu ilan sizin' : 'Satıcı',
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.primarySurface,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.sellerName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  l.contactPhone == null || l.contactPhone!.trim().isEmpty
                      ? 'Telefon paylaşılmamış'
                      : l.contactPhone!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Iletisim ──────────────────────────────────────────────

  Widget? _contactBar(ListingModel l) {
    final phone = _digits(l.contactPhone);
    if (phone == null) return null;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _launch('tel:$phone'),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  label: const Text('Ara'),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () =>
                      _launch('https://wa.me/${_whatsappNumber(phone)}'),
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: const Text('WhatsApp'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Telefon numarasindan sadece rakamlari alir. Bos ise null.
  static String? _digits(String? raw) {
    if (raw == null) return null;
    final d = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    return d.length < 7 ? null : d;
  }

  /// wa.me ulke kodu bekler: "0532..." → "90532...".
  static String _whatsappNumber(String phone) {
    var p = phone.replaceAll('+', '');
    if (p.startsWith('0')) p = p.substring(1);
    if (!p.startsWith('90') && p.length == 10) p = '90$p';
    return p;
  }

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Uygulama açılamadı')));
    }
  }

  // ── Ilan sahibi islemleri ─────────────────────────────────

  Future<void> _onAction(String action, ListingModel l) async {
    final service = ref.read(marketServiceProvider);
    switch (action) {
      case 'edit':
        context.push('${AppRoutes.market}/edit/${l.id}');
      case 'sold':
        await service.setStatus(l.id, ListingStatus.sold);
        _toast('İlan satıldı olarak işaretlendi');
      case 'activate':
        await service.setStatus(l.id, ListingStatus.active);
        _toast('İlan yeniden yayında');
      case 'delete':
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('İlanı sil'),
            content: const Text(
              'İlan ve fotoğrafları kalıcı olarak silinecek. '
              'Bu işlem geri alınamaz.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('İptal'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  'Sil',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        );
        if (ok != true) return;
        await service.delete(l);
        if (!mounted) return;
        Navigator.of(context).pop();
        _toast('İlan silindi');
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
