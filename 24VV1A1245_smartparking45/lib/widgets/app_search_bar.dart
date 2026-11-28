import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Rounded search field. When [onTap] is provided and [onChanged] is not,
/// it behaves as a tappable placeholder (used to route to the search screen);
/// otherwise it is a live [TextField].
class AppSearchBar extends StatelessWidget {
  final String hint;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final Widget? trailing;

  const AppSearchBar({
    super.key,
    this.hint = 'Search...',
    this.onTap,
    this.onChanged,
    this.controller,
    this.trailing,
  });

  bool get _readOnly => onChanged == null;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final field = _readOnly
        ? Row(
            children: [
              Icon(Icons.search, color: scheme.onSurface.withAlpha(130)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  hint,
                  style: TextStyle(
                    color: scheme.onSurface.withAlpha(130),
                    fontSize: 16,
                  ),
                ),
              ),
              ?trailing,
            ],
          )
        : Row(
            children: [
              Icon(Icons.search, color: scheme.onSurface.withAlpha(130)),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    hintText: hint,
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              ?trailing,
            ],
          );

    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
      elevation: 1,
      shadowColor: Colors.black.withAlpha(20),
      child: InkWell(
        onTap: _readOnly ? onTap : null,
        borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: field,
        ),
      ),
    );
  }
}
