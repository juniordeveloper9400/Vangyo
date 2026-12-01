import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart' show Ticker;

import '../data/bag.dart';
import '../data/products.dart';
import '../theme.dart';
import 'common.dart';
import 'dress.dart';
import 'hanger.dart';

/// The hero banner: dresses hanging on a rail that scrolls forever.
///
///  * auto-scrolls; pauses while the mouse is over it or a sheet is open
///  * drag (or fling) it with a finger / mouse, or use the horizontal wheel
///  * scrolling the page speeds the rail up
///  * the dresses swing with the rail's speed (a damped spring)
///  * the dresses start packed together on the rail, seen from the side
///    (like a real rack); tap one and it turns to face you while its
///    neighbours slide apart; tap it again to pick it
class HangingBanner extends StatefulWidget {
  const HangingBanner({super.key, required this.onPick, this.pageScroll});

  /// Called with the dress and where it hangs on screen (the zoom window grows
  /// from, and shrinks back to, that point).
  ///
  /// [onClosing] is to be called when the window starts closing, with the dress
  /// that is on show by then. The banner brings that dress to the front and
  /// centre, and returns where it will hang so the window can zoom out onto it.
  final void Function(
    Product product,
    Offset origin,
    Offset? Function(Product current) onClosing,
  )
  onPick;
  final ScrollController? pageScroll;

  @override
  State<HangingBanner> createState() => _HangingBannerState();
}

class _HangingBannerState extends State<HangingBanner>
    with SingleTickerProviderStateMixin {
  static const double _baseSpeed = 55; // px / second
  static const double _maxSpeed = 3500;

  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier(0);
  final Wind _wind = Wind();
  final Stopwatch _clock = Stopwatch()..start();

  Duration _last = Duration.zero;
  double _time = 0;
  double _x = -28; // scroll offset of the rail
  double _speed = 0; // px / second, positive = rail moves left
  double _vel = 0; // finger velocity while dragging
  int _lastMoveUs = 0;
  double _sway = 0; // degrees
  double _swayVel = 0;

  // Which dress (absolute rail index) is turned to face the front, and how far
  // each dress has turned (0 = side view, 1 = front view).
  int? _sel;
  final Map<int, double> _open = {};
  bool _centering = false;

  bool _hover = false;
  bool _drag = false;
  double _lastPage = 0;
  ModalRoute<dynamic>? _route;

  // Layout, refreshed in build().
  double _iw = 180;
  double _gap = 36;
  double _vw = 0;

  /// Width of the slot of a dress seen from the side, and how much wider a
  /// dress's slot gets when it turns to the front.
  double get _side => _iw * 0.32;
  double get _extra => _iw + _gap - _side;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    widget.pageScroll?.addListener(_onPageScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  @override
  void dispose() {
    widget.pageScroll?.removeListener(_onPageScroll);
    _ticker.dispose();
    _frame.dispose();
    _wind.dispose();
    super.dispose();
  }

  void _onPageScroll() {
    final c = widget.pageScroll!;
    if (!c.hasClients) return;
    final y = c.offset;
    final dy = y - _lastPage;
    _lastPage = y;
    if (_reduceMotion || dy == 0 || y > 900) return;
    _speed = (_speed + (dy * 3).clamp(-900.0, 900.0)).clamp(
      -_maxSpeed,
      _maxSpeed,
    );
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.033);
    _last = elapsed;
    if (dt <= 0) return;
    _time += dt;

    if (_drag) {
      // Let the speed die away if the finger rests.
      if (_clock.elapsedMicroseconds - _lastMoveUs > 80000) _vel *= 0.8;
      _speed = _vel;
    } else {
      final modalOpen = _route != null && !_route!.isCurrent;
      final paused = _hover || modalOpen || _reduceMotion || _sel != null;
      final target = paused ? 0.0 : _baseSpeed;
      _speed += (target - _speed) * (1 - math.exp(-dt * 3));
      _x += _speed * dt;

      // Slide the rail so the dress that turned round sits in the middle.
      if (_centering && _sel != null) {
        final goal = _sel! * _side + _side / 2 - _vw / 2;
        final diff = goal - _x;
        if (diff.abs() < 0.5) {
          _x = goal;
          _centering = false;
        } else {
          _x += diff * (1 - math.exp(-dt * (_reduceMotion ? 60 : 6)));
        }
      }
    }

    // Turn the chosen dress to the front, and the others back to the side.
    final rate = dt / (_reduceMotion ? 0.01 : 0.55);
    for (final k in <int>{..._open.keys, ?_sel}) {
      final cur = _open[k] ?? 0;
      final goal = k == _sel ? 1.0 : 0.0;
      final next = cur < goal
          ? math.min(goal, cur + rate)
          : math.max(goal, cur - rate);
      if (next <= 0 && k != _sel) {
        _open.remove(k);
      } else {
        _open[k] = next;
      }
    }

    // The rail repeats every `kProducts.length` dresses; keep the offset small.
    final setW = _side * kProducts.length;
    final laps = (_x / setW).floor();
    if (laps != 0) {
      _x -= laps * setW;
      final shift = laps * kProducts.length;
      if (_sel != null) _sel = _sel! - shift;
      final moved = {for (final e in _open.entries) e.key - shift: e.value};
      _open
        ..clear()
        ..addAll(moved);
    }

    // Dresses swing opposite to the direction of travel, on a damped spring.
    final target = (-_speed * 0.01).clamp(-16.0, 16.0);
    _swayVel += (-60 * (_sway - target) - 7 * _swayVel) * dt;
    _sway += _swayVel * dt;

    _wind.set(_time, _sway, _speed);
    _frame.value++;
  }

  void _tapDress(int j, Product p, double cx) {
    if (_sel == j && (_open[j] ?? 0) > 0.6) {
      // Already facing front: zoom into it. When the window starts to close the
      // dress turns back and the full rail packs together again.
      final box = context.findRenderObject() as RenderBox;
      widget.onPick(p, box.localToGlobal(Offset(cx, _iw * 0.875)), (current) {
        if (!mounted) return null;
        // The nearest copy of the dress now on show (the rail repeats).
        final n = kProducts.length;
        final base = _sel ?? ((_x + _vw / 2) / _side).floor();
        var d = (kProducts.indexOf(current) - base) % n;
        if (d > n / 2) d -= n;
        final target = base + d;
        _sel = target;
        _speed = 0;
        _centering = true;
        // Once the window has gone, let the dress go: the full rail packs
        // together again, still sitting where that dress is.
        Future<void>.delayed(const Duration(milliseconds: 1500), () {
          if (!mounted || _sel != target) return;
          _sel = null;
          _centering = false;
        });
        return box.localToGlobal(Offset(_vw / 2, _iw * 0.875));
      });
    } else {
      _sel = j;
      _speed = 0;
      _centering = true;
    }
  }

  void _dragStart(DragStartDetails _) {
    _centering = false;
    setState(() => _drag = true);
    _vel = 0;
    _lastMoveUs = _clock.elapsedMicroseconds;
  }

  void _dragUpdate(DragUpdateDetails d) {
    final now = _clock.elapsedMicroseconds;
    final dt = math.max((now - _lastMoveUs) / 1e6, 0.004);
    _lastMoveUs = now;
    _x -= d.delta.dx;
    _vel = _vel * 0.6 + (-d.delta.dx / dt) * 0.4;
    _vel = _vel.clamp(-_maxSpeed, _maxSpeed);
  }

  void _dragEnd(double velocity) {
    setState(() => _drag = false);
    _speed = (-velocity).clamp(-_maxSpeed, _maxSpeed);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        _vw = c.maxWidth;
        final small = _vw < 640;
        _iw = small ? 140 : 180;
        _gap = small ? 28 : 36;
        final height = _iw * 350 / 200 + 52 + 36;

        return MouseRegion(
          cursor: _drag ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
          onEnter: (_) => _hover = true,
          onExit: (_) => _hover = false,
          child: Listener(
            onPointerSignal: (e) {
              if (e is PointerScrollEvent && !_reduceMotion) {
                _speed = (_speed + e.scrollDelta.dx * 6).clamp(
                  -_maxSpeed,
                  _maxSpeed,
                );
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () =>
                  _sel = null, // tap the empty rail: everything turns back
              onHorizontalDragStart: _dragStart,
              onHorizontalDragUpdate: _dragUpdate,
              onHorizontalDragEnd: (d) => _dragEnd(d.primaryVelocity ?? 0),
              onHorizontalDragCancel: () => _dragEnd(0),
              child: SizedBox(
                height: height,
                width: double.infinity,
                child: ClipRect(
                  child: Stack(
                    children: [
                      // The rope.
                      Positioned(
                        left: 0,
                        right: 0,
                        top:
                            _iw * DressPainter.ringY -
                            HangerRail.heightFor(_iw / 200) / 2,
                        child: HangerRail(scale: _iw / 200),
                      ),
                      Positioned.fill(
                        child: ValueListenableBuilder<int>(
                          valueListenable: _frame,
                          builder: (context, _, _) => _items(),
                        ),
                      ),
                      // Edge fades.
                      for (final left in [true, false])
                        Positioned(
                          top: 0,
                          bottom: 0,
                          left: left ? 0 : null,
                          right: left ? null : 0,
                          width: (_vw * 0.09).clamp(40.0, 140.0),
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: left
                                      ? Alignment.centerLeft
                                      : Alignment.centerRight,
                                  end: left
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  colors: const [kWhite, Color(0x00FFFFFF)],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _items() {
    final side = _side;
    final margin = (_extra / side).ceil() + 3;
    final first = ((_x - _iw / 2) / side).floor() - margin;
    final last = ((_x + _vw + _iw / 2) / side).ceil() + margin;

    // Dresses that are (turning) open push their neighbours aside.
    final opened = [
      for (final e in _open.entries)
        (e.key, Curves.easeInOutCubic.transform(e.value)),
    ];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (var j = first; j <= last; j++)
          () {
            final i =
                j %
                kProducts
                    .length; // Dart's % is never negative for a positive divisor
            final p = kProducts[i];
            final k = 0.8 + ((i * 37) % 5) / 10;
            final period = 4.2 + (i * 0.53) % 2;
            final idle = 1.8 * math.sin(_time * 2 * math.pi / period + i * 1.7);

            var cx = j * side + side / 2 - _x;
            var t = 0.0;
            for (final (key, v) in opened) {
              if (key == j) {
                t = v;
              } else {
                cx += (j > key ? 1 : -1) * _extra / 2 * v;
              }
            }

            return Positioned(
              key: ValueKey(j),
              left: cx - _iw / 2,
              top: 0,
              width: _iw,
              child: RingSwing(
                width: _iw,
                degrees: (_sway * k + idle) * 0.6,
                child: _HangItem(
                  product: p,
                  width: _iw,
                  side: side,
                  open: t,
                  wind: t > 0.001 ? _wind : null,
                  onTap: () => _tapDress(j, p, cx),
                ),
              ),
            );
          }(),
      ],
    );
  }
}

/// One dress on the rail. [open] is 0 when it hangs side-on (a thin sliver in
/// a narrow slot) and 1 when it has turned to face the front.
class _HangItem extends StatelessWidget {
  const _HangItem({
    required this.product,
    required this.width,
    required this.side,
    required this.open,
    required this.wind,
    required this.onTap,
  });

  final Product product;
  final double width;
  final double side;
  final double open; // 0..1, already eased
  final Wind? wind;
  final VoidCallback onTap;

  static const double _sideAngle = 1.3; // radians, ~75 degrees

  @override
  Widget build(BuildContext context) {
    final facing = open > 0.9;
    return _HitBand(
      width: side - 4 + (width - side + 4) * open,
      child: Hoverable(
        onTap: onTap,
        focusable: false,
        semanticLabel: facing
            ? 'Pick ${product.name}, ${inr(product.price)}'
            : 'Show ${product.name}',
        builder: (context, active) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSlide(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              offset: active ? const Offset(0, -0.04) : Offset.zero,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                scale: active && facing ? 1.05 : 1,
                alignment: const Alignment(0, -0.85),
                // Hovering a side-on dress turns it a little towards you.
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: active && open < 0.5 ? 1.0 : 0.0),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  builder: (context, peek, child) => Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateY((1 - open) * (_sideAngle - 0.3 * peek)),
                    child: child,
                  ),
                  child: DressView(product, wind: wind, light: true),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Opacity(
              opacity: open,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: active && facing ? kBlack : const Color(0x00000000),
                  border: Border.all(color: kBlack),
                ),
                child: ListenableBuilder(
                  listenable: bag,
                  builder: (context, _) {
                    final color = active && facing ? kWhite : kBlack;
                    final style = mono(size: 11, color: color, spacing: 0.1);
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            '${bag.contains(product) ? '✓ ' : ''}${product.name}'
                                .toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: style.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          active && facing ? 'PICK +' : inr(product.price),
                          style: style,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Only the middle [width] pixels of the child take taps and hover, so the
/// packed, side-on dresses do not steal each other's clicks.
class _HitBand extends SingleChildRenderObjectWidget {
  const _HitBand({required this.width, required super.child});

  final double width;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHitBand(width);

  @override
  void updateRenderObject(BuildContext context, _RenderHitBand renderObject) =>
      renderObject.band = width;
}

class _RenderHitBand extends RenderProxyBox {
  _RenderHitBand(this.band);

  double band;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if ((position.dx - size.width / 2).abs() > band / 2) return false;
    return super.hitTest(result, position: position);
  }
}
