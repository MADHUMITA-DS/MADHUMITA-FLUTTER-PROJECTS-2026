import 'package:flutter/material.dart';

import '../../app/design_system.dart';

enum WorkspaceTone { home, discover, requests, messages, profile }

class WorkspaceCanvas extends StatelessWidget {
  const WorkspaceCanvas({super.key, required this.tone, required this.child});

  final WorkspaceTone tone;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = switch (tone) {
      WorkspaceTone.home => [
        const Color(0xFFE8F5FF),
        scheme.surface,
        const Color(0xFFE7FAF7),
      ],
      WorkspaceTone.discover => [
        const Color(0xFFF1ECFF),
        scheme.surface,
        const Color(0xFFE8F0FF),
      ],
      WorkspaceTone.requests => [
        const Color(0xFFFFF0EA),
        scheme.surface,
        const Color(0xFFFFF8E8),
      ],
      WorkspaceTone.messages => [
        const Color(0xFFE6F8F0),
        scheme.surface,
        const Color(0xFFE5F6F7),
      ],
      WorkspaceTone.profile => [
        const Color(0xFFE7F7FF),
        scheme.surface,
        const Color(0xFFEDEBFF),
      ],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: child,
    );
  }
}

class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    super.key,
    required this.index,
    required this.onChanged,
    required this.body,
    required this.destinations,
    required this.roleLabel,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final Widget body;
  final List<NavigationDestination> destinations;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scheme = Theme.of(context).colorScheme;
        final desktop = constraints.maxWidth >= 900;
        if (!desktop) {
          return Scaffold(
            body: body,
            bottomNavigationBar: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: onChanged,
              destinations: destinations,
              indicatorShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              backgroundColor: scheme.surface.withValues(alpha: 0.96),
            ),
          );
        }

        return Scaffold(
          body: Row(
            children: [
              _DesktopRail(
                index: index,
                onChanged: onChanged,
                destinations: destinations,
                roleLabel: roleLabel,
              ),
              Expanded(
                child: Column(
                  children: [
                    Expanded(child: body),
                    _DesktopWorkspaceBar(
                      index: index,
                      onChanged: onChanged,
                      destinations: destinations,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DesktopWorkspaceBar extends StatelessWidget {
  const _DesktopWorkspaceBar({
    required this.index,
    required this.onChanged,
    required this.destinations,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final List<NavigationDestination> destinations;

  static const accents = [
    Color(0xFF2563EB),
    Color(0xFF7C3AED),
    Color(0xFFEA580C),
    Color(0xFF059669),
    Color(0xFF0891B2),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.7),
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var item = 0; item < destinations.length; item++)
                Expanded(
                  child: _WorkspaceItem(
                    destination: destinations[item],
                    selected: index == item,
                    accent: accents[item % accents.length],
                    onTap: () => onChanged(item),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkspaceItem extends StatefulWidget {
  const _WorkspaceItem({
    required this.destination,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final NavigationDestination destination;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_WorkspaceItem> createState() => _WorkspaceItemState();
}

class _WorkspaceItemState extends State<_WorkspaceItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.selected || _hovered
        ? widget.accent
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.all(4),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: widget.selected
                ? widget.accent.withValues(alpha: 0.1)
                : _hovered
                ? widget.accent.withValues(alpha: 0.05)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.selected
                    ? widget.destination.selectedIcon is Icon
                          ? (widget.destination.selectedIcon as Icon).icon
                          : null
                    : widget.destination.icon is Icon
                    ? (widget.destination.icon as Icon).icon
                    : null,
                color: color,
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                widget.destination.label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: widget.selected
                      ? FontWeight.w800
                      : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopRail extends StatelessWidget {
  const _DesktopRail({
    required this.index,
    required this.onChanged,
    required this.destinations,
    required this.roleLabel,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final List<NavigationDestination> destinations;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 248,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(right: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 20, 28),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'logo.jpg',
                      width: 38,
                      height: 38,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Volunteer Finder',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                roleLabel.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: NavigationRail(
                extended: true,
                selectedIndex: index,
                onDestinationSelected: onChanged,
                backgroundColor: Colors.transparent,
                useIndicator: true,
                labelType: NavigationRailLabelType.none,
                destinations: [
                  for (final destination in destinations)
                    NavigationRailDestination(
                      icon: destination.icon,
                      selectedIcon: destination.selectedIcon,
                      label: Text(destination.label),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Text(
                'Connect. Volunteer. Make a Difference.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
