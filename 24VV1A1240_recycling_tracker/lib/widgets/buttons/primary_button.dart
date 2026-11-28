import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../common/animations.dart';

/// Full width primary button that can show a loading spinner
/// while an action is being processed.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final Color? backgroundColor;

  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      enabled: !isLoading && onPressed != null,
      pressedScale: 0.97,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          gradient: backgroundColor == null
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.green,
                    AppTheme.blue,
                  ],
                )
              : null,
          boxShadow: onPressed != null && !isLoading
              ? [
                  BoxShadow(
                    color: (backgroundColor ?? AppTheme.green)
                        .withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: ElevatedButton.icon(
          onPressed: isLoading ? null : onPressed,
          icon: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
              : Icon(icon ?? Icons.check),
          label: AnimatedSwitcher(
            duration: AppMotion.fast,
            child: Text(
              isLoading ? 'Please wait...' : label,
              key: ValueKey(isLoading),
            ),
          ),
          style: backgroundColor == null
              ? ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                )
              : ElevatedButton.styleFrom(
                  backgroundColor: backgroundColor,
                  disabledBackgroundColor: backgroundColor!.withValues(
                    alpha: 0.6,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Outlined version of [PrimaryButton] - used for secondary actions.
class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? foregroundColor;

  const SecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      enabled: onPressed != null,
      pressedScale: 0.97,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon ?? Icons.info_outline, size: 20),
        label: Text(label),
        style: foregroundColor == null
            ? null
            : OutlinedButton.styleFrom(
                foregroundColor: foregroundColor,
                side: BorderSide(color: foregroundColor!),
              ),
      ),
    );
  }
}

/// Small filled button used inside cards and list rows.
class SmallActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color color;

  const SmallActionButton({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.color = AppTheme.primaryGreen,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      enabled: onPressed != null,
      pressedScale: 0.94,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 38),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.smallRadius),
          ),
        ),
      ),
    );
  }
}
