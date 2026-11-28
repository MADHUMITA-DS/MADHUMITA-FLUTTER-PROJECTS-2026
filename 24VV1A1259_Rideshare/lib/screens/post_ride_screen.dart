import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/location_selection.dart';
import '../models/ride.dart';
import '../services/session_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/location_picker.dart';

class PostRideScreen extends StatefulWidget {
  final Ride? ride;

  const PostRideScreen({super.key, this.ride});

  bool get isEditing => ride != null;

  @override
  State<PostRideScreen> createState() => _PostRideScreenState();
}

class _PostRideScreenState extends State<PostRideScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _driverNameController;
  late final TextEditingController _vehicleController;
  late final TextEditingController _fromController;
  late final TextEditingController _toController;
  late final TextEditingController _dateController;
  late final TextEditingController _timeController;
  late final TextEditingController _ratingController;
  late final TextEditingController _seatsController;
  late final TextEditingController _priceController;
  bool _isSaving = false;
  LocationSelection? _fromSelection;
  LocationSelection? _toSelection;

  @override
  void initState() {
    super.initState();
    final ride = widget.ride;
    _driverNameController = TextEditingController(text: ride?.driverName);
    _vehicleController = TextEditingController(text: ride?.vehicle);
    _fromController = TextEditingController(text: ride?.fromLocation);
    _toController = TextEditingController(text: ride?.toLocation);
    if (ride?.fromLatitude != null && ride?.fromLongitude != null) {
      _fromSelection = LocationSelection(
        address: ride!.fromLocation,
        latitude: ride.fromLatitude!,
        longitude: ride.fromLongitude!,
      );
    }
    if (ride?.toLatitude != null && ride?.toLongitude != null) {
      _toSelection = LocationSelection(
        address: ride!.toLocation,
        latitude: ride.toLatitude!,
        longitude: ride.toLongitude!,
      );
    }
    _dateController = TextEditingController(text: ride?.date);
    _timeController = TextEditingController(text: ride?.time);
    _ratingController = TextEditingController(text: ride?.rating.toString());
    _seatsController = TextEditingController(
      text: ride?.seatsAvailable.toString(),
    );
    _priceController = TextEditingController(text: ride?.price.toString());
    _loadSavedVehicle();
  }

  Future<void> _loadSavedVehicle() async {
    if (widget.ride != null) return;
    final vehicle = await DatabaseHelper.instance.getVehicle();
    if (!mounted || vehicle == null) return;
    _vehicleController.text =
        '${vehicle['type']} ${vehicle['model']} · ${vehicle['color']}';
  }

  @override
  void dispose() {
    _driverNameController.dispose();
    _vehicleController.dispose();
    _fromController.dispose();
    _toController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _ratingController.dispose();
    _seatsController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _saveRide() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final ride = Ride(
      id: widget.ride?.id,
      userId: widget.ride?.userId ?? SessionController.instance.userId!,
      driverName: _driverNameController.text.trim(),
      rating: double.parse(_ratingController.text.trim()),
      vehicle: _vehicleController.text.trim(),
      fromLocation: _fromController.text.trim(),
      toLocation: _toController.text.trim(),
      fromLatitude: _fromSelection?.latitude ?? widget.ride?.fromLatitude,
      fromLongitude: _fromSelection?.longitude ?? widget.ride?.fromLongitude,
      toLatitude: _toSelection?.latitude ?? widget.ride?.toLatitude,
      toLongitude: _toSelection?.longitude ?? widget.ride?.toLongitude,
      date: _dateController.text.trim(),
      time: _timeController.text.trim(),
      seatsAvailable: int.parse(_seatsController.text.trim()),
      price: double.parse(_priceController.text.trim()),
    );

    try {
      if (widget.isEditing) {
        await DatabaseHelper.instance.updateRide(ride);
      } else {
        await DatabaseHelper.instance.insertRide(ride);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save this ride: $error')),
      );
    }
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: DateTime.now(),
    );
    if (!mounted || selected == null) return;
    _dateController.text =
        '${selected.year.toString().padLeft(4, '0')}-'
        '${selected.month.toString().padLeft(2, '0')}-'
        '${selected.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (!mounted || selected == null) return;
    _timeController.text = selected.format(context);
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    return null;
  }

  String? _positiveNumber(String? value, {bool decimal = false}) {
    final requiredError = _required(value);
    if (requiredError != null) return requiredError;
    final parsed = decimal
        ? double.tryParse(value!.trim())
        : int.tryParse(value!.trim());
    if (parsed == null || parsed <= 0) return 'Enter a positive number';
    return null;
  }

  Widget _textField(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        readOnly: onTap != null,
        onTap: onTap,
        validator: validator ?? _required,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Ride' : 'Post a Ride'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              widget.isEditing
                  ? 'Update the details of your ride.'
                  : 'Share your route and make space for someone heading your way.',
              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(Icons.alt_route_rounded, color: AppColors.accent),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Offer a clear route and give riders the details they need.',
                      style: TextStyle(color: AppColors.textDark, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const _FormSectionLabel('Your ride'),
            _textField('Driver name', _driverNameController),
            _textField('Vehicle', _vehicleController),
            const _FormSectionLabel('Route and schedule'),
            _textField('Leaving from', _fromController, onTap: _pickFrom),
            _textField('Going to', _toController, onTap: _pickTo),
            _textField('Date', _dateController, onTap: _pickDate),
            _textField('Time', _timeController, onTap: _pickTime),
            const _FormSectionLabel('Seats and price'),
            _textField(
              'Rating',
              _ratingController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) => _positiveNumber(value, decimal: true),
            ),
            _textField(
              'Seats available',
              _seatsController,
              keyboardType: TextInputType.number,
              validator: _positiveNumber,
            ),
            _textField(
              'Price per seat',
              _priceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) => _positiveNumber(value, decimal: true),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveRide,
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.isEditing ? 'Save Changes' : 'Post Ride'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFrom() async {
    final value = await LocationPicker.pick(
      context,
      actionLabel: 'Confirm pickup',
      initialSelection: _fromSelection,
    );
    if (mounted && value != null) {
      setState(() {
        _fromSelection = value;
        _fromController.text = value.address;
      });
    }
  }

  Future<void> _pickTo() async {
    final value = await LocationPicker.pick(
      context,
      actionLabel: 'Confirm drop-off',
      initialSelection: _toSelection,
    );
    if (mounted && value != null) {
      setState(() {
        _toSelection = value;
        _toController.text = value.address;
      });
    }
  }
}

class _FormSectionLabel extends StatelessWidget {
  final String text;

  const _FormSectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }
}
