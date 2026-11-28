import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../database/database_helper.dart';

class CreateActivityScreen extends StatefulWidget {
  final int userId;
  final String userName;

  const CreateActivityScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<CreateActivityScreen> createState() => _CreateActivityScreenState();
}

class _CreateActivityScreenState extends State<CreateActivityScreen> {
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final locationController = TextEditingController();
  final picker = ImagePicker();

  List<Map<String, dynamic>> clubs = [];
  Map<String, dynamic>? selectedClub;
  DateTime? date;
  TimeOfDay? time;
  String? imageData;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    _loadLeaderClubs();
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    locationController.dispose();
    super.dispose();
  }

  Future<void> _loadLeaderClubs() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'clubs',
      where: 'founder_id = ?',
      whereArgs: [widget.userId],
      orderBy: 'name',
    );
    if (!mounted) return;
    setState(() {
      clubs = result;
      selectedClub = result.isEmpty ? null : result.first;
    });
  }

  Future<void> _chooseImage() async {
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(
      () => imageData =
          'data:image/${file.name.split('.').last};base64,${base64Encode(bytes)}',
    );
  }

  Future<void> _chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      initialDate: DateTime.now(),
    );
    if (picked != null) setState(() => date = picked);
  }

  Future<void> _chooseTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) setState(() => time = picked);
  }

  Future<void> _save() async {
    if (titleController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty ||
        locationController.text.trim().isEmpty ||
        date == null ||
        time == null) {
      _message('Complete the title, description, date, time and location.');
      return;
    }
    setState(() => saving = true);
    final db = await DatabaseHelper.instance.database;
    final activityDate = DateTime(
      date!.year,
      date!.month,
      date!.day,
      time!.hour,
      time!.minute,
    );
    await db.insert('activities', {
      'created_by': widget.userId,
      'club_id': selectedClub?['id'],
      'title': titleController.text.trim(),
      'description': descriptionController.text.trim(),
      'activity_date': activityDate.toIso8601String(),
      'location_name': locationController.text.trim(),
      'image_path': imageData,
      'status': 'planned',
      'created_at': DateTime.now().toIso8601String(),
    });
    if (mounted) Navigator.pop(context, true);
  }

  void _message(String value) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white70),
    prefixIcon: Icon(icon, color: const Color(0xFFB5F36A)),
    filled: true,
    fillColor: Colors.white.withValues(alpha: 0.12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int lines = 1,
  }) => TextField(
    controller: controller,
    maxLines: lines,
    style: const TextStyle(color: Colors.white),
    decoration: _decoration(label, icon),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071E17),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Create activity'),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'lib/assets/images/create_impact.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withValues(alpha: 0.64)),
          ),
          ListView(
            padding: const EdgeInsets.all(22),
            children: [
              _field(
                titleController,
                'Activity title',
                Icons.nature_people_rounded,
              ),
              const SizedBox(height: 14),
              _field(
                descriptionController,
                'Description',
                Icons.notes_rounded,
                lines: 5,
              ),
              const SizedBox(height: 14),
              _field(locationController, 'Location', Icons.location_on_rounded),
              const SizedBox(height: 14),
              if (clubs.isEmpty)
                const Text(
                  'Create a club before creating an activity.',
                  style: TextStyle(color: Color(0xFFFFD180)),
                )
              else
                DropdownButtonFormField<int>(
                  initialValue: int.tryParse(
                    selectedClub?['id']?.toString() ?? '',
                  ),
                  dropdownColor: const Color(0xFF0C3B2B),
                  style: const TextStyle(color: Colors.white),
                  decoration: _decoration(
                    'Organizing club',
                    Icons.forest_rounded,
                  ),
                  items: clubs
                      .map(
                        (club) => DropdownMenuItem<int>(
                          value: int.parse(club['id'].toString()),
                          child: Text(club['name'].toString()),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(
                    () => selectedClub = clubs.firstWhere(
                      (club) => club['id'].toString() == value.toString(),
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              _pickerTile(
                Icons.calendar_month_rounded,
                date == null
                    ? 'Choose date'
                    : '${date!.day}/${date!.month}/${date!.year}',
                _chooseDate,
              ),
              const SizedBox(height: 12),
              _pickerTile(
                Icons.schedule_rounded,
                time == null ? 'Choose time' : time!.format(context),
                _chooseTime,
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _chooseImage,
                icon: const Icon(Icons.add_photo_alternate_rounded),
                label: Text(
                  imageData == null
                      ? 'Choose activity picture'
                      : 'Change activity picture',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB5F36A),
                  side: const BorderSide(color: Color(0xFFB5F36A)),
                ),
              ),
              if (imageData != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 160,
                  child: Image.memory(
                    base64Decode(imageData!.split(',').last),
                    fit: BoxFit.cover,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: saving ? null : _save,
                  icon: const Icon(Icons.publish_rounded),
                  label: Text(saving ? 'Creating...' : 'Create activity'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pickerTile(IconData icon, String text, VoidCallback onTap) =>
      ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        tileColor: Colors.white.withValues(alpha: 0.12),
        leading: Icon(icon, color: const Color(0xFFB5F36A)),
        title: Text(text, style: const TextStyle(color: Colors.white)),
        onTap: onTap,
      );
}

class ActivityHistoryScreen extends StatefulWidget {
  final int userId;
  final String userName;
  const ActivityHistoryScreen({
    super.key,
    required this.userId,
    required this.userName,
  });
  @override
  State<ActivityHistoryScreen> createState() => _ActivityHistoryScreenState();
}

class _ActivityHistoryScreenState extends State<ActivityHistoryScreen> {
  List<Map<String, dynamic>> items = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.rawQuery(
      "SELECT DISTINCT a.*, CASE WHEN a.created_by = ? THEN 'Created' ELSE 'Joined' END AS relationship FROM activities a LEFT JOIN activity_participants p ON p.activity_id = a.id WHERE a.created_by = ? OR p.user_id = ? ORDER BY a.activity_date DESC, a.created_at DESC",
      [widget.userId, widget.userId, widget.userId],
    );
    if (mounted) setState(() => items = result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071E17),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('My activity history'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _header(),
          const SizedBox(height: 20),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(
                child: Text(
                  'Your joined and created activities will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            )
          else
            ...items.map(_item),
        ],
      ),
    );
  }

  Widget _header() => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        colors: [Color(0xCC064E3B), Color(0xCC0E7490)],
      ),
    ),
    child: const Row(
      children: [
        Icon(Icons.history_rounded, color: Color(0xFFB5F36A), size: 42),
        SizedBox(width: 14),
        Expanded(
          child: Text(
            'Your environmental journey in one place.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
  Widget _item(Map<String, dynamic> item) => Card(
    color: Colors.white.withValues(alpha: 0.11),
    margin: const EdgeInsets.only(bottom: 12),
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: Color(0xFF20B486),
        child: Icon(Icons.eco_rounded, color: Color(0xFF062218)),
      ),
      title: Text(
        item['title']?.toString() ?? 'Activity',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: Text(
        '${item['relationship']}  •  ${item['location_name'] ?? 'Location pending'}',
        style: const TextStyle(color: Colors.white70),
      ),
    ),
  );
}
