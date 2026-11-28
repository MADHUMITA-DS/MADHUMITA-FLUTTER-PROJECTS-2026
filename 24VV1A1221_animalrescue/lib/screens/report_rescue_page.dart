import 'package:flutter/material.dart';
import 'package:animalrescue/models/rescue_report.dart';
import 'package:animalrescue/screens/submission_success_page.dart';
import 'package:animalrescue/theme/app_colors.dart';

class ReportRescuePage extends StatefulWidget {
  const ReportRescuePage({required this.onSubmit, super.key});

  final Future<void> Function(RescueReport report) onSubmit;

  @override
  State<ReportRescuePage> createState() => _ReportRescuePageState();
}

class _ReportRescuePageState extends State<ReportRescuePage> {
  final _formKey = GlobalKey<FormState>();
  final _animalController = TextEditingController();
  final _locationController = TextEditingController();
  final _detailsController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _animalController.dispose();
    _locationController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final report = RescueReport(
      id: 'report-${DateTime.now().microsecondsSinceEpoch}',
      animalType: _animalController.text.trim(),
      location: _locationController.text.trim(),
      details: _detailsController.text.trim(),
      submittedAt: DateTime.now(),
    );
    setState(() => _isSubmitting = true);
    try {
      await widget.onSubmit(report);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const SubmissionSuccessPage(
            title: 'Report saved',
            message: 'Your report is saved on this device. It has not been sent to a rescue service. For immediate danger, contact local emergency or animal control services.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save the rescue report: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report an animal in need')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Help us get them to safety.',
                style: TextStyle(
                  color: appInk,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please share what you know. For immediate danger, contact your local emergency or animal control service.',
                style: TextStyle(color: appMuted, height: 1.45),
              ),
              const SizedBox(height: 22),
              TextFormField(
                key: const Key('report-animal'),
                controller: _animalController,
                decoration: const InputDecoration(
                  labelText: 'Animal type (if known)',
                  prefixIcon: Icon(Icons.pets_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please describe the animal'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('report-location'),
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please add a location'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('report-details'),
                controller: _detailsController,
                minLines: 4,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'What’s happening?',
                  alignLabelWithHint: true,
                ),
                validator: (value) => value == null || value.trim().length < 10
                    ? 'Please add a few details'
                    : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 54,
                child: FilledButton(
                  key: const Key('report-submit'),
                  onPressed: _isSubmitting ? null : _submit,
                  child: Text(
                    _isSubmitting ? 'Saving report…' : 'Save rescue report',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
