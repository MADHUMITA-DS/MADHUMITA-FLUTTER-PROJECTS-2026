import 'package:flutter/material.dart';

import '../../models/waste_record.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/cards/waste_record_card.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/confirm_dialog.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/dashboard_stat_card.dart';

/// Admin screen: check the waste records added by the users and
/// mark them as Verified or Rejected (local state only).
class AdminWasteVerificationScreen extends StatefulWidget {
  const AdminWasteVerificationScreen({super.key});

  @override
  State<AdminWasteVerificationScreen> createState() =>
      _AdminWasteVerificationScreenState();
}

class _AdminWasteVerificationScreenState
    extends State<AdminWasteVerificationScreen> {
  VerificationStatus? _filter;

  Future<void> _reject(WasteRecord record) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Reject record',
      message:
          'Reject ${record.category.label.toLowerCase()} of '
          '${record.weightKg.toStringAsFixed(1)} kg from ${record.userName}? '
          'The points will be removed.',
      confirmLabel: 'Reject',
    );
    if (!confirmed || !mounted) return;

    AppScope.read(
      context,
    ).updateVerification(record.id, VerificationStatus.rejected);
    AppSnack.success(context, 'Record ${record.id} rejected.');
  }

  void _verify(WasteRecord record) {
    AppScope.read(
      context,
    ).updateVerification(record.id, VerificationStatus.verified);
    AppSnack.success(context, 'Record ${record.id} verified.');
  }

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final all = data.wasteRecords;
    final records =
        _filter == null ? all : all.where((r) => r.status == _filter).toList()
          ..sort((a, b) => a.date.compareTo(b.date));

    final pending = all
        .where((r) => r.status == VerificationStatus.pending)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Waste Verification')),
      body: SafeArea(
        child: PageLayout(
          children: [
            const SectionHeader(
              title: 'Verification queue',
              subtitle: 'Check every record submitted by the users',
            ),
            const SizedBox(height: 12),
            StatGrid(
              children: [
                DashboardStatCard(
                  title: 'Total Records',
                  value: '${all.length}',
                  icon: Icons.list_alt_outlined,
                  color: AppTheme.infoBlue,
                ),
                DashboardStatCard(
                  title: 'Pending',
                  value: '$pending',
                  icon: Icons.hourglass_top_outlined,
                  color: AppTheme.warningOrange,
                ),
                DashboardStatCard(
                  title: 'Verified',
                  value:
                      '${all.where((r) => r.status == VerificationStatus.verified).length}',
                  icon: Icons.verified_outlined,
                  color: AppTheme.primaryGreen,
                ),
                DashboardStatCard(
                  title: 'Rejected',
                  value:
                      '${all.where((r) => r.status == VerificationStatus.rejected).length}',
                  icon: Icons.cancel_outlined,
                  color: AppTheme.dangerRed,
                ),
              ],
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _chip(null, 'All', all.length),
                  for (final status in VerificationStatus.values)
                    _chip(
                      status,
                      status.label,
                      all.where((r) => r.status == status).length,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (records.isEmpty)
              const Card(
                child: EmptyState(
                  icon: Icons.verified_outlined,
                  title: 'Nothing to verify',
                  message: 'There is no record with this status.',
                ),
              )
            else
              StaggeredList(
                children: [
                  for (final record in records)
                    WasteRecordCard(
                      record: record,
                      showUser: true,
                      showDescription: true,
                      actions: record.status == VerificationStatus.pending
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _reject(record),
                                  icon: const Icon(Icons.close, size: 18),
                                  label: const Text('Reject'),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 40),
                                    foregroundColor: AppTheme.dangerRed,
                                    side: const BorderSide(
                                      color: AppTheme.dangerRed,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 130,
                                  child: PrimaryButton(
                                    label: 'Verify',
                                    icon: Icons.check,
                                    onPressed: () => _verify(record),
                                  ),
                                ),
                              ],
                            )
                          : null,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _chip(VerificationStatus? status, String label, int count) {
    final isSelected = _filter == status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text('$label ($count)'),
        selected: isSelected,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppTheme.primaryGreen,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(
          color: isSelected ? AppTheme.primaryGreen : AppTheme.borderGrey,
        ),
        onSelected: (_) => setState(() => _filter = status),
      ),
    );
  }
}
