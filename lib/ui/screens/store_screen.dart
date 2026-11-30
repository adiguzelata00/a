import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tengri_taslari/data/store_products.dart';
import 'package:tengri_taslari/services/store/store_service.dart';

import '../l10n_ext.dart';
import '../theme/palette.dart';

/// "Mağaza": one-time purchases (no ads, looks, hard mode, full version).
class StoreScreen extends ConsumerStatefulWidget {
  const StoreScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const StoreScreen());

  @override
  ConsumerState<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends ConsumerState<StoreScreen> {
  @override
  void initState() {
    super.initState();
    // Prices may not be loaded yet (e.g. the app started offline).
    Future.microtask(() => ref.read(storeProvider.notifier).initialize());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final store = ref.watch(storeProvider);
    final perks = store.perks;

    ref.listen(storeProvider.select((s) => s.lastEvent), (_, e) {
      if (e == null) return;
      final text = switch (e.kind) {
        StoreEventKind.owned => l10n.storeThanks,
        StoreEventKind.pending => l10n.storePendingMessage,
        StoreEventKind.failed => l10n.storeFailed,
        StoreEventKind.canceled => null,
      };
      if (text == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    });

    (String, String) texts(StoreProduct p) => switch (p.id) {
      'full_version' => (l10n.storeFullTitle, l10n.storeFullDesc),
      'remove_ads' => (l10n.storeRemoveAdsTitle, l10n.storeRemoveAdsDesc),
      'cosmetics_pack' => (l10n.storeCosmeticsTitle, l10n.storeCosmeticsDesc),
      'hard_mode' => (l10n.storeHardTitle, l10n.storeHardDesc),
      _ => (p.id, ''),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.storeTitle),
        backgroundColor: Palette.night,
        foregroundColor: Palette.gold,
      ),
      body: ListView(
        key: const Key('store-screen'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(l10n.storeIntro, style: const TextStyle(height: 1.4)),
          if (!store.available) ...[
            const SizedBox(height: 10),
            Text(
              l10n.storeUnavailable,
              key: const Key('store-unavailable'),
              style: const TextStyle(color: Palette.textMuted),
            ),
          ],
          const SizedBox(height: 12),
          for (final p in StoreProducts.all)
            _ProductCard(
              product: p,
              title: texts(p).$1,
              description: texts(p).$2,
              price: store.prices[p.id],
              // Owned directly, or everything it gives is already unlocked
              // (e.g. by the full version).
              owned: store.owned.contains(p.id) || perks.containsAll(p.perks),
              pending: store.pending.contains(p.id),
              canBuy: store.available,
              highlight: p.id == StoreProducts.fullVersion.id,
            ),
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              key: const Key('store-restore'),
              onPressed: () => ref.read(storeProvider.notifier).restore(),
              icon: const Icon(Icons.restore, color: Palette.gold),
              label: Text(
                l10n.storeRestore,
                style: const TextStyle(color: Palette.gold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  const _ProductCard({
    required this.product,
    required this.title,
    required this.description,
    required this.price,
    required this.owned,
    required this.pending,
    required this.canBuy,
    required this.highlight,
  });

  final StoreProduct product;
  final String title;
  final String description;
  final String? price;
  final bool owned;
  final bool pending;
  final bool canBuy;
  final bool highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final Widget action;
    if (owned) {
      action = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, color: Palette.success, size: 20),
          const SizedBox(width: 6),
          Text(
            l10n.storeOwned,
            style: const TextStyle(
              color: Palette.success,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    } else if (pending) {
      action = Text(
        l10n.storePending,
        style: const TextStyle(color: Palette.textMuted),
      );
    } else {
      action = FilledButton(
        key: Key('buy-${product.id}'),
        onPressed: canBuy && price != null
            ? () => ref.read(storeProvider.notifier).buy(product.id)
            : null,
        style: FilledButton.styleFrom(
          backgroundColor: Palette.gold,
          foregroundColor: Palette.night,
        ),
        child: Text(
          price == null ? l10n.storeBuy : '${l10n.storeBuy} · $price',
        ),
      );
    }

    return Container(
      key: Key('product-${product.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlight
            ? Palette.goldDark.withValues(alpha: 0.25)
            : Palette.nightLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight
              ? Palette.gold
              : Palette.goldDark.withValues(alpha: 0.6),
          width: highlight ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Palette.gold,
            ),
          ),
          const SizedBox(height: 4),
          Text(description, style: const TextStyle(height: 1.35)),
          const SizedBox(height: 10),
          Align(alignment: Alignment.centerRight, child: action),
        ],
      ),
    );
  }
}
