import 'package:flutter/material.dart';

/// ============================================================
/// SKILLX ANIMATION PRIMITIVES
///
/// Small, fast, purposeful animations used across the app.
/// Durations: micro 150–300ms, screen 300–500ms, hero 500–800ms.
/// Curves: easeOutCubic / easeInOutCubic / easeOutBack
/// ============================================================
abstract final class SkillXAnim {
  static const Duration micro = Duration(milliseconds: 180);
  static const Duration quick = Duration(milliseconds: 260);
  static const Duration screen = Duration(milliseconds: 380);
  static const Duration hero = Duration(milliseconds: 600);

  static const Curve soft = Curves.easeOutCubic;
  static const Curve smooth = Curves.easeInOutCubic;
  static const Curve pop = Curves.easeOutBack;
  static const Curve punch = Curves.easeOutExpo;
}

/// Pressable scale feedback: shrinks slightly while pressed.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
      onTapUp: widget.onTap == null ? null : (_) => _setPressed(false),
      onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: SkillXAnim.micro,
        curve: SkillXAnim.soft,
        child: widget.child,
      ),
    );
  }
}

/// Wraps a child with an animated entrance when it first builds.
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 18),
    this.fromFade = true,
    this.duration = SkillXAnim.screen,
    this.curve = SkillXAnim.soft,
  });

  final Widget child;
  final Duration delay;
  final Offset offset;
  final bool fromFade;
  final Duration duration;
  final Curve curve;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    );

    _slide = Tween<Offset>(
      begin: widget.offset,
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    ));

    _scale = Tween<double>(
      begin: 0.97,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    ));

    if (widget.delay > Duration.zero) {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    } else {
      _controller.forward();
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
      builder: (context, child) {
        return Opacity(
          opacity: widget.fromFade ? _fade.value : 1.0,
          child: Transform.translate(
            offset: _slide.value,
            child: Transform.scale(scale: _scale.value, child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Scroll-detached staggered list: reveals children one by one
/// when the list's scroll extent first paints them.
class StaggeredReveal extends StatelessWidget {
  const StaggeredReveal({
    super.key,
    required this.index,
    required this.child,
    this.stagger = 60,
  });

  final int index;
  final Widget child;
  final int stagger;

  @override
  Widget build(BuildContext context) {
    return Reveal(
      delay: Duration(milliseconds: index * stagger),
      child: child,
    );
  }
}

/// Drops in with a springy pop.
class PopIn extends StatefulWidget {
  const PopIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: SkillXAnim.hero,
      reverseDuration: Duration.zero,
    );

    _scale = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: SkillXAnim.pop));

    _fade = CurvedAnimation(
      parent: _controller,
      curve: SkillXAnim.soft,
    );

    if (widget.delay > Duration.zero) {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    } else {
      _controller.forward();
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
      builder: (context, child) {
        return Opacity(
          opacity: _fade.value,
          child: Transform.scale(scale: _scale.value, child: child),
        );
      },
      child: widget.child,
    );
  }
}