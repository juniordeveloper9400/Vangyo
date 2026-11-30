import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;

import '../theme.dart';

/// Mouse-hover + keyboard-focus + tap in one place. [builder] receives `true`
/// while the pointer is over the widget or it has keyboard focus.
class Hoverable extends StatefulWidget {
  const Hoverable({
    super.key,
    required this.builder,
    this.onTap,
    this.focusable = true,
    this.semanticLabel,
  });

  final Widget Function(BuildContext context, bool active) builder;
  final VoidCallback? onTap;
  final bool focusable;
  final String? semanticLabel;

  @override
  State<Hoverable> createState() => _HoverableState();
}

class _HoverableState extends State<Hoverable> {
  bool _hover = false;
  bool _focus = false;
  late final FocusNode _node = FocusNode(canRequestFocus: widget.focusable);

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        enabled: widget.onTap != null,
        focusNode: _node,
        mouseCursor: widget.onTap != null
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        onShowHoverHighlight: (v) => setState(() => _hover = v),
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: widget.builder(context, _hover || _focus),
        ),
      ),
    );
  }
}

/// Square-cornered, black/white button that inverts on hover.
class VButton extends StatelessWidget {
  const VButton({
    super.key,
    required this.label,
    required this.onTap,
    this.inverted = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onTap;
  final bool inverted;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: label,
      builder: (context, active) {
        final dark = inverted ? active : !active;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: expand ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          alignment: expand ? Alignment.center : null,
          decoration: BoxDecoration(
            color: dark ? kBlack : kWhite,
            border: Border.all(color: kBlack),
          ),
          child: Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              color: dark ? kWhite : kBlack,
            ),
          ),
        );
      },
    );
  }
}

/// Fades and slides its child in shortly after it is first built — which, in
/// lazily built lists, is as it scrolls into view.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _timer?.cancel();
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// An endlessly scrolling line of text.
class MarqueeStrip extends StatefulWidget {
  const MarqueeStrip({super.key, required this.items, this.speed = 60});

  final List<String> items;
  final double speed;

  @override
  State<MarqueeStrip> createState() => _MarqueeStripState();
}

class _MarqueeStripState extends State<MarqueeStrip>
    with SingleTickerProviderStateMixin {
  final ScrollController _scroll = ScrollController();
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      if (_scroll.hasClients && dt > 0 && dt < 0.25) {
        _scroll.jumpTo(_scroll.offset + dt * widget.speed);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: SizedBox(
          height: 46,
          child: ListView.builder(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Center(
                child: Text(
                  widget.items[i % widget.items.length].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A button for black backgrounds: white fill, inverting on hover (or outlined).
class OnDarkButton extends StatelessWidget {
  const OnDarkButton(this.label, this.onTap, {super.key, this.outline = false});

  final String label;
  final VoidCallback onTap;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: label,
      builder: (_, active) {
        final filled = outline ? active : !active;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: filled ? kWhite : kBlack,
            border: Border.all(color: kWhite),
          ),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              color: filled ? kBlack : kWhite,
            ),
          ),
        );
      },
    );
  }
}
