import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Curated ambient cloud palettes for Light and Dark modes.
///
/// Each launch selects a distinct combination of palette indices and positions
/// so the background feels alive and fresh every time the app opens, while
/// seamlessly adapting if the user switches between Light and Dark themes.
class AmbientCloudPalette {
  AmbientCloudPalette._();

  static const Color lightCanvas = Color(0xFFF3F6FB);
  static const Color darkCanvas = Color(0xFF060911);

  /// Vibrant pastel washes for Light mode that visibly glow through frosted
  /// glass cards without sacrificing legibility.
  static const List<Color> lightColors = [
    Color(0xFF32FA86), // Electric Mint
    Color(0xFF0EA5E9), // Vivid Sky
    Color(0xFF06B6D4), // Bright Aqua
    Color(0xFF6366F1), // Luminous Indigo
    Color(0xFF10B981), // Emerald
    Color(0xFF8B5CF6), // Soft Violet
  ];

  /// Deep, rich liquid-glass glows for Dark mode inspired by iOS 26.
  static const List<Color> darkColors = [
    Color(0xFF16C968), // Deep Emerald Glow
    Color(0xFF0284C7), // Deep Sky
    Color(0xFF0D9488), // Ocean Teal
    Color(0xFF4F46E5), // Midnight Indigo
    Color(0xFF0891B2), // Abyssal Cyan
    Color(0xFF7C3AED), // Royal Violet
  ];
}

class _CloudBlobConfig {
  const _CloudBlobConfig({
    required this.colorIndex,
    required this.baseX,
    required this.baseY,
    required this.radiusFactor,
    required this.driftX,
    required this.driftY,
    required this.phaseX,
    required this.phaseY,
    required this.freqX,
    required this.freqY,
    required this.opacityScale,
  });

  final int colorIndex;
  final double baseX;
  final double baseY;
  final double radiusFactor;
  final double driftX;
  final double driftY;
  final double phaseX;
  final double phaseY;
  final int freqX;
  final int freqY;
  final double opacityScale;
}

/// Session-scoped randomized cloud layout generated once per app launch.
class AmbientCloudSession {
  AmbientCloudSession._(this._blobs);

  final List<_CloudBlobConfig> _blobs;

  static final AmbientCloudSession instance = AmbientCloudSession.generate();

  factory AmbientCloudSession.generate([math.Random? random]) {
    final rng = random ?? math.Random();
    final paletteCount = AmbientCloudPalette.lightColors.length;

    // Pick 3 distinct color indices so clouds always harmonize without clashing.
    final indices = List<int>.generate(paletteCount, (i) => i)..shuffle(rng);

    // Anchor 3 large overlapping soft clouds in distinct regions of the screen
    // with randomized offsets so every launch has a fresh composition.
    final blobs = <_CloudBlobConfig>[
      _CloudBlobConfig(
        colorIndex: indices[0],
        baseX: 0.15 + rng.nextDouble() * 0.70,
        baseY: 0.10 + rng.nextDouble() * 0.30,
        radiusFactor: 0.78 + rng.nextDouble() * 0.22,
        driftX: 0.14 + rng.nextDouble() * 0.06,
        driftY: 0.10 + rng.nextDouble() * 0.06,
        phaseX: rng.nextDouble() * math.pi * 2,
        phaseY: rng.nextDouble() * math.pi * 2,
        freqX: 1,
        freqY: 1,
        opacityScale: 1.0,
      ),
      _CloudBlobConfig(
        colorIndex: indices[1],
        baseX: 0.15 + rng.nextDouble() * 0.70,
        baseY: 0.48 + rng.nextDouble() * 0.34,
        radiusFactor: 0.72 + rng.nextDouble() * 0.24,
        driftX: 0.12 + rng.nextDouble() * 0.07,
        driftY: 0.12 + rng.nextDouble() * 0.06,
        phaseX: rng.nextDouble() * math.pi * 2,
        phaseY: rng.nextDouble() * math.pi * 2,
        freqX: 1,
        freqY: 2,
        opacityScale: 0.85,
      ),
      _CloudBlobConfig(
        colorIndex: indices[2],
        baseX: 0.20 + rng.nextDouble() * 0.60,
        baseY: 0.28 + rng.nextDouble() * 0.44,
        radiusFactor: 0.58 + rng.nextDouble() * 0.20,
        driftX: 0.10 + rng.nextDouble() * 0.06,
        driftY: 0.10 + rng.nextDouble() * 0.06,
        phaseX: rng.nextDouble() * math.pi * 2,
        phaseY: rng.nextDouble() * math.pi * 2,
        freqX: 2,
        freqY: 1,
        opacityScale: 0.65,
      ),
    ];

    return AmbientCloudSession._(blobs);
  }
}

/// Ultra-slow, GPU-friendly ambient color cloud background.
///
/// Uses pure smooth multi-stop [RadialGradient] shaders inside a
/// [RepaintBoundary] instead of Gaussian blur passes, keeping frame times
/// negligible so scrolling stays locked at 60/120fps.
class AmbientCloudBackground extends StatefulWidget {
  const AmbientCloudBackground({
    super.key,
    required this.child,
    this.session,
  });

  final Widget child;
  final AmbientCloudSession? session;

  @override
  State<AmbientCloudBackground> createState() => _AmbientCloudBackgroundState();
}

class _AmbientCloudBackgroundState extends State<AmbientCloudBackground>
    with SingleTickerProviderStateMixin {
  static const Duration _cycleDuration = Duration(seconds: 56);
  static const int _minFrameIntervalMs = 80; // ~12.5fps for imperceptibly slow drift

  late final Ticker _ticker;
  final ValueNotifier<double> _progress = ValueNotifier<double>(0.0);
  int _lastEmitMs = -_minFrameIntervalMs;

  bool get _isRunningInProductionBinding =>
      WidgetsBinding.instance is WidgetsFlutterBinding;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  void _onTick(Duration elapsed) {
    final ms = elapsed.inMilliseconds;
    if (ms - _lastEmitMs < _minFrameIntervalMs) return;
    _lastEmitMs = ms;
    _progress.value = (ms % _cycleDuration.inMilliseconds) / _cycleDuration.inMilliseconds;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (_isRunningInProductionBinding && !disableAnimations) {
      if (!_ticker.isActive) {
        _ticker.start();
      }
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final session = widget.session ?? AmbientCloudSession.instance;

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            isComplex: false,
            willChange: _ticker.isActive,
            painter: _AmbientCloudPainter(
              progress: _progress,
              brightness: brightness,
              blobs: session._blobs,
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AmbientCloudPainter extends CustomPainter {
  _AmbientCloudPainter({
    required this.progress,
    required this.brightness,
    required this.blobs,
  }) : super(repaint: progress);

  final ValueNotifier<double> progress;
  final Brightness brightness;
  final List<_CloudBlobConfig> blobs;
  final Paint _bgPaint = Paint();
  final Paint _blobPaint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final isDark = brightness == Brightness.dark;
    final baseColor =
        isDark ? AmbientCloudPalette.darkCanvas : AmbientCloudPalette.lightCanvas;
    final palette =
        isDark ? AmbientCloudPalette.darkColors : AmbientCloudPalette.lightColors;

    final rect = Offset.zero & size;
    _bgPaint.color = baseColor;
    canvas.drawRect(rect, _bgPaint);

    final t = progress.value * math.pi * 2;
    final shortestSide = size.shortestSide;
    final basePeakOpacity = isDark ? 0.48 : 0.36;

    for (final blob in blobs) {
      final color = palette[blob.colorIndex % palette.length];
      final dx = blob.baseX + math.sin(t * blob.freqX + blob.phaseX) * blob.driftX;
      final dy = blob.baseY + math.cos(t * blob.freqY + blob.phaseY) * blob.driftY;
      final center = Offset(size.width * dx, size.height * dy);
      final radius = shortestSide * blob.radiusFactor;
      final peakAlpha = basePeakOpacity * blob.opacityScale;

      _blobPaint.shader = RadialGradient(
        colors: [
          color.withValues(alpha: peakAlpha),
          color.withValues(alpha: peakAlpha * 0.58),
          color.withValues(alpha: peakAlpha * 0.18),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.40, 0.74, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

      canvas.drawCircle(center, radius, _blobPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientCloudPainter oldDelegate) {
    return oldDelegate.brightness != brightness || oldDelegate.blobs != blobs;
  }
}
