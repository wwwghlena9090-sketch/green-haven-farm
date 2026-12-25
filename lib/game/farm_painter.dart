import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'farm_assets.dart';
import 'farm_world.dart';
import 'world_models.dart';

/// Hardware-accelerated painterly 2D farm renderer inspired by Green Farm 3.
class FarmPainter extends CustomPainter {
  FarmPainter({
    required this.world,
    required this.assets,
    required this.repaintTick,
  }) : super(repaint: repaintTick);

  final FarmWorld world;
  final FarmAssets assets;
  final Listenable repaintTick;

  // Cached static terrain picture so every frame flies at 60–120 FPS.
  static ui.Picture? _terrainCache;
  static const Color _ink = Color(0xFF4A2E1B);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // 1. Lush sky/valley edge backdrop behind camera bounds
    _paintOuterBackdrop(canvas, size);

    // 2. Transform into world space
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.scale(world.zoom, world.zoom);
    canvas.translate(-world.camX, -world.camY);

    // 3. Cached sunlit meadow hills, dirt paths, cobblestone & shoreline base
    _terrainCache ??= _buildTerrainPicture();
    canvas.drawPicture(_terrainCache!);

    // 4. Animated crystal-blue pond water, sparkles, lily pads & dock
    _paintPondAnimated(canvas);

    // 5. Swaying wildflowers & grass tufts
    _paintGrassAndWildflowers(canvas);

    // 6. Ground-level starter tilled garden plots & tap rings
    for (final p in world.props) {
      if (p.type == WorldPropType.gardenPlot) {
        _paintGardenPlot(canvas, p);
      }
    }
    _paintGroundParticles(canvas);

    // 7. Y-sorted living scene (buildings, orchards, fences, farmer, props!)
    _paintDepthSortedWorld(canvas);

    // 8. Above-ground ambience (butterflies, sparkles, smoke, leaves, birds)
    _paintParticlesAbove(canvas);
    _paintButterflies(canvas);
    _paintCloudShadows(canvas);
    _paintBirds(canvas);

    canvas.restore();

    // 9. Screen-space atmospheric sunbeams & dynamic lighting mood wash
    _paintLightingAtmosphere(canvas, size);
  }

  void _paintOuterBackdrop(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), const [
        Color(0xFF6FB949),
        Color(0xFF4C8E32),
      ]);
    canvas.drawRect(Offset.zero & size, bgPaint);
  }

  ui.Picture _buildTerrainPicture() {
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder);
    const w = FarmWorldConfig.worldWidth;
    const h = FarmWorldConfig.worldHeight;

    // Base rich sunlit meadow gradient
    final meadowPaint = Paint()
      ..shader = ui.Gradient.radial(
        const Offset(1020, 620),
        1350,
        const [
          Color(0xFF8ED34E), // sunlit lime-emerald center
          Color(0xFF6EB73F), // classic lush farm green
          Color(0xFF4E9134), // deep verdant meadow edge
        ],
        const [0.0, 0.56, 1.0],
      );
    c.drawRect(const Rect.fromLTWH(0, 0, w, h), meadowPaint);

    // Soft organic rolling hill contour patches for painterly richness
    final hills = <(Offset, double, double, Color)>[
      (const Offset(440, 440), 390, 220, const Color(0x33B8F060)),
      (const Offset(1520, 420), 420, 210, const Color(0x28B6EC5B)),
      (const Offset(1040, 1080), 540, 240, const Color(0x25A6E154)),
      (const Offset(1900, 960), 380, 240, const Color(0x223E7D28)),
      (const Offset(260, 980), 360, 240, const Color(0x263E7D28)),
      (const Offset(960, 610), 290, 160, const Color(0x2EE3FF7A)),
      (const Offset(1380, 740), 260, 150, const Color(0x203D822A)),
    ];
    for (final (center, rx, ry, col) in hills) {
      c.drawOval(
        Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
        Paint()
          ..color = col
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42),
      );
    }

    // Subtle painterly sunlit stripe texture across meadow (Green Farm 3 charm!)
    final stripePaint = Paint()..color = const Color(0x0EFFFFFF);
    for (var i = -4; i < 16; i++) {
      final path = Path()
        ..moveTo(i * 190.0, 0)
        ..lineTo(i * 190.0 + 78, 0)
        ..lineTo(i * 190.0 - 110, h)
        ..lineTo(i * 190.0 - 188, h)
        ..close();
      c.drawPath(path, stripePaint);
    }

    // === WARM GOLDEN DIRT & COBBLESTONE PATHWAYS ===
    void drawPathStroke(Path p, double width, Color col, {double blur = 0}) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width
        ..color = col;
      if (blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      c.drawPath(p, paint);
    }

    final mainLane = Path()
      ..moveTo(915, 625)
      ..quadraticBezierTo(1065, 695, 1185, 705)
      ..quadraticBezierTo(1325, 710, 1445, 610)
      ..quadraticBezierTo(1505, 565, 1495, 520);

    final southLane = Path()
      ..moveTo(1065, 690)
      ..quadraticBezierTo(1055, 815, 1020, 915)
      ..quadraticBezierTo(985, 1015, 1025, 1140)
      ..quadraticBezierTo(1050, 1260, 1065, 1420);

    final gardenLane = Path()
      ..moveTo(1055, 735)
      ..quadraticBezierTo(960, 745, 920, 785)
      ..quadraticBezierTo(845, 865, 835, 955);

    final pondPath = Path()
      ..moveTo(1185, 705)
      ..quadraticBezierTo(1265, 775, 1310, 845);

    final orchardPath = Path()
      ..moveTo(915, 625)
      ..quadraticBezierTo(735, 595, 550, 620)
      ..quadraticBezierTo(445, 635, 395, 695);

    for (final p in [mainLane, southLane, gardenLane, pondPath, orchardPath]) {
      // Soft mossy shadow rim
      drawPathStroke(p, 78, const Color(0x403D6B22), blur: 6);
      // Warm sandy border
      drawPathStroke(p, 64, const Color(0xFFB58C52));
      // Golden packed-dirt fill
      drawPathStroke(p, 52, const Color(0xFFDAB77B));
      // Sunlit center highlight
      drawPathStroke(p, 30, const Color(0xFFE7CA94));
    }

    // Courtyard plaza around farmhouse steps & well
    c.drawOval(
      Rect.fromCenter(center: const Offset(1045, 675), width: 320, height: 150),
      Paint()..color = const Color(0xFFB88E54),
    );
    c.drawOval(
      Rect.fromCenter(center: const Offset(1045, 675), width: 298, height: 132),
      Paint()..color = const Color(0xFFDDBB80),
    );
    c.drawOval(
      Rect.fromCenter(center: const Offset(1045, 672), width: 225, height: 92),
      Paint()..color = const Color(0xFFE9CE98),
    );

    // Charming painted flagstones along paths & courtyard
    final stoneRng = math.Random(77);
    final stoneCoords = <Offset>[
      const Offset(955, 648),
      const Offset(995, 668),
      const Offset(1045, 675),
      const Offset(1092, 682),
      const Offset(1138, 692),
      const Offset(1062, 745),
      const Offset(1048, 795),
      const Offset(1030, 845),
      const Offset(1015, 895),
      const Offset(1235, 745),
      const Offset(1272, 790),
      const Offset(1325, 665),
      const Offset(1385, 625),
      const Offset(1432, 588),
      const Offset(830, 610),
      const Offset(755, 604),
      const Offset(675, 606),
    ];
    for (final s in stoneCoords) {
      final rw = 24 + stoneRng.nextDouble() * 14;
      final rh = 13 + stoneRng.nextDouble() * 7;
      c.drawOval(
        Rect.fromCenter(center: s.translate(0, 2), width: rw, height: rh),
        Paint()..color = const Color(0x456B5030),
      );
      c.drawOval(
        Rect.fromCenter(center: s, width: rw, height: rh),
        Paint()
          ..color = stoneRng.nextBool()
              ? const Color(0xFFC5BEB0)
              : const Color(0xFFB5AE9E),
      );
      c.drawOval(
        Rect.fromCenter(
          center: s.translate(-2, -2),
          width: rw * 0.68,
          height: rh * 0.56,
        ),
        Paint()..color = const Color(0xFFE4DEC8),
      );
    }

    // Scattered warm pebbles along path edges
    for (var i = 0; i < 65; i++) {
      final px = 420 + stoneRng.nextDouble() * 1240;
      final py = 540 + stoneRng.nextDouble() * 440;
      c.drawOval(
        Rect.fromCenter(
          center: Offset(px, py),
          width: 6 + stoneRng.nextDouble() * 5,
          height: 4 + stoneRng.nextDouble() * 3,
        ),
        Paint()..color = const Color(0x88A98552),
      );
    }

    // Soft grassy border shadows around pond before water draws
    const pc = Offset(FarmWorldConfig.pondX, FarmWorldConfig.pondY);
    c.drawOval(
      Rect.fromCenter(
        center: pc,
        width: FarmWorldConfig.pondRx * 2 + 44,
        height: FarmWorldConfig.pondRy * 2 + 34,
      ),
      Paint()
        ..color = const Color(0x4D2F5E1E)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    // Warm pebble & sand bank
    c.drawOval(
      Rect.fromCenter(
        center: pc,
        width: FarmWorldConfig.pondRx * 2 + 24,
        height: FarmWorldConfig.pondRy * 2 + 18,
      ),
      Paint()..color = const Color(0xFFC9AA72),
    );
    c.drawOval(
      Rect.fromCenter(
        center: pc,
        width: FarmWorldConfig.pondRx * 2 + 12,
        height: FarmWorldConfig.pondRy * 2 + 8,
      ),
      Paint()..color = const Color(0xFFE6CFA0),
    );

    // Smooth bank boulders around the pond
    final rocks = <(double, double, double, double)>[
      (1312, 818, 28, 19),
      (1340, 804, 18, 13),
      (1670, 822, 30, 20),
      (1696, 845, 20, 14),
      (1638, 995, 26, 17),
      (1362, 982, 24, 16),
      (1522, 756, 22, 15),
    ];
    for (final (rx, ry, rw, rh) in rocks) {
      c.drawOval(
        Rect.fromCenter(center: Offset(rx, ry + 3), width: rw, height: rh),
        Paint()..color = const Color(0x55364B22),
      );
      c.drawOval(
        Rect.fromCenter(center: Offset(rx, ry), width: rw, height: rh),
        Paint()..color = const Color(0xFF909691),
      );
      c.drawOval(
        Rect.fromCenter(
          center: Offset(rx - rw * 0.14, ry - rh * 0.18),
          width: rw * 0.65,
          height: rh * 0.55,
        ),
        Paint()..color = const Color(0xFFBFC7C0),
      );
    }

    return recorder.endRecording();
  }

  void _paintPondAnimated(Canvas canvas) {
    const pc = Offset(FarmWorldConfig.pondX, FarmWorldConfig.pondY);
    final rect = Rect.fromCenter(
      center: pc,
      width: FarmWorldConfig.pondRx * 2,
      height: FarmWorldConfig.pondRy * 2,
    );

    // Deep-to-shallow sparkling turquoise water gradient
    final waterPaint = Paint()
      ..shader = ui.Gradient.radial(
        const Offset(FarmWorldConfig.pondX - 35, FarmWorldConfig.pondY - 22),
        FarmWorldConfig.pondRx * 1.12,
        const [
          Color(0xFF63DCFF),
          Color(0xFF28B1DF),
          Color(0xFF1A84B8),
          Color(0xFF156995),
        ],
        const [0.0, 0.45, 0.80, 1.0],
      );
    canvas.drawOval(rect, waterPaint);

    // Clip animated wave highlights strictly inside pond
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));

    // Gentle sunlit caustic shimmer bands
    final shimmerPaint = Paint()
      ..color = const Color(0x28FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 9; i++) {
      final t = world.time * 1.1 + i * 0.9;
      final sx = pc.dx - 165 + (i % 3) * 145 + math.sin(t) * 18;
      final sy = pc.dy - 78 + (i ~/ 3) * 70 + math.cos(t * 0.8) * 6;
      canvas.drawLine(Offset(sx - 20, sy), Offset(sx + 20, sy), shimmerPaint);
    }

    // Diamond sun sparkles dancing on the pond
    for (var i = 0; i < 6; i++) {
      final pulse = math.sin(world.time * 2.8 + i * 1.7);
      if (pulse > 0.35) {
        final s = (pulse - 0.35) * 9.0;
        final sx = pc.dx - 130 + (i * 58) % 260;
        final sy = pc.dy - 55 + ((i * 73) % 110);
        _drawSparkleStar(canvas, Offset(sx, sy), s, const Color(0xDDFFFFFF));
      }
    }

    // Soft shoreline foam edge
    canvas.drawOval(
      rect.deflate(6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = const Color(0x38DDF9FF),
    );
    canvas.restore();

    // Charming wooden pier extending onto the west shore
    _paintWoodenDock(canvas, const Offset(1292, 856));

    // Pond lily pads & pink lotus blossoms
    for (final lily in world.pondLilies) {
      final bob = math.sin(world.time * 1.8 + lily.phase) * 2.2;
      final lx = lily.x;
      final ly = lily.y + bob;
      canvas.save();
      canvas.translate(lx, ly);
      canvas.rotate(
        lily.angle + math.sin(world.time * 0.6 + lily.phase) * 0.05,
      );
      // Water shadow
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(0, 3),
          width: lily.radius * 2,
          height: lily.radius * 1.4,
        ),
        Paint()..color = const Color(0x450E4F6B),
      );
      // Notched emerald leaf
      final padPath = Path()
        ..moveTo(0, 0)
        ..arcTo(
          Rect.fromCenter(
            center: Offset.zero,
            width: lily.radius * 2,
            height: lily.radius * 1.38,
          ),
          0.3,
          math.pi * 2 - 0.65,
          false,
        )
        ..close();
      canvas.drawPath(padPath, Paint()..color = const Color(0xFF4CA844));
      canvas.drawPath(
        padPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFF2E6F2B),
      );
      if (lily.hasLotus) {
        // Pink blooming lotus flower
        for (var p = 0; p < 6; p++) {
          final a = (p / 6) * math.pi * 2;
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(math.cos(a) * 5, math.sin(a) * 3.5 - 2),
              width: 8,
              height: 5.5,
            ),
            Paint()
              ..color = p.isEven
                  ? const Color(0xFFFFA6C9)
                  : const Color(0xFFFFCFE2),
          );
        }
        canvas.drawCircle(
          const Offset(0, -2),
          3.2,
          Paint()..color = const Color(0xFFFFD54F),
        );
      }
      canvas.restore();
    }

    // Gentle swaying reeds on the pond edge
    final reedClusters = <Offset>[
      const Offset(1322, 956),
      const Offset(1648, 800),
      const Offset(1668, 960),
    ];
    for (final rc in reedClusters) {
      for (var i = -2; i <= 2; i++) {
        final sway = math.sin(world.time * 2.1 + i + rc.dx * 0.02) * 5.0;
        final x0 = rc.dx + i * 7;
        final y0 = rc.dy + (i.abs() * 2);
        final path = Path()
          ..moveTo(x0, y0)
          ..quadraticBezierTo(x0 + sway * 0.5, y0 - 20, x0 + sway, y0 - 38);
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF47822E),
        );
        if (i.isEven) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(x0 + sway, y0 - 34),
              width: 6,
              height: 14,
            ),
            Paint()..color = const Color(0xFF6E4323),
          );
        }
      }
    }
  }

  void _paintWoodenDock(Canvas canvas, Offset start) {
    canvas.save();
    canvas.translate(start.dx, start.dy);
    // Support posts in water
    for (final py in [16.0, -16.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(56, py - 8, 10, 26),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF6D4525),
      );
    }
    // Dock shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-12, -16, 86, 42),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0x450F4A66),
    );
    // Warm planks
    for (var i = 0; i < 6; i++) {
      final px = -12 + i * 14.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(px, -22, 12.5, 42),
          const Radius.circular(2.5),
        ),
        Paint()
          ..color = i.isEven
              ? const Color(0xFFB57B45)
              : const Color(0xFFA76E3B),
      );
      canvas.drawLine(
        Offset(px + 2, -20),
        Offset(px + 2, 18),
        Paint()
          ..color = const Color(0x33FFE0B2)
          ..strokeWidth = 1.5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(px, -22, 12.5, 42),
          const Radius.circular(2.5),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = _ink,
      );
    }
    // Front wooden bollards
    for (final py in [-22.0, 14.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(58, py - 4, 11, 14),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF8C5A2E),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(58, py - 4, 11, 14),
          const Radius.circular(3),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = _ink,
      );
    }
    canvas.restore();
  }

  void _paintGrassAndWildflowers(Canvas canvas) {
    final bladePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF4F942B);

    for (final g in world.grassTufts) {
      final sway = math.sin(world.time * 2.0 + g.phase) * 3.0 * g.scale;
      bladePaint.strokeWidth = 2.1 * g.scale;
      for (var i = -1; i <= 1; i++) {
        final h = (i == 0 ? 11.0 : 8.5) * g.scale;
        canvas.drawLine(
          Offset(g.x + i * 4 * g.scale, g.y),
          Offset(g.x + i * 6 * g.scale + sway, g.y - h),
          bladePaint,
        );
      }
      if (g.hasFlower) {
        final fx = g.x + sway * 0.8;
        final fy = g.y - 10 * g.scale;
        final r = 3.2 * g.scale;
        canvas.drawCircle(
          Offset(fx, fy),
          r * 1.15,
          Paint()..color = g.flowerColor,
        );
        canvas.drawCircle(
          Offset(fx, fy),
          r * 0.48,
          Paint()..color = const Color(0xFFFFCA28),
        );
      }
    }
  }

  void _paintGardenPlot(Canvas canvas, WorldProp p) {
    final bounce = _bounceScale(p.bounceTime);
    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.scale(bounce.dx, bounce.dy);

    // Warm wooden raised bed border (ready for Phase 2 vegetables!)
    final outer = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-38, -24, 76, 48),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      outer.shift(const Offset(0, 4)),
      Paint()..color = const Color(0x45355C1D),
    );
    canvas.drawRRect(outer, Paint()..color = const Color(0xFF9C6635));
    canvas.drawRRect(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = _ink,
    );

    // Rich tilled dark chocolate soil
    final inner = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-32, -18, 64, 36),
      const Radius.circular(5),
    );
    canvas.drawRRect(inner, Paint()..color = const Color(0xFF6E4323));

    // Furrow ridges
    for (var i = 0; i < 3; i++) {
      final fy = -10.0 + i * 10.0;
      canvas.drawLine(
        Offset(-26, fy),
        Offset(26, fy),
        Paint()
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF8A5831),
      );
      canvas.drawLine(
        Offset(-25, fy - 1.5),
        Offset(25, fy - 1.5),
        Paint()
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..color = const Color(0x45C78E5A),
      );
    }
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
          Paint()..color = p.color.withValues(alpha: alpha * 0.58),
        );
      }
    }
  }

  void _paintDepthSortedWorld(Canvas canvas) {
    final items = <_DrawItem>[];

    for (final p in world.props) {
      if (p.type == WorldPropType.gardenPlot) continue;
      items.add(_DrawItem(p.y, () => _paintProp(canvas, p)));
    }
    for (final f in world.fences) {
      items.add(_DrawItem(f.sortY, () => _paintFence(canvas, f)));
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
        _paintSpriteProp(
          canvas,
          assets.farmhouse,
          p,
          shadowRx: 145,
          shadowRy: 54,
          bounce: bounce,
        );
        _paintWindowGlow(canvas, p.x - 18, p.y - 68, 22);
        _paintWindowGlow(canvas, p.x + 62, p.y - 66, 20);
        break;
      case WorldPropType.redBarn:
        _paintSpriteProp(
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
        _paintSpriteProp(
          canvas,
          assets.stoneWell,
          p,
          shadowRx: 46,
          shadowRy: 20,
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
      case WorldPropType.flowerBush:
        _paintFlowerBush(canvas, p, bounce);
        break;
      case WorldPropType.sunflowerCluster:
        _paintSunflower(canvas, p, bounce);
        break;
      case WorldPropType.hayBale:
        _paintHayBale(canvas, p, bounce);
        break;
      case WorldPropType.woodenCrate:
        _paintWoodenCrate(canvas, p, bounce);
        break;
      case WorldPropType.lanternPost:
        _paintLanternPost(canvas, p, bounce);
        break;
      case WorldPropType.woodenSign:
        _paintWoodenSign(canvas, p, bounce);
        break;
      case WorldPropType.gardenPlot:
        break;
    }
  }

  void _paintSpriteProp(
    Canvas canvas,
    ui.Image img,
    WorldProp p, {
    required double shadowRx,
    required double shadowRy,
    required Offset bounce,
  }) {
    final drawW = img.width * p.scale;
    final drawH = img.height * p.scale;

    // Grounded soft contact shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(p.x + 12, p.y - 6),
        width: shadowRx * 2,
        height: shadowRy * 2,
      ),
      Paint()
        ..color = const Color(0x452A4E1A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.scale(bounce.dx * (p.flipX ? -1 : 1), bounce.dy);
    final dst = Rect.fromLTWH(-drawW * 0.5, -drawH + 16, drawW, drawH);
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

    // Lush dappled sunlit ground shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(p.x + 16, p.y + 4),
        width: drawW * 0.78,
        height: drawW * 0.28,
      ),
      Paint()
        ..color = const Color(0x4A294D1A)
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
    final dst = Rect.fromLTWH(-drawW * 0.5, -drawH, drawW, drawH);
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
    canvas.restore();
  }

  void _paintWindowGlow(Canvas canvas, double x, double y, double r) {
    final intensity = switch (world.mood) {
      LightingMood.morning => 0.0,
      LightingMood.goldenSunset => 0.32,
      LightingMood.cozyDusk => 0.78,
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

  void _paintFence(Canvas canvas, FenceSegment f) {
    final dx = f.x2 - f.x1;
    final dy = f.y2 - f.y1;
    final len = math.sqrt(dx * dx + dy * dy);
    final posts = math.max(2, (len / 46).round() + 1);

    // Shadow line
    canvas.drawLine(
      Offset(f.x1 + 3, f.y1 + 5),
      Offset(f.x2 + 3, f.y2 + 5),
      Paint()
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x38284B18),
    );

    // Horizontal rails
    for (final hOff in [-10.0, -21.0]) {
      canvas.drawLine(
        Offset(f.x1, f.y1 + hOff),
        Offset(f.x2, f.y2 + hOff),
        Paint()
          ..strokeWidth = 6.5
          ..strokeCap = StrokeCap.round
          ..color = _ink,
      );
      canvas.drawLine(
        Offset(f.x1, f.y1 + hOff),
        Offset(f.x2, f.y2 + hOff),
        Paint()
          ..strokeWidth = 3.6
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFC28A52),
      );
    }

    // Vertical wooden posts
    for (var i = 0; i < posts; i++) {
      final t = posts == 1 ? 0.0 : i / (posts - 1);
      final px = f.x1 + dx * t;
      final py = f.y1 + dy * t;
      final post = RRect.fromRectAndRadius(
        Rect.fromLTWH(px - 5.5, py - 32, 11, 34),
        const Radius.circular(3.5),
      );
      canvas.drawRRect(post, Paint()..color = const Color(0xFFA9713D));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(px - 3.5, py - 30, 4, 29),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFD79E63),
      );
      canvas.drawRRect(
        post,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = _ink,
      );
    }
  }

  void _paintFlowerBush(Canvas canvas, WorldProp p, Offset bounce) {
    final sway = math.sin(world.time * 1.9 + p.swayOffset) * 1.5;
    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.scale(p.scale * bounce.dx, p.scale * bounce.dy);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(4, 3), width: 66, height: 22),
      Paint()..color = const Color(0x45274B18),
    );
    // Layered lush rounded shrub puffs
    final puffs = <(Offset, double, Color)>[
      (const Offset(-16, -12), 18, const Color(0xFF397C28)),
      (const Offset(16, -11), 17, const Color(0xFF357326)),
      (Offset(sway * 0.5, -20), 21, const Color(0xFF4F9F34)),
      (Offset(-11 + sway * 0.4, -18), 16, const Color(0xFF62B83E)),
      (Offset(10 + sway * 0.4, -17), 15, const Color(0xFF56AD38)),
      (Offset(sway * 0.8, -26), 14, const Color(0xFF7CD14B)),
    ];
    for (final (c, r, col) in puffs) {
      canvas.drawCircle(c, r, Paint()..color = col);
    }
    // Blossom clusters
    final blossomColors = switch (p.colorVariant) {
      0 => [const Color(0xFFFF8DB8), const Color(0xFFFFC1DC)],
      1 => [const Color(0xFF7FD1FF), const Color(0xFFD0EFFF)],
      _ => [const Color(0xFFFFDF5A), const Color(0xFFFFF8D6)],
    };
    const spots = [
      Offset(-14, -18),
      Offset(0, -26),
      Offset(13, -17),
      Offset(-4, -11),
      Offset(8, -25),
      Offset(-18, -9),
    ];
    for (var i = 0; i < spots.length; i++) {
      final sp = spots[i].translate(sway * 0.6, 0);
      canvas.drawCircle(sp, 5.2, Paint()..color = blossomColors[i % 2]);
      canvas.drawCircle(sp, 2.0, Paint()..color = const Color(0xFFFFE57F));
    }
    canvas.restore();
  }

  void _paintSunflower(Canvas canvas, WorldProp p, Offset bounce) {
    final sway = math.sin(world.time * 2.2 + p.swayOffset) * 3.5;
    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.scale(p.scale * bounce.dx, p.scale * bounce.dy);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(2, 2), width: 22, height: 8),
      Paint()..color = const Color(0x3D264718),
    );
    // Curved green stem
    final stem = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(sway * 0.5, -24, sway, -44);
    canvas.drawPath(
      stem,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF3E8427),
    );
    // Side leaves
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-8 + sway * 0.3, -18),
        width: 15,
        height: 8,
      ),
      Paint()..color = const Color(0xFF56A835),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(8 + sway * 0.4, -24),
        width: 14,
        height: 7,
      ),
      Paint()..color = const Color(0xFF69BF3D),
    );
    // Golden petals
    canvas.translate(sway, -44);
    for (var i = 0; i < 10; i++) {
      final a = (i / 10) * math.pi * 2;
      canvas.save();
      canvas.rotate(a);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -11), width: 6.5, height: 11),
        Paint()
          ..color = i.isEven
              ? const Color(0xFFFFCA28)
              : const Color(0xFFFFB300),
      );
      canvas.restore();
    }
    canvas.drawCircle(
      Offset.zero,
      7.2,
      Paint()..color = const Color(0xFF5D3418),
    );
    canvas.drawCircle(
      const Offset(-1.8, -1.8),
      2.4,
      Paint()..color = const Color(0xFF8C5328),
    );
    canvas.restore();
  }

  void _paintHayBale(Canvas canvas, WorldProp p, Offset bounce) {
    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.scale(p.scale * bounce.dx, p.scale * bounce.dy);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(4, 5), width: 62, height: 22),
      Paint()..color = const Color(0x45354B1A),
    );
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-26, -32, 52, 34),
      const Radius.circular(14),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFFE7B646));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-24, -30, 48, 12),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFF6D56E),
    );
    // Twine bands
    for (final bx in [-10.0, 10.0]) {
      canvas.drawLine(
        Offset(bx, -32),
        Offset(bx, 2),
        Paint()
          ..strokeWidth = 2.6
          ..color = const Color(0xFFA36426),
      );
    }
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = _ink,
    );
    // Spiral side end
    canvas.drawOval(
      const Rect.fromLTWH(11, -30, 15, 30),
      Paint()..color = const Color(0xFFCF9A2F),
    );
    canvas.drawOval(
      const Rect.fromLTWH(11, -30, 15, 30),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = _ink,
    );
    canvas.restore();
  }

  void _paintWoodenCrate(Canvas canvas, WorldProp p, Offset bounce) {
    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.scale(p.scale * bounce.dx, p.scale * bounce.dy);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(2, 4), width: 44, height: 14),
      Paint()..color = const Color(0x402C4918),
    );
    final box = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-18, -22, 36, 24),
      const Radius.circular(3),
    );
    canvas.drawRRect(box, Paint()..color = const Color(0xFFC48B4E));
    for (final ly in [-14.0, -6.0]) {
      canvas.drawLine(
        Offset(-17, ly),
        Offset(17, ly),
        Paint()
          ..strokeWidth = 1.5
          ..color = _ink,
      );
    }
    canvas.drawRRect(
      box,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = _ink,
    );
    // Overflowing fresh apples or oranges!
    final fruitCol = p.colorVariant == 0
        ? const Color(0xFFE53935)
        : const Color(0xFFFF8F00);
    for (final fc in const [
      Offset(-9, -24),
      Offset(0, -26),
      Offset(9, -24),
      Offset(-4, -29),
      Offset(5, -28),
    ]) {
      canvas.drawCircle(fc, 5.5, Paint()..color = fruitCol);
      canvas.drawCircle(
        fc.translate(-1.5, -1.5),
        1.6,
        Paint()..color = const Color(0xAAFFFFFF),
      );
    }
    canvas.restore();
  }

  void _paintLanternPost(Canvas canvas, WorldProp p, Offset bounce) {
    final glow = switch (world.mood) {
      LightingMood.morning => 0.12,
      LightingMood.goldenSunset => 0.55,
      LightingMood.cozyDusk => 1.0,
    };
    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.scale(bounce.dx, bounce.dy);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(2, 2), width: 22, height: 8),
      Paint()..color = const Color(0x42264616),
    );
    // Post & curved hook
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4, -56, 8, 58),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF7D4E2A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4, -56, 8, 58),
        const Radius.circular(3),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = _ink,
    );
    canvas.drawLine(
      const Offset(0, -52),
      const Offset(16, -52),
      Paint()
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF423630),
    );
    // Warm halo glow
    if (glow > 0.05) {
      canvas.drawCircle(
        const Offset(16, -41),
        46,
        Paint()
          ..shader = ui.Gradient.radial(const Offset(16, -41), 46, [
            Color.fromRGBO(255, 214, 102, 0.58 * glow),
            const Color(0x00FFD666),
          ]),
      );
    }
    // Lantern glass
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(10, -47, 12, 13),
        const Radius.circular(3),
      ),
      Paint()
        ..color = glow > 0.4
            ? const Color(0xFFFFE57F)
            : const Color(0xFFFDF3C6),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(10, -47, 12, 13),
        const Radius.circular(3),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF3A2C24),
    );
    canvas.restore();
  }

  void _paintWoodenSign(Canvas canvas, WorldProp p, Offset bounce) {
    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.scale(bounce.dx, bounce.dy);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(3, 3), width: 34, height: 12),
      Paint()..color = const Color(0x40274817),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4, -36, 8, 38),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF8C5A2B),
    );
    final board = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-28, -50, 56, 24),
      const Radius.circular(5),
    );
    canvas.drawRRect(board, Paint()..color = const Color(0xFFD59B5C));
    canvas.drawRRect(
      board,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..color = _ink,
    );
    // Tiny painted green leaf emblem on signpost
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -38), width: 16, height: 10),
      Paint()..color = const Color(0xFF56B838),
    );
    canvas.restore();
  }

  /// Adorable articulated Green Farm 3 style smiling farmer character!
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

    // Grounded soft shadow
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 4), width: 42, height: 16),
      Paint()..color = const Color(0x52264A16),
    );

    canvas.translate(0, bob + jumpY);
    if (!f.facingRight) canvas.scale(-1, 1);

    final legSwing = walkAmp * 7.5;
    final armSwing = -walkAmp * 6.5;

    // Back leg & boot
    canvas.save();
    canvas.translate(-5, -18);
    canvas.rotate(-legSwing * 0.05);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4, 0, 8, 16),
        const Radius.circular(3.5),
      ),
      Paint()..color = const Color(0xFF2E5EA0),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(2, 16), width: 12, height: 7),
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
      Paint()..color = const Color(0xFF3972BF),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(2, 16), width: 12, height: 7),
      Paint()..color = const Color(0xFF7D4924),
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

    // Torso (cream plaid shirt + classic blue denim overalls!)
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
    // Overall straps & brass buttons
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
        2.0,
        Paint()..color = const Color(0xFFFFCA28),
      );
    }
    canvas.drawRRect(
      torso,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = _ink,
    );

    // Front arm + tiny wicker basket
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

    // Head with rosy cheeks & cheerful smiling eyes
    canvas.drawCircle(
      const Offset(0, -55),
      14.5,
      Paint()..color = const Color(0xFFFFD0AA),
    );
    canvas.drawCircle(
      const Offset(0, -55),
      14.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = _ink,
    );

    // Soft hair peeking out under hat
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

    // Rosy cheeks
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-6, -51), width: 6, height: 3.6),
      Paint()..color = const Color(0x55FF6B8A),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(8, -51), width: 6, height: 3.6),
      Paint()..color = const Color(0x55FF6B8A),
    );

    // Eyes (blinking cleanly!)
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

    // Sweet smile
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

    // Iconic wide woven straw hat with blue ribbon!
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -65), width: 42, height: 14),
      Paint()..color = const Color(0xFFF3C65F),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -65), width: 42, height: 14),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = _ink,
    );
    // Hat crown
    final crown = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-12, -77, 24, 15),
      const Radius.circular(9),
    );
    canvas.drawRRect(crown, Paint()..color = const Color(0xFFF8D678));
    // Sky-blue ribbon
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-12, -68, 24, 5),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF2E95E5),
    );
    canvas.drawRRect(
      crown,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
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
            Paint()..color = p.color.withValues(alpha: alpha * fadeIn * 0.45),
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
                    (world.mood == LightingMood.cozyDusk ? 0.85 : 0.65),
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
    // Diagonal warm golden sunbeams sweeping from top-left
    if (world.mood != LightingMood.cozyDusk) {
      final beamColor = world.mood == LightingMood.morning
          ? const Color(0x16FFF6C2)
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

    // Time-of-day atmospheric color tint wash
    switch (world.mood) {
      case LightingMood.morning:
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = const Color(0x0CFFF4C4),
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
          Paint()..color = const Color(0x5A1C2A59),
        );
        break;
    }

    // Subtle soft sunlit vignette focusing eye onto the charming farm center
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(size.width * 0.5, size.height * 0.48),
          size.longestSide * 0.72,
          const [Color(0x00000000), Color(0x331B3618)],
          const [0.55, 1.0],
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
