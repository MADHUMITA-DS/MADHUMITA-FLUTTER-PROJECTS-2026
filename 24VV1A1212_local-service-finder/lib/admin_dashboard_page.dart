import 'package:flutter/material.dart';

import 'app_models.dart';
import 'database_service.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key, this.onLogout});
  final VoidCallback? onLogout;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  int _tab = 0;
  final List<Service> _managedServices = [...services];
  final Set<String> _inactiveServices = {};

  @override
  void initState() {
    super.initState();
    final records = DatabaseService.instance.serviceRecords;
    _managedServices
      ..clear()
      ..addAll(
        records.map(
          (record) => Service(
            record['name'] as String,
            Icons.miscellaneous_services_outlined,
            const Color(0xFFE8EEFA),
            '${record['count'] ?? 'New'}',
          ),
        ),
      );
    _inactiveServices.addAll(
      records
          .where((record) => record['active'] == false)
          .map((record) => record['name'] as String),
    );
  }

  void _addService() {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add a service'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Service name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                final name = controller.text.trim();
                setState(
                  () => _managedServices.add(
                    Service(
                      name,
                      Icons.miscellaneous_services_outlined,
                      const Color(0xFFE8EEFA),
                      'New',
                    ),
                  ),
                );
                await DatabaseService.instance.addService(name);
                if (!context.mounted) return;
              }
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    ).then((_) => controller.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Overview', 'Services', 'Providers'];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Admin ${titles[_tab]}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: widget.onLogout ?? () => Navigator.pop(context),
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      body: _tab == 0
          ? _overview()
          : _tab == 1
          ? _services()
          : _providers(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category),
            label: 'Services',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Providers',
          ),
        ],
      ),
    );
  }

  Widget _overview() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Good morning, Admin',
          style: Theme.of(
            context,
          ).textTheme.displaySmall?.copyWith(fontSize: 27),
        ),
        const SizedBox(height: 6),
        const Text('Keep the local service network healthy.'),
        const SizedBox(height: 23),
        Row(
          children: [
            _StatCard(
              label: 'Active services',
              value: '${_managedServices.length}',
              icon: Icons.category_outlined,
              color: const Color(0xFFE1F4EE),
            ),
            const SizedBox(width: 12),
            const _StatCard(
              label: 'Providers',
              value: '342',
              icon: Icons.groups_outlined,
              color: Color(0xFFFFF0D7),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: const [
            _StatCard(
              label: 'Bookings today',
              value: '86',
              icon: Icons.event_available_outlined,
              color: Color(0xFFE8EEFA),
            ),
            SizedBox(width: 12),
            _StatCard(
              label: 'Pending reviews',
              value: '12',
              icon: Icons.rate_review_outlined,
              color: Color(0xFFF5E7F5),
            ),
          ],
        ),
        const SizedBox(height: 27),
        const Text(
          'Quick actions',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 13),
        _ActionTile(
          icon: Icons.add_circle_outline,
          title: 'Add a service',
          subtitle: 'Create a new category for customers',
          onTap: _addService,
        ),
        _ActionTile(
          icon: Icons.verified_user_outlined,
          title: 'Review providers',
          subtitle: 'Approve profiles waiting for verification',
          onTap: () => setState(() => _tab = 2),
        ),
      ],
    );
  }

  Widget _services() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Service catalogue',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: _addService,
              icon: const Icon(Icons.add),
              label: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text('Manage what customers can book on SRAMIC.'),
        const SizedBox(height: 18),
        ..._managedServices.map(
          (service) => Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: service.color,
                child: Icon(service.icon, color: const Color(0xFF245552)),
              ),
              title: Text(
                service.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                service.count == 'New' ? 'Recently added' : service.count,
              ),
              trailing: Switch(
                value: !_inactiveServices.contains(service.name),
                onChanged: (active) async {
                  setState(() {
                    if (active) {
                      _inactiveServices.remove(service.name);
                    } else {
                      _inactiveServices.add(service.name);
                    }
                  });
                  await DatabaseService.instance.setServiceActive(
                    service.name,
                    active,
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _providers() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Provider approvals',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text('Review professionals joining the marketplace.'),
        const SizedBox(height: 18),
        ...providers.map(
          (provider) => Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(
                provider.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(provider.job),
              trailing: PopupMenuButton<String>(
                onSelected: (action) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${provider.name} ${action.toLowerCase()}.',
                      ),
                    ),
                  );
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'Approved',
                    child: Text('Approve provider'),
                  ),
                  PopupMenuItem(
                    value: 'Suspended',
                    child: Text('Suspend provider'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color,
            child: Icon(icon, size: 19, color: const Color(0xFF0C8F86)),
          ),
          const SizedBox(height: 12),
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF72807D)),
          ),
        ],
      ),
    ),
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: onTap,
      leading: const Icon(Icons.add_circle_outline, color: Color(0xFF0C8F86)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}
