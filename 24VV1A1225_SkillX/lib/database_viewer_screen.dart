import 'package:flutter/material.dart';

import 'database/database_helper.dart';
import 'database/session_service.dart';
import 'login_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_ui.dart';

class DatabaseViewerScreen extends StatefulWidget {
  const DatabaseViewerScreen({super.key});

  @override
  State<DatabaseViewerScreen> createState() =>
      _DatabaseViewerScreenState();
}

class _DatabaseViewerScreenState
    extends State<DatabaseViewerScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;

  bool _loading = true;
  bool _accessDenied = false;

  String _selectedTable = 'users';

  List<Map<String, dynamic>> _rows = [];
  List<String> _columns = [];

  final List<String> _tables = [
    'users',
    'profiles',
    'skills',
    'user_skills',
    'exchange_requests',
    'connections',
    'messages',
    'notifications',
    'settings',
    'reviews',
    'reports',
    'blocks',
  ];

  @override
  void initState() {
    super.initState();

    _checkAdminAccess();
  }

  Future<void> _checkAdminAccess() async {
    if (!SessionService.isLoggedIn ||
        !SessionService.isAdmin) {
      if (!mounted) return;

      setState(() {
        _accessDenied = true;
        _loading = false;
      });

      await Future<void>.delayed(
        const Duration(milliseconds: 500),
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );

      return;
    }

    await _loadTable();
  }

  Future<void> _loadTable() async {
    if (!SessionService.isLoggedIn ||
        !SessionService.isAdmin) {
      _handleAccessDenied();
      return;
    }

    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      final database = await _db.database;

      final result = await database.query(
        _selectedTable,
      );

      final columnsResult = await database.rawQuery(
        'PRAGMA table_info($_selectedTable)',
      );

      final columns = columnsResult
          .map(
            (column) =>
                column['name']?.toString() ?? '',
          )
          .where(
            (column) => column.isNotEmpty,
          )
          .toList();

      if (!mounted) return;

      setState(() {
        _rows = result;
        _columns = columns;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _rows = [];
        _columns = [];
        _loading = false;
      });

      _showMessage(
        'Unable to load database table: $e',
        error: true,
      );
    }
  }

  Future<void> _refreshDatabase() async {
    if (!SessionService.isAdmin) {
      _handleAccessDenied();
      return;
    }

    await _loadTable();
  }

  void _handleAccessDenied() {
    if (!mounted) return;

    setState(() {
      _accessDenied = true;
      _loading = false;
    });

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
      (route) => false,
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
    if (_accessDenied ||
        !SessionService.isLoggedIn ||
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
                  SkillXColors.gradientCyanBlue,
                ),
                borderRadius:
                    BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.storage_rounded,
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
                  'Database Viewer',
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
            onPressed: _refreshDatabase,
            tooltip: 'Refresh database',
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: Column(
        children: [
          _buildAdminBanner(),

          _buildTableSelector(),

          _buildTableInfo(),

          Expanded(
            child: _loading
                ? _buildLoadingState()
                : _rows.isEmpty
                    ? _buildEmptyState()
                    : _buildDataTable(),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        16,
        4,
        16,
        8,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        gradient: SkillXColors.linear(
          SkillXColors.gradientCyanBlue,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(
                alpha: 0.22,
              ),
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.admin_panel_settings_outlined,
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
                const Text(
                  'Administrator Database Access',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  SessionService.currentUserEmail ??
                      'Administrator',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(
                alpha: 0.22,
              ),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Text(
              'ADMIN',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableSelector() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        16,
        4,
        16,
        8,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
      ),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: SkillXColors.border,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedTable,
          isExpanded: true,

          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: SkillXColors.blue,
          ),

          dropdownColor: SkillXColors.surface,

          borderRadius: BorderRadius.circular(16),

          items: _tables.map(
            (table) {
              return DropdownMenuItem<String>(
                value: table,
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        gradient: SkillXColors.linear(
                          SkillXColors.gradientCyanBlue,
                        ),
                        borderRadius:
                            BorderRadius.circular(9),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.table_chart_outlined,
                        color: Colors.white,
                        size: 17,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Text(
                      table,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: SkillXColors.ink,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            },
          ).toList(),

          onChanged: (value) {
            if (value == null) return;

            if (!SessionService.isAdmin) {
              _handleAccessDenied();
              return;
            }

            setState(() {
              _selectedTable = value;
            });

            _loadTable();
          },
        ),
      ),
    );
  }

  Widget _buildTableInfo() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 3,
      ),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: SkillXColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(
                SkillXColors.gradientBluePurple,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.storage_rounded,
              color: Colors.white,
              size: 21,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedTable,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: SkillXColors.ink,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  '${_rows.length} record${_rows.length == 1 ? '' : 's'}  •  ${_columns.length} column${_columns.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: SkillXColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: SkillXColors.blue.withValues(
                alpha: 0.12,
              ),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Text(
              'ADMIN',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: SkillXColors.blue,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return SkillXLoadingList(count: 2);
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: SkillXColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: SkillXColors.border,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  gradient: SkillXColors.linear(
                    SkillXColors.gradientCyanBlue,
                  ),
                  borderRadius:
                      BorderRadius.circular(21),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.table_rows_outlined,
                  size: 34,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 18),

              Text(
                'No records found',
                style: SkillXTypography.titleMedium.copyWith(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: SkillXColors.ink,
                ),
              ),

              const SizedBox(height: 7),

              Text(
                'The $_selectedTable table is currently empty.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: SkillXColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDataTable() {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        16,
        8,
        16,
        16,
      ),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: SkillXColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,

      child: Scrollbar(
        thumbVisibility: true,

        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,

          child: SingleChildScrollView(
            child: DataTable(
              headingRowColor:
                  WidgetStateProperty.all(
                SkillXColors.surfaceSoft,
              ),

              headingRowHeight: 50,

              dataRowMinHeight: 54,
              dataRowMaxHeight: 74,

              columnSpacing: 26,

              horizontalMargin: 18,

              dividerThickness: 0.5,

              headingTextStyle:
                  const TextStyle(
                fontWeight: FontWeight.w800,
                color: SkillXColors.ink,
                fontSize: 12,
              ),

              dataTextStyle:
                  const TextStyle(
                color: SkillXColors.ink,
                fontSize: 12,
              ),

              columns: _columns.map(
                (column) {
                  return DataColumn(
                    label: Text(
                      column,
                    ),
                  );
                },
              ).toList(),

              rows: _rows.map(
                (row) {
                  return DataRow(
                    cells: _columns.map(
                      (column) {
                        final value =
                            row[column];

                        return DataCell(
                          ConstrainedBox(
                            constraints:
                                const BoxConstraints(
                              maxWidth: 240,
                            ),
                            child: Text(
                              value?.toString() ??
                                  'NULL',
                              maxLines: 3,
                              overflow:
                                  TextOverflow
                                      .ellipsis,
                            ),
                          ),
                        );
                      },
                    ).toList(),
                  );
                },
              ).toList(),
            ),
          ),
        ),
      ),
    );
  }
}