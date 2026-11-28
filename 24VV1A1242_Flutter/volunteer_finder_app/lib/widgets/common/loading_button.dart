import 'package:flutter/material.dart';

import '../../app/design_system.dart';
import 'app_buttons.dart';

/// Filled / outlined / tonal action button that shows an inline spinner while
/// loading. Kept API-compatible across the app while rendering the premium
/// design-system buttons.
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.isOutlined = false,
    this.isTonal = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool isOutlined;
  final bool isTonal;

  @override
  Widget build(BuildContext context) {
    if (isOutlined) {
      return SecondaryButton(
        label: label,
        icon: icon,
        loading: loading,
        onPressed: onPressed,
        variant: SecondaryButtonVariant.outlined,
      );
    }
    if (isTonal) {
      return SecondaryButton(
        label: label,
        icon: icon,
        loading: loading,
        onPressed: onPressed,
        variant: SecondaryButtonVariant.tonal,
      );
    }
    return PrimaryButton(
      label: label,
      icon: icon,
      loading: loading,
      onPressed: onPressed,
    );
  }
}

/// Modern floating snackbar with a pastel icon chip, tinted background and
/// rounded corners.
void showAppSnackBar(BuildContext context, String message,
    {bool isError = false}) {
  final scheme = Theme.of(context).colorScheme;
  final fg = isError ? scheme.error : scheme.primary;
  final bg = isError
      ? scheme.errorContainer.withValues(alpha: 0.9)
      : scheme.primaryContainer.withValues(alpha: 0.9);

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: bg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        content: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: fg.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isError ? Icons.error_rounded : Icons.check_circle_rounded,
                color: fg,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: isError ? scheme.onErrorContainer : scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}