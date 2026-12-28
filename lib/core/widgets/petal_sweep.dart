import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Plays a one-shot, full-screen gust of red and white petals that blows
/// across the screen from left to right — the "you unlocked something"
/// moment. It sits on the root overlay so it also plays over dialogs (such
/// as the reveal card), ignores touches, and removes itself when done.
///
/// Uses the same petal colours and oval shape as the login screen's
/// ambient [PetalField], so the two read as one visual language. Also
/// gives a light vibration, which still happens when the device asks for
/// reduced motion and the petals are skipped.
void showPetalSweep(BuildContext context, {Duration duration = const Duration(milliseconds: 2600)}) {
  HapticFeedback.mediumImpact();
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => PetalSweep(duration: duration, onFinished: () => entry.remove()),
  );
  overlay.insert(entry);
}

class PetalSweep extends StatefulWidget {
  const PetalSweep({super.key, required this.duration, this.onFinished, this.petalCount = 70});

  final Duration duration;
  final VoidCallback? onFinished;
  final int petalCount;

  @override
  State<PetalSweep> createState() => _PetalSweepState();
}

class _SweepPetal {
  _SweepPetal(math.Random random)
      : laneY = -0.05 + random.nextDouble() * 1.1,
        size = 9 + random.nextDouble() * 14,
        isRed = random.nextDouble() < 0.6,
        delay = random.nextDouble() * 0.45,
        travel = 0.45 + random.nextDouble() * 0.2,
        lift = (random.nextDouble() - 0.5) * 0.25,
        waveAmplitude = 0.01 + random.nextDouble() * 0.03,
        wavePhase = random.nextDouble() * math.pi * 2,
        spin = (1 + random.nextDouble() * 2) * (random.nextBool() ? 1 : -1);

  /// Vertical start position, as a fraction of the screen height.
  final double laneY;
  final double size;
  final bool isRed;

  /// When this petal enters, as a fraction of the whole sweep.
  final double delay;

  /// How long it takes to cross the screen, as a fraction of the sweep.
  final double travel;

  /// How far it rises (negative) or sinks while crossing, as a fraction of
  /// the screen height — a gust is never perfectly level.
  final double lift;
  final double waveAmplitude;
  final double wavePhase;
  final double spin;
}

class _PetalSweepState extends State<PetalSweep> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_SweepPetal> _petals;

  @override
  void initState() {
    super.initState();
    final random = math.Random();
    _petals = List.generate(widget.petalCount, (_) => _SweepPetal(random));
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onFinished?.call();
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _SweepPainter(progress: _controller.value, petals: _petals),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _SweepPainter extends CustomPainter {
  _SweepPainter({required this.progress, required this.petals});

  final double progress;
  final List<_SweepPetal> petals;

  static const _red = Color(0xFFB1394A);
  static const _white = Color(0xFFF3ECDD);

  @override
  void paint(Canvas canvas, Size size) {
    for (final petal in petals) {
      final local = (progress - petal.delay) / petal.travel;
      if (local <= 0 || local >= 1) continue;
      // Ease-in-out so each petal is caught by the gust, then lets go.
      final t = Curves.easeInOutSine.transform(local);
      final x = (-0.1 + t * 1.2) * size.width;
      final wave = math.sin(local * math.pi * 3 + petal.wavePhase) * petal.waveAmplitude;
      final y = (petal.laneY + petal.lift * t + wave) * size.height;

      final opacity = local < 0.1 ? local / 0.1 : (local > 0.9 ? (1 - local) / 0.1 : 1.0);
      final paint = Paint()..color = (petal.isRed ? _red : _white).withValues(alpha: opacity * 0.85);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(local * petal.spin * math.pi * 2);
      // A slow flutter: the petal's width breathes as it turns over.
      final flutter = 0.55 + 0.45 * math.cos(local * math.pi * 4 + petal.wavePhase).abs();
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: petal.size * flutter, height: petal.size * 0.6),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SweepPainter oldDelegate) => oldDelegate.progress != progress;
}
