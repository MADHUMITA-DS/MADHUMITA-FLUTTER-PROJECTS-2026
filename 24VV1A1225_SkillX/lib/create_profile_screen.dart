import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'skills_setup_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class CreateProfileScreen extends StatefulWidget {
  const CreateProfileScreen({super.key});

  @override
  State<CreateProfileScreen> createState() =>
      _CreateProfileScreenState();
}

class _CreateProfileScreenState extends State<CreateProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _collegeController =
      TextEditingController();

  final TextEditingController _departmentController =
      TextEditingController();

  final TextEditingController _bioController =
      TextEditingController();

  final SupabaseClient _supabase = Supabase.instance.client;

  final ImagePicker _picker = ImagePicker();

  String? _selectedYear;

  bool _isSaving = false;

  // ------------------------------------------------------------
  // PROFILE PHOTO
  // ------------------------------------------------------------
  //
  // Photos are uploaded to Supabase Storage (bucket: avatars) and the
  // resulting public URL is stored in profiles.profile_image.

  Uint8List? _photoBytes;
  String? _existingPhotoUrl;
  bool _pickingPhoto = false;

  static const String _storageBucket = 'avatars';

  final List<String> _years = [
    '1st Year',
    '2nd Year',
    '3rd Year',
    '4th Year',
  ];

  @override
  void initState() {
    super.initState();
    _loadExistingProfile();
  }

  // ============================================================
  // LOAD EXISTING PROFILE FROM SUPABASE
  // ============================================================

  Future<void> _loadExistingProfile() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      return;
    }

    try {
      final profile = await _supabase
          .from('profiles')
          .select(
            'college, department, year_of_study, bio, profile_image',
          )
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null || !mounted) {
        return;
      }

      final savedYear = profile['year_of_study'];

      String? yearText;

      if (savedYear != null) {
        final yearNumber = int.tryParse(
          savedYear.toString(),
        );

        if (yearNumber != null &&
            yearNumber >= 1 &&
            yearNumber <= 4) {
          yearText = '${yearNumber}th Year';

          if (yearNumber == 1) {
            yearText = '1st Year';
          } else if (yearNumber == 2) {
            yearText = '2nd Year';
          } else if (yearNumber == 3) {
            yearText = '3rd Year';
          } else if (yearNumber == 4) {
            yearText = '4th Year';
          }
        }
      }

      setState(() {
        _collegeController.text =
            profile['college']?.toString() ?? '';

        _departmentController.text =
            profile['department']?.toString() ?? '';

        _bioController.text =
            profile['bio']?.toString() ?? '';

        _existingPhotoUrl =
            profile['profile_image']?.toString();

        if (yearText != null && _years.contains(yearText)) {
          _selectedYear = yearText;
        }
      });
    } catch (e) {
      // Loading an existing profile should not prevent
      // the user from manually completing the form.
      debugPrint('CreateProfile: load profile failed: $e');
    }
  }

  // ============================================================
  // PICK PROFILE PHOTO
  // ============================================================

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

      debugPrint('CreateProfile: pick photo failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text('Could not load the selected photo.'),
              ),
            ],
          ),
          backgroundColor: SkillXColors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _pickingPhoto = false;
        });
      }
    }
  }

  // ============================================================
  // UPLOAD PROFILE PHOTO
  // ============================================================

  Future<String?> _uploadPhoto(String userId) async {
    final bytes = _photoBytes;

    if (bytes == null) {
      return _existingPhotoUrl;
    }

    final String extension = '.jpg';
    final String path =
        '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}$extension';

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

  // ============================================================
  // CONVERT YEAR TEXT TO INTEGER
  // ============================================================

  int _yearToNumber(String year) {
    switch (year) {
      case '1st Year':
        return 1;
      case '2nd Year':
        return 2;
      case '3rd Year':
        return 3;
      case '4th Year':
        return 4;
      default:
        return 1;
    }
  }

  // ============================================================
  // SAVE PROFILE TO SUPABASE
  // ============================================================

  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedYear == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text('Please select your year of study.'),
              ),
            ],
          ),
          backgroundColor: SkillXColors.orange,
        ),
      );
      return;
    }

    final user = _supabase.auth.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'User session not found. Please login again.',
                ),
              ),
            ],
          ),
          backgroundColor: SkillXColors.red,
        ),
      );
      return;
    }

    if (_isSaving) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      final yearNumber = _yearToNumber(_selectedYear!);

      // ----------------------------------------------------------
      // UPLOAD PROFILE PHOTO (if selected)
      // ----------------------------------------------------------

      final String? photoUrl = await _uploadPhoto(user.id);

      // ----------------------------------------------------------
      // SAVE PROFILE TO SUPABASE
      // ----------------------------------------------------------

      final values = <String, dynamic>{
        'id': user.id,
        'email': user.email,
        'college': _collegeController.text.trim(),
        'department': _departmentController.text.trim(),
        'year_of_study': yearNumber,
        'bio': _bioController.text.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      final storedName =
          user.userMetadata?['full_name']?.toString();

      // Never wipe an already-saved name when metadata is missing.
      if (storedName != null && storedName.trim().isNotEmpty) {
        values['full_name'] = storedName.trim();
      }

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

      setState(() {
        _isSaving = false;
      });

      // ----------------------------------------------------------
      // MOVE TO SKILLS SETUP
      // ----------------------------------------------------------

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const SkillsSetupScreen(),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      debugPrint('CreateProfile: save failed: $e');
      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Could not save your profile. Please check your connection and try again.',
                ),
              ),
            ],
          ),
          backgroundColor: SkillXColors.red,
        ),
      );
    }
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: SkillXTypography.labelLarge.copyWith(fontSize: 13),
    );
  }

  @override
  void dispose() {
    _collegeController.dispose();
    _departmentController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: SkillXColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Create Profile'),
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: IconButton(
            onPressed: _isSaving
                ? null
                : () {
                    Navigator.pop(context);
                  },
            style: IconButton.styleFrom(
              backgroundColor: SkillXColors.surface,
              side: const BorderSide(color: SkillXColors.border),
            ),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
      ),
      body: Stack(
        children: [
          // Background wash
          Positioned(
            top: -80,
            right: -70,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                color: SkillXColors.purple.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -70,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                color: SkillXColors.blue.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ------------------------------------------------
                    // ONBOARDING PROGRESS
                    // ------------------------------------------------

                    Reveal(
                      child: SkillXCard(
                        padding: const EdgeInsets.all(14),
                        radius: 16,
                        shadow: false,
                        borderColor: SkillXColors.border,
                        child: Row(
                          children: [
                            Expanded(
                              child: _progressStep(
                                label: 'Profile',
                                active: true,
                                done: true,
                                gradient: SkillXColors.gradientBluePurple,
                                icon: Icons.person_rounded,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _progressStep(
                                label: 'Skills',
                                active: false,
                                done: false,
                                gradient: SkillXColors.gradientBluePurple,
                                icon: Icons.bolt_rounded,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ------------------------------------------------
                    // HEADER CARD
                    // ------------------------------------------------

                    Reveal(
                      delay: const Duration(milliseconds: 90),
                      child: SkillXCard(
                        padding: const EdgeInsets.all(22),
                        radius: 24,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    gradient: SkillXColors.linear(
                                        SkillXColors.gradientOrangePink),
                                    borderRadius: BorderRadius.circular(15),
                                    boxShadow: [
                                      BoxShadow(
                                        color: SkillXColors.orange
                                            .withValues(alpha: 0.3),
                                        blurRadius: 12,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.person_outline_rounded,
                                    color: Colors.white,
                                    size: 27,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Tell us about yourself',
                                        style:
                                            SkillXTypography.headlineMedium,
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Create your profile so other learners can know you better.',
                                        style: SkillXTypography.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ------------------------------------------------
                    // PROFILE PHOTO
                    // ------------------------------------------------

                    Reveal(
                      delay: const Duration(milliseconds: 160),
                      child: SkillXCard(
                        padding:
                            const EdgeInsets.symmetric(vertical: 22),
                        radius: 20,
                        shadow: false,
                        borderColor: SkillXColors.border,
                        child: Column(
                          children: [
                            // Animated avatar
                            PressScale(
                              onTap: _pickPhoto,
                              child: Stack(
                                children: [
                                  Container(
                                    width: 112,
                                    height: 112,
                                    decoration: BoxDecoration(
                                      gradient: SkillXColors.linear(
                                          SkillXColors.gradientPurplePink),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: SkillXColors.purple
                                              .withValues(alpha: 0.3),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    padding: const EdgeInsets.all(3),
                                    child: ClipOval(
                                      child: Container(
                                        color: SkillXColors.surface,
                                        child: _photoBytes != null
                                            ? Image.memory(
                                                _photoBytes!,
                                                fit: BoxFit.cover,
                                              )
                                            : (_existingPhotoUrl !=
                                                        null &&
                                                    _existingPhotoUrl!
                                                        .isNotEmpty)
                                                ? Image.network(
                                                    _existingPhotoUrl!,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (_, _, _) =>
                                                        const Icon(
                                                      Icons.person_rounded,
                                                      size: 54,
                                                      color:
                                                          SkillXColors.purple,
                                                    ),
                                                  )
                                                : const Icon(
                                                    Icons.person_rounded,
                                                    size: 54,
                                                    color:
                                                        SkillXColors.purple,
                                                  ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 4,
                                    child: AnimatedContainer(
                                      duration: SkillXAnim.quick,
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        gradient: SkillXColors.linear(
                                            SkillXColors.gradientPurplePink),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: SkillXColors.surface,
                                          width: 3,
                                        ),
                                      ),
                                      child: _pickingPhoto
                                          ? const Padding(
                                              padding: EdgeInsets.all(10),
                                              child:
                                                  CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.camera_alt_rounded,
                                              size: 18,
                                              color: Colors.white,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Add profile photo',
                              style: SkillXTypography.labelLarge.copyWith(
                                color: SkillXColors.textPrimary,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Optional — tap the avatar to upload',
                              style: SkillXTypography.bodySmall.copyWith(
                                color: SkillXColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ------------------------------------------------
                    // COLLEGE
                    // ------------------------------------------------

                    _fieldLabel('College / University'),
                    const SizedBox(height: 8),

                    SkillXTextField(
                      controller: _collegeController,
                      textCapitalization: TextCapitalization.words,
                      hint: 'Enter your college',
                      icon: Icons.account_balance_outlined,
                      enabled: !_isSaving,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your college';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    // ------------------------------------------------
                    // DEPARTMENT
                    // ------------------------------------------------

                    _fieldLabel('Department'),
                    const SizedBox(height: 8),

                    SkillXTextField(
                      controller: _departmentController,
                      textCapitalization: TextCapitalization.words,
                      hint: 'e.g. Information Technology',
                      icon: Icons.computer_outlined,
                      enabled: !_isSaving,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your department';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    // ------------------------------------------------
                    // YEAR
                    // ------------------------------------------------

                    _fieldLabel('Year of study'),
                    const SizedBox(height: 8),

                    SkillXDropdown<String>(
                      items: _years,
                      value: _selectedYear,
                      hint: 'Select your year',
                      icon: Icons.school_outlined,
                      enabled: !_isSaving,
                      onChanged: (value) {
                        setState(() {
                          _selectedYear = value;
                        });
                      },
                    ),

                    const SizedBox(height: 18),

                    // ------------------------------------------------
                    // BIO
                    // ------------------------------------------------

                    _fieldLabel('About you'),
                    const SizedBox(height: 8),

                    SkillXTextField(
                      controller: _bioController,
                      maxLines: 4,
                      maxLength: 250,
                      textCapitalization: TextCapitalization.sentences,
                      hint: 'Tell others a little about yourself...',
                      icon: Icons.edit_note_rounded,
                      enabled: !_isSaving,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please write something about yourself';
                        }
                        if (value.trim().length < 10) {
                          return 'Please write at least 10 characters';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 20),

                    // ------------------------------------------------
                    // CONTINUE BUTTON
                    // ------------------------------------------------

                    SkillXButton(
                      onPressed: _isSaving ? null : _continue,
                      type: SkillXButtonType.gradient,
                      gradient: SkillXColors.gradientOrangePink,
                      loading: _isSaving,
                      height: 56,
                      radius: 18,
                      child: !_isSaving
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('Continue'),
                                SizedBox(width: 9),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 20,
                                ),
                              ],
                            )
                          : const Text('Saving profile...'),
                    ),

                    const SizedBox(height: 12),

                    Center(
                      child: Text(
                        'You can edit these details later.',
                        style: SkillXTypography.bodySmall.copyWith(
                          color: SkillXColors.textTertiary,
                          fontSize: 11.5,
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Center(
                      child: Text(
                        'PROFILE • SKILLS • CONNECTIONS',
                        style: TextStyle(
                          fontFamily: SkillXFonts.body,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                          color: SkillXColors.textTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressStep({
    required String label,
    required bool active,
    required bool done,
    required List<Color> gradient,
    required IconData icon,
  }) {
    final color = active ? SkillXColors.blue : SkillXColors.textTertiary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: SkillXAnim.quick,
          curve: SkillXAnim.soft,
          height: 7,
          decoration: BoxDecoration(
            gradient: active || done ? SkillXColors.linear(gradient) : null,
            color: active || done ? null : SkillXColors.surfaceMuted,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(height: 9),
        AnimatedContainer(
          duration: SkillXAnim.quick,
          curve: SkillXAnim.pop,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: active || done
                ? SkillXColors.blue.withValues(alpha: 0.10)
                : SkillXColors.surfaceSoft,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                done ? Icons.check_rounded : icon,
                size: 13,
                color: active || done ? SkillXColors.blue : SkillXColors.textTertiary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: SkillXTypography.labelMedium.copyWith(
                  color: color,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}