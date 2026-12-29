import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Holds preloaded GPU-ready hand-painted sprites & seamless textures.
class FarmAssets {
  FarmAssets({
    required this.tileGrass,
    required this.tileDirt,
    required this.farmhouse,
    required this.redBarn,
    required this.appleTree,
    required this.orangeTree,
    required this.oliveTree,
    required this.stoneWell,
    required this.pond,
    required this.fenceH,
    required this.fencePost,
    required this.bushPink,
    required this.bushBlue,
    required this.hayBale,
    required this.sunflower,
    required this.crateApple,
    required this.crateOrange,
    required this.lantern,
    required this.gardenPlot,
  });

  final ui.Image tileGrass;
  final ui.Image tileDirt;
  final ui.Image farmhouse;
  final ui.Image redBarn;
  final ui.Image appleTree;
  final ui.Image orangeTree;
  final ui.Image oliveTree;
  final ui.Image stoneWell;
  final ui.Image pond;
  final ui.Image fenceH;
  final ui.Image fencePost;
  final ui.Image bushPink;
  final ui.Image bushBlue;
  final ui.Image hayBale;
  final ui.Image sunflower;
  final ui.Image crateApple;
  final ui.Image crateOrange;
  final ui.Image lantern;
  final ui.Image gardenPlot;

  static Future<FarmAssets> loadAll() async {
    final results = await Future.wait([
      _loadImage('assets/tiles/tile_grass.png'),
      _loadImage('assets/tiles/tile_dirt.png'),
      _loadImage('assets/sprites/farmhouse.png'),
      _loadImage('assets/sprites/red_barn.png'),
      _loadImage('assets/sprites/apple_tree.png'),
      _loadImage('assets/sprites/orange_tree.png'),
      _loadImage('assets/sprites/olive_tree.png'),
      _loadImage('assets/sprites/stone_well.png'),
      _loadImage('assets/sprites/pond.png'),
      _loadImage('assets/sprites/fence_h.png'),
      _loadImage('assets/sprites/fence_post.png'),
      _loadImage('assets/sprites/bush_pink.png'),
      _loadImage('assets/sprites/bush_blue.png'),
      _loadImage('assets/sprites/hay_bale.png'),
      _loadImage('assets/sprites/sunflower.png'),
      _loadImage('assets/sprites/crate_apple.png'),
      _loadImage('assets/sprites/crate_orange.png'),
      _loadImage('assets/sprites/lantern.png'),
      _loadImage('assets/sprites/garden_plot.png'),
    ]);
    return FarmAssets(
      tileGrass: results[0],
      tileDirt: results[1],
      farmhouse: results[2],
      redBarn: results[3],
      appleTree: results[4],
      orangeTree: results[5],
      oliveTree: results[6],
      stoneWell: results[7],
      pond: results[8],
      fenceH: results[9],
      fencePost: results[10],
      bushPink: results[11],
      bushBlue: results[12],
      hayBale: results[13],
      sunflower: results[14],
      crateApple: results[15],
      crateOrange: results[16],
      lantern: results[17],
      gardenPlot: results[18],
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
    tileGrass.dispose();
    tileDirt.dispose();
    farmhouse.dispose();
    redBarn.dispose();
    appleTree.dispose();
    orangeTree.dispose();
    oliveTree.dispose();
    stoneWell.dispose();
    pond.dispose();
    fenceH.dispose();
    fencePost.dispose();
    bushPink.dispose();
    bushBlue.dispose();
    hayBale.dispose();
    sunflower.dispose();
    crateApple.dispose();
    crateOrange.dispose();
    lantern.dispose();
    gardenPlot.dispose();
  }
}
