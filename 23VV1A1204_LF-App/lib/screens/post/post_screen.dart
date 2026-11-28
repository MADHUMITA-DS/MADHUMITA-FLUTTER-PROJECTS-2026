import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/auth_provider.dart';
import '../../providers/item_provider.dart';
import '../../models/item.dart';
import '../../data/mock_data.dart';
import '../../utils/constants.dart';
import '../../services/image_service.dart';

class PostScreen extends StatelessWidget {
  const PostScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Post Item')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_circle_outline, size: 64, color: AppColors.primary),
            const SizedBox(height: 24),
            const Text('What happened?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Choose an option below', style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, '/post-lost'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.lost),
                  child: const Text('I Lost Something', style: TextStyle(fontSize: 16)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, '/post-found'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.found),
                  child: const Text('I Found Something', style: TextStyle(fontSize: 16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PostLostScreen extends StatefulWidget {
  const PostLostScreen({super.key});

  @override
  State<PostLostScreen> createState() => _PostLostScreenState();
}

class _PostLostScreenState extends State<PostLostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _cityController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _colorController = TextEditingController();
  final _brandController = TextEditingController();
  final _identifyingController = TextEditingController();
  final _rewardController = TextEditingController();

  String _selectedCategory = 'Mobile Phone';
  DateTime _selectedDate = DateTime.now();
  String _selectedContact = 'App Message';
  PickedImage? _pickedImage;
  String? get _imagePath => _pickedImage?.path;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _cityController.dispose();
    _landmarkController.dispose();
    _colorController.dispose();
    _brandController.dispose();
    _identifyingController.dispose();
    _rewardController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source != null) {
      final result = await ImageService.pickImage(fromCamera: source == ImageSource.camera);
      if (result != null && mounted) {
        setState(() => _pickedImage = result);
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final itemProvider = context.read<ItemProvider>();

    final item = Item(
      id: 'lost_${DateTime.now().millisecondsSinceEpoch}',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      type: ItemType.lost,
      category: _selectedCategory,
      imagePath: _imagePath,
      date: _selectedDate,
      location: _locationController.text.trim(),
      city: _cityController.text.trim(),
      landmark: _landmarkController.text.trim().isNotEmpty ? _landmarkController.text.trim() : null,
      color: _colorController.text.trim().isNotEmpty ? _colorController.text.trim() : null,
      brand: _brandController.text.trim().isNotEmpty ? _brandController.text.trim() : null,
      identifyingDetails: _identifyingController.text.trim().isNotEmpty ? _identifyingController.text.trim() : null,
      reward: _rewardController.text.trim().isNotEmpty ? _rewardController.text.trim() : null,
      contactPreference: _selectedContact,
      status: ItemStatus.lost,
      postedById: auth.user?.id ?? 'guest',
      postedByName: auth.user?.fullName ?? 'Guest',
      postedAt: DateTime.now(),
    );

    itemProvider.addItem(item);
    if (_pickedImage != null) {
      itemProvider.addItemImage(_pickedImage!.path, _pickedImage!.bytes);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Lost item posted successfully!'),
        backgroundColor: AppColors.success,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.reportLost),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : Colors.grey[100],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? Colors.white10 : Colors.grey[300]!,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: _pickedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(
                                _pickedImage!.bytes,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                              ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: GestureDetector(
                                  onTap: () => setState(() => _pickedImage = null),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close, color: Colors.white, size: 18),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : _buildImagePlaceholder(isDark),
                ),
              ),
              const SizedBox(height: 24),
              _buildLabel(AppStrings.itemName),
              TextFormField(
                controller: _titleController,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                decoration: _inputDecoration('e.g., iPhone 14 Pro'),
              ),
              const SizedBox(height: 16),
              _buildLabel(AppStrings.category),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: _inputDecoration(''),
                items: MockData.categories.keys.map((c) {
                  return DropdownMenuItem(value: c, child: Text(c));
                }).toList(),
                onChanged: (v) => setState(() => _selectedCategory = v!),
              ),
              const SizedBox(height: 16),
              _buildLabel(AppStrings.description),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                decoration: _inputDecoration('Describe your lost item'),
              ),
              const SizedBox(height: 16),
              _buildLabel(AppStrings.dateLost),
              GestureDetector(
                onTap: _selectDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today, size: 20, color: isDark ? Colors.white54 : AppColors.textSecondary),
                      const SizedBox(width: 12),
                      Text(
                        '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                        style: TextStyle(
                          color: isDark ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildLabel(AppStrings.locationLost),
              TextFormField(
                controller: _locationController,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                decoration: _inputDecoration('e.g., Central Park'),
              ),
              const SizedBox(height: 16),
              _buildLabel(AppStrings.city),
              TextFormField(
                controller: _cityController,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                decoration: _inputDecoration('e.g., New York'),
              ),
              const SizedBox(height: 16),
              _buildLabel(AppStrings.landmark),
              TextFormField(
                controller: _landmarkController,
                decoration: _inputDecoration('e.g., Near the fountain'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel(AppStrings.color),
                        TextFormField(
                          controller: _colorController,
                          decoration: _inputDecoration('e.g., Black'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel(AppStrings.brand),
                        TextFormField(
                          controller: _brandController,
                          decoration: _inputDecoration('e.g., Apple'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildLabel(AppStrings.identifyingDetails),
              TextFormField(
                controller: _identifyingController,
                maxLines: 2,
                decoration: _inputDecoration('Unique features, scratches, etc.'),
              ),
              const SizedBox(height: 16),
              _buildLabel(AppStrings.reward),
              TextFormField(
                controller: _rewardController,
                decoration: _inputDecoration('e.g., \$50'),
              ),
              const SizedBox(height: 16),
              _buildLabel(AppStrings.contactPreference),
              DropdownButtonFormField<String>(
                initialValue: _selectedContact,
                decoration: _inputDecoration(''),
                items: const [
                  DropdownMenuItem(value: 'App Message', child: Text('App Message')),
                  DropdownMenuItem(value: 'Phone', child: Text('Phone')),
                  DropdownMenuItem(value: 'Email', child: Text('Email')),
                ],
                onChanged: (v) => setState(() => _selectedContact = v!),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber, color: Colors.amber, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.privacyWarning,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.lost),
                  child: const Text(AppStrings.postLostItem, style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      hintText: hint,
      fillColor: isDark ? AppColors.darkSurface : Colors.grey[100],
    );
  }

  Widget _buildImagePlaceholder(bool isDark) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_a_photo_outlined, size: 40, color: isDark ? Colors.white24 : Colors.grey[400]),
        const SizedBox(height: 8),
        Text(
          'Tap to add image',
          style: TextStyle(
            color: isDark ? Colors.white38 : Colors.grey[500],
          ),
        ),
      ],
    );
  }
}
