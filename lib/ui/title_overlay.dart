import 'package:flutter/widgets.dart';

/// Stunning live-farm title overlay featuring the painted game emblem and Play button.
class TitleOverlay extends StatelessWidget {
  const TitleOverlay({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x281B3618), Color(0x101B3618), Color(0x55183215)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Painted square game emblem inside a glossy golden wood frame
              Container(
                width: 118,
                height: 118,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFE57F), Color(0xFFB56E18)],
                  ),
                  border: Border.all(
                    color: const Color(0xFF4A2A15),
                    width: 3.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x7716280E),
                      offset: Offset(0, 10),
                      blurRadius: 22,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.asset(
                    'assets/ui/app_icon.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Embossed golden wooden title banner
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFD69852), Color(0xFF935421)],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: const Color(0xFF4A2A15),
                    width: 3.0,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x771A0E06),
                      offset: Offset(0, 7),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'الواحة الخضراء',
                      style: TextStyle(
                        color: Color(0xFFFFF8D6),
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                        shadows: [
                          Shadow(
                            color: Color(0xFF4A2A15),
                            offset: Offset(0, 2.5),
                            blurRadius: 2,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'أساس المزرعة • تعمل بدون إنترنت',
                      style: TextStyle(
                        color: Color(0xFFFFE599),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        shadows: [
                          Shadow(
                            color: Color(0xAA3A1E0C),
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Glossy emerald "Play" button
              GestureDetector(
                onTap: onStart,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 48,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF8EE84A),
                        Color(0xFF3FA826),
                        Color(0xFF2B7D19),
                      ],
                      stops: [0.0, 0.55, 1.0],
                    ),
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: const Color(0xFF234E14),
                      width: 3.0,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x8816330C),
                        offset: Offset(0, 7),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: const Text(
                    'ابدأ اللعب',
                    style: TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      shadows: [
                        Shadow(
                          color: Color(0xFF1D4F12),
                          offset: Offset(0, 2),
                          blurRadius: 3,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
