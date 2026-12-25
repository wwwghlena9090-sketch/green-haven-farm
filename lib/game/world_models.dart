import 'dart:ui';

/// Time-of-day atmospheric lighting mood for the sunlit valley.
enum LightingMood { morning, goldenSunset, cozyDusk }

extension LightingMoodExt on LightingMood {
  LightingMood get next {
    switch (this) {
      case LightingMood.morning:
        return LightingMood.goldenSunset;
      case LightingMood.goldenSunset:
        return LightingMood.cozyDusk;
      case LightingMood.cozyDusk:
        return LightingMood.morning;
    }
  }

  String get arabicLabel {
    switch (this) {
      case LightingMood.morning:
        return 'صباح مشمس';
      case LightingMood.goldenSunset:
        return 'غروب ذهبي';
      case LightingMood.cozyDusk:
        return 'مساء دافئ';
    }
  }
}

/// Extensible world prop categories — easy to add new trees, crops & buildings later.
enum WorldPropType {
  farmhouse,
  redBarn,
  appleTree,
  orangeTree,
  oliveTree,
  stoneWell,
  flowerBush,
  sunflowerCluster,
  hayBale,
  woodenCrate,
  gardenPlot,
  lanternPost,
  woodenSign,
}

class WorldProp {
  WorldProp({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    this.scale = 1.0,
    this.flipX = false,
    this.swayOffset = 0.0,
    this.hitRadius = 48.0,
    this.collisionRadius = 0.0,
    this.labelAr = '',
    this.colorVariant = 0,
  });

  final String id;
  final WorldPropType type;
  final double x;
  final double y;
  final double scale;
  final bool flipX;
  final double swayOffset;
  final double hitRadius;
  final double collisionRadius;
  final String labelAr;
  final int colorVariant;

  /// Spring interaction animation state (shake / squash-stretch bounce).
  double bounceTime = 0.0;
  bool get isInteractive => labelAr.isNotEmpty;

  void triggerBounce() {
    bounceTime = 1.0;
  }
}

class FenceSegment {
  const FenceSegment({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
  });

  final double x1;
  final double y1;
  final double x2;
  final double y2;

  double get sortY => (y1 + y2) * 0.5;
}

class FarmerEntity {
  FarmerEntity({required this.x, required this.y}) : targetX = x, targetY = y;

  double x;
  double y;
  double targetX;
  double targetY;
  bool facingRight = true;
  bool isMoving = false;
  double walkCycle = 0.0;
  double idleTime = 0.0;
  double blinkTimer = 2.8;
  bool isBlinking = false;
  double stepSoundTimer = 0.0;
  double dustTimer = 0.0;
  double happyJump = 0.0;
}

enum ParticleKind {
  pollen,
  leaf,
  petal,
  dust,
  smoke,
  sparkle,
  ripple,
  tapRing,
  droplet,
}

class Particle {
  Particle({
    required this.kind,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.size,
    required this.color,
    this.rotation = 0.0,
    this.rotSpeed = 0.0,
  });

  final ParticleKind kind;
  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double maxLife;
  double size;
  final Color color;
  double rotation;
  final double rotSpeed;

  double get progress => 1.0 - (life / maxLife).clamp(0.0, 1.0);
  bool get isDead => life <= 0.0;
}

class Butterfly {
  Butterfly({
    required this.homeX,
    required this.homeY,
    required this.x,
    required this.y,
    required this.phase,
    required this.speed,
    required this.radius,
    required this.wingColor,
  });

  final double homeX;
  final double homeY;
  double x;
  double y;
  double phase;
  final double speed;
  final double radius;
  final Color wingColor;
  double heading = 0.0;
}

class CloudShadow {
  CloudShadow({
    required this.x,
    required this.y,
    required this.rx,
    required this.ry,
    required this.speed,
    required this.alpha,
  });

  double x;
  double y;
  final double rx;
  final double ry;
  final double speed;
  final double alpha;
}

class SongBird {
  SongBird({
    required this.x,
    required this.y,
    required this.speed,
    required this.flapPhase,
    required this.scale,
  });

  double x;
  double y;
  final double speed;
  double flapPhase;
  final double scale;
}

class GrassTuft {
  const GrassTuft({
    required this.x,
    required this.y,
    required this.scale,
    required this.phase,
    required this.hasFlower,
    required this.flowerColor,
  });

  final double x;
  final double y;
  final double scale;
  final double phase;
  final bool hasFlower;
  final Color flowerColor;
}

class PondLily {
  const PondLily({
    required this.x,
    required this.y,
    required this.radius,
    required this.angle,
    required this.hasLotus,
    required this.phase,
  });

  final double x;
  final double y;
  final double radius;
  final double angle;
  final bool hasLotus;
  final double phase;
}

class FarmWorldConfig {
  static const double worldWidth = 2200.0;
  static const double worldHeight = 1450.0;

  // Center of the crystal-blue pond
  static const double pondX = 1490.0;
  static const double pondY = 890.0;
  static const double pondRx = 235.0;
  static const double pondRy = 135.0;
}
