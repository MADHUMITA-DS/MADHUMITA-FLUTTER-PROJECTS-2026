import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';

/// Premium interactive Habit Card with animated checkmark and category badge
class HabitCard extends StatefulWidget {
  final Habit habit;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const HabitCard({
    super.key,
    required this.habit,
    required this.onToggle,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  State<HabitCard> createState() => _HabitCardState();
}

class _HabitCardState extends State<HabitCard> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _handleToggle() async {
    await _animController.forward();
    await _animController.reverse();
    widget.onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompleted = widget.habit.isCompletedToday();
    final categoryMeta = HabitCategories.byId(widget.habit.category);

    final cardBg = isDark
        ? (isCompleted ? const Color(0xFF182A1F) : AppColors.surfaceDark)
        : (isCompleted ? const Color(0xFFF1F8F3) : Colors.white);

    final borderColor = isCompleted
        ? AppColors.forestEmerald.withValues(alpha: isDark ? 0.6 : 0.4)
        : (isDark ? AppColors.borderDark : AppColors.borderLight);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: isCompleted ? 1.4 : 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Category Icon Capsule
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? AppColors.forestEmerald.withValues(alpha: 0.15)
                        : categoryMeta.color.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: isCompleted
                          ? AppColors.forestEmerald.withValues(alpha: 0.3)
                          : categoryMeta.color.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      HabitCategories.getIconData(widget.habit.icon),
                      color: isCompleted ? AppColors.forestEmerald : categoryMeta.color,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Main Habit Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.habit.name,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                decoration: isCompleted ? TextDecoration.lineThrough : null,
                                decorationColor: AppColors.textSecondaryLight,
                                color: isCompleted
                                    ? (isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight)
                                    : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Metadata Tags Row: Streak, Category, CO2
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          // Streak tag
                          if (widget.habit.currentStreak > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.flame.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.local_fire_department, size: 12, color: AppColors.flame),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${widget.habit.currentStreak}d',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.flame,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // Category pill
                          Text(
                            categoryMeta.name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            ),
                          ),

                          Text('•', style: TextStyle(color: isDark ? Colors.white30 : Colors.black26)),

                          // CO2 Impact
                          Text(
                            '+${widget.habit.environmentalImpactValue} kg CO₂',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.forestMedium,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // Animated Completion Toggle Button
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: GestureDetector(
                    onTap: _handleToggle,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? AppColors.forestEmerald
                            : (isDark ? const Color(0xFF223529) : const Color(0xFFEDF4EE)),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isCompleted
                              ? AppColors.forestEmerald
                              : (isDark ? AppColors.borderDark : AppColors.borderLight),
                          width: 1.5,
                        ),
                        boxShadow: isCompleted
                            ? [
                                BoxShadow(
                                  color: AppColors.forestEmerald.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Icon(
                          Icons.check,
                          color: isCompleted
                              ? Colors.white
                              : (isDark ? Colors.white38 : Colors.black26),
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
