import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'farm_assets.dart';
import 'farm_world.dart';
import 'world_models.dart';

/// Hardware-accelerated v0.2.0 painterly 2D farm renderer using seamless textured
/// meadow grass, golden dirt ImageShader paths, and all hand-crafted sprites.
class FarmPainter extends CustomPainter {
  FarmPainter({
    required this.world,
    required this.assets,
    required this.repaintTick,
  }) : super(repaint: repaintTick);

  final FarmWorld world;
  final FarmAssets assets;
  final Listenable repaintTick;

  static ui.Picture? _terrainCache;
  static const Color _ink = Color(0xFF442816);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // 1. Lush outer backdrop
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          const [Color(0xFF6FB949), Color(0xFF4C8E32)],
        ),
    );

    // 2. Transform into world space
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.scale(world.zoom, world.zoom);
    canvas.translate(-world.camX, -world.camY);

    // 3. Cached seamless meadow grass + textured dirt paths + courtyard stones
    _terrainCache ??= _buildTerrainPicture();
    canvas.drawPicture(_terrainCache!);

    // 4. Organic painted pond sprite + animated diamond water sparkles & ripples
    _paintPondWithLiveWater(canvas);

    // 5. Isometric raised wooden tilled garden beds & ground ripples/tap rings
    for (final p in world.props) {
      if (p.type == WorldPropType.gardenPlot) {
        _paintGardenPlot(canvas, p);
      }
    }
    _paintGroundParticles(canvas);

    // 6. Y-sorted living scene (buildings, orchards, fences, farmer, props!)
    _paintDepthSortedWorld(canvas);

    // 7. Above-ground ambience
    _paintParticlesAbove(canvas);
    _paintButterflies(canvas);
    _paintCloudShadows(canvas);
    _paintBirds(canvas);

    canvas.restore();

    // 8. Atmospheric golden sunbeams & dynamic lighting mood wash
    _paintLightingAtmosphere(canvas, size);
  }

  ui.Picture _buildTerrainPicture() {
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder);
    const w = FarmWorldConfig.worldWidth;
    const h = FarmWorldConfig.worldHeight;
    final identity = Float64List.fromList([
      1,
      0,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      0,
      1,
    ]);

    // Seamless painted meadow grass base using GPU ImageShader!
    final grassShader = ui.ImageShader(
      assets.tileGrass,
      TileMode.repeated,
      TileMode.repeated,
      identity,
    );
    c.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..shader = grassShader);

    // Warm sunlit contour lighting wash over the seamless meadow
    c.drawRect(
      const Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(1040, 620),
          1280,
          const [Color(0x28EEFF88), Color(0x00000000), Color(0x3624511B)],
          const [0.0, 0.56, 1.0],
        ),
    );

    // Textured golden packed-dirt pathways using GPU ImageShader!
    final dirtShader = ui.ImageShader(
      assets.tileDirt,
      TileMode.repeated,
      TileMode.repeated,
      identity,
    );

    void drawTexturedPath(Path p, double width) {
      // Soft mossy edge shadow blending into grass
      c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = width + 22
          ..color = const Color(0x46345E1C)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      // Warm earthy outer lip
      c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = width + 10
          ..color = const Color(0xFF9F7A47),
      );
      // Textured sunlit golden dirt surface!
      c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = width
          ..shader = dirtShader,
      );
    }

    // Clean, graceful isometric Green Farm 3 path network!
    final farmhouseToBarn = Path()
      ..moveTo(935, 610)
      ..quadraticBezierTo(1065, 675, 1180, 690)
      ..quadraticBezierTo(1325, 700, 1435, 610)
      ..quadraticBezierTo(1485, 565, 1495, 535);

    final southEntrance = Path()
      ..moveTo(1070, 685)
      ..quadraticBezierTo(1040, 865, 1020, 1030)
      ..quadraticBezierTo(1010, 1210, 1015, 1460);

    final toGarden = Path()
      ..moveTo(1070, 685)
      ..quadraticBezierTo(945, 710, 880, 775)
      ..quadraticBezierTo(790, 865, 755, 935);

    final toPondDock = Path()
      ..moveTo(1180, 690)
      ..quadraticBezierTo(1235, 775, 1295, 865)
      ..quadraticBezierTo(1325, 905, 1345, 915);

    final toWestOrchard = Path()
      ..moveTo(935, 610)
      ..quadraticBezierTo(770, 585, 620, 635)
      ..quadraticBezierTo(510, 670, 445, 705);

    drawTexturedPath(farmhouseToBarn, 56);
    drawTexturedPath(southEntrance, 58);
    drawTexturedPath(toGarden, 44);
    drawTexturedPath(toPondDock, 44);
    drawTexturedPath(toWestOrchard, 44);

    // Textured courtyard apron right in front of the farmhouse steps
    final courtyard = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(1045, 650), width: 250, height: 118),
      const Radius.circular(56),
    );
    c.drawRRect(
      courtyard.inflate(8),
      Paint()
        ..color = const Color(0x40345E1C)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    c.drawRRect(courtyard.inflate(4), Paint()..color = const Color(0xFF9E7945));
    c.drawRRect(courtyard, Paint()..shader = dirtShader);

    // Hand-painted rounded flagstones leading between doors, well, and pond dock
    final stoneRng = math.Random(91);
    const stones = <Offset>[
      Offset(935, 628),
      Offset(980, 646),
      Offset(1028, 654),
      Offset(1078, 662),
      Offset(1128, 672),
      Offset(1058, 725),
      Offset(1046, 780),
      Offset(1036, 835),
      Offset(1028, 892),
      Offset(1022, 952),
      Offset(1218, 738),
      Offset(1254, 788),
      Offset(1292, 842),
      Offset(1322, 888),
      Offset(1335, 670),
      Offset(1390, 635),
      Offset(1438, 598),
      Offset(840, 608),
      Offset(770, 606),
      Offset(700, 616),
    ];
    for (final s in stones) {
      final rw = 26 + stoneRng.nextDouble() * 14;
      final rh = 14 + stoneRng.nextDouble() * 6;
      c.drawOval(
        Rect.fromCenter(
          center: s.translate(0, 3),
          width: rw + 2,
          height: rh + 2,
        ),
        Paint()..color = const Color(0x52523B20),
      );
      c.drawOval(
        Rect.fromCenter(center: s, width: rw, height: rh),
        Paint()
          ..color = stoneRng.nextBool()
              ? const Color(0xFFBFB6A4)
              : const Color(0xFFB1A895),
      );
      c.drawOval(
        Rect.fromCenter(
          center: s.translate(-2, -2),
          width: rw * 0.68,
          height: rh * 0.56,
        ),
        Paint()..color = const Color(0xFFE7E0CD),
      );
    }

    // Soft dappled grass shadow pad beneath the farmhouse terrace & barn apron
    c.drawOval(
      Rect.fromCenter(center: const Offset(935, 520), width: 320, height: 155),
      Paint()
        ..color = const Color(0x28355E1C)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    c.drawOval(
      Rect.fromCenter(center: const Offset(1475, 495), width: 300, height: 145),
      Paint()
        ..color = const Color(0x28355E1C)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    return recorder.endRecording();
  }

  void _paintPondWithLiveWater(Canvas canvas) {
    final img = assets.pond;
    const scale = 0.72;
    final drawW = img.width * scale;
    final drawH = img.height * scale;
    final dst = Rect.fromCenter(
      center: const Offset(FarmWorldConfig.pondX, FarmWorldConfig.pondY),
      width: drawW,
      height: drawH,
    );
    final src = Rect.fromLTWH(
      0,
      0,
      img.width.toDouble(),
      img.height.toDouble(),
    );
    canvas.drawImageRect(
      img,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.medium,
    );

    // Animated diamond sun sparkles dancing on the crystal pond surface
    for (var i = 0; i < 6; i++) {
      final pulse = math.sin(world.time * 2.5 + i * 1.6);
      if (pulse > 0.35) {
        final s = (pulse - 0.35) * 9.5;
        final sx = FarmWorldConfig.pondX - 105 + ((i * 54) % 230);
        final sy = FarmWorldConfig.pondY - 48 + ((i * 67) % 105);
        _drawSparkleStar(canvas, Offset(sx, sy), s, const Color(0xDDFFFFFF));
      }
    }
  }

  void _paintGardenPlot(Canvas canvas, WorldProp p) {
    final bounce = _bounceScale(p.bounceTime);
    final img = assets.gardenPlot;
    final drawW = img.width * p.scale;
    final drawH = img.height * p.scale;

    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.scale(bounce.dx, bounce.dy);
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(2, 6),
        width: drawW * 0.92,
        height: drawH * 0.72,
      ),
      Paint()
        ..color = const Color(0x38284B18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromCenter(center: Offset.zero, width: drawW, height: drawH),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  void _paintGroundParticles(Canvas canvas) {
    for (final p in world.particles) {
      final alpha = (1.0 - p.progress).clamp(0.0, 1.0);
      if (p.kind == ParticleKind.ripple) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(p.x, p.y),
            width: p.size * 2.2,
            height: p.size * 1.15,
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2 * alpha
            ..color = p.color.withValues(alpha: alpha * 0.72),
        );
      } else if (p.kind == ParticleKind.tapRing) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(p.x, p.y),
            width: p.size * 2.0,
            height: p.size * 1.1,
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2 * alpha
            ..color = p.color.withValues(alpha: alpha * 0.9),
        );
      } else if (p.kind == ParticleKind.dust) {
        canvas.drawCircle(
          Offset(p.x, p.y),
          p.size,
          Paint()..color = p.color.withValues(alpha: alpha * 0.56),
        );
      }
    }
  }

  void _paintDepthSortedWorld(Canvas canvas) {
    final items = <_DrawItem>[];

    for (final p in world.props) {
      if (p.type == WorldPropType.gardenPlot || p.type == WorldPropType.pond) {
        continue;
      }
      items.add(_DrawItem(p.y, () => _paintProp(canvas, p)));
    }
    items.add(
      _DrawItem(world.farmer.y, () => _paintFarmer(canvas, world.farmer)),
    );

    items.sort((a, b) => a.sortY.compareTo(b.sortY));
    for (final item in items) {
      item.draw();
    }
  }

  void _paintProp(Canvas canvas, WorldProp p) {
    final bounce = _bounceScale(p.bounceTime);
    switch (p.type) {
      case WorldPropType.farmhouse:
        _paintSprite(
          canvas,
          assets.farmhouse,
          p,
          shadowRx: 140,
          shadowRy: 52,
          bounce: bounce,
        );
        _paintWindowGlow(canvas, p.x - 18, p.y - 72, 22);
        _paintWindowGlow(canvas, p.x + 62, p.y - 70, 20);
        break;
      case WorldPropType.redBarn:
        _paintSprite(
          canvas,
          assets.redBarn,
          p,
          shadowRx: 132,
          shadowRy: 48,
          bounce: bounce,
        );
        _paintWindowGlow(canvas, p.x + 36, p.y - 78, 18);
        break;
      case WorldPropType.stoneWell:
        _paintSprite(
          canvas,
          assets.stoneWell,
          p,
          shadowRx: 44,
          shadowRy: 19,
          bounce: bounce,
        );
        break;
      case WorldPropType.appleTree:
        _paintTreeSprite(canvas, assets.appleTree, p, bounce);
        break;
      case WorldPropType.orangeTree:
        _paintTreeSprite(canvas, assets.orangeTree, p, bounce);
        break;
      case WorldPropType.oliveTree:
        _paintTreeSprite(canvas, assets.oliveTree, p, bounce);
        break;
      case WorldPropType.fenceH:
        _paintSprite(
          canvas,
          assets.fenceH,
          p,
          shadowRx: 62,
          shadowRy: 12,
          bounce: bounce,
          anchorLift: 8,
        );
        break;
      case WorldPropType.fencePost:
        _paintSprite(
          canvas,
          assets.fencePost,
          p,
          shadowRx: 18,
          shadowRy: 8,
          bounce: bounce,
          anchorLift: 8,
        );
        break;
      case WorldPropType.flowerBush:
        _paintSprite(
          canvas,
          p.colorVariant == 0 ? assets.bushPink : assets.bushBlue,
          p,
          shadowRx: 44,
          shadowRy: 16,
          bounce: bounce,
          anchorLift: 8,
        );
        break;
      case WorldPropType.sunflowerCluster:
        _paintSwaySprite(canvas, assets.sunflower, p, bounce);
        break;
      case WorldPropType.hayBale:
        _paintSprite(
          canvas,
          assets.hayBale,
          p,
          shadowRx: 38,
          shadowRy: 14,
          bounce: bounce,
          anchorLift: 8,
        );
        break;
      case WorldPropType.woodenCrate:
        _paintSprite(
          canvas,
          p.colorVariant == 0 ? assets.crateApple : assets.crateOrange,
          p,
          shadowRx: 28,
          shadowRy: 11,
          bounce: bounce,
          anchorLift: 8,
        );
        break;
      case WorldPropType.lanternPost:
        _paintLantern(canvas, p, bounce);
        break;
      case WorldPropType.pond:
      case WorldPropType.gardenPlot:
        break;
    }
  }

  void _paintSprite(
    Canvas canvas,
    ui.Image img,
    WorldProp p, {
    required double shadowRx,
    required double shadowRy,
    required Offset bounce,
    double anchorLift = 12,
  }) {
    final drawW = img.width * p.scale;
    final drawH = img.height * p.scale;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(p.x + 10, p.y - 4),
        width: shadowRx * 2,
        height: shadowRy * 2,
      ),
      Paint()
        ..color = const Color(0x42254716)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );

    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.scale(bounce.dx * (p.flipX ? -1 : 1), bounce.dy);
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromLTWH(-drawW * 0.5, -drawH + anchorLift, drawW, drawH),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  void _paintTreeSprite(
    Canvas canvas,
    ui.Image img,
    WorldProp p,
    Offset bounce,
  ) {
    final drawW = img.width * p.scale;
    final drawH = img.height * p.scale;
    final sway = math.sin(world.time * 1.35 + p.swayOffset) * 0.022;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(p.x + 14, p.y + 4),
        width: drawW * 0.78,
        height: drawW * 0.28,
      ),
      Paint()
        ..color = const Color(0x48264818)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );

    canvas.save();
    canvas.translate(p.x, p.y + 6);
    canvas.rotate(
      sway +
          (p.bounceTime > 0
              ? math.sin(p.bounceTime * math.pi * 6) * 0.08 * p.bounceTime
              : 0),
    );
    canvas.scale(bounce.dx * (p.flipX ? -1 : 1), bounce.dy);
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromLTWH(-drawW * 0.5, -drawH, drawW, drawH),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  void _paintSwaySprite(
    Canvas canvas,
    ui.Image img,
    WorldProp p,
    Offset bounce,
  ) {
    final drawW = img.width * p.scale;
    final drawH = img.height * p.scale;
    final sway = math.sin(world.time * 2.1 + p.swayOffset) * 0.036;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(p.x + 4, p.y + 2),
        width: drawW * 0.65,
        height: 16,
      ),
      Paint()
        ..color = const Color(0x3D254716)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    canvas.save();
    canvas.translate(p.x, p.y + 4);
    canvas.rotate(sway);
    canvas.scale(bounce.dx, bounce.dy);
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromLTWH(-drawW * 0.5, -drawH, drawW, drawH),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  void _paintLantern(Canvas canvas, WorldProp p, Offset bounce) {
    final glow = switch (world.mood) {
      LightingMood.morning => 0.14,
      LightingMood.goldenSunset => 0.58,
      LightingMood.cozyDusk => 1.0,
    };
    _paintSprite(
      canvas,
      assets.lantern,
      p,
      shadowRx: 20,
      shadowRy: 8,
      bounce: bounce,
      anchorLift: 8,
    );
    if (glow > 0.05) {
      canvas.drawCircle(
        Offset(p.x + 12, p.y - 42),
        48,
        Paint()
          ..shader = ui.Gradient.radial(Offset(p.x + 12, p.y - 42), 48, [
            Color.fromRGBO(255, 214, 102, 0.58 * glow),
            const Color(0x00FFD666),
          ]),
      );
    }
  }

  void _paintWindowGlow(Canvas canvas, double x, double y, double r) {
    final intensity = switch (world.mood) {
      LightingMood.morning => 0.0,
      LightingMood.goldenSunset => 0.34,
      LightingMood.cozyDusk => 0.80,
    };
    if (intensity <= 0.01) return;
    canvas.drawCircle(
      Offset(x, y),
      r * 1.9,
      Paint()
        ..shader = ui.Gradient.radial(Offset(x, y), r * 1.9, [
          Color.fromRGBO(255, 212, 102, intensity * 0.85),
          const Color(0x00FFD466),
        ]),
    );
  }

  /// Warmly shaded articulated Green Farm 3 style smiling farmer character.
  void _paintFarmer(Canvas canvas, FarmerEntity f) {
    final walkAmp = f.isMoving ? math.sin(f.walkCycle) : 0.0;
    final bob = f.isMoving
        ? (math.sin(f.walkCycle * 2).abs() * -5.0)
        : (math.sin(f.idleTime * 2.4) * 1.4);
    final jumpY = f.happyJump > 0
        ? -math.sin(f.happyJump * math.pi) * 20.0
        : 0.0;

    canvas.save();
    canvas.translate(f.x, f.y);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 4), width: 42, height: 15),
      Paint()
        ..color = const Color(0x4E244614)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    canvas.translate(0, bob + jumpY);
    if (!f.facingRight) canvas.scale(-1, 1);

    final legSwing = walkAmp * 7.5;
    final armSwing = -walkAmp * 6.5;

    // Back leg & leather boot
    canvas.save();
    canvas.translate(-5, -18);
    canvas.rotate(-legSwing * 0.05);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4, 0, 8, 16),
        const Radius.circular(3.5),
      ),
      Paint()..color = const Color(0xFF2B5998),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(2, 16), width: 12.5, height: 7.5),
      Paint()..color = const Color(0xFF6B3E1E),
    );
    canvas.restore();

    // Front leg & boot
    canvas.save();
    canvas.translate(5, -18);
    canvas.rotate(legSwing * 0.05);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4, 0, 8, 16),
        const Radius.circular(3.5),
      ),
      Paint()..color = const Color(0xFF3A73C4),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(2, 16), width: 12.5, height: 7.5),
      Paint()..color = const Color(0xFF834C24),
    );
    canvas.restore();

    // Back arm
    canvas.save();
    canvas.translate(-11, -37);
    canvas.rotate(-armSwing * 0.06);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-3.5, 0, 7, 16),
        const Radius.circular(3.5),
      ),
      Paint()..color = const Color(0xFFF3E2B8),
    );
    canvas.drawCircle(
      const Offset(0, 16),
      4.0,
      Paint()..color = const Color(0xFFFFCBA3),
    );
    canvas.restore();

    // Torso (cream shirt + classic denim overalls)
    final torso = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-12, -41, 24, 26),
      const Radius.circular(8),
    );
    canvas.drawRRect(torso, Paint()..color = const Color(0xFFFFF0C7));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-12, -31, 24, 17),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF3B7AD1),
    );
    for (final sx in [-6.5, 6.5]) {
      canvas.drawLine(
        Offset(sx, -40),
        Offset(sx, -28),
        Paint()
          ..strokeWidth = 3.8
          ..color = const Color(0xFF3B7AD1),
      );
      canvas.drawCircle(
        Offset(sx, -29),
        2.1,
        Paint()..color = const Color(0xFFFFD54F),
      );
    }
    canvas.drawRRect(
      torso,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..color = _ink,
    );

    // Front arm
    canvas.save();
    canvas.translate(11, -37);
    canvas.rotate(armSwing * 0.06);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-3.5, 0, 7, 15),
        const Radius.circular(3.5),
      ),
      Paint()..color = const Color(0xFFFFF0C7),
    );
    canvas.drawCircle(
      const Offset(0, 15),
      4.0,
      Paint()..color = const Color(0xFFFFCBA3),
    );
    canvas.restore();

    // Head
    canvas.drawCircle(
      const Offset(0, -55),
      14.5,
      Paint()
        ..shader = ui.Gradient.radial(const Offset(-4, -59), 16, const [
          Color(0xFFFFDFBE),
          Color(0xFFFFC194),
        ]),
    );
    canvas.drawCircle(
      const Offset(0, -55),
      14.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..color = _ink,
    );
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(-1, -55), width: 29, height: 28),
      math.pi * 0.85,
      math.pi * 1.15,
      false,
      Paint()
        ..color = const Color(0xFF6B3F1E)
        ..strokeWidth = 6
        ..style = PaintingStyle.stroke,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-6, -51), width: 6, height: 3.6),
      Paint()..color = const Color(0x55FF6B8A),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(8, -51), width: 6, height: 3.6),
      Paint()..color = const Color(0x55FF6B8A),
    );
    if (f.isBlinking) {
      canvas.drawLine(
        const Offset(-5, -56),
        const Offset(-1, -56),
        Paint()
          ..strokeWidth = 2.0
          ..color = _ink,
      );
      canvas.drawLine(
        const Offset(4, -56),
        const Offset(8, -56),
        Paint()
          ..strokeWidth = 2.0
          ..color = _ink,
      );
    } else {
      canvas.drawCircle(const Offset(-3, -56), 2.3, Paint()..color = _ink);
      canvas.drawCircle(const Offset(6, -56), 2.3, Paint()..color = _ink);
      canvas.drawCircle(
        const Offset(-3.7, -56.9),
        0.9,
        Paint()..color = const Color(0xFFFFFFFF),
      );
      canvas.drawCircle(
        const Offset(5.3, -56.9),
        0.9,
        Paint()..color = const Color(0xFFFFFFFF),
      );
    }
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(2, -51), width: 9, height: 6),
      0.2,
      math.pi - 0.4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF7A3B22),
    );

    // Woven straw hat with blue ribbon
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -65), width: 42, height: 14),
      Paint()..color = const Color(0xFFF3C65F),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -65), width: 42, height: 14),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..color = _ink,
    );
    final crown = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-12, -77, 24, 15),
      const Radius.circular(9),
    );
    canvas.drawRRect(crown, Paint()..color = const Color(0xFFF9D97C));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-12, -68, 24, 5),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF2B8FE0),
    );
    canvas.drawRRect(
      crown,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..color = _ink,
    );
    canvas.restore();
  }

  void _paintParticlesAbove(Canvas canvas) {
    for (final p in world.particles) {
      final alpha = (1.0 - p.progress).clamp(0.0, 1.0);
      switch (p.kind) {
        case ParticleKind.smoke:
          final fadeIn = (p.progress * 4.0).clamp(0.0, 1.0);
          canvas.drawCircle(
            Offset(p.x, p.y),
            p.size,
            Paint()..color = p.color.withValues(alpha: alpha * fadeIn * 0.44),
          );
          break;
        case ParticleKind.pollen:
          final twinkle = 0.5 + 0.5 * math.sin(world.time * 3.5 + p.rotation);
          canvas.drawCircle(
            Offset(p.x, p.y),
            p.size * (world.mood == LightingMood.cozyDusk ? 1.8 : 1.0),
            Paint()
              ..color = p.color.withValues(
                alpha:
                    alpha *
                    twinkle *
                    (world.mood == LightingMood.cozyDusk ? 0.85 : 0.60),
              ),
          );
          break;
        case ParticleKind.leaf:
        case ParticleKind.petal:
          canvas.save();
          canvas.translate(p.x, p.y);
          canvas.rotate(p.rotation);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size * 1.6,
              height: p.size * 0.9,
            ),
            Paint()..color = p.color.withValues(alpha: alpha),
          );
          canvas.restore();
          break;
        case ParticleKind.droplet:
          canvas.drawCircle(
            Offset(p.x, p.y),
            p.size * (0.6 + 0.4 * alpha),
            Paint()..color = p.color.withValues(alpha: alpha),
          );
          break;
        case ParticleKind.sparkle:
          _drawSparkleStar(
            canvas,
            Offset(p.x, p.y),
            p.size * (0.5 + 0.6 * math.sin(p.progress * math.pi)),
            p.color.withValues(alpha: alpha),
          );
          break;
        default:
          break;
      }
    }
  }

  void _paintButterflies(Canvas canvas) {
    for (final b in world.butterflies) {
      final flap = math.sin(world.time * 18.0 + b.phase).abs();
      canvas.save();
      canvas.translate(b.x, b.y);
      canvas.rotate(b.heading + math.pi * 0.5);
      final w = 7.5 * (0.28 + 0.72 * flap);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-w * 0.75, 0),
          width: w * 1.4,
          height: 10,
        ),
        Paint()..color = b.wingColor,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.75, 0),
          width: w * 1.4,
          height: 10,
        ),
        Paint()..color = b.wingColor,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 2.6, height: 8),
        Paint()..color = _ink,
      );
      canvas.restore();
    }
  }

  void _paintCloudShadows(Canvas canvas) {
    for (final c in world.clouds) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(c.x, c.y),
          width: c.rx * 2,
          height: c.ry * 2,
        ),
        Paint()
          ..color = Color.fromRGBO(28, 60, 26, c.alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 45),
      );
    }
  }

  void _paintBirds(Canvas canvas) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = world.mood == LightingMood.cozyDusk
          ? const Color(0x99FFE7B5)
          : const Color(0x77FFFFFF);
    for (final bd in world.birds) {
      final wingY = math.sin(bd.flapPhase) * 6.5 * bd.scale;
      final path = Path()
        ..moveTo(bd.x - 11 * bd.scale, bd.y - wingY)
        ..quadraticBezierTo(
          bd.x - 4 * bd.scale,
          bd.y - 6 * bd.scale,
          bd.x,
          bd.y,
        )
        ..quadraticBezierTo(
          bd.x + 4 * bd.scale,
          bd.y - 6 * bd.scale,
          bd.x + 11 * bd.scale,
          bd.y - wingY,
        );
      canvas.drawPath(path, p);
    }
  }

  void _paintLightingAtmosphere(Canvas canvas, Size size) {
    if (world.mood != LightingMood.cozyDusk) {
      final beamColor = world.mood == LightingMood.morning
          ? const Color(0x14FFF6C2)
          : const Color(0x26FFBA52);
      for (var i = 0; i < 3; i++) {
        final x =
            size.width * (0.08 + i * 0.28) +
            math.sin(world.time * 0.25 + i) * 20;
        final beam = Path()
          ..moveTo(x, 0)
          ..lineTo(x + size.width * 0.14, 0)
          ..lineTo(x + size.width * 0.34, size.height)
          ..lineTo(x + size.width * 0.15, size.height)
          ..close();
        canvas.drawPath(
          beam,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(x, 0),
              Offset(x + size.width * 0.15, size.height),
              [beamColor, const Color(0x00FFF6C2)],
            ),
        );
      }
    }

    switch (world.mood) {
      case LightingMood.morning:
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = const Color(0x0AFFF4C4),
        );
        break;
      case LightingMood.goldenSunset:
        canvas.drawRect(
          Offset.zero & size,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset.zero,
              Offset(size.width, size.height),
              const [Color(0x36FFAE42), Color(0x1EFF6E40), Color(0x285B2E66)],
              const [0.0, 0.55, 1.0],
            ),
        );
        break;
      case LightingMood.cozyDusk:
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = const Color(0x581C2A59),
        );
        break;
    }

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(size.width * 0.5, size.height * 0.48),
          size.longestSide * 0.72,
          const [Color(0x00000000), Color(0x2E1B3618)],
          const [0.58, 1.0],
        ),
    );
  }

  void _drawSparkleStar(Canvas canvas, Offset c, double r, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + r * 0.15, c.dy - r * 0.15, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + r * 0.15, c.dy + r * 0.15, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - r * 0.15, c.dy + r * 0.15, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - r * 0.15, c.dy - r * 0.15, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  Offset _bounceScale(double bounceTime) {
    if (bounceTime <= 0.0) return const Offset(1.0, 1.0);
    final wave = math.sin(bounceTime * math.pi * 3.0) * bounceTime * 0.11;
    return Offset(1.0 + wave, 1.0 - wave * 0.85);
  }

  @override
  bool shouldRepaint(covariant FarmPainter oldDelegate) => false;
}

class _DrawItem {
  const _DrawItem(this.sortY, this.draw);
  final double sortY;
  final VoidCallback draw;
}
