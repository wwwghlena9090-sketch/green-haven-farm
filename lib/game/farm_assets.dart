import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Holds preloaded GPU-ready hand-painted sprites for zero-jank rendering.
class FarmAssets {
  FarmAssets({
    required this.farmhouse,
    required this.redBarn,
    required this.appleTree,
    required this.orangeTree,
    required this.oliveTree,
    required this.stoneWell,
  });

  final ui.Image farmhouse;
  final ui.Image redBarn;
  final ui.Image appleTree;
  final ui.Image orangeTree;
  final ui.Image oliveTree;
  final ui.Image stoneWell;

  static Future<FarmAssets> loadAll() async {
    final results = await Future.wait([
      _loadImage('assets/sprites/farmhouse.png'),
      _loadImage('assets/sprites/red_barn.png'),
      _loadImage('assets/sprites/apple_tree.png'),
      _loadImage('assets/sprites/orange_tree.png'),
      _loadImage('assets/sprites/olive_tree.png'),
      _loadImage('assets/sprites/stone_well.png'),
    ]);
    return FarmAssets(
      farmhouse: results[0],
      redBarn: results[1],
      appleTree: results[2],
      orangeTree: results[3],
      oliveTree: results[4],
      stoneWell: results[5],
    );
  }

  static Future<ui.Image> _loadImage(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final bytes = data.buffer.asUint8List();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  void dispose() {
    farmhouse.dispose();
    redBarn.dispose();
    appleTree.dispose();
    orangeTree.dispose();
    oliveTree.dispose();
    stoneWell.dispose();
  }
}
