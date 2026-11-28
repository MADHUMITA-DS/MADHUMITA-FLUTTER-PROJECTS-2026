import 'package:flutter/material.dart';

import '../../models/pickup_request.dart';
import '../../models/waste_record.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../common/animations.dart';
import '../common/status_chip.dart';

/// Card used on the pickup tracking screen and the admin pickup screen.
///
/// It shows the request id, waste type, weight, date, time, address, status
/// and a visual progress bar (Pending -> Assigned -> Picked Up -> Completed).
class PickupRequestCard extends StatelessWidget {
  final PickupRequest request;
  final bool showUser;

  /// Buttons for the admin (assign, mark picked up, ...).
  final Widget? actions;

  const PickupRequestCard({
    super.key,
    required this.request,
    this.showUser = false,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final status = request.status;
    final color = request.category.color;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                  ),
                  child: Icon(request.category.icon, color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.id,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        showUser
                            ? request.userName
                            : '${request.category.label} - ${Format.weight(request.weightKg)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusChip(
                  label: status.label,
                  color: status.color,
                  icon: status.icon,
                  small: true,
                ),
              ],
            ),
            if (showUser) ...[
              const SizedBox(height: 10),
              Text(
                '${request.category.label} - ${Format.weight(request.weightKg)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
            ],
            const SizedBox(height: 12),
            _infoLine(
              icon: Icons.event_outlined,
              text: Format.date(request.pickupDate),
              trailing: request.pickupTime,
            ),
            const SizedBox(height: 6),
            _infoLine(
              icon: Icons.location_on_outlined,
              text: '${request.address}, ${request.area}',
            ),
            if (request.busNumber != null) ...[
              const SizedBox(height: 6),
              _infoLine(
                icon: Icons.local_shipping_outlined,
                text: 'Bus ${request.busNumber}',
              ),
            ],
            if (request.instructions.isNotEmpty) ...[
              const SizedBox(height: 6),
              _infoLine(
                icon: Icons.sticky_note_2_outlined,
                text: request.instructions,
              ),
            ],
            const SizedBox(height: 14),
            _ProgressIndicator(request: request),
            if (actions != null) ...[const SizedBox(height: 12), actions!],
          ],
        ),
      ),
    );
  }

  Widget _infoLine({
    required IconData icon,
    required String text,
    String? trailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppTheme.primaryGreen),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, color: AppTheme.textDark),
          ),
        ),
        if (trailing != null)
          Text(
            trailing,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
      ],
    );
  }
}

/// Pending -> Assigned -> Picked Up -> Completed
class _ProgressIndicator extends StatelessWidget {
  final PickupRequest request;

  const _ProgressIndicator({required this.request});

  @override
  Widget build(BuildContext context) {
    if (request.status == PickupStatus.cancelled) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: PickupStatus.cancelled.color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppTheme.smallRadius),
        ),
        child: Text(
          'This request was cancelled',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: PickupStatus.cancelled.color,
          ),
        ),
      );
    }

    final currentStep = request.status.step;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (int i = 0; i < pickupSteps.length; i++) ...[
              // Each step pops in a moment after the previous one.
              FadeSlideIn(
                key: ValueKey(i),
                delay: AppMotion.staggerStep * i,
                offset: Offset.zero,
                scaleFrom: 0.4,
                curve: AppMotion.emphasized,
                child: _dot(i, currentStep),
              ),
              if (i != pickupSteps.length - 1)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: 1),
                      duration: AppMotion.medium,
                      curve: AppMotion.enter,
                      builder: (context, value, child) => FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: value,
                        child: child,
                      ),
                      child: Container(
                        height: 3,
                        color: i < currentStep
                            ? AppTheme.primaryGreen
                            : AppTheme.borderGrey,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (int i = 0; i < pickupSteps.length; i++)
              Flexible(
                child: Text(
                  pickupSteps[i],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.2,
                    fontWeight: i == currentStep
                        ? FontWeight.w800
                        : FontWeight.w500,
                    color: i <= currentStep
                        ? AppTheme.textDark
                        : AppTheme.textGrey,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _dot(int index, int currentStep) {
    final isDone = index <= currentStep;
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: isDone ? AppTheme.primaryGreen : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: isDone ? AppTheme.primaryGreen : AppTheme.borderGrey,
          width: 2,
        ),
      ),
      child: isDone
          ? const Icon(Icons.check, size: 11, color: Colors.white)
          : null,
    );
  }
}
