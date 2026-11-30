import 'package:flutter/material.dart';
import 'package:tengri_taslari/core/core.dart';

import 'package:tengri_taslari/data/cosmetics.dart';

import '../art/tile_painter.dart';
import '../theme/palette.dart';

/// A single okey tile, painted with [TilePainter].
class TileView extends StatelessWidget {
  const TileView({
    super.key,
    required this.tile,
    required this.okey,
    required this.width,
    this.faceDown = false,
    this.highlight = false,
    this.dimmed = false,
  });

  final Tile tile;
  final OkeyInfo? okey;
  final double width;
  final bool faceDown;
  final bool highlight;
  final bool dimmed;

  double get height => width / TilePainter.aspect;

  @override
  Widget build(BuildContext context) {
    final o = okey;
    final skin = TileStyle.skinOf(context);
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(width, height),
        painter: TilePainter(
          TileLook(
            tile: tile,
            face: o?.faceOf(tile),
            isWild: o?.isWild(tile) ?? false,
            faceDown: faceDown,
            highlight: highlight,
            dimmed: dimmed,
            colorBlind: TileStyle.colorBlindOf(context),
            faceColor: skin?.face ?? Palette.cream,
            edgeColor: skin?.edge ?? Palette.creamEdge,
          ),
        ),
      ),
    );
  }
}

/// Provides tile drawing options (color-blind mode) to every [TileView].
class TileStyle extends InheritedWidget {
  const TileStyle({
    super.key,
    required this.colorBlind,
    this.skin,
    required super.child,
  });

  final bool colorBlind;

  /// Tile skin (null = classic cream).
  final TileSkin? skin;

  static bool colorBlindOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TileStyle>()?.colorBlind ??
      false;

  static TileSkin? skinOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TileStyle>()?.skin;

  @override
  bool updateShouldNotify(TileStyle old) =>
      old.colorBlind != colorBlind || old.skin != skin;
}
