import 'package:flutter/widgets.dart';

import '../game/world_models.dart';
import 'farm_icons.dart';

/// Clean, joyful Green Farm 3 style foundation HUD (RTL Arabic ready).
class FarmHud extends StatelessWidget {
  const FarmHud({
    super.key,
    required this.mood,
    required this.audioMuted,
    required this.inspectedLabel,
    required this.onToggleAudio,
    required this.onCycleMood,
    required this.onRecenter,
    required this.onModuleTap,
  });

  final LightingMood mood;
  final bool audioMuted;
  final String? inspectedLabel;
  final VoidCallback onToggleAudio;
  final VoidCallback onCycleMood;
  final VoidCallback onRecenter;
  final ValueChanged<String> onModuleTap;

  @override
  Widget build(BuildContext context) {
    final moodIcon = switch (mood) {
      LightingMood.morning => FarmIconType.sun,
      LightingMood.goldenSunset => FarmIconType.sunset,
      LightingMood.cozyDusk => FarmIconType.moon,
    };

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Stack(
            children: [
              // TOP BAR
              Align(
                alignment: Alignment.topCenter,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Player level badge & lush energy bar
                    _WoodPill(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFFFE57F), Color(0xFFFFA000)],
                              ),
                              border: Border.all(
                                color: const Color(0xFF4A2A15),
                                width: 2,
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                '1',
                                style: TextStyle(
                                  color: Color(0xFF4A2A15),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 17,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'الواحة الخضراء',
                                style: TextStyle(
                                  color: Color(0xFFFFF8E1),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  shadows: [
                                    Shadow(
                                      color: Color(0xAA3A1E0C),
                                      offset: Offset(0, 1.5),
                                      blurRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const FarmIcon(FarmIconType.leaf, size: 14),
                                  const SizedBox(width: 4),
                                  Container(
                                    width: 78,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF3A2212),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFF6B3E1E),
                                        width: 1,
                                      ),
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: Container(
                                        width: 68,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            7,
                                          ),
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF9BF04B),
                                              Color(0xFF42B528),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(width: 6),
                        ],
                      ),
                    ),

                    // Right controls: Coin counter + Lighting + Sound + Recenter
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _WoodPill(
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FarmIcon(FarmIconType.coin, size: 22),
                              SizedBox(width: 6),
                              Text(
                                '100',
                                style: TextStyle(
                                  color: Color(0xFFFFF6C7),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  shadows: [
                                    Shadow(
                                      color: Color(0xAA3A1E0C),
                                      offset: Offset(0, 1.5),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 4),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _RoundIconButton(icon: moodIcon, onTap: onCycleMood),
                        const SizedBox(width: 7),
                        _RoundIconButton(
                          icon: audioMuted
                              ? FarmIconType.soundOff
                              : FarmIconType.soundOn,
                          onTap: onToggleAudio,
                        ),
                        const SizedBox(width: 7),
                        _RoundIconButton(
                          icon: FarmIconType.home,
                          onTap: onRecenter,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Subtle floating label when player taps a tree/building/pond
              if (inspectedLabel != null)
                Align(
                  alignment: const Alignment(0, -0.78),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xE8FFF8E3),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFF7B4A22),
                        width: 2.2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x442A1608),
                          offset: Offset(0, 4),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Text(
                      inspectedLabel!,
                      style: const TextStyle(
                        color: Color(0xFF4A2A15),
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),

              // Bottom-center wooden dock (future roadmap slots — clearly labeled!)
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFC48647), Color(0xFF8C5425)],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: const Color(0xFF4A2A15),
                      width: 2.6,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x66221006),
                        offset: Offset(0, 5),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _DockSlot(
                        icon: FarmIconType.seeds,
                        label: 'البذور',
                        onTap: () =>
                            onModuleTap('قسم البذور والخضروات — قريباً'),
                      ),
                      const SizedBox(width: 6),
                      _DockSlot(
                        icon: FarmIconType.orchard,
                        label: 'الأشجار',
                        onTap: () =>
                            onModuleTap('بستان الأشجار المثمرة — قريباً'),
                      ),
                      const SizedBox(width: 6),
                      _DockSlot(
                        icon: FarmIconType.animals,
                        label: 'الحيوانات',
                        onTap: () => onModuleTap('حظيرة الحيوانات — قريباً'),
                      ),
                      const SizedBox(width: 6),
                      _DockSlot(
                        icon: FarmIconType.shop,
                        label: 'المتجر',
                        onTap: () => onModuleTap('متجر المزرعة — قريباً'),
                      ),
                    ],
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

class _WoodPill extends StatelessWidget {
  const _WoodPill({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC58A4A), Color(0xFF8E5526)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF4A2A15), width: 2.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55221006),
            offset: Offset(0, 3),
            blurRadius: 6,
          ),
        ],
      ),
      child: child,
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});
  final FarmIconType icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF2C8), Color(0xFFE7C87E)],
          ),
          border: Border.all(color: const Color(0xFF4A2A15), width: 2.3),
          boxShadow: const [
            BoxShadow(
              color: Color(0x55221006),
              offset: Offset(0, 3),
              blurRadius: 5,
            ),
          ],
        ),
        child: Center(child: FarmIcon(icon, size: 23)),
      ),
    );
  }
}

class _DockSlot extends StatelessWidget {
  const _DockSlot({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final FarmIconType icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 68,
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF6D8), Color(0xFFE8D19A)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF5A3418), width: 1.9),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FarmIcon(icon, size: 24),
            const SizedBox(height: 1),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF4A2A15),
                fontWeight: FontWeight.w800,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
