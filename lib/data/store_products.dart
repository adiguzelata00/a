// In-app products (Google Play "uygulama içi ürünler", all one-time /
// non-consumable). The ids must match the products created in the Play
// Console; prices are set there, not here.

/// What owning products unlocks.
enum Perk {
  /// No ads after bosses.
  noAds,

  /// Thank-you gift of "Reklamsız": the "Kızıl Kayın" rack.
  supporterGift,

  /// Tile and rack skins of the "Görünüm Paketi".
  cosmetics,

  /// "Kara Gök" runs.
  hardMode,
}

class StoreProduct {
  const StoreProduct(this.id, this.perks);

  /// Play Console product id.
  final String id;
  final Set<Perk> perks;
}

abstract final class StoreProducts {
  static const removeAds = StoreProduct('remove_ads', {
    Perk.noAds,
    Perk.supporterGift,
  });
  static const cosmetics = StoreProduct('cosmetics_pack', {Perk.cosmetics});
  static const hardMode = StoreProduct('hard_mode', {Perk.hardMode});

  /// "Tam Sürüm": everything above.
  static const fullVersion = StoreProduct('full_version', {
    Perk.noAds,
    Perk.supporterGift,
    Perk.cosmetics,
    Perk.hardMode,
  });

  /// In the order the store shows them.
  static const all = [fullVersion, removeAds, cosmetics, hardMode];

  static Set<String> get ids => {for (final p in all) p.id};

  /// Perks of the owned product ids (unknown ids are ignored).
  static Set<Perk> perksOf(Iterable<String> owned) => {
    for (final p in all)
      if (owned.contains(p.id)) ...p.perks,
  };
}
