import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../database/database_helper.dart';
import '../widgets/stored_image.dart';

class EditProfileScreen extends StatefulWidget {
  final int userId;
  const EditProfileScreen({super.key, required this.userId});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final nameController = TextEditingController();
  final bioController = TextEditingController();
  final picker = ImagePicker();
  String? imageData;
  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    nameController.dispose();
    bioController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [widget.userId],
      limit: 1,
    );
    if (!mounted) return;
    if (rows.isNotEmpty) {
      nameController.text = rows.first['name']?.toString() ?? '';
      bioController.text = rows.first['bio']?.toString() ?? '';
      imageData = rows.first['profile_image']?.toString();
    }
    setState(() => loading = false);
  }

  Future<void> _chooseImage() async {
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 900,
    );
    if (file == null) {
      return;
    }
    final bytes = await file.readAsBytes();
    if (mounted) {
      setState(
        () => imageData =
            'data:image/${file.name.split('.').last};base64,${base64Encode(bytes)}',
      );
    }
  }

  Future<void> _save() async {
    if (nameController.text.trim().isEmpty) {
      return;
    }
    setState(() => saving = true);
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'users',
      {
        'name': nameController.text.trim(),
        'bio': bioController.text.trim(),
        'profile_image': imageData,
      },
      where: 'id = ?',
      whereArgs: [widget.userId],
    );
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      backgroundColor: const Color(0xFF071E17),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Edit profile'),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'lib/assets/images/explore_impact.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withValues(alpha: 0.67)),
          ),
          ListView(
            padding: const EdgeInsets.all(22),
            children: [
              Center(
                child: GestureDetector(
                  onTap: _chooseImage,
                  child: ClipOval(
                    child: SizedBox(
                      width: 112,
                      height: 112,
                      child: StoredImage(
                        value: imageData,
                        fallback: const ColoredBox(
                          color: Color(0xFF20B486),
                          child: Icon(
                            Icons.person_rounded,
                            color: Color(0xFF062218),
                            size: 54,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: _chooseImage,
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: const Text('Change profile picture'),
                ),
              ),
              const SizedBox(height: 22),
              _field(nameController, 'Name', Icons.person_rounded),
              const SizedBox(height: 14),
              _field(bioController, 'Bio', Icons.notes_rounded, lines: 5),
              const SizedBox(height: 24),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: saving ? null : _save,
                  icon: const Icon(Icons.save_rounded),
                  label: Text(saving ? 'Saving...' : 'Save changes'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int lines = 1,
  }) => TextField(
    controller: controller,
    maxLines: lines,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      prefixIcon: Icon(icon, color: const Color(0xFFB5F36A)),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
