import 'package:flutter/material.dart';

import 'database/database_helper.dart';
import 'database/database_service.dart';
import 'database/session_service.dart';
import 'login_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() =>
      _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  bool _loading = true;

  List<Map<String, dynamic>> _reports = [];

  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _checkAdminAccess();
  }

  Future<void> _checkAdminAccess() async {
    if (!SessionService.isLoggedIn ||
        !SessionService.isAdmin) {
      _redirectToLogin();
      return;
    }

    await _loadReports();
  }

  void _redirectToLogin() {
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  Future<void> _loadReports() async {
    if (!SessionService.isAdmin) {
      _redirectToLogin();
      return;
    }

    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      final reports =
          await _databaseService.getAllReports();

      if (!mounted) return;

      setState(() {
        _reports = reports;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      _showMessage(
        'Unable to load reports: $e',
        error: true,
      );
    }
  }

  List<Map<String, dynamic>> get _filteredReports {
    if (_filter == 'all') {
      return _reports;
    }

    return _reports.where((report) {
      final status =
          report['status']?.toString().toLowerCase() ??
              'pending';

      return status == _filter;
    }).toList();
  }

  int _countStatus(String status) {
    return _reports.where((report) {
      final value =
          report['status']?.toString().toLowerCase() ??
              'pending';

      return value == status;
    }).length;
  }

  Future<void> _updateReportStatus(
    Map<String, dynamic> report,
    String status,
  ) async {
    if (!SessionService.isAdmin) {
      _redirectToLogin();
      return;
    }

    final reportId =
        int.tryParse(
              report['report_id']?.toString() ??
                  '',
            ) ??
            0;

    if (reportId == 0) {
      _showMessage(
        'Report ID could not be determined.',
        error: true,
      );
      return;
    }

    try {
      final db =
          await _databaseHelper.database;

      await db.update(
        'reports',
        {
          'status': status,
        },
        where: 'report_id = ?',
        whereArgs: [reportId],
      );

      await _loadReports();

      if (!mounted) return;

      _showMessage(
        status == 'resolved'
            ? 'Report marked as resolved.'
            : 'Report marked as dismissed.',
      );
    } catch (e) {
      _showMessage(
        'Unable to update report: $e',
        error: true,
      );
    }
  }

  void _showReportDetails(
    Map<String, dynamic> report,
  ) {
    final reportId =
        report['report_id']?.toString() ?? 'N/A';

    final reporterId =
        report['reporter_id']?.toString() ?? 'N/A';

    final reportedUserId =
        report['reported_user_id']?.toString() ??
            'N/A';

    final reason =
        report['reason']?.toString() ??
            'Not specified';

    final description =
        report['description']?.toString() ??
            'No description provided';

    final status =
        report['status']?.toString() ??
            'pending';

    final createdAt =
        report['created_at']?.toString() ??
            'Not available';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: SkillXColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
            20,
            12,
            20,
            28,
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: SkillXColors.border,
                        borderRadius:
                            BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration:
                            BoxDecoration(
                          gradient: SkillXColors.linear(
                            SkillXColors.gradientOrangePink,
                          ),
                          borderRadius:
                              BorderRadius.circular(13),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.flag_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Report Details',
                        style:
                            SkillXTypography.titleMedium.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: SkillXColors.ink,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  _detailRow(
                    'Report ID',
                    reportId,
                  ),

                  _detailRow(
                    'Reporter ID',
                    reporterId,
                  ),

                  _detailRow(
                    'Reported User ID',
                    reportedUserId,
                  ),

                  _detailRow(
                    'Reason',
                    reason,
                  ),

                  _detailRow(
                    'Status',
                    status,
                  ),

                  _detailRow(
                    'Created',
                    createdAt,
                  ),

                  const SizedBox(height: 14),

                  Text(
                    'Description',
                    style: SkillXTypography.labelMedium.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: SkillXColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 7),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: SkillXColors.surfaceSoft,
                      borderRadius:
                          BorderRadius.circular(13),
                    ),
                    child: Text(
                      description,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: SkillXColors.ink,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  Row(
                    children: [
                      Expanded(
                        child: SkillXButton(
                          onPressed: () {
                            Navigator.pop(
                              sheetContext,
                            );
                          },
                          type: SkillXButtonType.outline,
                          child: const Text(
                            'Close',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(
    String label,
    String value,
  ) {
    return Container(
      margin: const EdgeInsets.only(
        bottom: 8,
      ),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SkillXColors.surfaceSoft,
        borderRadius:
            BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: SkillXColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: SkillXColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmReportAction(
    Map<String, dynamic> report,
    String status,
  ) {
    final action =
        status == 'resolved'
            ? 'resolve'
            : 'dismiss';

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: SkillXColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(24),
          ),
          title: Text(
            '${action[0].toUpperCase()}'
            '${action.substring(1)} report?',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: SkillXColors.ink,
            ),
          ),
          content: Text(
            'Are you sure you want to $action this report?',
            style: const TextStyle(
              color: SkillXColors.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: SkillXColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);

                _updateReportStatus(
                  report,
                  status,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    status == 'resolved'
                        ? SkillXColors.green
                        : SkillXColors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                action[0].toUpperCase() +
                    action.substring(1),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showMessage(
    String message, {
    bool error = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor:
              error
                  ? SkillXColors.red
                  : SkillXColors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(14),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    if (!SessionService.isLoggedIn ||
        !SessionService.isAdmin) {
      return const Scaffold(
        backgroundColor: SkillXColors.background,
        body: Center(
          child: CircularProgressIndicator(
            color: SkillXColors.blue,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 4,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                  SkillXColors.gradientOrangePink,
                ),
                borderRadius:
                    BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.flag_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Administration',
                  style: SkillXTypography.labelMedium.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SkillXColors.textSecondary,
                  ),
                ),
                Text(
                  'Reports',
                  style: SkillXTypography.titleMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: SkillXColors.ink,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _loadReports,
            tooltip: 'Refresh',
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: SkillXColors.blue,
              ),
            )
          : RefreshIndicator(
              color: SkillXColors.blue,
              backgroundColor: SkillXColors.surface,
              onRefresh: _loadReports,
              child: ListView(
                padding:
                    const EdgeInsets.fromLTRB(
                  16,
                  6,
                  16,
                  30,
                ),
                children: [
                  _buildSummary(),

                  const SizedBox(height: 15),

                  _buildFilters(),

                  const SizedBox(height: 14),

                  if (_filteredReports.isEmpty)
                    _buildEmptyState()
                  else
                    ..._filteredReports.map(
                      _buildReportCard,
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildSummary() {
    return SkillXCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _summaryItem(
              'Total',
              _reports.length,
              SkillXColors.cyan,
            ),
          ),
          Expanded(
            child: _summaryItem(
              'Pending',
              _countStatus('pending'),
              SkillXColors.orange,
            ),
          ),
          Expanded(
            child: _summaryItem(
              'Resolved',
              _countStatus('resolved'),
              SkillXColors.green,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(
    String label,
    int value,
    Color color,
  ) {
    return Column(
      children: [
        Text(
          value.toString(),
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: SkillXColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _filterChip(
            'All',
            'all',
          ),
          const SizedBox(width: 8),
          _filterChip(
            'Pending',
            'pending',
          ),
          const SizedBox(width: 8),
          _filterChip(
            'Resolved',
            'resolved',
          ),
          const SizedBox(width: 8),
          _filterChip(
            'Dismissed',
            'dismissed',
          ),
        ],
      ),
    );
  }

  Widget _filterChip(
    String label,
    String value,
  ) {
    final selected =
        _filter == value;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          _filter = value;
        });
      },
      selectedColor:
          SkillXColors.blue.withValues(
        alpha: 0.18,
      ),
      backgroundColor: SkillXColors.surface,
      side: BorderSide(
        color: selected
            ? SkillXColors.blue
            : SkillXColors.border,
      ),
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: selected
            ? SkillXColors.blue
            : SkillXColors.textSecondary,
      ),
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(12),
      ),
    );
  }

  Widget _buildReportCard(
    Map<String, dynamic> report,
  ) {
    final reason =
        report['reason']?.toString() ??
            'No reason specified';

    final description =
        report['description']?.toString() ??
            'No description';

    final status =
        report['status']?.toString() ??
            'pending';

    final reporter =
        report['reporter_id']?.toString() ??
            'N/A';

    final reported =
        report['reported_user_id']?.toString() ??
            'N/A';

    final normalizedStatus =
        status.toLowerCase();

    final pending =
        normalizedStatus == 'pending';

    final statusColor =
        normalizedStatus == 'resolved'
            ? SkillXColors.green
            : normalizedStatus ==
                    'dismissed'
                ? SkillXColors.textSecondary
                : SkillXColors.orange;

    return StaggeredReveal(
      index:
          _filteredReports.indexOf(report),
      child: SkillXCard(
        margin:
            const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration:
                      BoxDecoration(
                    gradient: SkillXColors.linear(
                      SkillXColors.gradientOrangePink,
                    ),
                    borderRadius:
                        BorderRadius.circular(13),
                  ),
                  alignment:
                      Alignment.center,
                  child: const Icon(
                    Icons.flag_outlined,
                    color: Colors.white,
                    size: 21,
                  ),
                ),

                const SizedBox(width: 11),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        reason,
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight:
                              FontWeight.w800,
                          color: SkillXColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Reporter #$reporter \u2192 User #$reported',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: SkillXColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),

                _statusBadge(
                  status,
                  statusColor,
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              description,
              maxLines: 3,
              overflow:
                  TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: SkillXColors.textSecondary,
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    _showReportDetails(report);
                  },
                  icon: const Icon(
                    Icons.visibility_outlined,
                    size: 17,
                  ),
                  label: const Text(
                    'Details',
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor:
                        SkillXColors.purple,
                  ),
                ),

                const Spacer(),

                if (pending) ...[
                  TextButton(
                    onPressed: () {
                      _confirmReportAction(
                        report,
                        'dismissed',
                      );
                    },
                    child: const Text(
                      'Dismiss',
                      style: TextStyle(
                        color: SkillXColors.textSecondary,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  ElevatedButton(
                    onPressed: () {
                      _confirmReportAction(
                        report,
                        'resolved',
                      );
                    },
                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor:
                          SkillXColors.green,
                      foregroundColor:
                          Colors.white,
                      elevation: 0,
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          11,
                        ),
                      ),
                    ),
                    child: const Text(
                      'Resolve',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(
    String status,
    Color color,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(
          alpha: 0.12,
        ),
        borderRadius:
            BorderRadius.circular(7),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 7.5,
          fontWeight: FontWeight.w900,
          color: color,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius:
            BorderRadius.circular(21),
        border: Border.all(
          color: SkillXColors.border,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(
                SkillXColors.gradientOrangePink,
              ),
              borderRadius:
                  BorderRadius.circular(22),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.flag_outlined,
              size: 34,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No reports found',
            style: SkillXTypography.titleMedium.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: SkillXColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'There are no reports matching the selected filter.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.4,
              color: SkillXColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}