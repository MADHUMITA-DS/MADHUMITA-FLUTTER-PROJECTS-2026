import 'package:flutter/material.dart';

import '../database/database_helper.dart';

class DatabaseTestScreen extends StatefulWidget {
  const DatabaseTestScreen({super.key});

  @override
  State<DatabaseTestScreen> createState() => _DatabaseTestScreenState();
}

class _DatabaseTestScreenState extends State<DatabaseTestScreen> {
  List<String> tables = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTables();
  }

  Future<void> _loadTables() async {
    try {
      final db = await DatabaseHelper.instance.database;

      final result = await db.rawQuery(
        "SELECT name FROM sqlite_master "
        "WHERE type = 'table' "
        "ORDER BY name",
      );

      setState(() {
        tables = result
            .map((row) => row['name'].toString())
            .where((name) => name != 'sqlite_sequence')
            .toList();

        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      debugPrint('Database Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Smart EcoNexa Database')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : tables.isEmpty
          ? const Center(
              child: Text('No tables found', style: TextStyle(fontSize: 18)),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: tables.length,
              itemBuilder: (context, index) {
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.table_chart, color: Colors.green),
                    title: Text(
                      tables[index],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    trailing: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                  ),
                );
              },
            ),
    );
  }
}
