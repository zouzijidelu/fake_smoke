import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

class SmokeParticle {
  SmokeParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.grow,
    required this.maxLife,
    required this.phase,
    required this.sway,
    required this.opacity,
    required this.originX,
  });

  double x;
  double y;
  double vx;
  double vy;
  double size;
  final double grow;
  double life = 0;
  final double maxLife;
  final double phase;
  final double sway;
  final double opacity;
  final double originX;

  bool get dead => life >= maxLife;

  void update(double dt) {
    life += dt;
    final t = life / maxLife;
    x += vx * dt + sin(life * sway + phase) * (18 + t * 28) * dt;
    y += vy * dt;
    vx += (x - originX) * 0.12 * dt;
    vy *= 1 - 0.08 * dt;
    size += grow * dt;
  }

  double get currentOpacity {
    final t = (life / maxLife).clamp(0.0, 1.0);
    final fadeIn = (t / 0.12).clamp(0.0, 1.0);
    final fadeOut = (1 - t);
    return opacity * fadeIn * fadeOut * fadeOut;
  }
}

class SmokeWisp {
  SmokeWisp({
    required this.seed,
    required this.sway,
    required this.baseWidth,
    required this.height,
    required this.looping,
    required this.fromBottom,
    required this.maxAge,
    required this.origin,
    this.opacityScale = 1,
  });

  final double seed;
  final double sway;
  final double baseWidth;
  double height;
  final bool looping;
  final bool fromBottom;
  final double maxAge;
  Offset origin;
  double opacityScale;
  double age = 0;

  bool get dead => !looping && age >= maxAge;

  void update(double dt) {
    age += dt;
    if (fromBottom) {
      height = lerpDouble(50, 240, (age / maxAge).clamp(0.0, 1.0))!;
    }
  }

  double get alpha {
    if (looping) return opacityScale;
    final t = (age / maxAge).clamp(0.0, 1.0);
    final fadeIn = (age / 0.28).clamp(0.0, 1.0);
    return opacityScale * fadeIn * (1 - t) * (1 - t * 0.35);
  }
}

class SmokeSystem {
  SmokeSystem() {
    for (var i = 0; i < 5; i++) {
      _loopingWisps.add(
        SmokeWisp(
          seed: i * 1.7 + 0.4,
          sway: 0.55 + i * 0.11,
          baseWidth: 10 + i * 2.4,
          height: 210 + i * 22.0,
          looping: true,
          fromBottom: false,
          maxAge: 9999,
          origin: Offset.zero,
          opacityScale: 0.85 + (i % 2) * 0.15,
        ),
      );
    }
  }

  final _rng = Random();
  final particles = <SmokeParticle>[];
  final wisps = <SmokeWisp>[];
  final _loopingWisps = <SmokeWisp>[];

  double _spawnAcc = 0;
  bool _warmed = false;
  Offset ember = Offset.zero;
  Offset mouth = Offset.zero;
  bool burning = true;
  double inhale = 0;

  Iterable<SmokeWisp> get allWisps sync* {
    yield* _loopingWisps;
    yield* wisps;
  }

  void update(double dt, {required bool inhaling, required bool isBurning}) {
    burning = isBurning;
    inhale += ((inhaling ? 1.0 : 0.0) - inhale) * 6 * dt;

    for (final w in _loopingWisps) {
      w.origin = ember;
      w.opacityScale += (((burning ? 0.9 : 0.0) + inhale * 0.25) - w.opacityScale) * 3 * dt;
      w.update(dt);
    }
    for (final w in wisps) {
      w.update(dt);
    }
    wisps.removeWhere((w) => w.dead);

    if (burning) {
      if (!_warmed) {
        _warmed = true;
        for (var i = 0; i < 42; i++) {
          final p = _makeTopParticle();
          p.life = p.maxLife * _rng.nextDouble() * 0.75;
          p.size += p.grow * p.life;
          p.y += p.vy * p.life * 0.55;
          particles.add(p);
        }
      }
      final rate = 16.0 + inhale * 24.0;
      _spawnAcc += dt * rate;
      while (_spawnAcc >= 1 && particles.length < 180) {
        _spawnAcc -= 1;
        particles.add(_makeTopParticle());
      }
    } else {
      _spawnAcc = 0;
    }

    for (final p in particles) {
      p.update(dt);
    }
    particles.removeWhere((p) => p.dead);
  }

  void exhale({required double holdDuration}) {
    final count = (36 + holdDuration * 28).clamp(36, 90).round();
    for (var i = 0; i < count && particles.length < 180; i++) {
      particles.add(_makeExhaleParticle());
    }
    for (var i = 0; i < 4; i++) {
      wisps.add(
        SmokeWisp(
          seed: _rng.nextDouble() * 8,
          sway: 0.8 + _rng.nextDouble() * 0.5,
          baseWidth: 16 + _rng.nextDouble() * 14,
          height: 80,
          looping: false,
          fromBottom: true,
          maxAge: 2.1 + _rng.nextDouble() * 0.9,
          origin: mouth.translate((_rng.nextDouble() - 0.5) * 10, 0),
          opacityScale: 1.15,
        ),
      );
    }
  }

  SmokeParticle _makeTopParticle() {
    final side = (_rng.nextDouble() - 0.5) * 10;
    final big = _rng.nextDouble() < 0.28;
    return SmokeParticle(
      x: ember.dx + side,
      y: ember.dy - 6 - _rng.nextDouble() * 8,
      vx: (_rng.nextDouble() - 0.5) * 12,
      vy: -38 - _rng.nextDouble() * (big ? 28 : 42),
      size: big ? 22 + _rng.nextDouble() * 20 : 10 + _rng.nextDouble() * 16,
      grow: big ? 26 + _rng.nextDouble() * 18 : 18 + _rng.nextDouble() * 22,
      maxLife: 3.2 + _rng.nextDouble() * 2.4,
      phase: _rng.nextDouble() * pi * 2,
      sway: 0.9 + _rng.nextDouble() * 1.1,
      opacity: big ? 0.09 + _rng.nextDouble() * 0.06 : 0.13 + _rng.nextDouble() * 0.10,
      originX: ember.dx,
    );
  }

  SmokeParticle _makeExhaleParticle() {
    final angle = -pi / 2 + (_rng.nextDouble() - 0.5) * 1.15;
    final speed = 40 + _rng.nextDouble() * 90;
    return SmokeParticle(
      x: mouth.dx + (_rng.nextDouble() - 0.5) * 14,
      y: mouth.dy + (_rng.nextDouble() - 0.5) * 6,
      vx: cos(angle) * speed,
      vy: sin(angle) * speed,
      size: 16 + _rng.nextDouble() * 22,
      grow: 36 + _rng.nextDouble() * 30,
      maxLife: 1.8 + _rng.nextDouble() * 1.4,
      phase: _rng.nextDouble() * pi * 2,
      sway: 1.1 + _rng.nextDouble() * 1.2,
      opacity: 0.14 + _rng.nextDouble() * 0.10,
      originX: mouth.dx,
    );
  }
}

class SmokePainter extends CustomPainter {
  SmokePainter(this.system, this.time);

  final SmokeSystem system;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    for (final wisp in system.allWisps) {
      _drawWisp(canvas, wisp);
    }

    final paint = Paint()..style = PaintingStyle.fill;
    for (final p in system.particles) {
      final o = p.currentOpacity;
      if (o < 0.008) continue;
      final pos = Offset(p.x, p.y);
      final rect = Rect.fromCircle(center: pos, radius: p.size);
      paint.shader = RadialGradient(
        colors: [
          Color.fromRGBO(132, 132, 132, o),
          Color.fromRGBO(150, 150, 150, o * 0.45),
          const Color.fromRGBO(160, 160, 160, 0),
        ],
        stops: const [0.0, 0.42, 1.0],
      ).createShader(rect);
      canvas.drawCircle(pos, p.size, paint);
    }
  }

  void _drawWisp(Canvas canvas, SmokeWisp wisp) {
    final alpha = wisp.alpha;
    if (alpha < 0.02) return;

    const n = 14;
    final pts = <Offset>[];
    final widths = <double>[];
    for (var i = 0; i < n; i++) {
      final t = i / (n - 1);
      final y = wisp.origin.dy - t * wisp.height;
      final spread = wisp.fromBottom ? 56.0 : 30.0;
      final x = wisp.origin.dx +
          sin(time * wisp.sway + t * 2.15 + wisp.seed) * (7 + t * spread) +
          cos(time * wisp.sway * 0.65 + t * 1.35 + wisp.seed * 1.8) * t * 16;
      pts.add(Offset(x, y));
      final flare = wisp.fromBottom ? (0.7 + t * 1.1) : (0.4 + t * 1.35);
      widths.add(wisp.baseWidth * flare);
    }

    final path = _strip(pts, widths);
    if (path == null) return;

    canvas.drawPath(
      path,
      Paint()..color = Color.fromRGBO(140, 140, 140, 0.16 * alpha),
    );

    final inner = _strip(
      pts,
      widths.map((w) => w * 0.45).toList(growable: false),
    );
    if (inner != null) {
      canvas.drawPath(
        inner,
        Paint()..color = Color.fromRGBO(160, 160, 160, 0.07 * alpha),
      );
    }
  }

  Path? _strip(List<Offset> pts, List<double> widths) {
    if (pts.length < 2) return null;
    final left = <Offset>[];
    final right = <Offset>[];
    for (var i = 0; i < pts.length; i++) {
      final Offset tangent;
      if (i == 0) {
        tangent = pts[1] - pts[0];
      } else if (i == pts.length - 1) {
        tangent = pts[i] - pts[i - 1];
      } else {
        tangent = pts[i + 1] - pts[i - 1];
      }
      final len = tangent.distance;
      if (len < 0.001) continue;
      final nrm = Offset(-tangent.dy / len, tangent.dx / len);
      left.add(pts[i] + nrm * widths[i]);
      right.add(pts[i] - nrm * widths[i]);
    }
    if (left.length < 2) return null;

    final path = Path()..moveTo(left.first.dx, left.first.dy);
    for (var i = 1; i < left.length; i++) {
      path.lineTo(left[i].dx, left[i].dy);
    }
    for (var i = right.length - 1; i >= 0; i--) {
      path.lineTo(right[i].dx, right[i].dy);
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant SmokePainter oldDelegate) => true;
}
