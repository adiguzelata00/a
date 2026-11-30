// Tile and rack skins (purely visual; they never change the game).

import 'dart:ui';

import 'store_products.dart';

/// Face colors of plain tiles (enhanced tiles keep their own look).
class TileSkin {
  const TileSkin(this.id, {required this.face, required this.edge, this.perk});

  final String id;
  final Color face;

  /// Side / thickness color.
  final Color edge;

  /// Needed perk (null = free).
  final Perk? perk;
}

/// Wood (or lacquer) of the rack ("ıstaka").
class RackSkin {
  const RackSkin(
    this.id, {
    required this.light,
    required this.dark,
    required this.edge,
    this.perk,
  });

  final String id;
  final Color light;
  final Color dark;
  final Color edge;
  final Perk? perk;
}

abstract final class Cosmetics {
  static const tileSkins = [
    TileSkin('classic', face: Color(0xFFF3E9D2), edge: Color(0xFFB9A983)),
    TileSkin(
      'ivory',
      face: Color(0xFFFBF6EA),
      edge: Color(0xFFC9B48A),
      perk: Perk.cosmetics,
    ),
    TileSkin(
      'jade',
      face: Color(0xFFDDEFE2),
      edge: Color(0xFF86AE93),
      perk: Perk.cosmetics,
    ),
    TileSkin(
      'meteor',
      face: Color(0xFFDCE3EA),
      edge: Color(0xFF8E9DAD),
      perk: Perk.cosmetics,
    ),
  ];

  static const rackSkins = [
    RackSkin(
      'walnut',
      light: Color(0xFF8A5A33),
      dark: Color(0xFF5A3519),
      edge: Color(0xFF3B220F),
    ),
    RackSkin(
      'crimson',
      light: Color(0xFF9A3326),
      dark: Color(0xFF5E1A13),
      edge: Color(0xFF3A0D09),
      perk: Perk.supporterGift,
    ),
    RackSkin(
      'night_sky',
      light: Color(0xFF2C3D73),
      dark: Color(0xFF141C3C),
      edge: Color(0xFF0A0F24),
      perk: Perk.cosmetics,
    ),
    RackSkin(
      'silver',
      light: Color(0xFF9AA3AD),
      dark: Color(0xFF5F6872),
      edge: Color(0xFF3C434B),
      perk: Perk.cosmetics,
    ),
  ];

  static TileSkin tileSkin(String id) =>
      tileSkins.firstWhere((s) => s.id == id, orElse: () => tileSkins.first);

  static RackSkin rackSkin(String id) =>
      rackSkins.firstWhere((s) => s.id == id, orElse: () => rackSkins.first);

  /// The chosen skin if unlocked, else the free one (e.g. after a refund).
  static TileSkin activeTileSkin(String id, Set<Perk> perks) {
    final s = tileSkin(id);
    return s.perk == null || perks.contains(s.perk) ? s : tileSkins.first;
  }

  static RackSkin activeRackSkin(String id, Set<Perk> perks) {
    final s = rackSkin(id);
    return s.perk == null || perks.contains(s.perk) ? s : rackSkins.first;
  }
}
