import 'package:flutter/material.dart';

import 'app_models.dart';
import 'database_service.dart';

class ProviderDetailsPage extends StatelessWidget {
  const ProviderDetailsPage({super.key, required this.provider});
  final Provider provider;

  void _showBookingSheet(BuildContext context) {
    final addressController = TextEditingController();
    final noteController = TextEditingController();
    DateTime? selectedDate;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            8,
            22,
            28 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Request ${provider.name}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Choose a preferred date and share a few details so the professional can prepare.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: addressController,
                  decoration: const InputDecoration(
                    labelText: 'Service address',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: sheetContext,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 60)),
                      initialDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (picked != null) {
                      setSheetState(() => selectedDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    selectedDate == null
                        ? 'Choose preferred date'
                        : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Describe the work (optional)',
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      if (addressController.text.trim().isEmpty ||
                          selectedDate == null) {
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Add an address and preferred date to continue.',
                            ),
                          ),
                        );
                        return;
                      }
                      await DatabaseService.instance.saveBooking(
                        provider: provider,
                        address: addressController.text.trim(),
                        date: selectedDate!,
                        note: noteController.text.trim(),
                      );
                      if (!sheetContext.mounted || !context.mounted) return;
                      Navigator.pop(sheetContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Request sent. The professional will respond shortly.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Send service request'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      addressController.dispose();
      noteController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Professional profile',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.share_outlined)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.bookmark_border)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: FilledButton.icon(
          onPressed: () => _showBookingSheet(context),
          icon: const Icon(Icons.calendar_month_outlined),
          label: const Text('Request a booking'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _ProfileHeader(provider: provider),
          const SizedBox(height: 18),
          Row(
            children: [
              _Metric(
                value: provider.rating,
                label: 'Rating',
                icon: Icons.star_rounded,
                color: const Color(0xFFFFB62B),
              ),
              const SizedBox(width: 10),
              _Metric(
                value: '${provider.reviewCount}',
                label: 'Reviews',
                icon: Icons.rate_review_outlined,
                color: const Color(0xFF0C8F86),
              ),
              const SizedBox(width: 10),
              _Metric(
                value: provider.distance,
                label: 'Distance',
                icon: Icons.location_on_outlined,
                color: const Color(0xFF6D7BC4),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _SectionTitle(title: 'Availability', action: provider.availability),
          const SizedBox(height: 12),
          _AvailabilityCard(provider: provider),
          const SizedBox(height: 24),
          _SectionTitle(title: 'Services offered'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: provider.specialties
                .map(
                  (item) => Chip(
                    avatar: const Icon(
                      Icons.check_circle_outline,
                      size: 16,
                      color: Color(0xFF0C8F86),
                    ),
                    label: Text(item),
                    backgroundColor: const Color(0xFFEAF6F2),
                    side: BorderSide.none,
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 24),
          _SectionTitle(title: 'About this professional'),
          const SizedBox(height: 10),
          Text(
            '${provider.name} is a trusted local professional serving your area. '
            'They bring reliable workmanship, clear communication, and a commitment to leaving every customer happy.',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: const Color(0xFF5F6F6C)),
          ),
          const SizedBox(height: 18),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFEAF6F2),
              child: Icon(Icons.bolt_outlined, color: Color(0xFF0C8F86)),
            ),
            title: Text(
              provider.responseTime,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Fast responses help you plan with confidence',
            ),
          ),
          const SizedBox(height: 14),
          _RatingBreakdown(provider: provider),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Message professional'),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.provider});
  final Provider provider;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.network(
          'https://images.unsplash.com/${provider.image}?auto=format&fit=crop&w=240&q=80',
          width: 108,
          height: 108,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            width: 108,
            height: 108,
            color: const Color(0xFFD8F3ED),
            child: const Icon(Icons.person, size: 48, color: Color(0xFF0C8F86)),
          ),
        ),
      ),
      const SizedBox(width: 15),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    provider.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const Icon(Icons.verified, color: Color(0xFF0C8F86), size: 20),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              provider.job,
              style: const TextStyle(color: Color(0xFF72807D)),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: provider.tag == 'Available today'
                    ? const Color(0xFFE5F6EB)
                    : const Color(0xFFFFF1D9),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                provider.tag,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF24694B),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(height: 5),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: Color(0xFF72807D)),
          ),
        ],
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.action});
  final String title;
  final String? action;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      if (action != null) ...[
        const Spacer(),
        Text(
          action!,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF0C8F86),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ],
  );
}

class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({required this.provider});
  final Provider provider;
  @override
  Widget build(BuildContext context) {
    final days = ['Today', 'Tue', 'Wed', 'Thu', 'Fri'];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: days
                .map(
                  (day) => Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: day == 'Today'
                            ? const Color(0xFF0C8F86)
                            : const Color(0xFFF1F5F3),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(
                        day,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: day == 'Today'
                              ? Colors.white
                              : const Color(0xFF65736F),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: const [
              Icon(Icons.schedule_outlined, size: 18, color: Color(0xFF0C8F86)),
              SizedBox(width: 8),
              Text(
                '9:00 AM - 6:00 PM',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              Spacer(),
              Text(
                'Open hours',
                style: TextStyle(fontSize: 12, color: Color(0xFF72807D)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RatingBreakdown extends StatelessWidget {
  const _RatingBreakdown({required this.provider});
  final Provider provider;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Customer ratings',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              provider.rating,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.star, color: Color(0xFFFFB62B), size: 16),
                    Icon(Icons.star, color: Color(0xFFFFB62B), size: 16),
                    Icon(Icons.star, color: Color(0xFFFFB62B), size: 16),
                    Icon(Icons.star, color: Color(0xFFFFB62B), size: 16),
                    Icon(Icons.star, color: Color(0xFFFFB62B), size: 16),
                  ],
                ),
                Text(
                  '${provider.reviewCount} verified reviews',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF72807D),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}
