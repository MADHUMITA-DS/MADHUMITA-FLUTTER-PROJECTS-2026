import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:animalrescue/models/rescue_pet.dart';
import 'package:animalrescue/screens/submission_success_page.dart';
import 'package:animalrescue/theme/app_colors.dart';

class AddAnimalPage extends StatefulWidget {
  const AddAnimalPage({required this.onSubmit, super.key});

  final Future<void> Function(RescuePet pet) onSubmit;

  @override
  State<AddAnimalPage> createState() => _AddAnimalPageState();
}

class _AddAnimalPageState extends State<AddAnimalPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController();
  final _conditionController = TextEditingController();
  final _weightController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imageUrlController = TextEditingController();
  Uint8List? _imageBytes;
  String? _imageName;
  bool _isPickingPhoto = false;
  bool _isSubmitting = false;
  String _type = 'Dog';
  String _gender = 'Unknown';

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _conditionController.dispose();
    _weightController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return 'Enter $label';
    return null;
  }

  String? _photoUrl(String? value) {
    if (_imageBytes != null) return null;
    final uri = Uri.tryParse(value?.trim() ?? '');
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        !uri.host.contains('.')) {
      return 'Enter a valid HTTPS image URL';
    }
    return null;
  }

  Future<void> _choosePhoto() async {
    setState(() => _isPickingPhoto = true);
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (!mounted) return;
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        if (!mounted) return;
        setState(() {
          _imageBytes = bytes;
          _imageName = photo.name;
        });
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not select the animal photo: ${error.message ?? error.code}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  String? _weight(String? value) {
    final weight = double.tryParse(value?.trim() ?? '');
    if (weight == null || !weight.isFinite || weight <= 0) {
      return 'Enter a weight greater than zero';
    }
    return null;
  }

  Future<void> _submit() async {
    final invalidFields = _formKey.currentState!.validateGranularly();
    if (invalidFields.isNotEmpty) {
      await Scrollable.ensureVisible(
        invalidFields.first.context,
        duration: const Duration(milliseconds: 250),
        alignment: 0.2,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete the highlighted fields.'),
        ),
      );
      return;
    }

    final pet = RescuePet(
      id: 'listing-${DateTime.now().microsecondsSinceEpoch}',
      name: _nameController.text.trim(),
      type: _type,
      breed: _breedController.text.trim(),
      age: _ageController.text.trim(),
      gender: _gender,
      location: _locationController.text.trim(),
      emoji: switch (_type) {
        'Cat' => '🐱',
        'Other' => '🐾',
        _ => '🐶',
      },
      background: const Color(0xFFE3EEE5),
      description: _descriptionController.text.trim(),
      condition: _conditionController.text.trim(),
      weightKg: double.parse(_weightController.text.trim()),
      imageUrl: _imageBytes == null ? _imageUrlController.text.trim() : '',
      imageBytes: _imageBytes,
    );
    setState(() => _isSubmitting = true);
    try {
      await widget.onSubmit(pet);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const SubmissionSuccessPage(
            title: 'Listing submitted',
            message: 'Your animal listing is saved on this device and is waiting for admin review.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save the animal listing: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = _imageUrlController.text.trim();
    final isValidImageUrl = _imageBytes != null || _photoUrl(imageUrl) == null;

    return Scaffold(
      appBar: AppBar(title: const Text('Add an animal')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              const Text(
                'Help them find a home.',
                style: TextStyle(
                  color: appInk,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Share the details adopters need. An admin will review your listing before it appears in Explore.',
                style: TextStyle(color: appMuted, height: 1.45),
              ),
              const SizedBox(height: 19),
              TextFormField(
                key: const Key('animal-name'),
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Animal name',
                  prefixIcon: Icon(Icons.pets_outlined),
                ),
                validator: (value) => _required(value, 'a name'),
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                key: const Key('animal-type'),
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Animal type'),
                items: const [
                  DropdownMenuItem(value: 'Dog', child: Text('Dog')),
                  DropdownMenuItem(value: 'Cat', child: Text('Cat')),
                  DropdownMenuItem(value: 'Other', child: Text('Other')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              const SizedBox(height: 13),
              if (_imageBytes != null)
                TextButton.icon(
                  key: const Key('animal-clear-photo'),
                  onPressed: () => setState(() {
                    _imageBytes = null;
                    _imageName = null;
                  }),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove selected photo'),
                ),
              const SizedBox(height: 4),
              TextFormField(
                key: const Key('animal-breed'),
                controller: _breedController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Breed',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                validator: (value) => _required(value, 'the breed'),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('animal-age'),
                      controller: _ageController,
                      decoration: const InputDecoration(
                        labelText: 'Age',
                        hintText: 'e.g. 2 years',
                      ),
                      validator: (value) => _required(value, 'the age'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: const Key('animal-gender'),
                      initialValue: _gender,
                      decoration: const InputDecoration(labelText: 'Gender'),
                      items: const [
                        DropdownMenuItem(
                          value: 'Unknown',
                          child: Text('Unknown'),
                        ),
                        DropdownMenuItem(value: 'Male', child: Text('Male')),
                        DropdownMenuItem(
                          value: 'Female',
                          child: Text('Female'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _gender = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              TextFormField(
                key: const Key('animal-condition'),
                controller: _conditionController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Condition / health notes',
                  hintText: 'e.g. Healthy, needs medication',
                  prefixIcon: Icon(Icons.health_and_safety_outlined),
                ),
                validator: (value) =>
                    _required(value, 'the animal’s condition'),
              ),
              const SizedBox(height: 13),
              TextFormField(
                key: const Key('animal-weight'),
                controller: _weightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Weight',
                  suffixText: 'kg',
                  prefixIcon: Icon(Icons.monitor_weight_outlined),
                ),
                validator: _weight,
              ),
              const SizedBox(height: 13),
              TextFormField(
                key: const Key('animal-location'),
                controller: _locationController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Where was this animal found?',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (value) =>
                    _required(value, 'where the animal was found'),
              ),
              const SizedBox(height: 13),
              TextFormField(
                key: const Key('animal-description'),
                controller: _descriptionController,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'About this animal',
                  hintText: 'Personality, needs, and what adopters should know',
                  alignLabelWithHint: true,
                ),
                validator: (value) => _required(value, 'a short description'),
              ),
              const SizedBox(height: 13),
              OutlinedButton.icon(
                key: const Key('animal-pick-photo'),
                onPressed: _isPickingPhoto ? null : _choosePhoto,
                icon: _isPickingPhoto
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.photo_library_outlined),
                label: Text(
                  _isPickingPhoto ? 'Opening photos…' : 'Choose a real photo',
                ),
              ),
              if (_imageName != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Selected: $_imageName',
                  style: const TextStyle(color: appForest, fontSize: 13),
                ),
              ],
              const SizedBox(height: 10),
              TextFormField(
                key: const Key('animal-image-url'),
                controller: _imageUrlController,
                keyboardType: TextInputType.url,
                autocorrect: false,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Real animal photo URL',
                  hintText: 'https://…',
                  helperText: 'Or paste a direct HTTPS image link if you do not have a photo file.',
                  prefixIcon: Icon(Icons.image_outlined),
                ),
                validator: _photoUrl,
              ),
              if (_imageBytes != null) ...[
                const SizedBox(height: 13),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.memory(
                      _imageBytes!,
                      key: const Key('animal-image-preview'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ] else if (isValidImageUrl && imageUrl.isNotEmpty) ...[
                const SizedBox(height: 13),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.network(
                      imageUrl,
                      key: const Key('animal-image-preview'),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: const Color(0xFFE3EEE5),
                        alignment: Alignment.center,
                        child: const Text(
                          'Photo preview unavailable. Check the image link.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: appForest),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  key: const Key('animal-submit'),
                  onPressed: _isSubmitting ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_outlined),
                  label: Text(
                    _isSubmitting
                        ? 'Saving listing…'
                        : 'Submit for admin review',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your listing is stored locally on this device. It is not sent to a rescue organization.',
                textAlign: TextAlign.center,
                style: TextStyle(color: appMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
