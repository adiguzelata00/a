import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tengri_taslari/data/cosmetics.dart';
import 'package:tengri_taslari/services/settings_service.dart';
import 'package:tengri_taslari/services/store/store_service.dart';

/// Tile skin in use: the chosen one if unlocked, else the free one.
final activeTileSkinProvider = Provider<TileSkin>(
  (ref) => Cosmetics.activeTileSkin(
    ref.watch(settingsProvider.select((s) => s.tileSkin)),
    ref.watch(perksProvider),
  ),
);

/// Rack skin in use.
final activeRackSkinProvider = Provider<RackSkin>(
  (ref) => Cosmetics.activeRackSkin(
    ref.watch(settingsProvider.select((s) => s.rackSkin)),
    ref.watch(perksProvider),
  ),
);
