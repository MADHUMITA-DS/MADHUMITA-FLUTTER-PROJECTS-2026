import 'package:flutter/material.dart';

/// Shared motion tokens and the small widgets used to animate the app.
///
/// Everything here is built with plain Flutter (no animation package), so the
/// app keeps its zero dependency footprint.
class AppMotion {
  AppMotion._();

  // Durations
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 340);
  static const Duration slow = Duration(milliseconds: 620);

  /// How long a number takes to count up to its final value.
  static const Duration countUp = Duration(milliseconds: 900);

  /// Delay added for every item of a staggered list.
  static const Duration staggerStep = Duration(milliseconds: 70);

  /// Curves
  static const Curve enter = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutBack;

  /// A number that is far too large for the UI is skipped instead of animated,
  /// so the counter never flickers through a distracting value.
  static const double countUpLimit = 10000000;
}

/// Matches a value such as "18.5 kg", "1,240" or "68%" so the number part can
/// be animated while the rest of the text stays exactly the same.
final RegExp _leadingNumber = RegExp(r'^(\s*)(\d[\d,]*(?:\.\d+)?)([\s\S]*)$');

/// A text widget whose leading number counts up from zero.
///
/// The formatting of the original value is preserved, so "1,240" still shows
/// thousands separators and "18.5 kg" keeps one decimal place. Values that do
/// not start with a number (for example "Just now") are shown as they are.
class CountUpText extends StatelessWidget {
  final String value;
  final TextStyle? style;
  final TextAlign? textAlign;
  final Duration duration;
  final Curve curve;
  final int? maxLines;

  const CountUpText(
    this.value, {
    super.key,
    this.style,
    this.textAlign,
    this.duration = AppMotion.countUp,
    this.curve = AppMotion.enter,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    final match = _leadingNumber.firstMatch(value);
    if (match == null) return _plain();

    final prefix = match.group(1)!;
    final numberText = match.group(2)!;
    final suffix = match.group(3)!;
    final target = double.tryParse(numberText.replaceAll(',', ''));
    if (target == null) return _plain();

    final decimals = numberText.contains('.')
        ? numberText.length - numberText.indexOf('.') - 1
        : 0;
    final useCommas = numberText.contains(',');

    // Very large values would count through a lot of noise, so they simply
    // appear. Zero is animated too, because it usually ends a countdown.
    if (target.abs() > AppMotion.countUpLimit) return _plain();

    String format(double current) {
      var text = decimals == 0
          ? current.round().toString()
          : current.toStringAsFixed(decimals);
      if (useCommas) {
        final dot = text.indexOf('.');
        final whole = dot == -1 ? text : text.substring(0, dot);
        final tail = dot == -1 ? '' : text.substring(dot);
        final buffer = StringBuffer();
        for (var i = 0; i < whole.length; i++) {
          if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
          buffer.write(whole[i]);
        }
        text = '$buffer$tail';
      }
      return '$prefix$text$suffix';
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: duration,
      curve: curve,
      builder: (context, current, _) => Text(
        format(current),
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      ),
    );
  }

  Widget _plain() => Text(
    value,
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
  );
}

/// Fades and lifts its child into view, optionally after a delay.
///
/// Used to give a screen a soft entrance and to stagger the items of a list
/// so they do not all appear at the same time.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset offset;
  final double scaleFrom;
  final Curve curve;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = AppMotion.medium,
    this.offset = const Offset(0, 0.05),
    this.scaleFrom = 0.98,
    this.curve = AppMotion.enter,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration + widget.delay,
  );

  CurvedAnimation? _curve;
  late Animation<double> _fade;
  late Animation<Offset> _slide;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _bindAnimations();
    _controller.forward();
  }

  /// The delay is part of the controller timeline (an [Interval]) instead of a
  /// timer, so a single continuous animation is always in flight and tests that
  /// pump frames see the child appear.
  void _bindAnimations() {
    _curve?.dispose();
    final total = _controller.duration!.inMicroseconds;
    final start = total == 0
        ? 0.0
        : (widget.delay.inMicroseconds / total).clamp(0.0, 1.0);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1.0, curve: widget.curve),
    );
    _curve = curved;
    _fade = curved;
    _slide = Tween<Offset>(
      begin: widget.offset,
      end: Offset.zero,
    ).animate(curved);
    _scale = Tween<double>(begin: widget.scaleFrom, end: 1).animate(curved);
  }

  @override
  void didUpdateWidget(covariant FadeSlideIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The entrance is intentionally not restarted when the parent rebuilds,
    // otherwise every data update would make the whole screen flicker.
    if (oldWidget.duration != widget.duration ||
        oldWidget.delay != widget.delay) {
      _controller.duration = widget.duration + widget.delay;
    }
    if (oldWidget.duration != widget.duration ||
        oldWidget.delay != widget.delay ||
        oldWidget.curve != widget.curve ||
        oldWidget.offset != widget.offset ||
        oldWidget.scaleFrom != widget.scaleFrom) {
      _bindAnimations();
    }
  }

  @override
  void dispose() {
    _curve?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(scale: _scale, child: widget.child),
      ),
    );
  }
}

/// Wraps every child with a [FadeSlideIn] and a growing delay, which makes a
/// list appear one item after the other.
class StaggeredList extends StatelessWidget {
  final List<Widget> children;

  /// Items after this index all appear together, so a long list does not take
  /// several seconds to finish animating.
  final int staggerUpTo;

  final Duration step;
  final Offset offset;
  final double scaleFrom;

  const StaggeredList({
    super.key,
    required this.children,
    this.staggerUpTo = 8,
    this.step = AppMotion.staggerStep,
    this.offset = const Offset(0, 0.06),
    this.scaleFrom = 0.97,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++)
          FadeSlideIn(
            key: ValueKey(i),
            delay: step * (i > staggerUpTo ? staggerUpTo : i),
            offset: offset,
            scaleFrom: scaleFrom,
            child: children[i],
          ),
      ],
    );
  }
}

/// Gives a button or a card a small "press" reaction.
///
/// It listens to the pointer without taking it, so the button underneath
/// keeps working exactly as before.
class PressableScale extends StatefulWidget {
  final Widget child;
  final double pressedScale;
  final bool enabled;

  const PressableScale({
    super.key,
    required this.child,
    this.pressedScale = 0.96,
    this.enabled = true,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    if (mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.deferToChild,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: AppMotion.fast,
        curve: AppMotion.enter,
        child: widget.child,
      ),
    );
  }
}

/// A small dot that gently pulses to show that a status is live.
///
/// The animation is skipped when the user (or the OS) asked for reduced
/// motion, which also keeps the widget tests from waiting forever.
class LivePulse extends StatefulWidget {
  final Color color;
  final double size;

  const LivePulse({
    super.key,
    this.color = const Color(0xFF2E7D32),
    this.size = 8,
  });

  @override
  State<LivePulse> createState() => _LivePulseState();
}

class _LivePulseState extends State<LivePulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    // The dot starts fully visible. MediaQuery is deliberately not read here
    // because an inherited widget may not be used inside initState.
    _controller.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // A halo that fades in and out around the dot.
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.35 * (1 - t)),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.6 + 0.4 * t),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Smooth page transition used for every screen of the app.
///
/// The incoming page fades in, lifts slightly and grows to its full size,
/// while the page below it gently fades away.
class AppPageTransitions extends PageTransitionsBuilder {
  const AppPageTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final exit = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
    );

    return FadeTransition(
      opacity: enter,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.045),
          end: Offset.zero,
        ).animate(enter),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.98, end: 1).animate(enter),
          child: FadeTransition(opacity: ReverseAnimation(exit), child: child),
        ),
      ),
    );
  }
}
