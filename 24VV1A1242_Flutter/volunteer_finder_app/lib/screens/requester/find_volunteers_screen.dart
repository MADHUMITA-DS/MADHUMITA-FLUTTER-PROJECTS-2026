import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/volunteer_profile.dart';
import '../../state/app_state.dart';
import '../../utils/constants.dart';
import '../../app/design_system.dart';
import '../../widgets/common/app_field.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/animated_reveal.dart';
import '../../widgets/common/adaptive_shell.dart';
import '../../widgets/common/volunteer_card.dart';

class FindVolunteersScreen extends StatefulWidget {
  const FindVolunteersScreen({super.key});

  @override
  State<FindVolunteersScreen> createState() => _FindVolunteersScreenState();
}

class _FindVolunteersScreenState extends State<FindVolunteersScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _selectedSkill;
  String? _selectedLocation;
  bool _availableOnly = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<VolunteerProfile> _results(AppState state) {
    return state.searchVolunteers(
      query: _query,
      skill: _selectedSkill,
      location: _selectedLocation,
      availableOnly: _availableOnly,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final results = _results(state);

    final locations = {
      for (final v in state.allVolunteers())
        if (v.location.trim().isNotEmpty) v.location.trim(),
    }.toList()..sort();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Find Volunteers')),
      body: WorkspaceCanvas(
        tone: WorkspaceTone.discover,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: AppTextField(
                controller: _searchController,
                hint: 'Search by name, skill, or location',
                icon: Icons.search_rounded,
                suffix: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                children: [
                  _FilterChip(
                    label: 'All Skills',
                    selected: _selectedSkill == null,
                    onTap: () => setState(() => _selectedSkill = null),
                  ),
                  const SizedBox(width: 8),
                  for (final skill in AppConstants.skills) ...[
                    _FilterChip(
                      label: skill,
                      selected: _selectedSkill == skill,
                      onTap: () => setState(() => _selectedSkill = skill),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            if (locations.isNotEmpty)
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  children: [
                    _ChipDot(
                      label: 'Anywhere',
                      selected: _selectedLocation == null,
                      icon: Icons.public_rounded,
                      onTap: () => setState(() => _selectedLocation = null),
                    ),
                    const SizedBox(width: 8),
                    for (final loc in locations) ...[
                      _ChipDot(
                        label: loc,
                        selected: _selectedLocation == loc,
                        icon: Icons.location_on_outlined,
                        onTap: () =>
                            setState(() => _selectedLocation = loc),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${results.length} helper${results.length == 1 ? '' : 's'}'
                      '${_availableOnly ? ' · available' : ''}'
                      '${_selectedLocation == null ? '' : ' · $_selectedLocation'}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  _HoverSwitch(
                    value: _availableOnly,
                    onChanged: (value) =>
                        setState(() => _availableOnly = value),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: results.isEmpty
                  ? const EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No Volunteers Found',
                      message:
                          'Try searching for another skill, name, or location.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final profile = results[index];
                        return AnimatedReveal(
                          delay: Duration(milliseconds: 60 * index),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: VolunteerCard(
                              profile: profile,
                              available: state.hasAvailability(
                                profile.volunteerId,
                              ),
                              hours: state.totalAvailabilityHours(
                                profile.volunteerId,
                              ),
                              onTap: () => Navigator.of(context).pushNamed(
                                '/user/volunteer-details',
                                arguments: profile.volunteerId,
                              ),
                              onRequest: () =>
                                  Navigator.of(context).pushNamed(
                                    '/user/request-session',
                                    arguments: profile.volunteerId,
                                  ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary
              : scheme.surface,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : AppShadows.soft(context, opacity: 0.04),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? Colors.white : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _ChipDot extends StatelessWidget {
  const _ChipDot({
    required this.label,
    required this.selected,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? scheme.secondaryContainer
              : scheme.surface,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: selected
                ? scheme.secondary
                : scheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? scheme.secondary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? scheme.secondary
                    : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small toggle row that reads like a chip: "Available only".
class _HoverSwitch extends StatelessWidget {
  const _HoverSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: value
              ? const Color(0xFF16A34A).withValues(alpha: 0.1)
              : scheme.surface,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: value
                ? const Color(0xFF16A34A).withValues(alpha: 0.4)
                : scheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              value ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 15,
              color: value ? const Color(0xFF16A34A) : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              'Available only',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: value
                    ? const Color(0xFF15803D)
                    : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}