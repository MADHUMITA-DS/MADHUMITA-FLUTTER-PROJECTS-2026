import 'package:flutter/material.dart';

import 'database/database_helper.dart';
import 'database/database_service.dart';
import 'database/session_service.dart';
import 'login_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class AdminExchangeMonitoringScreen
    extends StatefulWidget {
  const AdminExchangeMonitoringScreen({
    super.key,
  });

  @override
  State<AdminExchangeMonitoringScreen> createState() =>
      _AdminExchangeMonitoringScreenState();
}

class _AdminExchangeMonitoringScreenState
    extends State<AdminExchangeMonitoringScreen> {
  final DatabaseService _databaseService =
      DatabaseService();

  final DatabaseHelper _databaseHelper =
      DatabaseHelper.instance;

  bool _loading = true;

  List<Map<String, dynamic>> _requests = [];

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

    await _loadRequests();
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

  Future<void> _loadRequests() async {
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
      final requests =
          await _databaseService
              .getAllExchangeRequests();

      if (!mounted) return;

      setState(() {
        _requests = requests;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      _showMessage(
        'Unable to load exchange requests: $e',
        error: true,
      );
    }
  }

  List<Map<String, dynamic>>
      get _filteredRequests {
    if (_filter == 'all') {
      return _requests;
    }

    return _requests.where((request) {
      final status =
          request['status']
                  ?.toString()
                  .toLowerCase() ??
              'pending';

      return status == _filter;
    }).toList();
  }

  int _countStatus(String status) {
    return _requests.where((request) {
      final value =
          request['status']
                  ?.toString()
                  .toLowerCase() ??
              'pending';

      return value == status;
    }).length;
  }

  Future<void> _updateRequestStatus(
    Map<String, dynamic> request,
    String status,
  ) async {
    if (!SessionService.isAdmin) {
      _redirectToLogin();
      return;
    }

    final requestId =
        int.tryParse(
              request['request_id']
                      ?.toString() ??
                  '',
            ) ??
            0;

    if (requestId == 0) {
      _showMessage(
        'Request ID could not be determined.',
        error: true,
      );
      return;
    }

    try {
      final db =
          await _databaseHelper.database;

      await db.update(
        'exchange_requests',
        {
          'status': status,
          'updated_at':
              DateTime.now()
                  .toIso8601String(),
        },
        where: 'request_id = ?',
        whereArgs: [requestId],
      );

      await _loadRequests();

      if (!mounted) return;

      _showMessage(
        'Exchange request updated.',
      );
    } catch (e) {
      _showMessage(
        'Unable to update request: $e',
        error: true,
      );
    }
  }

  void _showRequestDetails(
    Map<String, dynamic> request,
  ) {
    final requestId =
        request['request_id']?.toString() ??
            'N/A';

    final senderId =
        request['sender_id']?.toString() ??
            'N/A';

    final receiverId =
        request['receiver_id']?.toString() ??
            'N/A';

    final skillId =
        request['skill_id']?.toString() ??
            'N/A';

    final message =
        request['message']?.toString() ??
            'No message';

    final status =
        request['status']?.toString() ??
            'pending';

    final createdAt =
        request['created_at']?.toString() ??
            'Not available';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: SkillXColors.surface,
            borderRadius:
                BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          padding:
              const EdgeInsets.fromLTRB(
            20,
            12,
            20,
            28,
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration:
                          BoxDecoration(
                        color:
                            SkillXColors.border,
                        borderRadius:
                            BorderRadius.circular(
                          10,
                        ),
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
                          gradient: SkillXColors
                              .linear(
                            SkillXColors
                                .gradientCyanBlue,
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                                13,
                              ),
                        ),
                        alignment:
                            Alignment.center,
                        child: const Icon(
                          Icons
                              .swap_horiz_rounded,
                          color:
                              Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Exchange Details',
                        style: SkillXTypography
                            .titleMedium
                            .copyWith(
                          fontSize: 20,
                          fontWeight:
                              FontWeight.w800,
                          color:
                              SkillXColors.ink,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  _detailRow(
                    'Request ID',
                    requestId,
                  ),

                  _detailRow(
                    'Sender ID',
                    senderId,
                  ),

                  _detailRow(
                    'Receiver ID',
                    receiverId,
                  ),

                  _detailRow(
                    'Skill ID',
                    skillId,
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
                    'Message',
                    style:
                        SkillXTypography.labelMedium.copyWith(
                      fontSize: 12,
                      fontWeight:
                          FontWeight.w800,
                      color: SkillXColors
                          .textSecondary,
                    ),
                  ),

                  const SizedBox(height: 7),

                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.all(
                      13,
                    ),
                    decoration:
                        BoxDecoration(
                      color:
                          SkillXColors.surfaceSoft,
                      borderRadius:
                          BorderRadius.circular(
                        13,
                      ),
                    ),
                    child: Text(
                      message,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color:
                            SkillXColors.ink,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    child: SkillXButton(
                      onPressed: () {
                        Navigator.pop(
                          sheetContext,
                        );
                      },
                      type: SkillXButtonType
                          .outline,
                      child: const Text(
                        'Close',
                      ),
                    ),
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
      margin:
          const EdgeInsets.only(bottom: 8),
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
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight:
                    FontWeight.w700,
                color:
                    SkillXColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 11,
                fontWeight:
                    FontWeight.w700,
                color: SkillXColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmCancellation(
    Map<String, dynamic> request,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: SkillXColors.surface,
          surfaceTintColor:
              Colors.transparent,
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(24),
          ),
          title: const Text(
            'Cancel exchange request?',
            style: TextStyle(
              fontWeight:
                  FontWeight.w800,
              color: SkillXColors.ink,
            ),
          ),
          content: const Text(
            'This will mark the exchange request as cancelled.',
            style: TextStyle(
              color: SkillXColors.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                );
              },
              child:
                  const Text('Back'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                );

                _updateRequestStatus(
                  request,
                  'cancelled',
                );
              },
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    SkillXColors.red,
                foregroundColor:
                    Colors.white,
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
              ),
              child:
                  const Text('Cancel Request'),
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
        backgroundColor:
            SkillXColors.background,
        body: Center(
          child:
              CircularProgressIndicator(
            color: SkillXColors.blue,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor:
          SkillXColors.background,
      appBar: AppBar(
        backgroundColor:
            SkillXColors.background,
        foregroundColor:
            SkillXColors.ink,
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
                  SkillXColors.gradientPurplePink,
                ),
                borderRadius:
                    BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.swap_horiz_rounded,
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
                  style:
                      SkillXTypography.labelMedium.copyWith(
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w600,
                    color:
                        SkillXColors.textSecondary,
                  ),
                ),
                Text(
                  'Exchange Monitoring',
                  style: SkillXTypography.titleMedium.copyWith(
                    fontSize: 18,
                    fontWeight:
                        FontWeight.w800,
                    color: SkillXColors.ink,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed:
                _loadRequests,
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
              child:
                  CircularProgressIndicator(
                color: SkillXColors.blue,
              ),
            )
          : RefreshIndicator(
              color: SkillXColors.blue,
              backgroundColor:
                  SkillXColors.surface,
              onRefresh:
                  _loadRequests,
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

                  const SizedBox(
                    height: 15,
                  ),

                  _buildFilters(),

                  const SizedBox(
                    height: 14,
                  ),

                  if (_filteredRequests
                      .isEmpty)
                    _buildEmptyState()
                  else
                    ..._filteredRequests.map(
                      _buildRequestCard,
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildSummary() {
    return SkillXCard(
      padding:
          const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _summaryItem(
              'Total',
              _requests.length,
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
              'Accepted',
              _countStatus('accepted'),
              SkillXColors.green,
            ),
          ),
          Expanded(
            child: _summaryItem(
              'Completed',
              _countStatus('completed'),
              SkillXColors.blue,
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
            fontSize: 19,
            fontWeight:
                FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            fontWeight:
                FontWeight.w600,
            color:
                SkillXColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection:
          Axis.horizontal,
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
            'Accepted',
            'accepted',
          ),
          const SizedBox(width: 8),
          _filterChip(
            'Completed',
            'completed',
          ),
          const SizedBox(width: 8),
          _filterChip(
            'Cancelled',
            'cancelled',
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
      backgroundColor:
          SkillXColors.surface,
      side: BorderSide(
        color: selected
            ? SkillXColors.blue
            : SkillXColors.border,
      ),
      labelStyle: TextStyle(
        fontSize: 10,
        fontWeight:
            FontWeight.w700,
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

  Widget _buildRequestCard(
    Map<String, dynamic> request,
  ) {
    final requestId =
        request['request_id']
                ?.toString() ??
            'N/A';

    final sender =
        request['sender_id']
                ?.toString() ??
            'N/A';

    final receiver =
        request['receiver_id']
                ?.toString() ??
            'N/A';

    final skill =
        request['skill_id']
                ?.toString() ??
            'N/A';

    final status =
        request['status']
                ?.toString() ??
            'pending';

    final normalizedStatus =
        status.toLowerCase();

    final statusColor =
        normalizedStatus ==
                'accepted'
            ? SkillXColors.green
            : normalizedStatus ==
                    'completed'
                ? SkillXColors.cyan
                : normalizedStatus ==
                        'cancelled'
                    ? SkillXColors.textSecondary
                    : SkillXColors.orange;

    final pending =
        normalizedStatus ==
            'pending';

    return StaggeredReveal(
      index:
          _filteredRequests.indexOf(request),
      child: SkillXCard(
        margin:
            const EdgeInsets.only(
          bottom: 10,
        ),
        padding:
            const EdgeInsets.all(15),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration:
                      BoxDecoration(
                    gradient: SkillXColors
                        .linear(
                      SkillXColors
                          .gradientCyanBlue,
                    ),
                    borderRadius:
                        BorderRadius.circular(
                      13,
                    ),
                  ),
                  alignment:
                      Alignment.center,
                  child: const Icon(
                    Icons.swap_horiz_rounded,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(
                  width: 11,
                ),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        'Request #$requestId',
                        style:
                            SkillXTypography.titleMedium.copyWith(
                          fontSize: 14,
                          fontWeight:
                              FontWeight.w800,
                          color:
                              SkillXColors.ink,
                        ),
                      ),
                      const SizedBox(
                        height: 4,
                      ),
                      Text(
                        'User #$sender \u2192 User #$receiver',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: SkillXColors
                              .textSecondary,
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

            const SizedBox(
              height: 12,
            ),

            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.all(11),
              decoration:
                  BoxDecoration(
                color:
                    SkillXColors.surfaceSoft,
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration:
                        BoxDecoration(
                      gradient:
                          SkillXColors.linear(
                        SkillXColors
                            .gradientBluePurple,
                      ),
                      borderRadius:
                          BorderRadius.circular(
                        9,
                      ),
                    ),
                    alignment:
                        Alignment.center,
                    child: const Icon(
                      Icons
                          .auto_awesome_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  const Text(
                    'Skill ID',
                    style:
                        TextStyle(
                      fontSize: 10,
                      fontWeight:
                          FontWeight.w700,
                      color: SkillXColors
                          .textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    skill,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight:
                          FontWeight.w800,
                      color: SkillXColors.ink,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(
              height: 10,
            ),

            Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    _showRequestDetails(
                      request,
                    );
                  },
                  icon: const Icon(
                    Icons.visibility_outlined,
                    size: 17,
                  ),
                  label:
                      const Text(
                    'Details',
                  ),
                  style:
                      TextButton.styleFrom(
                    foregroundColor:
                        SkillXColors.purple,
                  ),
                ),

                const Spacer(),

                if (pending)
                  ElevatedButton(
                    onPressed: () {
                      _confirmCancellation(
                        request,
                      );
                    },
                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor:
                          SkillXColors.orange,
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
                    child:
                        const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),
                  ),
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
      decoration:
          BoxDecoration(
        color:
            color.withValues(
          alpha: 0.12,
        ),
        borderRadius:
            BorderRadius.circular(
          7,
        ),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 7.5,
          fontWeight:
              FontWeight.w900,
          color: color,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding:
          const EdgeInsets.all(30),
      decoration:
          BoxDecoration(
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
                SkillXColors.gradientPurplePink,
              ),
              borderRadius:
                  BorderRadius.circular(22),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.swap_horiz_rounded,
              size: 34,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No exchange requests',
            style: SkillXTypography.titleMedium.copyWith(
              fontSize: 17,
              fontWeight:
                  FontWeight.w800,
              color: SkillXColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'There are no exchange requests matching the selected filter.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.4,
              color:
                  SkillXColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}