import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'audio/farm_audio.dart';
import 'game/farm_assets.dart';
import 'game/farm_painter.dart';
import 'game/farm_world.dart';
import 'ui/farm_hud.dart';
import 'ui/title_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const GreenHavenApp());
}

class GreenHavenApp extends StatelessWidget {
  const GreenHavenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'الواحة الخضراء',
      color: const Color(0xFF5DA63D),
      debugShowCheckedModeBanner: false,
      home: const FarmGameScreen(),
      pageRouteBuilder: _defaultPageRouteBuilder,
    );
  }

  static PageRoute<T> _defaultPageRouteBuilder<T>(
    RouteSettings settings,
    WidgetBuilder builder,
  ) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, __) => builder(context),
    );
  }
}

class FarmGameScreen extends StatefulWidget {
  const FarmGameScreen({super.key});

  @override
  State<FarmGameScreen> createState() => _FarmGameScreenState();
}

class _FarmGameScreenState extends State<FarmGameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final FarmWorld _world = FarmWorld();
  final ValueNotifier<int> _tickNotifier = ValueNotifier<int>(0);

  FarmAssets? _assets;
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  Size _viewport = Size.zero;

  // Touch gesture tracking (distinguish clean tap vs drag pan vs pinch zoom)
  double _baseZoom = 1.0;
  Offset? _lastFocalPoint;
  double _dragDistance = 0.0;
  int _lastHudRefreshMs = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick);
    _boot();
  }

  Future<void> _boot() async {
    await FarmAudio.instance.init();
    final loaded = await FarmAssets.loadAll();
    if (!mounted) {
      loaded.dispose();
      return;
    }
    setState(() => _assets = loaded);
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;

    final prevLabel = _world.inspectedLabel;
    _world.update(dt, _viewport);
    _tickNotifier.value++;

    // Keep HUD label synced without rebuilding every single frame unnecessarily
    final nowMs = elapsed.inMilliseconds;
    if (prevLabel != _world.inspectedLabel && nowMs - _lastHudRefreshMs > 30) {
      _lastHudRefreshMs = nowMs;
      if (mounted) setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      FarmAudio.instance.pauseBgm();
    } else if (state == AppLifecycleState.resumed && !_world.isTitleScreen) {
      FarmAudio.instance.resumeBgm();
    }
  }

  void _startGame() {
    FarmAudio.instance.startBgm();
    FarmAudio.instance.playSfx('sfx_start_fanfare', volume: 0.78);
    setState(() {
      _world.isTitleScreen = false;
      _world.recenterCamera();
      _world.showLabel('اضغط على الأرض للمشي أو على الأشجار والبحيرة');
    });
  }

  Offset _screenToWorld(Offset localPos) {
    return Offset(
      (localPos.dx - _viewport.width * 0.5) / _world.zoom + _world.camX,
      (localPos.dy - _viewport.height * 0.5) / _world.zoom + _world.camY,
    );
  }

  void _onScaleStart(ScaleStartDetails details) {
    _baseZoom = _world.targetZoom;
    _lastFocalPoint = details.localFocalPoint;
    _dragDistance = 0.0;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_world.isTitleScreen) return;
    if (details.pointerCount >= 2) {
      _world.setZoomTarget(_baseZoom * details.scale, _viewport);
      _dragDistance = 999.0;
      return;
    }
    final last = _lastFocalPoint;
    if (last != null) {
      final delta = details.localFocalPoint - last;
      _dragDistance += delta.distance;
      if (_dragDistance > 7.0) {
        _world.panByScreenDelta(delta, _viewport);
      }
    }
    _lastFocalPoint = details.localFocalPoint;
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (_world.isTitleScreen) return;
    final last = _lastFocalPoint;
    if (_dragDistance <= 11.0 && last != null) {
      _world.handleWorldTap(_screenToWorld(last));
      setState(() {});
    }
    _lastFocalPoint = null;
  }

  void _onToggleAudio() {
    FarmAudio.instance.toggleAudio();
    setState(() {});
  }

  void _onCycleMood() {
    FarmAudio.instance.playSfx('sfx_ui_click', volume: 0.72);
    _world.cycleMood();
    setState(() {});
  }

  void _onRecenter() {
    FarmAudio.instance.playSfx('sfx_ui_click', volume: 0.72);
    _world.recenterCamera();
    _world.showLabel('العودة إلى المزرعة');
    setState(() {});
  }

  void _onModuleTap(String message) {
    FarmAudio.instance.playSfx('sfx_ui_click', volume: 0.7);
    _world.showLabel(message);
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _tickNotifier.dispose();
    _assets?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = _assets;
    if (assets == null) {
      // Warm lush meadow loading screen (instant flash-free transition)
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7BC84E), Color(0xFF4C9132)],
          ),
        ),
        child: const Center(
          child: Text(
            'الواحة الخضراء...',
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: Color(0xFFFFF8D6),
              fontSize: 22,
              fontWeight: FontWeight.w800,
              shadows: [Shadow(color: Color(0x88244716), offset: Offset(0, 2))],
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewport = Size(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onScaleStart: _onScaleStart,
              onScaleUpdate: _onScaleUpdate,
              onScaleEnd: _onScaleEnd,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: _viewport,
                  painter: FarmPainter(
                    world: _world,
                    assets: assets,
                    repaintTick: _tickNotifier,
                  ),
                ),
              ),
            ),
            if (_world.isTitleScreen)
              TitleOverlay(onStart: _startGame)
            else
              FarmHud(
                mood: _world.mood,
                audioMuted: FarmAudio.instance.musicMuted,
                inspectedLabel: _world.inspectedLabel,
                onToggleAudio: _onToggleAudio,
                onCycleMood: _onCycleMood,
                onRecenter: _onRecenter,
                onModuleTap: _onModuleTap,
              ),
          ],
        );
      },
    );
  }
}
