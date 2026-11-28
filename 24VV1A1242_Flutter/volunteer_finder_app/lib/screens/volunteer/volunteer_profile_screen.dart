import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/volunteer_profile.dart';
import '../../state/app_state.dart';
import '../../utils/constants.dart';
import '../../utils/validators.dart';
import '../../widgets/common/loading_button.dart';
import '../../widgets/common/skill_chip.dart';

class VolunteerProfileScreen extends StatefulWidget {
  const VolunteerProfileScreen({super.key});

  @override
  State<VolunteerProfileScreen> createState() => _VolunteerProfileScreenState();
}

class _VolunteerProfileScreenState extends State<VolunteerProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _aboutController = TextEditingController();

  List<String> _skills = [];
  List<String> _languages = [];
  String _avatar = '';
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.read<AppState>();
    final user = state.currentUser;
    final profile = user == null ? null : state.volunteerById(user.uid);
    if (profile != null && _nameController.text.isEmpty) {
      _load(profile);
    }
  }

  void _load(VolunteerProfile profile) {
    _nameController.text = profile.name;
    _phoneController.text = profile.phone;
    _locationController.text = profile.location;
    _experienceController.text = profile.experience;
    _aboutController.text = profile.about;
    _skills = List.of(profile.skills);
    _languages = List.of(profile.languages);
    _avatar = profile.avatar;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _experienceController.dispose();
    _aboutController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<AppState>();
    final user = state.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      await state.users.updateVolunteerProfile(
        volunteerId: user.uid,
        name: _nameController.text,
        phone: _phoneController.text,
        location: _locationController.text,
        avatar: _avatar,
        skills: _skills,
        experience: _experienceController.text,
        about: _aboutController.text,
        languages: _languages,
      );
      if (mounted) {
        showAppSnackBar(context, 'Profile saved successfully!');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              color: _avatar.isEmpty
                                  ? scheme.primaryContainer
                                  : scheme.surfaceContainerHighest
                                      .withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _avatar.isEmpty ? '?' : _avatar,
                              style: const TextStyle(fontSize: 46),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Choose an avatar',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final emoji in AppConstants.avatars)
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() => _avatar = emoji),
                            child: Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _avatar == emoji
                                    ? scheme.primaryContainer
                                    : scheme.surfaceContainerHighest
                                        .withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(10),
                                border: _avatar == emoji
                                    ? Border.all(color: scheme.primary, width: 2)
                                    : null,
                              ),
                              child: Text(emoji,
                                  style: const TextStyle(fontSize: 20)),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: Validators.name,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: TextEditingController(
                          text: context.read<AppState>().currentUser?.email ?? ''),
                      enabled: false,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Location',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      validator: Validators.location,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Skills',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final skill in AppConstants.skills)
                          SkillChip(
                            label: skill,
                            selected: _skills.contains(skill),
                            onTap: () => setState(() {
                              if (_skills.contains(skill)) {
                                _skills.remove(skill);
                              } else {
                                _skills.add(skill);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _experienceController,
                      decoration: const InputDecoration(
                        labelText: 'Experience',
                        hintText: 'e.g. 3 years teaching computer skills',
                        prefixIcon: Icon(Icons.work_outline),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _aboutController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'About Me',
                        hintText: 'Tell people why you volunteer...',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Languages',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final lang in AppConstants.languages)
                          SkillChip(
                            label: lang,
                            selected: _languages.contains(lang),
                            onTap: () => setState(() {
                              if (_languages.contains(lang)) {
                                _languages.remove(lang);
                              } else {
                                _languages.add(lang);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    LoadingButton(
                      label: 'Save Profile',
                      icon: Icons.save_outlined,
                      loading: _saving,
                      onPressed: _save,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}