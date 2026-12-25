import 'dart:math' as math;
import 'dart:ui';

import '../audio/farm_audio.dart';
import 'world_models.dart';

/// Holds live world simulation state, camera kinematics, interactions, and ambience.
class FarmWorld {
  FarmWorld() {
    _populateWorld();
  }

  final math.Random _rng = math.Random(108);

  final List<WorldProp> props = [];
  final List<FenceSegment> fences = [];
  final List<GrassTuft> grassTufts = [];
  final List<PondLily> pondLilies = [];
  final List<Butterfly> butterflies = [];
  final List<CloudShadow> clouds = [];
  final List<SongBird> birds = [];
  final List<Particle> particles = [];

  final FarmerEntity farmer = FarmerEntity(x: 1030, y: 745);

  double time = 0.0;
  double _smokeTimer = 0.0;
  double _pollenTimer = 0.0;
  double _rippleTimer = 0.0;

  // Camera state in world coordinates (center of viewport) + zoom
  double camX = 1090.0;
  double camY = 700.0;
  double targetCamX = 1090.0;
  double targetCamY = 700.0;
  double zoom = 1.0;
  double targetZoom = 1.0;

  LightingMood mood = LightingMood.morning;

  // Temporary feedback banner when player taps an interactive object
  String? inspectedLabel;
  double inspectedTimer = 0.0;
  int interactionCount = 0;

  bool isTitleScreen = true;

  void _populateWorld() {
    // === HERO BUILDINGS ===
    props.add(
      WorldProp(
        id: 'farmhouse',
        type: WorldPropType.farmhouse,
        x: 920,
        y: 560,
        scale: 0.62,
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
        y: 495,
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
        x: 1175,
        y: 675,
        scale: 0.34,
        hitRadius: 52,
        collisionRadius: 34,
        labelAr: 'بئر الماء الصافي',
      ),
    );

    // === LUSH FRUIT & OLIVE ORCHARDS (showcasing richer variety than Green Farm 3!) ===
    final orchardLayout =
        <(WorldPropType, double, double, double, bool, String)>[
          // Apple Orchard (West sunlit slope)
          (WorldPropType.appleTree, 430, 420, 0.43, false, 'شجرة تفاح مثمرة'),
          (WorldPropType.appleTree, 605, 360, 0.39, true, 'شجرة تفاح مثمرة'),
          (WorldPropType.appleTree, 330, 590, 0.46, true, 'شجرة تفاح مثمرة'),
          (WorldPropType.appleTree, 535, 575, 0.41, false, 'شجرة تفاح مثمرة'),
          (WorldPropType.appleTree, 370, 825, 0.42, false, 'شجرة تفاح مثمرة'),
          (WorldPropType.appleTree, 625, 980, 0.44, true, 'شجرة تفاح مثمرة'),

          // Citrus Orange Grove (South-East & South-West warmth)
          (
            WorldPropType.orangeTree,
            1790,
            520,
            0.43,
            false,
            'شجرة برتقال عطرية',
          ),
          (
            WorldPropType.orangeTree,
            1900,
            710,
            0.45,
            true,
            'شجرة برتقال عطرية',
          ),
          (
            WorldPropType.orangeTree,
            1765,
            1085,
            0.43,
            false,
            'شجرة برتقال عطرية',
          ),
          (
            WorldPropType.orangeTree,
            445,
            1065,
            0.41,
            false,
            'شجرة برتقال عطرية',
          ),
          (
            WorldPropType.orangeTree,
            1275,
            355,
            0.38,
            true,
            'شجرة برتقال عطرية',
          ),

          // Ancient Mediterranean Olive Trees (Signature beauty of Green Haven!)
          (WorldPropType.oliveTree, 765, 345, 0.42, false, 'شجرة زيتون مباركة'),
          (WorldPropType.oliveTree, 1055, 335, 0.40, true, 'شجرة زيتون مباركة'),
          (
            WorldPropType.oliveTree,
            1680,
            360,
            0.41,
            false,
            'شجرة زيتون مباركة',
          ),
          (WorldPropType.oliveTree, 1920, 955, 0.44, true, 'شجرة زيتون مباركة'),
          (
            WorldPropType.oliveTree,
            875,
            1140,
            0.43,
            false,
            'شجرة زيتون مباركة',
          ),
          (
            WorldPropType.oliveTree,
            1205,
            1150,
            0.40,
            true,
            'شجرة زيتون مباركة',
          ),
          (
            WorldPropType.oliveTree,
            1525,
            1185,
            0.42,
            false,
            'شجرة زيتون مباركة',
          ),
          (WorldPropType.oliveTree, 240, 960, 0.42, true, 'شجرة زيتون مباركة'),
          (
            WorldPropType.oliveTree,
            1980,
            415,
            0.39,
            false,
            'شجرة زيتون مباركة',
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

    // === STARTER GARDEN SOIL PLOTS (ready for Phase 2 vegetables!) ===
    const plotStartX = 685.0;
    const plotStartY = 740.0;
    for (var r = 0; r < 2; r++) {
      for (var c = 0; c < 3; c++) {
        props.add(
          WorldProp(
            id: 'plot_${r}_$c',
            type: WorldPropType.gardenPlot,
            x: plotStartX + c * 92 + r * 26,
            y: plotStartY + r * 66,
            scale: 1.0,
            hitRadius: 42,
            labelAr: 'أرض جاهزة للزراعة',
          ),
        );
      }
    }

    // === DECORATIVE FARM DETAILS ===
    final bushes = <(double, double, double, int)>[
      (785, 585, 1.0, 0),
      (1060, 560, 0.95, 1),
      (1345, 515, 0.95, 2),
      (1610, 540, 1.05, 0),
      (1245, 735, 0.85, 1),
      (565, 725, 0.95, 2),
      (1235, 905, 1.0, 0),
      (1695, 765, 0.9, 1),
      (975, 965, 0.95, 2),
      (1675, 975, 0.95, 0),
      (670, 515, 0.88, 1),
      (1140, 440, 0.92, 2),
    ];
    for (var i = 0; i < bushes.length; i++) {
      final (x, y, sc, v) = bushes[i];
      props.add(
        WorldProp(
          id: 'bush_$i',
          type: WorldPropType.flowerBush,
          x: x,
          y: y,
          scale: sc,
          swayOffset: i * 0.7,
          hitRadius: 34,
          labelAr: 'شجيرة أزهار ريفية',
          colorVariant: v,
        ),
      );
    }

    // Cheerful golden sunflowers along the farmhouse lane & barn
    final sunflowers = <(double, double, double)>[
      (815, 650, 1.0),
      (845, 665, 0.88),
      (1355, 610, 0.95),
      (1382, 622, 0.85),
      (610, 865, 1.02),
      (640, 882, 0.84),
      (1150, 960, 0.98),
      (1178, 972, 0.86),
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
          hitRadius: 30,
          labelAr: 'دوار الشمس الذهبي',
        ),
      );
    }

    // Golden hay bales near the barn
    props.add(
      WorldProp(
        id: 'hay_1',
        type: WorldPropType.hayBale,
        x: 1625,
        y: 625,
        scale: 1.05,
        hitRadius: 36,
        collisionRadius: 24,
        labelAr: 'حزم القش الذهبي',
      ),
    );
    props.add(
      WorldProp(
        id: 'hay_2',
        type: WorldPropType.hayBale,
        x: 1672,
        y: 642,
        scale: 0.92,
        hitRadius: 34,
        collisionRadius: 20,
        labelAr: 'حزم القش الذهبي',
      ),
    );

    // Wooden harvest crates by the farmhouse & barn
    props.add(
      WorldProp(
        id: 'crate_1',
        type: WorldPropType.woodenCrate,
        x: 1035,
        y: 632,
        scale: 1.0,
        hitRadius: 30,
        labelAr: 'صندوق المحصول',
      ),
    );
    props.add(
      WorldProp(
        id: 'crate_2',
        type: WorldPropType.woodenCrate,
        x: 1365,
        y: 560,
        scale: 0.95,
        hitRadius: 28,
        colorVariant: 1,
        labelAr: 'صندوق البرتقال',
      ),
    );

    // Warm rustic lantern posts (glow softly in Golden Sunset & Cozy Dusk!)
    props.add(
      WorldProp(
        id: 'lantern_1',
        type: WorldPropType.lanternPost,
        x: 998,
        y: 695,
        hitRadius: 28,
        labelAr: 'فانوس المزرعة',
      ),
    );
    props.add(
      WorldProp(
        id: 'lantern_2',
        type: WorldPropType.lanternPost,
        x: 1270,
        y: 775,
        hitRadius: 28,
        labelAr: 'فانوس البحيرة',
      ),
    );
    props.add(
      WorldProp(
        id: 'lantern_3',
        type: WorldPropType.lanternPost,
        x: 1320,
        y: 600,
        hitRadius: 28,
        labelAr: 'فانوس الحظيرة',
      ),
    );

    // Cute wooden farm sign welcoming the player
    props.add(
      WorldProp(
        id: 'sign_1',
        type: WorldPropType.woodenSign,
        x: 970,
        y: 880,
        hitRadius: 36,
        labelAr: 'أهلاً بك في الواحة الخضراء',
      ),
    );

    // === WOODEN FENCES ===
    // Framing the starter garden beds
    fences.addAll(const [
      FenceSegment(x1: 635, y1: 690, x2: 960, y2: 690),
      FenceSegment(x1: 635, y1: 690, x2: 635, y2: 865),
      FenceSegment(x1: 635, y1: 865, x2: 810, y2: 865),
      FenceSegment(x1: 880, y1: 865, x2: 985, y2: 865),
      // Framing upper orchard edge
      FenceSegment(x1: 645, y1: 455, x2: 800, y2: 455),
      FenceSegment(x1: 1125, y1: 420, x2: 1350, y2: 420),
      FenceSegment(x1: 1620, y1: 455, x2: 1790, y2: 455),
      // Charming southern rustic fence border
      FenceSegment(x1: 680, y1: 1030, x2: 930, y2: 1030),
      FenceSegment(x1: 1105, y1: 1030, x2: 1295, y2: 1030),
    ]);

    // === POND LILY PADS ===
    pondLilies.addAll(const [
      PondLily(
        x: 1385,
        y: 855,
        radius: 22,
        angle: 0.4,
        hasLotus: true,
        phase: 0.0,
      ),
      PondLily(
        x: 1418,
        y: 922,
        radius: 16,
        angle: 2.1,
        hasLotus: false,
        phase: 1.2,
      ),
      PondLily(
        x: 1565,
        y: 842,
        radius: 20,
        angle: 1.0,
        hasLotus: true,
        phase: 2.4,
      ),
      PondLily(
        x: 1612,
        y: 905,
        radius: 18,
        angle: 3.3,
        hasLotus: false,
        phase: 3.7,
      ),
      PondLily(
        x: 1475,
        y: 965,
        radius: 19,
        angle: 5.0,
        hasLotus: true,
        phase: 4.5,
      ),
      PondLily(
        x: 1525,
        y: 818,
        radius: 15,
        angle: 0.8,
        hasLotus: false,
        phase: 5.1,
      ),
    ]);

    // === WILDFLOWERS & SWAYING GRASS TUFTS ===
    const flowerPalette = [
      Color(0xFFFFF8D6), // Daisy cream
      Color(0xFFFFDE4D), // Buttercup yellow
      Color(0xFFFF88AA), // Wild rose pink
      Color(0xFF9AD9FF), // Forget-me-not blue
      Color(0xFFE7B8FF), // Lavender
    ];
    for (var i = 0; i < 160; i++) {
      final gx = 120 + _rng.nextDouble() * (FarmWorldConfig.worldWidth - 240);
      final gy = 140 + _rng.nextDouble() * (FarmWorldConfig.worldHeight - 260);
      if (isInsidePond(gx, gy, margin: 28)) continue;
      final hasFlower = _rng.nextDouble() < 0.44;
      grassTufts.add(
        GrassTuft(
          x: gx,
          y: gy,
          scale: 0.72 + _rng.nextDouble() * 0.55,
          phase: _rng.nextDouble() * math.pi * 2,
          hasFlower: hasFlower,
          flowerColor: flowerPalette[_rng.nextInt(flowerPalette.length)],
        ),
      );
    }

    // === BUTTERFLIES ===
    const butterflyColors = [
      Color(0xFFFFD54F),
      Color(0xFFFF9EC4),
      Color(0xFF81D4FA),
      Color(0xFFFFB74D),
      Color(0xFFF3E5F5),
    ];
    for (var i = 0; i < 9; i++) {
      final bx = 460 + _rng.nextDouble() * 1300;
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
    for (var i = 0; i < 5; i++) {
      clouds.add(
        CloudShadow(
          x: _rng.nextDouble() * FarmWorldConfig.worldWidth,
          y: 180 + i * 260 + _rng.nextDouble() * 80,
          rx: 210 + _rng.nextDouble() * 140,
          ry: 85 + _rng.nextDouble() * 50,
          speed: 14 + _rng.nextDouble() * 12,
          alpha: 0.055 + _rng.nextDouble() * 0.035,
        ),
      );
    }

    // === SOARING SONGBIRDS ===
    for (var i = 0; i < 4; i++) {
      birds.add(
        SongBird(
          x: _rng.nextDouble() * FarmWorldConfig.worldWidth,
          y: 190 + _rng.nextDouble() * 520,
          speed: 44 + _rng.nextDouble() * 28,
          flapPhase: _rng.nextDouble() * math.pi * 2,
          scale: 0.72 + _rng.nextDouble() * 0.4,
        ),
      );
    }

    // Initial floating golden pollen
    for (var i = 0; i < 24; i++) {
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
    targetZoom = 1.0;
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

    // Gentle living showcase pan on the title screen
    if (isTitleScreen) {
      targetCamX = 1120 + math.sin(time * 0.22) * 145;
      targetCamY = 675 + math.cos(time * 0.18) * 58;
      targetZoom = 0.96 + math.sin(time * 0.15) * 0.04;
    }

    // Clamp & smooth camera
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

    // Update label timer
    if (inspectedTimer > 0) {
      inspectedTimer = math.max(0.0, inspectedTimer - safeDt);
      if (inspectedTimer == 0) inspectedLabel = null;
    }

    // Update prop bounce timers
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
    // Direct responsive follow during drag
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

  /// Handles player tap in world coordinates: checks props, pond, or walks farmer!
  void handleWorldTap(Offset worldPos) {
    if (isTitleScreen) return;

    // 1. Check pond tap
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

    // 2. Check interactive props (front-most first by sortY)
    WorldProp? bestProp;
    double bestDist = double.infinity;
    for (final p in props) {
      if (!p.isInteractive) continue;
      // Offset hit center slightly upward for tall trees & buildings
      final hitCenterY = switch (p.type) {
        WorldPropType.appleTree ||
        WorldPropType.orangeTree ||
        WorldPropType.oliveTree => p.y - 95,
        WorldPropType.farmhouse => p.y - 80,
        WorldPropType.redBarn => p.y - 72,
        WorldPropType.stoneWell => p.y - 42,
        _ => p.y - 18,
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

    // 3. Otherwise walk the smiling farmer there!
    final tx = worldPos.dx.clamp(140.0, FarmWorldConfig.worldWidth - 140.0);
    final ty = worldPos.dy.clamp(220.0, FarmWorldConfig.worldHeight - 130.0);
    if (!isInsidePond(tx, ty, margin: 20)) {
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
      case WorldPropType.woodenSign:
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

    // Farmer smiles and does a cute tiny hop when player interacts!
    farmer.happyJump = 1.0;
    farmer.facingRight = p.x >= farmer.x;
  }

  void _updateFarmer(double dt) {
    final dx = farmer.targetX - farmer.x;
    final dy = farmer.targetY - farmer.y;
    final dist = math.sqrt(dx * dx + dy * dy);

    if (dist > 6.0) {
      farmer.isMoving = true;
      const speed = 158.0;
      final step = math.min(dist, speed * dt);
      final nx = dx / dist;
      final ny = dy / dist;
      final nextX = farmer.x + nx * step;
      final nextY = farmer.y + ny * step;

      if (!isInsidePond(nextX, nextY, margin: 18)) {
        farmer.x = nextX;
        farmer.y = nextY;
      } else {
        farmer.targetX = farmer.x;
        farmer.targetY = farmer.y;
      }

      if (nx.abs() > 0.08) farmer.facingRight = nx > 0;
      farmer.walkCycle += dt * 11.5;

      // Subtle grass footsteps + dust puffs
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

    // Natural eye blinking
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
    // Farmhouse chimney smoke puffs
    _smokeTimer -= dt;
    if (_smokeTimer <= 0) {
      _smokeTimer = 0.58;
      particles.add(
        Particle(
          kind: ParticleKind.smoke,
          x: 904,
          y: 416,
          vx: 14 + _rng.nextDouble() * 10,
          vy: -26 - _rng.nextDouble() * 12,
          life: 2.8,
          maxLife: 2.8,
          size: 11,
          color: mood == LightingMood.cozyDusk
              ? const Color(0xFFD8D0E4)
              : const Color(0xFFFFFDF8),
        ),
      );
    }

    // Gentle sunlit pollen motes
    _pollenTimer -= dt;
    if (_pollenTimer <= 0 && particles.length < 130) {
      _pollenTimer = 0.42;
      _spawnPollen(randomPos: false);
    }

    // Ambient pond shimmer ripples
    _rippleTimer -= dt;
    if (_rippleTimer <= 0) {
      _rippleTimer = 0.95;
      final rx = FarmWorldConfig.pondX + (_rng.nextDouble() - 0.5) * 280;
      final ry = FarmWorldConfig.pondY + (_rng.nextDouble() - 0.5) * 140;
      if (isInsidePond(rx, ry, margin: -24)) {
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

    // Butterflies
    for (final b in butterflies) {
      b.phase += dt * b.speed;
      final nx =
          b.homeX + math.cos(b.phase) * b.radius + math.sin(b.phase * 2.3) * 18;
      final ny = b.homeY + math.sin(b.phase * 1.4) * (b.radius * 0.55);
      b.heading = math.atan2(ny - b.y, nx - b.x);
      b.x = nx;
      b.y = ny;
    }

    // Cloud shadows
    for (final c in clouds) {
      c.x += c.speed * dt;
      if (c.x - c.rx > FarmWorldConfig.worldWidth + 120) {
        c.x = -c.rx - 100;
      }
    }

    // Songbirds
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
          p.size += 11 * dt;
          p.vx += 4 * dt;
          break;
        case ParticleKind.ripple:
          p.size += 26 * dt;
          break;
        case ParticleKind.tapRing:
          p.size += 68 * dt;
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
            ? const Color(0xFFFFEE88) // firefly glow!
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
