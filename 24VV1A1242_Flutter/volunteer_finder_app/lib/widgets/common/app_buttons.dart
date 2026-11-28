import 'package:flutter/material.dart';

import '../../app/design_system.dart';

/// Premium primary action button with brand gradient, hover elevation, press
/// scale and an inline loading state.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.onPressed,
    this.label,
    this.icon,
    this.loading = false,
    this.height = 52,
    this.expanded = true,
    this.fontSize = 15.5,
    this.gradient = AppColors.brandGradient,
  });

  final VoidCallback? onPressed;
  final String? label;
  final IconData? icon;
  final bool loading;
  final double height;
  final bool expanded;
  final double fontSize;
  final Gradient gradient;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _disabled => widget.onPressed == null || widget.loading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: _disabled ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: _disabled ? null : (_) => setState(() => _pressed = true),
        onTapUp: _disabled ? null : (_) => setState(() => _pressed = false),
        onTapCancel: _disabled ? null : () => setState(() => _pressed = false),
        onTap: _disabled ? null : widget.onPressed,
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            width: widget.expanded ? double.infinity : null,
            height: widget.height,
            decoration: BoxDecoration(
              gradient: _disabled
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.textSubtle, AppColors.textSubtle],
                    )
                  : widget.gradient,
              borderRadius: BorderRadius.circular(AppRadii.md),
              boxShadow: _hovered && !_disabled
                  ? AppShadows.elevated(context, AppColors.brandDeep)
                  : _disabled
                      ? const []
                      : [
                          BoxShadow(
                            color: AppColors.brandDeep.withValues(alpha: 0.28),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _content(scheme),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(ColorScheme scheme) {
    if (widget.loading) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.6,
            valueColor: AlwaysStoppedAnimation(Colors.white),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 20, color: Colors.white),
          const SizedBox(width: 8),
        ],
        if (widget.label != null)
          Flexible(
            child: Text(
              widget.label!,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: widget.fontSize,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
          ),
      ],
    );
  }
}

enum SecondaryButtonVariant { outlined, tonal, soft }

/// Secondary action button: clean outlined / soft tinted surface with hover
/// feedback.
class SecondaryButton extends StatefulWidget {
  const SecondaryButton({
    super.key,
    required this.onPressed,
    this.label,
    this.icon,
    this.loading = false,
    this.height = 52,
    this.expanded = true,
    this.variant = SecondaryButtonVariant.outlined,
  });

  final VoidCallback? onPressed;
  final String? label;
  final IconData? icon;
  final bool loading;
  final double height;
  final bool expanded;
  final SecondaryButtonVariant variant;

  @override
  State<SecondaryButton> createState() => _SecondaryButtonState();
}

class _SecondaryButtonState extends State<SecondaryButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _disabled => widget.onPressed == null || widget.loading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = scheme.primary;
    final bg = switch (widget.variant) {
      SecondaryButtonVariant.outlined => Colors.transparent,
      SecondaryButtonVariant.tonal => scheme.primaryContainer,
      SecondaryButtonVariant.soft => fg.withValues(alpha: 0.08),
    };

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: _disabled ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: _disabled ? null : (_) => setState(() => _pressed = true),
        onTapUp: _disabled ? null : (_) => setState(() => _pressed = false),
        onTapCancel: _disabled ? null : () => setState(() => _pressed = false),
        onTap: _disabled ? null : widget.onPressed,
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            width: widget.expanded ? double.infinity : null,
            height: widget.height,
            decoration: BoxDecoration(
              color: _disabled
                  ? scheme.surfaceContainerHighest.withValues(alpha: 0.6)
                  : _hovered
                      ? Color.lerp(bg, fg, 0.06)
                      : bg,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: widget.variant == SecondaryButtonVariant.outlined
                  ? Border.all(
                      color: _hovered && !_disabled
                          ? fg.withValues(alpha: 0.7)
                          : scheme.outline.withValues(alpha: 0.8),
                      width: 1.2,
                    )
                  : null,
              boxShadow: _hovered && !_disabled
                  ? [
                      BoxShadow(
                        color: fg.withValues(alpha: 0.14),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : const [],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: _content(fg: fg, scheme: scheme),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content({required Color fg, required ColorScheme scheme}) {
    final color = _disabled ? scheme.onSurfaceVariant : fg;
    if (widget.loading) {
      return Center(
        child: SizedBox(
          width: 21,
          height: 21,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: color),
        ),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 19, color: color),
          const SizedBox(width: 8),
        ],
        if (widget.label != null)
          Flexible(
            child: Text(
              widget.label!,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}