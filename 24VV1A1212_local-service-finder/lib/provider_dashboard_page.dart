import 'package:flutter/material.dart';

import 'database_service.dart';

class ProviderDashboardPage extends StatefulWidget {
  const ProviderDashboardPage({super.key, required this.name, this.onLogout});
  final String name;
  final VoidCallback? onLogout;

  @override
  State<ProviderDashboardPage> createState() => _ProviderDashboardPageState();
}

class _ProviderDashboardPageState extends State<ProviderDashboardPage> {
  @override
  Widget build(BuildContext context) {
    final requests = DatabaseService.instance.bookingRecords
        .where((booking) => booking['status'] == 'Requested')
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Provider dashboard',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: widget.onLogout ?? () => Navigator.pop(context),
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFF173B3D), Color(0xFF0C8F86)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.verified_outlined,
                  color: Color(0xFFFFC857),
                  size: 29,
                ),
                SizedBox(height: 16),
                Text(
                  'Welcome, ${widget.name}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Your profile is live and visible to local customers.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _ProviderStat(value: '${requests.length}', label: 'New requests'),
              SizedBox(width: 12),
              _ProviderStat(value: '4.9', label: 'Your rating'),
              SizedBox(width: 12),
              _ProviderStat(value: '92%', label: 'Response rate'),
            ],
          ),
          const SizedBox(height: 27),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Service requests',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(onPressed: () {}, child: const Text('View all')),
            ],
          ),
          if (requests.isEmpty)
            Card(
              child: ListTile(
                leading: Icon(Icons.inbox_outlined),
                title: Text('No new requests'),
                subtitle: Text('New customer requests will appear here.'),
              ),
            )
          else
            ...requests.map(
              (request) => _RequestCard(
                name: request['customer'] as String? ?? 'Customer',
                service: request['service'] as String? ?? 'Service request',
                location:
                    request['address'] as String? ?? 'Address not provided',
                time: _formatDate(request['date'] as String?),
                onAccept: () => _updateRequest(request, 'Accepted'),
                onDecline: () => _updateRequest(request, 'Declined'),
              ),
            ),
          const SizedBox(height: 15),
          const Text(
            'Your services',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Color(0xFFFFE6B8),
                child: Icon(
                  Icons.electrical_services_outlined,
                  color: Color(0xFF245552),
                ),
              ),
              title: Text(
                'Electrical service',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('Repairs, wiring and installations'),
              trailing: IconButton(
                onPressed: () => _editService('Electrical service'),
                icon: const Icon(Icons.edit_outlined),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Color(0xFFE9F5F1),
                child: Icon(Icons.handyman_outlined, color: Color(0xFF245552)),
              ),
              title: Text(
                'Home repair',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('General maintenance and repairs'),
              trailing: IconButton(
                onPressed: () => _editService('Home repair'),
                icon: const Icon(Icons.edit_outlined),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? value) {
    if (value == null) return 'Date not selected';
    final date = DateTime.tryParse(value);
    return date == null
        ? 'Date not selected'
        : '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _editService(String serviceName) async {
    final controller = TextEditingController(text: serviceName);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit service'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Service name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${controller.text.trim()} saved successfully.',
                  ),
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _updateRequest(
    Map<String, dynamic> request,
    String status,
  ) async {
    final id = request['id'];
    if (id == null) return;
    await DatabaseService.instance.updateBookingStatus(id, status);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Request $status'.toLowerCase())));
  }
}

class _ProviderStat extends StatelessWidget {
  const _ProviderStat({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: const Color(0xFF0C8F86)),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, color: Color(0xFF72807D)),
          ),
        ],
      ),
    ),
  );
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.name,
    required this.service,
    required this.location,
    required this.time,
    required this.onAccept,
    required this.onDecline,
  });
  final String name;
  final String service;
  final String location;
  final String time;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFE4F4EF),
                child: Icon(Icons.person_outline, color: Color(0xFF0C8F86)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      service,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF72807D),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: onDecline,
                          child: const Text('Decline'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: onAccept,
                          child: const Text('Accept'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: Color(0xFF72807D),
              ),
              const SizedBox(width: 4),
              Text(location, style: const TextStyle(fontSize: 12)),
              const SizedBox(width: 14),
              const Icon(
                Icons.schedule_outlined,
                size: 16,
                color: Color(0xFF72807D),
              ),
              const SizedBox(width: 4),
              Text(time, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ],
      ),
    ),
  );
}
