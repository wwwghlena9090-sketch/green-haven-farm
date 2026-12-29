import 'dart:math' as math;
import 'dart:ui';

import '../audio/farm_audio.dart';
import 'world_models.dart';

/// Holds live world simulation state, clean Green Farm 3 isometric layout,
/// camera kinematics, interactions, and living countryside ambience.
class FarmWorld {
  FarmWorld() {
    _populateWorld();
  }

  final math.Random _rng = math.Random(108);

  final List<WorldProp> props = [];
  final List<Butterfly> butterflies = [];
  final List<CloudShadow> clouds = [];
  final List<SongBird> birds = [];
  final List<Particle> particles = [];

  final FarmerEntity farmer = FarmerEntity(x: 1090, y: 740);

  double time = 0.0;
  double _smokeTimer = 0.0;
  double _pollenTimer = 0.0;
  double _rippleTimer = 0.0;

  // Camera state in world coordinates (center of viewport) + zoom
  double camX = 1125.0;
  double camY = 710.0;
  double targetCamX = 1125.0;
  double targetCamY = 710.0;
  double zoom = 0.96;
  double targetZoom = 0.96;

  LightingMood mood = LightingMood.morning;

  String? inspectedLabel;
  double inspectedTimer = 0.0;
  int interactionCount = 0;

  bool isTitleScreen = true;

  void _populateWorld() {
    // === HERO BUILDINGS (spotless bare stone foundations, zero grass skirts!) ===
    props.add(
      WorldProp(
        id: 'farmhouse',
        type: WorldPropType.farmhouse,
        x: 935,
        y: 545,
        scale: 0.60,
        hitRadius: 120,
        collisionRadius: 96,
        labelAr: 'البيت الريفي الدافئ',
      ),
    );

    props.add(
      WorldProp(
        id: 'red_barn',
        type: WorldPropType.redBarn,
        x: 1475,
        y: 515,
        scale: 0.56,
        hitRadius: 112,
        collisionRadius: 90,
        labelAr: 'الحظيرة الحمراء',
      ),
    );

    props.add(
      WorldProp(
        id: 'stone_well',
        type: WorldPropType.stoneWell,
        x: 1215,
        y: 660,
        scale: 0.34,
        hitRadius: 54,
        collisionRadius: 34,
        labelAr: 'بئر الماء الصافي',
      ),
    );

    // === NATURAL ORGANIC FARM POND (hand-painted boulders, pier, lotus & reeds) ===
    props.add(
      WorldProp(
        id: 'pond',
        type: WorldPropType.pond,
        x: FarmWorldConfig.pondX,
        y: FarmWorldConfig.pondY,
        scale: 0.72,
        hitRadius: 190,
        labelAr: 'البحيرة الصافية',
      ),
    );

    // === NEATLY ALIGNED ISOMETRIC 3×2 VEGETABLE GARDEN BEDS (ready for Phase 2!) ===
    // Placed in a dedicated sunny terrace SW of the farmhouse — ZERO overlap!
    const originX = 705.0;
    const originY = 785.0;
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < 3; col++) {
        // Exact 2:1 isometric stagger spacing
        final px = originX + col * 108.0 - row * 106.0;
        final py = originY + col * 55.0 + row * 56.0;
        props.add(
          WorldProp(
            id: 'plot_${row}_$col',
            type: WorldPropType.gardenPlot,
            x: px,
            y: py,
            scale: 0.56,
            hitRadius: 44,
            labelAr: 'أرض جاهزة للزراعة',
          ),
        );
      }
    }

    // === CLEAN WOODEN FENCE BORDER (neatly framing upper yard & garden edge) ===
    // Zero gaps, zero overlapping bushes or lanterns!
    final fenceSegments = <(double, double, double)>[
      // West border behind farmhouse garden
      (635, 565, 0.50),
      (755, 565, 0.50),
      // North-east lawn divider between farmhouse and barn
      (1195, 505, 0.50),
      (1315, 505, 0.50),
      // East side of barn
      (1685, 535, 0.50),
      (1805, 535, 0.50),
      // Clean terrace border south of garden lane
      (470, 1020, 0.52),
      (595, 1020, 0.52),
      (720, 1020, 0.52),
      // South-center rustic fence framing entrance
      (1145, 1095, 0.52),
      (1270, 1095, 0.52),
    ];
    for (var i = 0; i < fenceSegments.length; i++) {
      final (fx, fy, sc) = fenceSegments[i];
      props.add(
        WorldProp(
          id: 'fence_$i',
          type: WorldPropType.fenceH,
          x: fx,
          y: fy,
          scale: sc,
          hitRadius: 0,
        ),
      );
    }

    // === LUSH FRUIT & OLIVE ORCHARDS (balanced Green Farm 3 framing!) ===
    final orchardLayout =
        <(WorldPropType, double, double, double, bool, String)>[
          // West Apple Orchard
          (WorldPropType.appleTree, 420, 420, 0.44, false, 'شجرة تفاح مثمرة'),
          (WorldPropType.appleTree, 605, 365, 0.40, true, 'شجرة تفاح مثمرة'),
          (WorldPropType.appleTree, 325, 620, 0.46, true, 'شجرة تفاح مثمرة'),
          (WorldPropType.appleTree, 495, 610, 0.41, false, 'شجرة تفاح مثمرة'),
          (WorldPropType.appleTree, 330, 865, 0.43, false, 'شجرة تفاح مثمرة'),
          (WorldPropType.appleTree, 490, 1145, 0.44, true, 'شجرة تفاح مثمرة'),

          // North-Center & East Olive Grove
          (WorldPropType.oliveTree, 795, 320, 0.42, false, 'شجرة زيتون مباركة'),
          (WorldPropType.oliveTree, 1070, 315, 0.41, true, 'شجرة زيتون مباركة'),
          (
            WorldPropType.oliveTree,
            1690,
            355,
            0.42,
            false,
            'شجرة زيتون مباركة',
          ),
          (WorldPropType.oliveTree, 1925, 920, 0.44, true, 'شجرة زيتون مباركة'),
          (
            WorldPropType.oliveTree,
            825,
            1175,
            0.43,
            false,
            'شجرة زيتون مباركة',
          ),
          (
            WorldPropType.oliveTree,
            1195,
            1210,
            0.41,
            true,
            'شجرة زيتون مباركة',
          ),
          (
            WorldPropType.oliveTree,
            1525,
            1235,
            0.42,
            false,
            'شجرة زيتون مباركة',
          ),
          (WorldPropType.oliveTree, 235, 1060, 0.42, true, 'شجرة زيتون مباركة'),

          // East & South Citrus Orange Grove
          (
            WorldPropType.orangeTree,
            1295,
            340,
            0.39,
            true,
            'شجرة برتقال عطرية',
          ),
          (
            WorldPropType.orangeTree,
            1825,
            505,
            0.44,
            false,
            'شجرة برتقال عطرية',
          ),
          (
            WorldPropType.orangeTree,
            1895,
            695,
            0.45,
            true,
            'شجرة برتقال عطرية',
          ),
          (
            WorldPropType.orangeTree,
            1795,
            1130,
            0.44,
            false,
            'شجرة برتقال عطرية',
          ),
          (
            WorldPropType.orangeTree,
            645,
            1110,
            0.41,
            false,
            'شجرة برتقال عطرية',
          ),
        ];
    for (var i = 0; i < orchardLayout.length; i++) {
      final (type, x, y, sc, flip, label) = orchardLayout[i];
      props.add(
        WorldProp(
          id: 'tree_$i',
          type: type,
          x: x,
          y: y,
          scale: sc,
          flipX: flip,
          swayOffset: i * 1.13,
          hitRadius: 72,
          collisionRadius: 24,
          labelAr: label,
        ),
      );
    }

    // === FLOWERING SHRUBS (carefully spaced OUTSIDE all paths & fences!) ===
    final bushes = <(double, double, double, int)>[
      (742, 515, 0.46, 0),
      (1135, 448, 0.45, 1),
      (1265, 442, 0.44, 0),
      (1635, 488, 0.48, 1),
      (525, 755, 0.44, 0),
      (1385, 728, 0.44, 1),
      (1785, 815, 0.46, 0),
      (1105, 1020, 0.45, 1),
      (1720, 1055, 0.45, 0),
      (915, 1085, 0.42, 1),
    ];
    for (var i = 0; i < bushes.length; i++) {
      final (x, y, sc, variant) = bushes[i];
      props.add(
        WorldProp(
          id: 'bush_$i',
          type: WorldPropType.flowerBush,
          x: x,
          y: y,
          scale: sc,
          swayOffset: i * 0.7,
          hitRadius: 34,
          colorVariant: variant,
          labelAr: 'شجيرة أزهار ريفية',
        ),
      );
    }

    // === GOLDEN SUNFLOWERS ===
    final sunflowers = <(double, double, double)>[
      (675, 682, 0.46),
      (1335, 575, 0.44),
      (1145, 920, 0.46),
      (525, 945, 0.44),
    ];
    for (var i = 0; i < sunflowers.length; i++) {
      final (x, y, sc) = sunflowers[i];
      props.add(
        WorldProp(
          id: 'sunflower_$i',
          type: WorldPropType.sunflowerCluster,
          x: x,
          y: y,
          scale: sc,
          swayOffset: i * 0.9,
          hitRadius: 34,
          labelAr: 'دوار الشمس الذهبي',
        ),
      );
    }

    // === BARN HAY BALES & HARVEST CRATES ===
    props.add(
      WorldProp(
        id: 'hay_1',
        type: WorldPropType.hayBale,
        x: 1620,
        y: 615,
        scale: 0.46,
        hitRadius: 38,
        collisionRadius: 24,
        labelAr: 'حزم القش الذهبي',
      ),
    );
    props.add(
      WorldProp(
        id: 'hay_2',
        type: WorldPropType.hayBale,
        x: 1685,
        y: 642,
        scale: 0.42,
        hitRadius: 34,
        collisionRadius: 20,
        labelAr: 'حزم القش الذهبي',
      ),
    );
    props.add(
      WorldProp(
        id: 'crate_1',
        type: WorldPropType.woodenCrate,
        x: 1095,
        y: 590,
        scale: 0.42,
        colorVariant: 0,
        hitRadius: 30,
        labelAr: 'صندوق التفاح الطازج',
      ),
    );
    props.add(
      WorldProp(
        id: 'crate_2',
        type: WorldPropType.woodenCrate,
        x: 1380,
        y: 545,
        scale: 0.42,
        colorVariant: 1,
        hitRadius: 30,
        labelAr: 'صندوق البرتقال الطازج',
      ),
    );

    // === WARM FARM LANTERN POSTS (placed cleanly BESIDE paths, never inside!) ===
    props.add(
      WorldProp(
        id: 'lantern_1',
        type: WorldPropType.lanternPost,
        x: 892,
        y: 682,
        scale: 0.44,
        hitRadius: 30,
        labelAr: 'فانوس المزرعة',
      ),
    );
    props.add(
      WorldProp(
        id: 'lantern_2',
        type: WorldPropType.lanternPost,
        x: 1280,
        y: 810,
        scale: 0.44,
        hitRadius: 30,
        labelAr: 'فانوس البحيرة',
      ),
    );
    props.add(
      WorldProp(
        id: 'lantern_3',
        type: WorldPropType.lanternPost,
        x: 1410,
        y: 668,
        scale: 0.44,
        hitRadius: 30,
        labelAr: 'فانوس الحظيرة',
      ),
    );

    // === BUTTERFLIES ===
    const butterflyColors = [
      Color(0xFFFFD54F),
      Color(0xFFFF9EC4),
      Color(0xFF81D4FA),
      Color(0xFFFFB74D),
      Color(0xFFF3E5F5),
    ];
    for (var i = 0; i < 8; i++) {
      final bx = 480 + _rng.nextDouble() * 1240;
      final by = 420 + _rng.nextDouble() * 680;
      butterflies.add(
        Butterfly(
          homeX: bx,
          homeY: by,
          x: bx,
          y: by,
          phase: _rng.nextDouble() * math.pi * 2,
          speed: 0.65 + _rng.nextDouble() * 0.55,
          radius: 42 + _rng.nextDouble() * 56,
          wingColor: butterflyColors[i % butterflyColors.length],
        ),
      );
    }

    // === SOFT DRIFTING CLOUD SHADOWS ===
    for (var i = 0; i < 4; i++) {
      clouds.add(
        CloudShadow(
          x: _rng.nextDouble() * FarmWorldConfig.worldWidth,
          y: 220 + i * 290 + _rng.nextDouble() * 60,
          rx: 220 + _rng.nextDouble() * 140,
          ry: 90 + _rng.nextDouble() * 50,
          speed: 14 + _rng.nextDouble() * 12,
          alpha: 0.048 + _rng.nextDouble() * 0.028,
        ),
      );
    }

    // === SOARING SONGBIRDS ===
    for (var i = 0; i < 4; i++) {
      birds.add(
        SongBird(
          x: _rng.nextDouble() * FarmWorldConfig.worldWidth,
          y: 200 + _rng.nextDouble() * 520,
          speed: 44 + _rng.nextDouble() * 28,
          flapPhase: _rng.nextDouble() * math.pi * 2,
          scale: 0.72 + _rng.nextDouble() * 0.4,
        ),
      );
    }

    for (var i = 0; i < 20; i++) {
      _spawnPollen(randomPos: true);
    }
  }

  bool isInsidePond(double x, double y, {double margin = 0.0}) {
    final dx = (x - FarmWorldConfig.pondX) / (FarmWorldConfig.pondRx + margin);
    final dy = (y - FarmWorldConfig.pondY) / (FarmWorldConfig.pondRy + margin);
    return dx * dx + dy * dy <= 1.0;
  }

  void recenterCamera() {
    targetCamX = farmer.x;
    targetCamY = farmer.y - 30;
    targetZoom = 0.96;
  }

  void cycleMood() {
    mood = mood.next;
    showLabel(mood.arabicLabel);
  }

  void showLabel(String text) {
    inspectedLabel = text;
    inspectedTimer = 2.4;
  }

  void update(double dt, Size viewport) {
    final safeDt = dt.clamp(0.0, 0.05);
    time += safeDt;

    if (isTitleScreen) {
      targetCamX = 1135 + math.sin(time * 0.22) * 140;
      targetCamY = 690 + math.cos(time * 0.18) * 52;
      targetZoom = 0.92 + math.sin(time * 0.15) * 0.04;
    }

    final clampedTarget = _clampCamera(
      targetCamX,
      targetCamY,
      targetZoom,
      viewport,
    );
    targetCamX = clampedTarget.dx;
    targetCamY = clampedTarget.dy;
    final lerpFactor = 1.0 - math.exp(-safeDt * 8.5);
    camX += (targetCamX - camX) * lerpFactor;
    camY += (targetCamY - camY) * lerpFactor;
    zoom += (targetZoom - zoom) * lerpFactor;

    if (inspectedTimer > 0) {
      inspectedTimer = math.max(0.0, inspectedTimer - safeDt);
      if (inspectedTimer == 0.0) inspectedLabel = null;
    }

    for (final p in props) {
      if (p.bounceTime > 0) {
        p.bounceTime = math.max(0.0, p.bounceTime - safeDt * 2.1);
      }
    }

    _updateFarmer(safeDt);
    _updateAmbience(safeDt);
    _updateParticles(safeDt);
  }

  Offset _clampCamera(double cx, double cy, double z, Size viewport) {
    if (viewport.isEmpty) return Offset(cx, cy);
    final halfW = (viewport.width * 0.5) / z;
    final halfH = (viewport.height * 0.5) / z;
    final minX = math.min(FarmWorldConfig.worldWidth * 0.5, halfW + 40);
    final maxX = math.max(
      FarmWorldConfig.worldWidth * 0.5,
      FarmWorldConfig.worldWidth - halfW - 40,
    );
    final minY = math.min(FarmWorldConfig.worldHeight * 0.5, halfH + 40);
    final maxY = math.max(
      FarmWorldConfig.worldHeight * 0.5,
      FarmWorldConfig.worldHeight - halfH - 40,
    );
    return Offset(cx.clamp(minX, maxX), cy.clamp(minY, maxY));
  }

  void panByScreenDelta(Offset screenDelta, Size viewport) {
    if (isTitleScreen) return;
    targetCamX -= screenDelta.dx / zoom;
    targetCamY -= screenDelta.dy / zoom;
    final clamped = _clampCamera(targetCamX, targetCamY, targetZoom, viewport);
    targetCamX = clamped.dx;
    targetCamY = clamped.dy;
    camX += (targetCamX - camX) * 0.6;
    camY += (targetCamY - camY) * 0.6;
  }

  void setZoomTarget(double newZoom, Size viewport) {
    if (isTitleScreen) return;
    targetZoom = newZoom.clamp(0.68, 1.85);
    final clamped = _clampCamera(targetCamX, targetCamY, targetZoom, viewport);
    targetCamX = clamped.dx;
    targetCamY = clamped.dy;
  }

  void handleWorldTap(Offset worldPos) {
    if (isTitleScreen) return;

    if (isInsidePond(worldPos.dx, worldPos.dy, margin: 4)) {
      _spawnWaterSplash(worldPos.dx, worldPos.dy);
      FarmAudio.instance.playSfx(
        'sfx_water_splash',
        volume: 0.78,
        rate: 0.94 + _rng.nextDouble() * 0.14,
      );
      showLabel('البحيرة الصافية');
      interactionCount++;
      return;
    }

    WorldProp? bestProp;
    double bestDist = double.infinity;
    for (final p in props) {
      if (!p.isInteractive || p.type == WorldPropType.pond) continue;
      final hitCenterY = switch (p.type) {
        WorldPropType.appleTree ||
        WorldPropType.orangeTree ||
        WorldPropType.oliveTree => p.y - 95,
        WorldPropType.farmhouse => p.y - 80,
        WorldPropType.redBarn => p.y - 72,
        WorldPropType.stoneWell => p.y - 42,
        WorldPropType.lanternPost => p.y - 38,
        _ => p.y - 20,
      };
      final d = (Offset(worldPos.dx - p.x, worldPos.dy - hitCenterY)).distance;
      if (d <= p.hitRadius && d < bestDist) {
        bestDist = d;
        bestProp = p;
      }
    }

    if (bestProp != null) {
      _interactWithProp(bestProp);
      return;
    }

    final tx = worldPos.dx.clamp(140.0, FarmWorldConfig.worldWidth - 140.0);
    final ty = worldPos.dy.clamp(220.0, FarmWorldConfig.worldHeight - 130.0);
    if (!isInsidePond(tx, ty, margin: 22)) {
      farmer.targetX = tx;
      farmer.targetY = ty;
      farmer.facingRight = tx >= farmer.x;
      _spawnTapRing(tx, ty);
      FarmAudio.instance.playSfx(
        'sfx_tap',
        volume: 0.55,
        rate: 0.96 + _rng.nextDouble() * 0.10,
      );
    }
  }

  void _interactWithProp(WorldProp p) {
    p.triggerBounce();
    interactionCount++;
    showLabel(p.labelAr);

    switch (p.type) {
      case WorldPropType.appleTree:
      case WorldPropType.orangeTree:
      case WorldPropType.oliveTree:
        FarmAudio.instance.playSfx(
          'sfx_tree_rustle',
          volume: 0.78,
          rate: 0.92 + _rng.nextDouble() * 0.16,
        );
        final leafColors = switch (p.type) {
          WorldPropType.appleTree => [
            const Color(0xFF66BB44),
            const Color(0xFF9BE05B),
            const Color(0xFFE53935),
          ],
          WorldPropType.orangeTree => [
            const Color(0xFF53A638),
            const Color(0xFFFFF8E1),
            const Color(0xFFFF9800),
          ],
          _ => [
            const Color(0xFF95AF7A),
            const Color(0xFFC3D1A7),
            const Color(0xFF6B536D),
          ],
        };
        for (var i = 0; i < 14; i++) {
          particles.add(
            Particle(
              kind: ParticleKind.leaf,
              x: p.x + (_rng.nextDouble() - 0.5) * 110,
              y: p.y - 125 + (_rng.nextDouble() - 0.5) * 70,
              vx: (_rng.nextDouble() - 0.5) * 65 + 14,
              vy: 30 + _rng.nextDouble() * 55,
              life: 1.4 + _rng.nextDouble() * 0.9,
              maxLife: 2.3,
              size: 6 + _rng.nextDouble() * 5,
              color: leafColors[_rng.nextInt(leafColors.length)],
              rotation: _rng.nextDouble() * math.pi * 2,
              rotSpeed: (_rng.nextDouble() - 0.5) * 6.0,
            ),
          );
        }
        _spawnSparkles(p.x, p.y - 115, 7);
        break;
      case WorldPropType.stoneWell:
        FarmAudio.instance.playSfx('sfx_water_splash', volume: 0.80);
        _spawnSparkles(p.x, p.y - 52, 9);
        for (var i = 0; i < 8; i++) {
          final ang = -math.pi * (0.2 + _rng.nextDouble() * 0.6);
          final spd = 70 + _rng.nextDouble() * 55;
          particles.add(
            Particle(
              kind: ParticleKind.droplet,
              x: p.x,
              y: p.y - 42,
              vx: math.cos(ang) * spd,
              vy: math.sin(ang) * spd,
              life: 0.65,
              maxLife: 0.65,
              size: 4.5,
              color: const Color(0xFF7BE0FF),
            ),
          );
        }
        break;
      case WorldPropType.farmhouse:
      case WorldPropType.redBarn:
        FarmAudio.instance.playSfx('sfx_bell_chime', volume: 0.65);
        _spawnSparkles(p.x, p.y - 95, 10);
        break;
      case WorldPropType.flowerBush:
      case WorldPropType.sunflowerCluster:
        FarmAudio.instance.playSfx('sfx_tap', volume: 0.55, rate: 1.18);
        for (var i = 0; i < 8; i++) {
          particles.add(
            Particle(
              kind: ParticleKind.petal,
              x: p.x + (_rng.nextDouble() - 0.5) * 40,
              y: p.y - 24,
              vx: (_rng.nextDouble() - 0.5) * 60,
              vy: -35 - _rng.nextDouble() * 45,
              life: 1.1,
              maxLife: 1.1,
              size: 5 + _rng.nextDouble() * 3,
              color: p.type == WorldPropType.sunflowerCluster
                  ? const Color(0xFFFFD54F)
                  : const Color(0xFFFF9EC4),
              rotation: _rng.nextDouble() * math.pi,
              rotSpeed: 4.0,
            ),
          );
        }
        break;
      default:
        FarmAudio.instance.playSfx('sfx_tap', volume: 0.6);
        _spawnSparkles(p.x, p.y - 28, 6);
        break;
    }

    farmer.happyJump = 1.0;
    farmer.facingRight = p.x >= farmer.x;
  }

  void _updateFarmer(double dt) {
    final dx = farmer.targetX - farmer.x;
    final dy = farmer.targetY - farmer.y;
    final dist = math.sqrt(dx * dx + dy * dy);

    if (dist > 6.0) {
      farmer.isMoving = true;
      const speed = 160.0;
      final step = math.min(dist, speed * dt);
      final nx = dx / dist;
      final ny = dy / dist;
      final nextX = farmer.x + nx * step;
      final nextY = farmer.y + ny * step;

      if (!isInsidePond(nextX, nextY, margin: 22)) {
        farmer.x = nextX;
        farmer.y = nextY;
      } else {
        farmer.targetX = farmer.x;
        farmer.targetY = farmer.y;
      }

      if (nx.abs() > 0.08) farmer.facingRight = nx > 0;
      farmer.walkCycle += dt * 11.5;

      farmer.stepSoundTimer -= dt;
      if (farmer.stepSoundTimer <= 0) {
        farmer.stepSoundTimer = 0.28;
        if (!isTitleScreen) {
          FarmAudio.instance.playSfx(
            'sfx_step_grass',
            volume: 0.34,
            rate: 0.88 + _rng.nextDouble() * 0.24,
          );
        }
      }
      farmer.dustTimer -= dt;
      if (farmer.dustTimer <= 0) {
        farmer.dustTimer = 0.14;
        particles.add(
          Particle(
            kind: ParticleKind.dust,
            x: farmer.x + (_rng.nextDouble() - 0.5) * 14,
            y: farmer.y + 4,
            vx: -nx * 24 + (_rng.nextDouble() - 0.5) * 16,
            vy: -14 - _rng.nextDouble() * 14,
            life: 0.55,
            maxLife: 0.55,
            size: 5 + _rng.nextDouble() * 4,
            color: const Color(0xFFEFE6C8),
          ),
        );
      }
    } else {
      farmer.isMoving = false;
      farmer.idleTime += dt;
    }

    if (farmer.happyJump > 0) {
      farmer.happyJump = math.max(0.0, farmer.happyJump - dt * 2.8);
    }

    farmer.blinkTimer -= dt;
    if (farmer.blinkTimer <= 0) {
      if (farmer.isBlinking) {
        farmer.isBlinking = false;
        farmer.blinkTimer = 2.6 + _rng.nextDouble() * 3.0;
      } else {
        farmer.isBlinking = true;
        farmer.blinkTimer = 0.13;
      }
    }
  }

  void _updateAmbience(double dt) {
    _smokeTimer -= dt;
    if (_smokeTimer <= 0) {
      _smokeTimer = 0.62;
      particles.add(
        Particle(
          kind: ParticleKind.smoke,
          x: 922,
          y: 256,
          vx: 14 + _rng.nextDouble() * 10,
          vy: -24 - _rng.nextDouble() * 10,
          life: 2.6,
          maxLife: 2.6,
          size: 10,
          color: mood == LightingMood.cozyDusk
              ? const Color(0xFFD8D0E4)
              : const Color(0xFFFFFDF8),
        ),
      );
    }

    _pollenTimer -= dt;
    if (_pollenTimer <= 0 && particles.length < 120) {
      _pollenTimer = 0.45;
      _spawnPollen(randomPos: false);
    }

    _rippleTimer -= dt;
    if (_rippleTimer <= 0) {
      _rippleTimer = 1.05;
      final rx = FarmWorldConfig.pondX + (_rng.nextDouble() - 0.5) * 240;
      final ry = FarmWorldConfig.pondY + (_rng.nextDouble() - 0.5) * 120;
      if (isInsidePond(rx, ry, margin: -30)) {
        particles.add(
          Particle(
            kind: ParticleKind.ripple,
            x: rx,
            y: ry,
            vx: 0,
            vy: 0,
            life: 1.5,
            maxLife: 1.5,
            size: 8,
            color: const Color(0xFFFFFFFF),
          ),
        );
      }
    }

    for (final b in butterflies) {
      b.phase += dt * b.speed;
      final nx =
          b.homeX + math.cos(b.phase) * b.radius + math.sin(b.phase * 2.3) * 18;
      final ny = b.homeY + math.sin(b.phase * 1.4) * (b.radius * 0.55);
      b.heading = math.atan2(ny - b.y, nx - b.x);
      b.x = nx;
      b.y = ny;
    }

    for (final c in clouds) {
      c.x += c.speed * dt;
      if (c.x - c.rx > FarmWorldConfig.worldWidth + 120) {
        c.x = -c.rx - 100;
      }
    }

    for (final bd in birds) {
      bd.x += bd.speed * dt;
      bd.y += math.sin(time * 0.9 + bd.flapPhase) * 6 * dt;
      bd.flapPhase += dt * 7.5;
      if (bd.x > FarmWorldConfig.worldWidth + 140) {
        bd.x = -120;
        bd.y = 180 + _rng.nextDouble() * 520;
      }
    }
  }

  void _updateParticles(double dt) {
    for (var i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      p.life -= dt;
      if (p.isDead) {
        particles.removeAt(i);
        continue;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.rotation += p.rotSpeed * dt;

      switch (p.kind) {
        case ParticleKind.leaf:
          p.vx += math.sin(time * 4.0 + p.rotation) * 32 * dt;
          p.vy = math.min(68.0, p.vy + 18 * dt);
          break;
        case ParticleKind.petal:
          p.vy += 90 * dt;
          p.vx += math.sin(time * 5.0 + p.rotation) * 26 * dt;
          break;
        case ParticleKind.droplet:
          p.vy += 260 * dt;
          break;
        case ParticleKind.smoke:
          p.size += 10 * dt;
          p.vx += 4 * dt;
          break;
        case ParticleKind.ripple:
          p.size += 24 * dt;
          break;
        case ParticleKind.tapRing:
          p.size += 64 * dt;
          break;
        case ParticleKind.pollen:
          p.x += math.sin(time * 0.9 + p.rotation) * 14 * dt;
          break;
        case ParticleKind.dust:
          p.size += 8 * dt;
          break;
        case ParticleKind.sparkle:
          p.vy -= 18 * dt;
          break;
      }
    }
  }

  void _spawnPollen({required bool randomPos}) {
    particles.add(
      Particle(
        kind: ParticleKind.pollen,
        x: randomPos ? _rng.nextDouble() * FarmWorldConfig.worldWidth : -20,
        y: 120 + _rng.nextDouble() * (FarmWorldConfig.worldHeight - 240),
        vx: 14 + _rng.nextDouble() * 18,
        vy: -6 + _rng.nextDouble() * 12,
        life: 7 + _rng.nextDouble() * 6,
        maxLife: 13,
        size: 2.2 + _rng.nextDouble() * 2.2,
        color: mood == LightingMood.cozyDusk
            ? const Color(0xFFFFEE88)
            : const Color(0xFFFFF8D6),
        rotation: _rng.nextDouble() * 6.28,
      ),
    );
  }

  void _spawnTapRing(double x, double y) {
    particles.add(
      Particle(
        kind: ParticleKind.tapRing,
        x: x,
        y: y,
        vx: 0,
        vy: 0,
        life: 0.45,
        maxLife: 0.45,
        size: 6,
        color: const Color(0xFFFFF6C2),
      ),
    );
  }

  void _spawnWaterSplash(double x, double y) {
    particles.add(
      Particle(
        kind: ParticleKind.ripple,
        x: x,
        y: y,
        vx: 0,
        vy: 0,
        life: 0.9,
        maxLife: 0.9,
        size: 8,
        color: const Color(0xFFFFFFFF),
      ),
    );
    for (var i = 0; i < 9; i++) {
      final a = -math.pi * (0.15 + _rng.nextDouble() * 0.7);
      final s = 60 + _rng.nextDouble() * 65;
      particles.add(
        Particle(
          kind: ParticleKind.droplet,
          x: x,
          y: y,
          vx: math.cos(a) * s,
          vy: math.sin(a) * s,
          life: 0.58,
          maxLife: 0.58,
          size: 4.5,
          color: const Color(0xFFD6F7FF),
        ),
      );
    }
  }

  void _spawnSparkles(double x, double y, int count) {
    for (var i = 0; i < count; i++) {
      final a = (i / count) * math.pi * 2 + _rng.nextDouble() * 0.4;
      final spd = 25 + _rng.nextDouble() * 48;
      particles.add(
        Particle(
          kind: ParticleKind.sparkle,
          x: x + math.cos(a) * 18,
          y: y + math.sin(a) * 12,
          vx: math.cos(a) * spd,
          vy: math.sin(a) * spd - 22,
          life: 0.65 + _rng.nextDouble() * 0.35,
          maxLife: 1.0,
          size: 7 + _rng.nextDouble() * 5,
          color: i.isEven ? const Color(0xFFFFE57F) : const Color(0xFFFFFFFF),
        ),
      );
    }
  }
}
