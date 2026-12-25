import 'dart:math' as math;

import 'package:flutter/widgets.dart';

enum FarmIconType {
  coin,
  star,
  leaf,
  sun,
  sunset,
  moon,
  soundOn,
  soundOff,
  home,
  seeds,
  orchard,
  animals,
  shop,
}

/// Hand-crafted glossy cartoon vector icons matching Green Farm 3's warm style.
class FarmIcon extends StatelessWidget {
  const FarmIcon(this.type, {super.key, this.size = 26});

  final FarmIconType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _FarmIconPainter(type),
    );
  }
}

class _FarmIconPainter extends CustomPainter {
  const _FarmIconPainter(this.type);
  final FarmIconType type;

  static const Color _ink = Color(0xFF4A2A15);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s * 0.5, s * 0.5);
    canvas.save();

    switch (type) {
      case FarmIconType.coin:
        canvas.drawCircle(
          c.translate(0, s * 0.04),
          s * 0.42,
          Paint()..color = const Color(0xFFB56E10),
        );
        canvas.drawCircle(
          c,
          s * 0.40,
          Paint()..color = const Color(0xFFFFCA28),
        );
        canvas.drawCircle(
          c,
          s * 0.30,
          Paint()..color = const Color(0xFFFFE57F),
        );
        canvas.drawCircle(
          c,
          s * 0.24,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.05
            ..color = const Color(0xFFD68D18),
        );
        canvas.drawCircle(
          c,
          s * 0.40,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.06
            ..color = _ink,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(s * 0.38, s * 0.34),
            width: s * 0.22,
            height: s * 0.12,
          ),
          Paint()..color = const Color(0xB5FFFFFF),
        );
        break;

      case FarmIconType.star:
        final path = _starPath(c, s * 0.44, s * 0.22, 5);
        canvas.drawPath(path, Paint()..color = const Color(0xFFFFC107));
        canvas.drawPath(
          _starPath(c.translate(0, -s * 0.02), s * 0.30, s * 0.15, 5),
          Paint()..color = const Color(0xFFFFEB84),
        );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.06
            ..strokeJoin = StrokeJoin.round
            ..color = _ink,
        );
        break;

      case FarmIconType.leaf:
        final leaf = Path()
          ..moveTo(s * 0.22, s * 0.80)
          ..quadraticBezierTo(s * 0.18, s * 0.26, s * 0.82, s * 0.18)
          ..quadraticBezierTo(s * 0.78, s * 0.78, s * 0.22, s * 0.80)
          ..close();
        canvas.drawPath(leaf, Paint()..color = const Color(0xFF56C638));
        canvas.drawPath(
          leaf,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.06
            ..strokeJoin = StrokeJoin.round
            ..color = _ink,
        );
        canvas.drawLine(
          Offset(s * 0.24, s * 0.76),
          Offset(s * 0.68, s * 0.32),
          Paint()
            ..strokeWidth = s * 0.06
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFFC2FF94),
        );
        break;

      case FarmIconType.sun:
        for (var i = 0; i < 8; i++) {
          final a = (i / 8) * math.pi * 2;
          canvas.drawLine(
            Offset(
              c.dx + math.cos(a) * s * 0.28,
              c.dy + math.sin(a) * s * 0.28,
            ),
            Offset(
              c.dx + math.cos(a) * s * 0.44,
              c.dy + math.sin(a) * s * 0.44,
            ),
            Paint()
              ..strokeWidth = s * 0.08
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFFFFB300),
          );
        }
        canvas.drawCircle(
          c,
          s * 0.24,
          Paint()..color = const Color(0xFFFFD54F),
        );
        canvas.drawCircle(
          c,
          s * 0.24,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.055
            ..color = _ink,
        );
        break;

      case FarmIconType.sunset:
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(s * 0.5, s * 0.62),
            width: s * 0.56,
            height: s * 0.56,
          ),
          math.pi,
          math.pi,
          true,
          Paint()..color = const Color(0xFFFF8F00),
        );
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(s * 0.5, s * 0.62),
            width: s * 0.38,
            height: s * 0.38,
          ),
          math.pi,
          math.pi,
          true,
          Paint()..color = const Color(0xFFFFE082),
        );
        canvas.drawLine(
          Offset(s * 0.14, s * 0.64),
          Offset(s * 0.86, s * 0.64),
          Paint()
            ..strokeWidth = s * 0.08
            ..strokeCap = StrokeCap.round
            ..color = _ink,
        );
        canvas.drawLine(
          Offset(s * 0.24, s * 0.78),
          Offset(s * 0.76, s * 0.78),
          Paint()
            ..strokeWidth = s * 0.065
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFFFF7043),
        );
        break;

      case FarmIconType.moon:
        final moon = Path()
          ..addOval(Rect.fromCircle(center: c, radius: s * 0.36));
        final cut = Path()
          ..addOval(
            Rect.fromCircle(
              center: c.translate(s * 0.16, -s * 0.10),
              radius: s * 0.30,
            ),
          );
        final crescent = Path.combine(PathOperation.difference, moon, cut);
        canvas.drawPath(crescent, Paint()..color = const Color(0xFFFFE57F));
        canvas.drawPath(
          crescent,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.055
            ..color = _ink,
        );
        canvas.drawCircle(
          Offset(s * 0.74, s * 0.30),
          s * 0.06,
          Paint()..color = const Color(0xFFFFF8D6),
        );
        break;

      case FarmIconType.soundOn:
      case FarmIconType.soundOff:
        final speaker = Path()
          ..moveTo(s * 0.18, s * 0.38)
          ..lineTo(s * 0.36, s * 0.38)
          ..lineTo(s * 0.56, s * 0.20)
          ..lineTo(s * 0.56, s * 0.80)
          ..lineTo(s * 0.36, s * 0.62)
          ..lineTo(s * 0.18, s * 0.62)
          ..close();
        canvas.drawPath(speaker, Paint()..color = const Color(0xFFFFF3D1));
        canvas.drawPath(
          speaker,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.06
            ..strokeJoin = StrokeJoin.round
            ..color = _ink,
        );
        if (type == FarmIconType.soundOn) {
          canvas.drawArc(
            Rect.fromCenter(
              center: Offset(s * 0.56, s * 0.5),
              width: s * 0.28,
              height: s * 0.36,
            ),
            -0.8,
            1.6,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.065
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFF4CAF50),
          );
          canvas.drawArc(
            Rect.fromCenter(
              center: Offset(s * 0.56, s * 0.5),
              width: s * 0.52,
              height: s * 0.60,
            ),
            -0.75,
            1.5,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.065
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFF4CAF50),
          );
        } else {
          canvas.drawLine(
            Offset(s * 0.66, s * 0.34),
            Offset(s * 0.88, s * 0.66),
            Paint()
              ..strokeWidth = s * 0.07
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFFE53935),
          );
          canvas.drawLine(
            Offset(s * 0.88, s * 0.34),
            Offset(s * 0.66, s * 0.66),
            Paint()
              ..strokeWidth = s * 0.07
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFFE53935),
          );
        }
        break;

      case FarmIconType.home:
        final roof = Path()
          ..moveTo(s * 0.14, s * 0.48)
          ..lineTo(s * 0.50, s * 0.18)
          ..lineTo(s * 0.86, s * 0.48)
          ..close();
        final wall = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.26, s * 0.44, s * 0.48, s * 0.38),
          Radius.circular(s * 0.05),
        );
        canvas.drawRRect(wall, Paint()..color = const Color(0xFFFFF3D1));
        canvas.drawRRect(
          wall,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.055
            ..color = _ink,
        );
        canvas.drawRect(
          Rect.fromLTWH(s * 0.43, s * 0.58, s * 0.14, s * 0.24),
          Paint()..color = const Color(0xFF9C5D2D),
        );
        canvas.drawPath(roof, Paint()..color = const Color(0xFFE25D34));
        canvas.drawPath(
          roof,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.055
            ..strokeJoin = StrokeJoin.round
            ..color = _ink,
        );
        break;

      case FarmIconType.seeds:
        // Cute sprouting carrot/seedling
        canvas.drawPath(
          Path()
            ..moveTo(s * 0.50, s * 0.78)
            ..lineTo(s * 0.50, s * 0.44),
          Paint()
            ..strokeWidth = s * 0.08
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF3E8E28),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(s * 0.34, s * 0.38),
            width: s * 0.30,
            height: s * 0.18,
          ),
          Paint()..color = const Color(0xFF66CC3A),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(s * 0.66, s * 0.34),
            width: s * 0.30,
            height: s * 0.18,
          ),
          Paint()..color = const Color(0xFF8BE24F),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(s * 0.50, s * 0.78),
            width: s * 0.56,
            height: s * 0.20,
          ),
          Paint()..color = const Color(0xFF7D4B28),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(s * 0.50, s * 0.78),
            width: s * 0.56,
            height: s * 0.20,
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.05
            ..color = _ink,
        );
        break;

      case FarmIconType.orchard:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.42, s * 0.50, s * 0.16, s * 0.34),
            Radius.circular(s * 0.04),
          ),
          Paint()..color = const Color(0xFF8D5524),
        );
        canvas.drawCircle(
          Offset(s * 0.36, s * 0.42),
          s * 0.20,
          Paint()..color = const Color(0xFF42A132),
        );
        canvas.drawCircle(
          Offset(s * 0.64, s * 0.42),
          s * 0.20,
          Paint()..color = const Color(0xFF3B922D),
        );
        canvas.drawCircle(
          Offset(s * 0.50, s * 0.30),
          s * 0.23,
          Paint()..color = const Color(0xFF66CC3F),
        );
        canvas.drawCircle(
          Offset(s * 0.38, s * 0.38),
          s * 0.075,
          Paint()..color = const Color(0xFFE53935),
        );
        canvas.drawCircle(
          Offset(s * 0.62, s * 0.44),
          s * 0.075,
          Paint()..color = const Color(0xFFE53935),
        );
        canvas.drawCircle(
          Offset(s * 0.52, s * 0.26),
          s * 0.075,
          Paint()..color = const Color(0xFFE53935),
        );
        break;

      case FarmIconType.animals:
        // Cute fluffy farm sheep face icon
        canvas.drawCircle(
          Offset(s * 0.32, s * 0.38),
          s * 0.18,
          Paint()..color = const Color(0xFFFFFBF0),
        );
        canvas.drawCircle(
          Offset(s * 0.68, s * 0.38),
          s * 0.18,
          Paint()..color = const Color(0xFFFFFBF0),
        );
        canvas.drawCircle(
          Offset(s * 0.50, s * 0.28),
          s * 0.20,
          Paint()..color = const Color(0xFFFFFBF0),
        );
        canvas.drawCircle(
          Offset(s * 0.50, s * 0.56),
          s * 0.24,
          Paint()..color = const Color(0xFFFFD6B8),
        );
        canvas.drawCircle(
          Offset(s * 0.50, s * 0.56),
          s * 0.24,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.05
            ..color = _ink,
        );
        canvas.drawCircle(
          Offset(s * 0.42, s * 0.54),
          s * 0.04,
          Paint()..color = _ink,
        );
        canvas.drawCircle(
          Offset(s * 0.58, s * 0.54),
          s * 0.04,
          Paint()..color = _ink,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(s * 0.50, s * 0.64),
            width: s * 0.14,
            height: s * 0.09,
          ),
          Paint()..color = const Color(0xFFFF9EB5),
        );
        break;

      case FarmIconType.shop:
        // Charming wooden market awning stall icon
        final base = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.20, s * 0.44, s * 0.60, s * 0.38),
          Radius.circular(s * 0.05),
        );
        canvas.drawRRect(base, Paint()..color = const Color(0xFFFFEFC7));
        canvas.drawRRect(
          base,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.055
            ..color = _ink,
        );
        final awning = Path()
          ..moveTo(s * 0.14, s * 0.44)
          ..lineTo(s * 0.24, s * 0.22)
          ..lineTo(s * 0.76, s * 0.22)
          ..lineTo(s * 0.86, s * 0.44)
          ..close();
        canvas.drawPath(awning, Paint()..color = const Color(0xFFE53935));
        canvas.drawRect(
          Rect.fromLTWH(s * 0.35, s * 0.22, s * 0.12, s * 0.22),
          Paint()..color = const Color(0xFFFFF8E1),
        );
        canvas.drawRect(
          Rect.fromLTWH(s * 0.57, s * 0.22, s * 0.12, s * 0.22),
          Paint()..color = const Color(0xFFFFF8E1),
        );
        canvas.drawPath(
          awning,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.055
            ..strokeJoin = StrokeJoin.round
            ..color = _ink,
        );
        break;
    }
    canvas.restore();
  }

  Path _starPath(Offset c, double outerR, double innerR, int points) {
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? outerR : innerR;
      final a = -math.pi * 0.5 + (i * math.pi / points);
      final pt = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _FarmIconPainter oldDelegate) =>
      oldDelegate.type != type;
}
