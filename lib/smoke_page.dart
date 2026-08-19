import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'cigarette_painter.dart';
import 'smoke_system.dart';

class SmokePage extends StatefulWidget {
  const SmokePage({super.key});

  @override
  State<SmokePage> createState() => _SmokePageState();
}

class _SmokePageState extends State<SmokePage>
    with SingleTickerProviderStateMixin {
  static const _idleBurnPerSecond = 0.007;
  static const _puffBurnPerSecond = 0.065;

  late final Ticker _ticker;
  final _smoke = SmokeSystem();

  Duration _lastElapsed = Duration.zero;
  double _time = 0;
  double _remaining = 1;
  double _emberHeat = 0.28;
  bool _inhaling = false;
  double _holdDuration = 0;
  int? _pointer;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    if (!mounted) return;

    if (_lastElapsed == Duration.zero) {
      _lastElapsed = elapsed;
      _syncSmokeAnchors();
      setState(() {});
      return;
    }

    final dt = (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    if (dt <= 0 || dt > 0.08) {
      setState(() {});
      return;
    }

    _time += dt;

    if (_remaining > 0) {
      final rate = _inhaling ? _puffBurnPerSecond : _idleBurnPerSecond;
      _remaining = (_remaining - rate * dt).clamp(0.0, 1.0);
    }

    if (_inhaling) {
      _holdDuration += dt;
    }

    final heatTarget = _remaining <= 0
        ? 0.0
        : (_inhaling ? 1.0 : 0.28 + 0.08 * sin(_time * 3.4));
    _emberHeat += (heatTarget - _emberHeat) * 8 * dt;

    _syncSmokeAnchors();
    _smoke.update(
      dt,
      inhaling: _inhaling,
      isBurning: _remaining > 0.002,
    );

    setState(() {});
  }

  void _syncSmokeAnchors() {
    final screen = MediaQuery.sizeOf(context);
    final cigSize = _cigaretteSize(screen);
    final cigOrigin = _cigaretteOrigin(screen, cigSize);
    final metrics = CigaretteMetrics(cigSize, _remaining);
    _smoke.ember = cigOrigin + metrics.emberLocal();
    _smoke.mouth = cigOrigin + metrics.mouthLocal();
  }

  Size _cigaretteSize(Size screen) {
    final height = (screen.height * 0.46).clamp(250.0, 400.0);
    return Size(height / 8.4, height);
  }

  Offset _cigaretteOrigin(Size screen, Size cig) {
    return Offset(
      (screen.width - cig.width) / 2,
      (screen.height - cig.height) / 2 + screen.height * 0.06,
    );
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _inhaling = true;
    _holdDuration = 0;
    HapticFeedback.lightImpact();
    _playInhaleSound();
  }

  void _onPointerEnd(int pointer) {
    if (_pointer != pointer) return;
    _pointer = null;
    final held = _holdDuration;
    _inhaling = false;
    _holdDuration = 0;
    if (held >= 0.18) {
      _smoke.exhale(holdDuration: held);
    }
  }

  void _playInhaleSound() {
    // Sound asset is not available yet.
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final cigSize = _cigaretteSize(screen);
    final cigOrigin = _cigaretteOrigin(screen, cigSize);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _onPointerDown,
          onPointerUp: (e) => _onPointerEnd(e.pointer),
          onPointerCancel: (e) => _onPointerEnd(e.pointer),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: CigaretteLayerPainter(
                  origin: cigOrigin,
                  size: cigSize,
                  remaining: _remaining,
                  emberHeat: _emberHeat,
                ),
              ),
              CustomPaint(
                painter: SmokePainter(_smoke, _time),
                child: const SizedBox.expand(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CigaretteLayerPainter extends CustomPainter {
  CigaretteLayerPainter({
    required this.origin,
    required this.size,
    required this.remaining,
    required this.emberHeat,
  });

  final Offset origin;
  final Size size;
  final double remaining;
  final double emberHeat;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    CigarettePainter(remaining: remaining, emberHeat: emberHeat)
        .paint(canvas, size);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CigaretteLayerPainter oldDelegate) {
    return oldDelegate.remaining != remaining ||
        oldDelegate.emberHeat != emberHeat ||
        oldDelegate.origin != origin ||
        oldDelegate.size != size;
  }
}
