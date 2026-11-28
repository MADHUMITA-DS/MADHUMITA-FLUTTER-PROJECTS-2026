import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/skillx_colors.dart';
import '../theme/skillx_typography.dart';
import 'skillx_animation.dart';

/// ============================================================
/// SKILLX UI COMPONENT LIBRARY
///
/// Reusable building blocks that make SkillX feel like one
/// deliberate product instead of a collection of ad-hoc widgets.
/// ============================================================

/// A brand accent dot used to punctuate headings.
class AccentDot extends StatelessWidget {
  const AccentDot({
    super.key,
    this.size = 10,
    this.gradient = SkillXColors.gradientPurplePink,
  });

  final double size;
  final List<Color> gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: SkillXColors.linear(gradient),
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Rich text span for coloring part of a heading.
class GradientSpan extends StatelessWidget {
  const GradientSpan(
    this.text, {
    super.key,
    this.gradient = SkillXColors.gradientPurplePink,
    this.style = SkillXTypography.headlineLarge,
  });

  final String text;
  final List<Color> gradient;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final resolved = style.merge(DefaultTextStyle.of(context).style);
    return ShaderMask(
      shaderCallback: (bounds) => SkillXColors.linear(gradient)
          .createShader(bounds),
      blendMode: BlendMode.srcIn,
      child: Text(
        text,
        style: resolved.copyWith(
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// ============================================================
/// SKILLX BUTTON
/// ============================================================
class SkillXButton extends StatefulWidget {
  const SkillXButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.type = SkillXButtonType.primary,
    this.gradient,
    this.loading = false,
    this.disabled = false,
    this.height = 52,
    this.minWidth = 0,
    this.radius = 16,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final SkillXButtonType type;
  final List<Color>? gradient;
  final bool loading;
  final bool disabled;
  final double height;
  final double minWidth;
  final double radius;

  @override
  State<SkillXButton> createState() => _SkillXButtonState();
}

enum SkillXButtonType { primary, gradient, secondary, outline, ghost }

class _SkillXButtonState extends State<SkillXButton> {
  bool _pressed = false;

  bool get _interactive =>
      !widget.loading && !widget.disabled && widget.onPressed != null;

  void _handleTap() {
    if (_interactive) {
      widget.onPressed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradient = widget.gradient ?? SkillXColors.brandGradient;
    final isPrimary = widget.type == SkillXButtonType.primary ||
        widget.type == SkillXButtonType.gradient;

    final Color bg = switch (widget.type) {
      SkillXButtonType.primary => SkillXColors.blue,
      SkillXButtonType.gradient => SkillXColors.blue,
      SkillXButtonType.secondary => SkillXColors.surfaceSoft,
      SkillXButtonType.outline => Colors.transparent,
      SkillXButtonType.ghost => Colors.transparent,
    };

    final Color fg = switch (widget.type) {
      SkillXButtonType.primary => Colors.white,
      SkillXButtonType.gradient => Colors.white,
      SkillXButtonType.secondary => SkillXColors.textPrimary,
      SkillXButtonType.outline => SkillXColors.blue,
      SkillXButtonType.ghost => SkillXColors.blue,
    };

    final Border? side = widget.type == SkillXButtonType.outline ||
            widget.type == SkillXButtonType.ghost
        ? const Border.fromBorderSide(
            BorderSide(color: SkillXColors.borderStrong, width: 1.4))
        : null;

    final Widget content;
    if (widget.loading) {
      content = SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.6,
          valueColor: AlwaysStoppedAnimation<Color>(fg),
        ),
      );
    } else {
      content = DefaultTextStyle(
        style: SkillXTypography.labelLarge.copyWith(
          color: fg,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        child: widget.child,
      );
    }

    Widget button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _interactive ? (_) => setState(() => _pressed = true) : null,
      onTapUp: _interactive ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: _interactive ? () => setState(() => _pressed = false) : null,
      onTap: _handleTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: SkillXAnim.micro,
        curve: SkillXAnim.soft,
        child: AnimatedOpacity(
          opacity: widget.disabled ? 0.45 : 1,
          duration: SkillXAnim.micro,
          child: AnimatedContainer(
            duration: SkillXAnim.micro,
            curve: SkillXAnim.soft,
            height: widget.height,
            constraints: BoxConstraints(minWidth: widget.minWidth),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: isPrimary ? SkillXColors.linear(gradient) : null,
              color: isPrimary ? null : bg,
              borderRadius: BorderRadius.circular(widget.radius),
              border: side,
              boxShadow: isPrimary && widget.type == SkillXButtonType.primary
                  ? [
                      BoxShadow(
                        color: SkillXColors.blue.withValues(alpha: 0.28),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: content,
          ),
        ),
      ),
    );

    if (widget.type != SkillXButtonType.ghost) {
      button = SizedBox(
        width: widget.minWidth > 0 ? null : double.infinity,
        child: button,
      );
    }

    return button;
  }
}

/// Text-only brand button (nav "…" style).
class SkillXTextButton extends StatefulWidget {
  const SkillXTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = SkillXColors.blue,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  State<SkillXTextButton> createState() => _SkillXTextButtonState();
}

class _SkillXTextButtonState extends State<SkillXTextButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onPressed,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: AnimatedOpacity(
          duration: SkillXAnim.micro,
          opacity: _hover ? 0.7 : 1,
          child: Text(
            widget.label,
            style: SkillXTypography.labelLarge.copyWith(
              color: widget.color,
            ),
          ),
        ),
      ),
    );
  }
}

/// ============================================================
/// SKILLX TEXT FIELD
/// ============================================================
class SkillXTextField extends StatefulWidget {
  const SkillXTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.icon,
    this.suffixIcon,
    this.obscure = false,
    this.onToggleObscure,
    this.obscured = false,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.maxLength,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.validator,
    this.autofocus = false,
    this.prefixText,
    this.readOnly = false,
    this.onTap,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final IconData? icon;
  final IconData? suffixIcon;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final bool? obscured;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final int? maxLines;
  final int? maxLength;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final FormFieldValidator<String>? validator;
  final bool autofocus;
  final String? prefixText;
  final bool readOnly;
  final VoidCallback? onTap;

  @override
  State<SkillXTextField> createState() => _SkillXTextFieldState();
}

class _SkillXTextFieldState extends State<SkillXTextField>
    with SingleTickerProviderStateMixin {
  final FocusNode _focusNode = FocusNode();
  late final AnimationController _shakeController;
  late final Animation<double> _shakeOffset;
  bool _shakeScheduled = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) setState(() {});
    });
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _shakeOffset = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -8), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8, end: 8), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8, end: -5), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -5, end: 0), weight: 1),
    ]).animate(CurvedAnimation(
      parent: _shakeController,
      curve: Curves.easeOut,
    ));
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  bool get _focused => _focusNode.hasFocus;

  Future<void> _shakeAnimate() async {
    if (_shakeController.isAnimating || _shakeController.value != 0) return;
    await _shakeController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;

    final Color borderColor = hasError
        ? SkillXColors.red
        : _focused
            ? SkillXColors.blue
            : SkillXColors.borderStrong;

    final Color accent = hasError ? SkillXColors.red : SkillXColors.blue;

    if (widget.errorText != null && !_shakeScheduled) {
      _shakeScheduled = true;
      Timer(const Duration(milliseconds: 120), () {
        if (mounted) _shakeAnimate();
      });
    } else if (widget.errorText == null) {
      _shakeScheduled = false;
    }

    final field = AnimatedContainer(
      duration: SkillXAnim.micro,
      curve: SkillXAnim.soft,
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: hasError ? SkillXColors.red : borderColor,
          width: _focused ? 1.6 : 1.2,
        ),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.14),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: TextField(
        focusNode: _focusNode,
        controller: widget.controller,
        obscureText: widget.obscured ?? widget.obscure,
        keyboardType: widget.keyboardType,
        textCapitalization: widget.textCapitalization,
        maxLines: widget.maxLines,
        maxLength: widget.maxLength,
        readOnly: widget.readOnly,
        autofocus: widget.autofocus,
        onTap: widget.onTap,
        enabled: widget.enabled,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        style: SkillXTypography.bodyLarge.copyWith(
          color: widget.enabled ? SkillXColors.textPrimary : SkillXColors.textTertiary,
        ),
        cursorColor: accent,
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
          hintStyle: SkillXTypography.bodyMedium.copyWith(
            color: SkillXColors.textTertiary,
          ),
          labelStyle: SkillXTypography.labelMedium.copyWith(
            color: _focused ? accent : SkillXColors.textSecondary,
            fontSize: 13,
          ),
          floatingLabelStyle: SkillXTypography.labelMedium.copyWith(
            color: accent,
            fontSize: 13,
          ),
          counterText: '',
          prefixText: widget.prefixText,
          prefixStyle: SkillXTypography.bodyLarge.copyWith(
            color: SkillXColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
          prefixIcon: widget.icon == null
              ? null
              : Icon(widget.icon, color: _focused ? accent : SkillXColors.textTertiary, size: 21),
          prefixIconConstraints: const BoxConstraints(minWidth: 46, minHeight: 20),
          suffixIcon: widget.suffixIcon != null
              ? InkWell(
                  onTap: widget.onToggleObscure,
                  customBorder: const CircleBorder(),
                  child: Icon(
                    widget.suffixIcon,
                    color: _focused ? accent : SkillXColors.textTertiary,
                    size: 21,
                  ),
                )
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: widget.maxLines != null && widget.maxLines! > 1 ? 16 : 17,
          ),
        ),
      ),
    );

    Widget column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        field,
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 14, color: SkillXColors.red),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    widget.errorText!,
                    style: SkillXTypography.bodySmall.copyWith(
                      color: SkillXColors.red,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    if (_shakeController.value != 0) {
      return AnimatedBuilder(
        animation: _shakeOffset,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(_shakeOffset.value, 0),
            child: child,
          );
        },
        child: column,
      );
    }

    return column;
  }
}

/// ============================================================
/// SKILLX CARD
/// ============================================================
class SkillXCard extends StatelessWidget {
  const SkillXCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.radius = 18,
    this.color = SkillXColors.surface,
    this.borderColor,
    this.shadow = true,
    this.onTap,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final Color color;
  final Color? borderColor;
  final bool shadow;
  final VoidCallback? onTap;
  final List<Color>? gradient;

  @override
  Widget build(BuildContext context) {
    final BorderSide side = borderColor != null || gradient != null
        ? BorderSide.none
        : BorderSide(
            color: SkillXColors.border.withValues(alpha: 0.9),
            width: 1,
          );

    Widget card = AnimatedContainer(
      duration: SkillXAnim.quick,
      curve: SkillXAnim.soft,
      margin: margin,
      padding: padding,
      decoration: ShapeDecoration(
        gradient: gradient == null ? null : SkillXColors.linear(gradient!),
        color: gradient == null ? color : (borderColor ?? Colors.transparent),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: side,
        ),
        shadows: shadow
            ? [
                BoxShadow(
                  color: SkillXColors.ink.withValues(alpha: 0.05),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: child,
    );

    if (onTap != null) {
      return PressScale(
        onTap: onTap,
        child: card,
      );
    }

    return card;
  }
}

/// ============================================================
/// SKILLX AVATAR
/// ============================================================
class SkillXAvatar extends StatelessWidget {
  const SkillXAvatar({
    super.key,
    this.url,
    this.name,
    this.radius = 26,
    this.ring = true,
    this.gradient,
    this.showTextFallback = true,
  });

  final String? url;
  final String? name;
  final double radius;
  final bool ring;
  final List<Color>? gradient;
  final bool showTextFallback;

  String get _initial {
    final n = (name?.trim().isNotEmpty ?? false) ? name!.trim() : '?';
    final parts = n.split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return (parts.first.characters.first +
              parts.last.characters.first)
          .toUpperCase();
    }
    return n.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;

    Widget inner;
    if (url != null && url!.isNotEmpty && url != 'null') {
      inner = ClipOval(
        child: Image.network(
          url!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) =>
              _fallback(size),
        ),
      );
    } else {
      inner = _fallback(size);
    }

    if (!ring) {
      return SizedBox(
        width: size,
        height: size,
        child: inner,
      );
    }

    final g = gradient ??
        SkillXColors.gradientForIndex(
          (name ?? '').hashCode.abs(),
        );

    return Container(
      width: size + 4,
      height: size + 4,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        gradient: SkillXColors.linear(g),
        shape: BoxShape.circle,
      ),
      child: inner,
    );
  }

  Widget _fallback(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: SkillXColors.linear(
          gradient ??
              SkillXColors.gradientForIndex((name ?? '').hashCode.abs()),
        ),
      ),
      alignment: Alignment.center,
      child: showTextFallback
          ? Text(
              _initial,
              style: SkillXTypography.labelLarge.copyWith(
                color: Colors.white,
                fontFamily: SkillXFonts.display,
                fontSize: radius * 0.72,
                fontWeight: FontWeight.w700,
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

/// ============================================================
/// SKILLX DROPDOWN
/// ============================================================
class SkillXDropdown<T> extends StatefulWidget {
  const SkillXDropdown({
    super.key,
    required this.items,
    required this.hint,
    this.value,
    this.icon,
    this.onChanged,
    this.enabled = true,
    this.labelStyle,
  });

  final List<T> items;
  final String hint;
  final T? value;
  final IconData? icon;
  final ValueChanged<T?>? onChanged;
  final bool enabled;
  final TextStyle? labelStyle;

  @override
  State<SkillXDropdown<T>> createState() => _SkillXDropdownState<T>();
}

class _SkillXDropdownState<T> extends State<SkillXDropdown<T>> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final accent = SkillXColors.blue;

    return Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      child: AnimatedContainer(
        duration: SkillXAnim.micro,
        curve: SkillXAnim.soft,
        decoration: BoxDecoration(
          color: widget.enabled ? SkillXColors.surface : SkillXColors.surfaceSoft,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: _focused ? accent : SkillXColors.borderStrong,
            width: _focused ? 1.6 : 1.2,
          ),
          boxShadow: _focused
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.14),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButtonFormField<T>(
            initialValue: widget.value,
            dropdownColor: SkillXColors.surface,
            menuMaxHeight: 380,
            borderRadius: BorderRadius.circular(16),
            isExpanded: true,
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: _focused ? accent : SkillXColors.textTertiary,
              size: 22,
            ),
            style: SkillXTypography.bodyLarge.copyWith(
              color: SkillXColors.textPrimary,
            ),
            items: widget.items
                .map(
                  (item) => DropdownMenuItem<T>(
                    value: item,
                    child: Text(
                      item.toString(),
                      style: SkillXTypography.bodyMedium.copyWith(
                        color: SkillXColors.textPrimary,
                      ),
                    ),
                  ),
                )
                .toList(),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: SkillXTypography.bodyMedium.copyWith(
                color: SkillXColors.textTertiary,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              prefixIcon: widget.icon == null
                  ? null
                  : Icon(
                      widget.icon,
                      size: 21,
                      color: _focused ? accent : SkillXColors.textTertiary,
                    ),
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 46, minHeight: 20),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 17,
              ),
            ),
            onChanged: widget.enabled ? widget.onChanged : null,
          ),
        ),
      ),
    );
  }
}

/// ============================================================
/// SKILL CHIP
/// ============================================================
class SkillChip extends StatefulWidget {
  const SkillChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.color,
    this.icon,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color? color;
  final IconData? icon;
  final bool compact;

  @override
  State<SkillChip> createState() => _SkillChipState();
}

class _SkillChipState extends State<SkillChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final pastel = (widget.color ?? SkillXColors.blue).withValues(alpha: 0.12);

    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: widget.onTap == null ? null : () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1,
        duration: SkillXAnim.micro,
        curve: SkillXAnim.pop,
        child: AnimatedContainer(
          duration: SkillXAnim.quick,
          curve: SkillXAnim.soft,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 12 : 15,
            vertical: widget.compact ? 8 : 11,
          ),
          decoration: BoxDecoration(
            color: widget.selected ? (widget.color ?? SkillXColors.blue) : pastel,
            borderRadius: BorderRadius.circular(30),
            border: widget.selected
                ? null
                : Border.all(color: (widget.color ?? SkillXColors.blue).withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                AnimatedScale(
                  scale: _pressed ? 0.85 : 1,
                  duration: SkillXAnim.micro,
                  child: Icon(
                    widget.icon,
                    color: widget.selected ? Colors.white : (widget.color ?? SkillXColors.blue),
                    size: widget.compact ? 15 : 17,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                widget.label,
                style: SkillXTypography.labelMedium.copyWith(
                  color: widget.selected
                      ? Colors.white
                      : SkillXColors.textPrimary,
                  fontSize: widget.compact ? 12 : 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ============================================================
/// STATUS BADGE
/// ============================================================
class SkillXStatusBadge extends StatelessWidget {
  const SkillXStatusBadge({super.key, required this.status});

  final String status;

  Color get _color => switch (status.toLowerCase()) {
        'pending' => SkillXColors.orange,
        'accepted' || 'active' || 'completed' => SkillXColors.green,
        'rejected' => SkillXColors.red,
        'cancelled' => SkillXColors.textTertiary,
        _ => SkillXColors.textSecondary,
      };

  String get _label => status.toLowerCase();

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 7, color: color),
          const SizedBox(width: 5),
          Text(
            _label.toUpperCase(),
            style: SkillXTypography.labelMedium.copyWith(
              color: color,
              fontSize: 10.5,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// ============================================================
/// SECTION HEADER
/// ============================================================
class SkillXSectionHeader extends StatelessWidget {
  const SkillXSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.icon,
    this.iconColor = SkillXColors.blue,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Text(
            title,
            style: SkillXTypography.headlineSmall,
          ),
        ),
        if (actionLabel != null && onAction != null)
          SkillXTextButton(label: actionLabel!, onPressed: onAction),
      ],
    );
  }
}

/// ============================================================
/// EMPTY STATE
/// ============================================================
class SkillXEmptyState extends StatelessWidget {
  const SkillXEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.iconColor = SkillXColors.blue,
    this.iconGradient = SkillXColors.gradientBluePurple,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color iconColor;
  final List<Color> iconGradient;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopIn(
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  gradient: SkillXColors.linear(iconGradient),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Icon(icon, size: 40, color: Colors.white),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              title,
              textAlign: TextAlign.center,
              style: SkillXTypography.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: SkillXTypography.bodyMedium.copyWith(
                color: SkillXColors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 22),
              SkillXButton(
                onPressed: onAction,
                type: SkillXButtonType.gradient,
                height: 46,
                minWidth: 190,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// ============================================================
/// SHIMMER LOADING
/// ============================================================
class SkillXShimmer extends StatefulWidget {
  const SkillXShimmer({
    super.key,
    required this.child,
    this.baseColor = const Color(0xFFE8EDF4),
    this.highlightColor = const Color(0xFFF7FAFD),
  });

  final Widget child;
  final Color baseColor;
  final Color highlightColor;

  @override
  State<SkillXShimmer> createState() => _SkillXShimmerState();
}

class _SkillXShimmerState extends State<SkillXShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();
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
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: [
                widget.baseColor,
                widget.highlightColor,
                widget.baseColor,
              ],
              stops: const [0.35, 0.5, 0.65],
              begin: Alignment(-1.0 -
                  _controller.value * 2.6, 0),
              end: Alignment(1.0 +
                  _controller.value * 2.6, 0),
            ).createShader(bounds);
          },
          child: widget.child,
        );
      },
    );
  }
}

/// A shimmer-style skeleton card for loading states.
class SkillXSkeletonCard extends StatelessWidget {
  const SkillXSkeletonCard({super.key, this.height = 120});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SkillXShimmer(
      child: Container(
        height: height,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFE8EDF4),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDDE4EC),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 14,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDE4EC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              height: 12,
              width: 180,
              decoration: BoxDecoration(
                color: const Color(0xFFDDE4EC),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Generic page loading state with skeleton rows.
class SkillXLoadingList extends StatelessWidget {
  const SkillXLoadingList({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, index) => const SkillXSkeletonCard(),
    );
  }
}

/// Convenience helper that picks an avatar or a gradient tile for
/// profile images coming from Supabase Storage signed URLs.
class SkillXProfileImage extends StatelessWidget {
  const SkillXProfileImage({
    super.key,
    required this.url,
    this.fallback,
    this.radius = 90,
  });

  final String url;
  final String? fallback;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return SkillXAvatar(
      url: url,
      name: fallback,
      radius: radius,
      ring: true,
    );
  }
}

/// Simple hero banner with a gradient used at the top of pages.
class SkillXHeroBanner extends StatelessWidget {
  const SkillXHeroBanner({
    super.key,
    required this.title,
    this.subtitle,
    this.gradient = SkillXColors.gradientBluePurple,
    this.icon,
    this.height = 150,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final List<Color> gradient;
  final IconData? icon;
  final double height;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: SkillXColors.linear(gradient),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: gradient.first.withValues(alpha: 0.3),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -34,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: SkillXTypography.headlineLarge.copyWith(
                          color: Colors.white,
                          fontFamily: SkillXFonts.display,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          subtitle!,
                          style: SkillXTypography.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (icon != null)
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(icon, color: Colors.white, size: 26),
                  ),
                if (trailing != null) ...[trailing!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard page background with soft brand wash.
class SkillXScaffold extends StatelessWidget {
  const SkillXScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.backgroundColor = SkillXColors.background,
    this.extendBody = false,
    this.gradientWash = true,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final Color backgroundColor;
  final bool extendBody;
  final bool gradientWash;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: appBar,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      extendBody: extendBody,
      body: Stack(
        children: [
          if (gradientWash)
            Positioned(
              top: -120,
              right: -100,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      SkillXColors.purple.withValues(alpha: 0.09),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          if (gradientWash)
            Positioned(
              top: 80,
              left: -120,
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      SkillXColors.blue.withValues(alpha: 0.07),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          body,
        ],
      ),
    );
  }
}

/// Formats a timestamp into a friendly relative string.
String skillxTimeAgo(DateTime time, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final diff = ref.difference(time);

  if (diff.inSeconds < 60) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  if (diff.inDays < 365) return '${diff.inDays ~/ 7}w';
  return '${diff.inDays ~/ 365}y';
}

/// Formats a chat/list timestamp: Today → "HH:mm", else "MMM d".
String skillxChatTime(DateTime time, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  final day = DateTime(time.year, time.month, time.day);

  if (day == today) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[time.month - 1]} ${time.day}';
}

/// Parses a safe double from a map value (int/double/string).
double? skillxToDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

/// Parses a safe int from a map value (int/double/string).
int? skillxToInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.split('.').first);
  return null;
}