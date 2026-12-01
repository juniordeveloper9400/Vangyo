import 'dart:async' show scheduleMicrotask;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../theme.dart';
import 'logo.dart';

/// False while the opening logo is still on its way to the top-left corner:
/// the navbar keeps its own logo hidden until the flying one has landed there.
final ValueNotifier<bool> navLogoVisible = ValueNotifier<bool>(true);

/// Shows the VANGYO logo full-screen when the app opens: it swings on its
/// hook, then flies up into the navbar while the black screen fades away.
/// Tap to skip.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child});

  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate>
    with SingleTickerProviderStateMixin {
  static const int _totalMs = 2300;
  static const int _flyStartMs = 1250; // the logo hangs and swings until here
  static const int _flyMs = 850;

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _totalMs),
  );
  bool _started = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        setState(() => _done = true);
        navLogoVisible.value = true; // the logo has landed: show the real one
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _done = true; // no motion: go straight to the app
    } else {
      navLogoVisible.value = false; // nothing in the corner until it lands
      _c.forward();
    }
  }

  @override
  void dispose() {
    scheduleMicrotask(() => navLogoVisible.value = true);
    _c.dispose();
    super.dispose();
  }

  void _skip() {
    if (_c.isAnimating) {
      _c.animateTo(
        1,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_done)
          Positioned.fill(
            child: ExcludeSemantics(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _skip,
                child: Material(
                  type: MaterialType.transparency,
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) => _frame(context),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _frame(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final ms = _c.value * _totalMs;

    // Where the lockup is in the navbar (see the SliverAppBar in HomeScreen).
    final w = LogoLockup.width;
    final h = LogoLockup.markSize;
    final endLeft = gutterOf(context);
    final bar = isApp(context) ? 56.0 : 64.0; // the navbar's height
    final endTop = MediaQuery.paddingOf(context).top + (bar - h) / 2;

    // Where it starts: big, in the middle of the screen.
    final s0 = math.min(3.4, size.width * 0.84 / w);
    final startLeft = (size.width - w * s0) / 2;
    final startTop = (size.height - h * s0) / 2 - size.height * 0.02;

    final p = Curves.easeInOutCubic.transform(
      ((ms - _flyStartMs) / _flyMs).clamp(0.0, 1.0),
    );
    final scale = _lerp(s0, 1, p);
    final left = _lerp(startLeft, endLeft, p);
    final top = _lerp(startTop, endTop, p);

    // The mark swings on its hook, then settles.
    final x = math.min(ms, _flyStartMs.toDouble()) / 1000;
    final swing = 0.17 * math.exp(-2.6 * x) * math.sin(x * 15);

    // The black screen fades out over the last part of the flight.
    final bg =
        1 -
        ((ms - (_flyStartMs + _flyMs * 0.45)) / (_flyMs * 0.55 + 200)).clamp(
          0.0,
          1.0,
        );

    // On the web, the page already shows the logo while Flutter loads, so it
    // is already there; elsewhere it fades in.
    final intro = kIsWeb ? 1.0 : (ms / 300).clamp(0.0, 1.0);

    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(color: kBlack.withValues(alpha: bg)),
        ),
        Positioned(
          left: left,
          top: top,
          child: Opacity(
            opacity: intro,
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.topLeft,
              // On the way up the name fades away and the mark turns black,
              // ready to sit alone on the white page.
              child: LogoLockup(
                markAngle: swing,
                nameOpacity: 1 - p * 1.6,
                color: Color.lerp(kWhite, kBlack, 1 - bg)!,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

double _lerp(double a, double b, double t) => a + (b - a) * t;
