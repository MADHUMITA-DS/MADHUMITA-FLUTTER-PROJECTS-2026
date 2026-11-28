import 'package:flutter/material.dart';

import 'app_models.dart';
import 'app_navigation.dart';
import 'auth_page.dart';
import 'database_service.dart';
import 'profile_page.dart';
import 'provider_details_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseService.instance.initialize();
  runApp(const SramicApp());
}

class SramicApp extends StatelessWidget {
  const SramicApp({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF17252A);
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'SRAMIC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F8F5),
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: const Color(0xFF13A89E),
              brightness: Brightness.light,
            ).copyWith(
              primary: const Color(0xFF0C8F86),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: ink,
            ),
        textTheme: const TextTheme(
          displaySmall: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
          ),
          headlineSmall: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
          titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          bodyLarge: TextStyle(fontSize: 15, height: 1.45),
          bodyMedium: TextStyle(fontSize: 13, height: 1.35),
          labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      home: AuthPage(
        customerPageBuilder: (onLogout) => Shell(onLogout: onLogout),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key, this.onLogout});
  final VoidCallback? onLogout;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _selectedIndex = 0;
  String _query = '';
  String _category = 'All';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectService(String name) {
    _searchController.text = name;
    setState(() {
      _query = name;
      _selectedIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(onServiceTap: _selectService, onSearch: _selectService),
      ExplorePage(
        query: _query,
        onQueryChanged: (value) => setState(() => _query = value),
        category: _category,
        onCategoryChanged: (value) => setState(() => _category = value),
      ),
      const SavedPage(),
      ProfilePage(onLogout: widget.onLogout),
    ];
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        height: 74,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        indicatorColor: const Color(0xFFD8F3ED),
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onServiceTap,
    required this.onSearch,
  });
  final ValueChanged<String> onServiceTap;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFF0C8F86),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.hub_outlined,
                color: Colors.white,
                size: 23,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'SRAMIC',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: () {},
              style: IconButton.styleFrom(backgroundColor: Colors.white),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
            const _Avatar(
              size: 38,
              url:
                  'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=100&q=80',
            ),
          ],
        ),
        const SizedBox(height: 27),
        Text(
          'Good morning, Alex',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: const Color(0xFF6D7B7B)),
        ),
        const SizedBox(height: 4),
        Text(
          'What can we help with?',
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: 18),
        _SearchBox(onSubmitted: onSearch),
        const SizedBox(height: 20),
        _HeroCard(onTap: () => onSearch('Home repair')),
        const SizedBox(height: 27),
        _SectionHeading(
          title: 'Browse services',
          action: 'See all',
          onTap: () => onSearch(''),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 129,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: services.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (_, index) => _ServiceCard(
              service: services[index],
              onTap: () => onServiceTap(services[index].name),
            ),
          ),
        ),
        const SizedBox(height: 27),
        _SectionHeading(
          title: 'Popular near you',
          action: 'View map',
          onTap: () {},
        ),
        const SizedBox(height: 14),
        ...providers
            .take(2)
            .map(
              (provider) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ProviderTile(
                  provider: provider,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProviderDetailsPage(provider: provider),
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class ExplorePage extends StatelessWidget {
  const ExplorePage({
    super.key,
    required this.query,
    required this.onQueryChanged,
    required this.category,
    required this.onCategoryChanged,
  });
  final String query;
  final ValueChanged<String> onQueryChanged;
  final String category;
  final ValueChanged<String> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    final filtered = providers.where((provider) {
      final matchesCategory =
          category == 'All' ||
          provider.job.toLowerCase().contains(category.toLowerCase()) ||
          provider.specialties
              .join(' ')
              .toLowerCase()
              .contains(category.toLowerCase());
      if (query.isEmpty) return matchesCategory;
      final text =
          '${provider.name} ${provider.job} ${provider.specialties.join(' ')}'
              .toLowerCase();
      return matchesCategory && text.contains(query.toLowerCase());
    }).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        Text('Explore', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 6),
        Text(
          'Find trusted people for every task.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: const Color(0xFF6D7B7B)),
        ),
        const SizedBox(height: 20),
        _SearchBox(
          initialValue: query,
          onChanged: onQueryChanged,
          onSubmitted: onQueryChanged,
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children:
                [
                      'All',
                      'Electrical',
                      'Cleaning',
                      'Pet care',
                      'Tutoring',
                      'Moving',
                    ]
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(item),
                          selected: category == item,
                          onSelected: (_) => onCategoryChanged(item),
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          query.isEmpty ? 'Recommended for you' : 'Results for “$query”',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text('No providers found. Try another search.'),
            ),
          )
        else
          ...filtered.map(
            (provider) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _ProviderTile(
                provider: provider,
                expanded: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProviderDetailsPage(provider: provider),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class SavedPage extends StatelessWidget {
  const SavedPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        Text('Saved', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 6),
        Text(
          'Your go-to local professionals.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: const Color(0xFF6D7B7B)),
        ),
        const SizedBox(height: 23),
        ...providers
            .take(2)
            .map(
              (provider) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _ProviderTile(
                  provider: provider,
                  expanded: true,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProviderDetailsPage(provider: provider),
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _SearchBox extends StatefulWidget {
  const _SearchBox({
    this.initialValue = '',
    this.onChanged,
    required this.onSubmitted,
  });
  final String initialValue;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  State<_SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<_SearchBox> {
  late final TextEditingController _controller;
  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search for a service...',
        prefixIcon: const Icon(Icons.search, color: Color(0xFF0C8F86)),
        suffixIcon: IconButton(
          onPressed: () {},
          icon: const Icon(Icons.tune, size: 20),
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 17),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 176,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF0C8F86), Color(0xFF176D67)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -25,
            child: _Orb(size: 150, color: Colors.white.withValues(alpha: .08)),
          ),
          Positioned(
            right: 15,
            bottom: -48,
            child: _Orb(size: 135, color: Colors.white.withValues(alpha: .08)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFC857),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'JUST IN',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF5F4300),
                      letterSpacing: .8,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your home,\nmade happier.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: onTap,
                  child: const Row(
                    children: [
                      Text(
                        'Find a pro today',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(width: 5),
                      Icon(Icons.arrow_forward, color: Colors.white, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Positioned(
            right: 28,
            bottom: 20,
            child: Icon(
              Icons.home_work_outlined,
              color: Colors.white54,
              size: 76,
            ),
          ),
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.size, required this.color});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.action,
    required this.onTap,
  });
  final String title;
  final String action;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const Spacer(),
        TextButton(
          onPressed: onTap,
          child: Text(
            action,
            style: const TextStyle(
              color: Color(0xFF0C8F86),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service, required this.onTap});
  final Service service;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 108,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: service.color,
              child: Icon(service.icon, color: const Color(0xFF245552)),
            ),
            const Spacer(),
            Text(
              service.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
            const SizedBox(height: 2),
            Text(
              service.count,
              style: const TextStyle(color: Color(0xFF879391), fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProviderTile extends StatelessWidget {
  const _ProviderTile({
    required this.provider,
    required this.onTap,
    this.expanded = false,
  });
  final Provider provider;
  final VoidCallback onTap;
  final bool expanded;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  'https://images.unsplash.com/${provider.image}?auto=format&fit=crop&w=180&q=80',
                  width: expanded ? 92 : 72,
                  height: expanded ? 92 : 72,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: expanded ? 92 : 72,
                    height: expanded ? 92 : 72,
                    color: const Color(0xFFE4F4EF),
                    child: const Icon(Icons.person, color: Color(0xFF0C8F86)),
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            provider.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(
                          Icons.bookmark_border,
                          color: Color(0xFF75817E),
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      provider.job,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF72807D),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFFB62B),
                          size: 16,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          provider.rating,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.location_on_outlined,
                          color: Color(0xFF82908C),
                          size: 15,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          provider.distance,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF72807D),
                          ),
                        ),
                        const Spacer(),
                        if (provider.tag == 'Available today')
                          Text(
                            provider.tag,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF0C8F86),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.size, required this.url});
  final double size;
  final String url;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          color: const Color(0xFFD8F3ED),
          child: Icon(
            Icons.person,
            color: const Color(0xFF0C8F86),
            size: size * .5,
          ),
        ),
      ),
    );
  }
}
