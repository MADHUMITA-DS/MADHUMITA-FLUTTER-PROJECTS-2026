import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class EditProfileScreen extends StatefulWidget {
  final String name;
  final String bio;
  final String college;
  final String department;
  final String yearOfStudy;
  final String? profileImage;

  const EditProfileScreen({
    super.key,
    required this.name,
    required this.bio,
    required this.college,
    required this.department,
    required this.yearOfStudy,
    this.profileImage,
  });

  @override
  State<EditProfileScreen> createState() =>
      _EditProfileScreenState();
}

class _EditProfileScreenState
    extends State<EditProfileScreen> {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  final ImagePicker _picker = ImagePicker();

  late TextEditingController _nameController;
  late TextEditingController _bioController;
  late TextEditingController _collegeController;
  late TextEditingController _departmentController;
  late TextEditingController _yearController;

  bool _isSaving = false;

  Uint8List? _photoBytes;
  String? _existingPhotoUrl;
  bool _pickingPhoto = false;

  static const String _storageBucket = 'avatars';

  @override
  void initState() {
    super.initState();

    _nameController =
        TextEditingController(text: widget.name);

    _bioController =
        TextEditingController(text: widget.bio);

    _collegeController =
        TextEditingController(text: widget.college);

    _departmentController =
        TextEditingController(text: widget.department);

    _yearController =
        TextEditingController(text: widget.yearOfStudy);

    _existingPhotoUrl = widget.profileImage;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _collegeController.dispose();
    _departmentController.dispose();
    _yearController.dispose();

    super.dispose();
  }

  int? _parseYearOfStudy(String value) {
    final match = RegExp(r'\d+').firstMatch(value);

    if (match == null) {
      return null;
    }

    return int.tryParse(match.group(0)!);
  }

  Future<void> _pickPhoto() async {
    if (_isSaving || _pickingPhoto) {
      return;
    }

    setState(() {
      _pickingPhoto = true;
    });

    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image == null) {
        return;
      }

      final bytes = await image.readAsBytes();

      if (!mounted) {
        return;
      }

      setState(() {
        _photoBytes = bytes;
        _existingPhotoUrl = null;
      });
    } on Exception catch (e) {
      if (!mounted) {
        return;
      }

      debugPrint('EditProfile: pick photo failed: $e');
      _showMessage(
        'Could not load the selected photo.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _pickingPhoto = false;
        });
      }
    }
  }

  Future<String?> _uploadPhoto(String userId) async {
    final bytes = _photoBytes;

    if (bytes == null) {
      return _existingPhotoUrl;
    }

    final String path =
        '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';

    await _supabase.storage
        .from(_storageBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            upsert: false,
            contentType: 'image/jpeg',
          ),
        );

    return _supabase.storage
        .from(_storageBucket)
        .getPublicUrl(path);
  }

  Future<void> _saveProfile() async {
    if (_isSaving) {
      return;
    }

    final name = _nameController.text.trim();
    final bio = _bioController.text.trim();
    final college = _collegeController.text.trim();
    final department = _departmentController.text.trim();
    final yearOfStudy = _yearController.text.trim();

    if (name.isEmpty) {
      _showMessage(
        'Please provide your full name.',
      );
      return;
    }

    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      _showMessage(
        'Your session has expired. Please log in again.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final parsedYear =
          _parseYearOfStudy(yearOfStudy);

      final String? photoUrl =
          await _uploadPhoto(currentUser.id);

      final values = <String, dynamic>{
        'id': currentUser.id,
        'full_name': name,
        'email': currentUser.email,
        'bio': bio.isEmpty ? null : bio,
        'college':
            college.isEmpty ? null : college,
        'department':
            department.isEmpty ? null : department,
        'year_of_study': parsedYear,
        'updated_at':
            DateTime.now().toIso8601String(),
      };

      if (photoUrl != null && photoUrl.isNotEmpty) {
        values['profile_image'] = photoUrl;
      }

      await _supabase.from('profiles').upsert(
        values,
        onConflict: 'id',
      );

      if (!mounted) {
        return;
      }

      _showMessage(
        'Profile updated successfully.',
      );

      Navigator.pop(
        context,
        {
          'name': name,
          'bio': bio,
          'college': college,
          'department': department,
          'year': yearOfStudy,
        },
      );
    } on PostgrestException catch (e) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Failed to update profile: ${e.message}',
        isError: true,
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Failed to update profile: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
              isError
                  ? SkillXColors.red
                  : SkillXColors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                  SkillXColors.gradientBluePurple,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.person_rounded,
                size: 21,
                color: Colors.white,
              ),
            ),
            Text(
              'Edit Profile',
              style: SkillXTypography.headlineSmall.copyWith(
                fontWeight: FontWeight.w800,
                color: SkillXColors.ink,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed:
                  _isSaving ? null : _saveProfile,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child:
                          CircularProgressIndicator(
                        strokeWidth: 2,
                        color: SkillXColors.blue,
                      ),
                    )
                  : const Text(
                      'Save',
                      style: TextStyle(
                        color: SkillXColors.blue,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            20,
            12,
            20,
            32,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Reveal(
                delay: Duration.zero,
                child: _buildPhotoSection(),
              ),
              const SizedBox(height: 24),
              Reveal(
                delay: const Duration(milliseconds: 80),
                child: _buildSectionCard(
                  title: 'Personal Information',
                  icon: Icons.person_outline,
                  iconGradient:
                      SkillXColors.gradientBluePurple,
                  children: [
                    _buildLabel('Full Name'),
                    const SizedBox(height: 7),
                    _buildTextField(
                      controller: _nameController,
                      hintText: 'Enter your name',
                      prefixIcon:
                          Icons.person_outline,
                      textCapitalization:
                          TextCapitalization.words,
                    ),
                    const SizedBox(height: 19),
                    _buildLabel('Bio'),
                    const SizedBox(height: 7),
                    _buildTextField(
                      controller: _bioController,
                      hintText:
                          'Tell others about yourself...',
                      prefixIcon:
                          Icons.description_outlined,
                      maxLines: 4,
                      textCapitalization:
                          TextCapitalization.sentences,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Reveal(
                delay: const Duration(milliseconds: 160),
                child: _buildSectionCard(
                  title: 'Education',
                  icon: Icons.school_outlined,
                  iconGradient:
                      SkillXColors.gradientCyanBlue,
                  children: [
                    _buildLabel('College'),
                    const SizedBox(height: 7),
                    _buildTextField(
                      controller: _collegeController,
                      hintText: 'Enter your college',
                      prefixIcon:
                          Icons.school_outlined,
                      textCapitalization:
                          TextCapitalization.words,
                    ),
                    const SizedBox(height: 19),
                    _buildLabel('Department'),
                    const SizedBox(height: 7),
                    _buildTextField(
                      controller: _departmentController,
                      hintText:
                          'Example: Information Technology',
                      prefixIcon:
                          Icons.account_tree_outlined,
                      textCapitalization:
                          TextCapitalization.words,
                    ),
                    const SizedBox(height: 19),
                    _buildLabel('Year of Study'),
                    const SizedBox(height: 7),
                    _buildTextField(
                      controller: _yearController,
                      hintText: 'Example: 2nd Year',
                      prefixIcon:
                          Icons.calendar_today_outlined,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Reveal(
                delay: const Duration(milliseconds: 240),
                child: SizedBox(
                  width: double.infinity,
                  child: SkillXButton(
                    onPressed:
                        _isSaving ? null : _saveProfile,
                    type: SkillXButtonType.gradient,
                    loading: _isSaving,
                    height: 55,
                    child: Text(
                      _isSaving
                          ? 'Saving...'
                          : 'Save Changes',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'Your profile information is securely stored in Supabase.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: SkillXColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    Widget avatarChild;

    if (_photoBytes != null) {
      avatarChild = Image.memory(
        _photoBytes!,
        fit: BoxFit.cover,
      );
    } else if (_existingPhotoUrl != null &&
        _existingPhotoUrl!.isNotEmpty) {
      avatarChild = Image.network(
        _existingPhotoUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            const Icon(
          Icons.person_rounded,
          size: 50,
          color: SkillXColors.blue,
        ),
      );
    } else {
      avatarChild = const Icon(
        Icons.person_rounded,
        size: 50,
        color: Colors.white,
      );
    }

    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _isSaving ? null : _pickPhoto,
            child: Container(
              width: 116,
              height: 116,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                  SkillXColors.gradientBluePurple,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: SkillXColors.blue
                        .withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _photoBytes != null
                        ? Image.memory(
                            _photoBytes!,
                            fit: BoxFit.cover,
                          )
                        : _existingPhotoUrl != null &&
                                _existingPhotoUrl!
                                    .isNotEmpty
                            ? Image.network(
                                _existingPhotoUrl!,
                                fit: BoxFit.cover,
                                errorBuilder:
                                    (_, _, _) =>
                                        const Icon(
                                  Icons.person_rounded,
                                  size: 50,
                                  color:
                                      SkillXColors.blue,
                                ),
                              )
                            : Container(
                                decoration:
                                    const BoxDecoration(
                                  gradient:
                                      LinearGradient(
                                    begin:
                                        Alignment.topLeft,
                                    end:
                                        Alignment.bottomRight,
                                    colors: [
                                      SkillXColors
                                          .purple,
                                      SkillXColors
                                          .pink,
                                    ],
                                  ),
                                ),
                                child: avatarChild,
                              ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          TextButton.icon(
            onPressed: _isSaving
                ? null
                : _pickPhoto,
            icon: _pickingPhoto
                ? const SizedBox(
                    width: 19,
                    height: 19,
                    child:
                        CircularProgressIndicator(
                      strokeWidth: 2,
                      color: SkillXColors.blue,
                    ),
                  )
                : const Icon(
                    Icons
                        .camera_alt_outlined,
                    size: 19,
                  ),
            label: const Text(
              'Change Photo',
              style: TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: SkillXColors.blue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Color> iconGradient,
    required List<Widget> children,
  }) {
    return SkillXCard(
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient:
                      SkillXColors.linear(iconGradient),
                  borderRadius:
                      BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Text(
                title,
                style:
                    SkillXTypography.titleMedium.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: SkillXColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...children,
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: SkillXColors.ink,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    int maxLines = 1,
    TextCapitalization textCapitalization =
        TextCapitalization.none,
  }) {
    return TextField(
      controller: controller,
      enabled: !_isSaving,
      maxLines: maxLines,
      textCapitalization: textCapitalization,
      style: const TextStyle(
        color: SkillXColors.ink,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          color: SkillXColors.textSecondary,
          fontSize: 13.5,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(
            left: 3,
          ),
          child: Icon(
            prefixIcon,
            color: SkillXColors.blue,
            size: 21,
          ),
        ),
        prefixIconConstraints:
            const BoxConstraints(
          minWidth: 50,
        ),
        filled: true,
        fillColor: SkillXColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: SkillXColors.border,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: SkillXColors.border,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: SkillXColors.blue,
            width: 1.5,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: SkillXColors.border,
          ),
        ),
      ),
    );
  }
}