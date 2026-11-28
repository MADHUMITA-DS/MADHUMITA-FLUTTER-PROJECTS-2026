import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/benefits_catalog.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/benefit.dart';
import '../../../models/enums.dart';
import '../../../providers/dashboard_providers.dart';
import '../../shared/glass_card.dart';

/// Screen 08 — Senior Benefits Vault.
/// A searchable, category-sorted directory of the discounts and concessions
/// a senior can claim (bus, railway, temple darshan, hospital).
class BenefitsVaultScreen extends ConsumerStatefulWidget {
  const BenefitsVaultScreen({super.key});

  @override
  ConsumerState<BenefitsVaultScreen> createState() => _BenefitsVaultScreenState();
}

class _BenefitsVaultScreenState extends ConsumerState<BenefitsVaultScreen>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  final TextEditingController _search = TextEditingController();
  BenefitCategory? _filter;
  final Set<String> _expanded = {};

  @override
  void dispose() {
    _search.dispose();
    _enter.dispose();
    super.dispose();
  }

  void _toggle(String id) {
    setState(() {
      if (!_expanded.add(id)) {
        _expanded.remove(id);
      }
    });
  }

  List<Benefit> _applyFilters(List<Benefit> all) {
    final query = _search.text.trim().toLowerCase();
    return all.where((b) {
      final matchesCategory = _filter == null || b.category == _filter;
      if (!matchesCategory) return false;
      if (query.isEmpty) return true;
      return b.title.toLowerCase().contains(query) ||
          b.discountDescription.toLowerCase().contains(query) ||
          b.eligibility.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundTint,
        elevation: 0,
        title: Text(
          'Senior Benefits',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
        ),
      ),
      body: Stack(
        children: [
          _buildDecorations(),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 0),
                  child: _buildIn(0.1, _Header()),
                ),
                SizedBox(height: 16.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: _buildIn(0.2, _buildSearchField()),
                ),
                SizedBox(height: 12.h),
                _buildIn(0.3, _buildCategoryChips()),
                SizedBox(height: 12.h),
                Expanded(child: _buildResults()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    final vault = ref.watch(benefitsVaultProvider);
    return vault.when(
      loading: () => const _LoadingState(),
      error: (_, _) => _ErrorState(
        message: 'Could not load the benefits directory.',
        onRetry: () => ref.invalidate(benefitsVaultProvider),
      ),
      data: (benefits) {
        // Empty Firestore on first install → serve the curated catalog so the
        // vault is never blank. Once an admin seeds Firestore it takes over.
        final source = benefits.isEmpty ? defaultBenefits : benefits;
        final filtered = _applyFilters(source);
        if (filtered.isEmpty) {
          return benefits.isEmpty
              ? const _EmptyState()
              : const _EmptyFilterState();
        }
        return ListView.separated(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 32.h),
          itemCount: filtered.length,
          separatorBuilder: (_, _) => SizedBox(height: 12.h),
          itemBuilder: (context, index) => _BenefitCard(
            benefit: filtered[index],
            expanded: _expanded.contains(filtered[index].id),
            onTap: () => _toggle(filtered[index].id),
          ),
        );
      },
    );
  }

  Widget _buildSearchField() {
    return GlassCard(
      radius: 18,
      shadowAlpha: 0.05,
      padding: EdgeInsets.zero,
      child: TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          hintText: 'Search benefits…',
          hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.4),
              ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: AppColors.deepSlateBlue.withValues(alpha: 0.5),
          ),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    _search.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 16.h),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    final all = <BenefitCategory?>[null, ...BenefitCategory.values];
    return SizedBox(
      height: 44.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        itemCount: all.length,
        separatorBuilder: (_, _) => SizedBox(width: 10.w),
        itemBuilder: (context, index) {
          final category = all[index];
          final selected = _filter == category;
          final label = category == null ? 'All' : _label(category);
          final color = category == null
              ? AppColors.primaryBlue
              : _color(category);
          return GestureDetector(
            onTap: () => setState(() => _filter = category),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(horizontal: 18.w),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? color
                    : AppColors.cardSurface,
                borderRadius: BorderRadius.circular(22.r),
                border: Border.all(
                  color: selected ? color : Colors.grey.shade300,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    category == null ? Icons.apps_rounded : _icon(category),
                    size: 20.sp,
                    color: selected ? Colors.white : color,
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: selected ? Colors.white : AppColors.deepSlateBlue,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------- Decorations ----------

  Animation<double> _interval(double start) => CurvedAnimation(
        parent: _enter,
        curve: Interval(start, start + 0.5, curve: Curves.easeOutCubic),
      );

  Widget _buildIn(double start, Widget child) {
    final animation = _interval(start);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  Widget _buildDecorations() {
    return GlassBackdrop();
  }
}

// ---------- Category metadata ----------

String _label(BenefitCategory c) => switch (c) {
      BenefitCategory.bus => 'Bus',
      BenefitCategory.railway => 'Railway',
      BenefitCategory.temple => 'Temple',
      BenefitCategory.hospital => 'Hospital',
    };

IconData _icon(BenefitCategory c) => switch (c) {
      BenefitCategory.bus => Icons.directions_bus_rounded,
      BenefitCategory.railway => Icons.train_rounded,
      BenefitCategory.temple => Icons.temple_hindu_rounded,
      BenefitCategory.hospital => Icons.local_hospital_rounded,
    };

Color _color(BenefitCategory c) => switch (c) {
      BenefitCategory.bus => AppColors.primaryBlue,
      BenefitCategory.railway => AppColors.successGreen,
      BenefitCategory.temple => AppColors.accentOrange,
      BenefitCategory.hospital => AppColors.urgentRed,
    };

// ---------- Stateless pieces ----------

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Perks & discounts for you',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
        ),
        SizedBox(height: 6.h),
        Text(
          'Search government schemes and concessions you can claim. '
          'Tap a card for the details.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
                height: 1.4,
              ),
        ),
      ],
    );
  }
}

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({
    required this.benefit,
    required this.expanded,
    required this.onTap,
  });

  final Benefit benefit;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _color(benefit.category);
    return GlassCard(
      radius: 20,
      borderColor: expanded ? color.withValues(alpha: 0.5) : Colors.grey.shade300,
      shadowAlpha: expanded ? 0.14 : 0.06,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20.r),
          child: Padding(
            padding: EdgeInsets.all(18.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46.w,
                      height: 46.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withValues(alpha: 0.12),
                      ),
                      child: Icon(_icon(benefit.category), size: 24.sp, color: color),
                    ),
                    SizedBox(width: 14.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            benefit.title,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.deepSlateBlue,
                                ),
                          ),
                          SizedBox(height: 4.h),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Text(
                              _label(benefit.category),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: color,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      expanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: AppColors.deepSlateBlue.withValues(alpha: 0.5),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                ClipRect(
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    heightFactor: expanded ? 1 : 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (benefit.discountDescription.isNotEmpty)
                          _DetailRow(
                            icon: Icons.percent_rounded,
                            color: color,
                            text: benefit.discountDescription,
                          ),
                        if (benefit.eligibility.isNotEmpty)
                          _DetailRow(
                            icon: Icons.verified_user_rounded,
                            color: color,
                            text: 'Eligible: ${benefit.eligibility}',
                          ),
                        if (benefit.howToAvail.isNotEmpty)
                          _DetailRow(
                            icon: Icons.how_to_reg_rounded,
                            color: color,
                            text: 'How to get it: ${benefit.howToAvail}',
                          ),
                        if (benefit.verificationDocType.isNotEmpty)
                          _DetailRow(
                            icon: Icons.badge_rounded,
                            color: color,
                            text: 'Documents: ${benefit.verificationDocType}',
                          ),
                      ],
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 2.h),
            child: Icon(icon, size: 18.sp, color: color),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.deepSlateBlue.withValues(alpha: 0.75),
                    height: 1.4,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 32.h),
      itemCount: 4,
      separatorBuilder: (_, _) => SizedBox(height: 12.h),
      itemBuilder: (_, _) => Container(
        height: 92.h,
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: Colors.grey.shade200),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64.w,
              height: 64.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.urgentRed.withValues(alpha: 0.1),
              ),
              child: Icon(Icons.cloud_off_rounded,
                  size: 32.sp, color: AppColors.urgentRed),
            ),
            SizedBox(height: 14.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.deepSlateBlue.withValues(alpha: 0.75),
                  ),
            ),
            SizedBox(height: 10.h),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const _MessageState(
      icon: Icons.card_giftcard_rounded,
      title: 'No benefits yet',
      message:
          'The benefits directory is still being set up. '
          'Ask your family to add it and it will appear here.',
    );
  }
}

class _EmptyFilterState extends StatelessWidget {
  const _EmptyFilterState();

  @override
  Widget build(BuildContext context) {
    return const _MessageState(
      icon: Icons.search_off_rounded,
      title: 'Nothing matches',
      message: 'Try a different word or pick another category.',
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72.w,
              height: 72.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryBlue.withValues(alpha: 0.1),
              ),
              child: Icon(icon, size: 36.sp, color: AppColors.primaryBlue),
            ),
            SizedBox(height: 16.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepSlateBlue,
                  ),
            ),
            SizedBox(height: 6.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                    height: 1.4,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}