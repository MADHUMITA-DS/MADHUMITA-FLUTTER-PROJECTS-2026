import 'package:flutter/material.dart';

import 'app_navigation.dart';
import 'admin_dashboard_page.dart';
import 'database_service.dart';
import 'provider_dashboard_page.dart';

enum AccountRole { customer, admin, provider }

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.customerPageBuilder});
  final Widget Function(VoidCallback onLogout) customerPageBuilder;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool _isRegistering = false;
  bool _hidePassword = true;
  AccountRole _role = AccountRole.customer;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final email = _emailController.text.trim();
    if (email.isNotEmpty) {
      await DatabaseService.instance.saveUser(
        name: _nameController.text.trim().isEmpty
            ? 'SRAMIC user'
            : _nameController.text.trim(),
        email: email,
        role: _role.name,
      );
    }
    if (!mounted) return;
    if (_role == AccountRole.customer) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => widget.customerPageBuilder(_logout),
        ),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => _role == AccountRole.admin
            ? AdminDashboardPage(onLogout: _logout)
            : ProviderDashboardPage(
                name: _nameController.text.trim().isEmpty
                    ? 'Service provider'
                    : _nameController.text.trim(),
                onLogout: _logout,
              ),
      ),
    );
  }

  void _logout() {
    appNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) =>
            AuthPage(customerPageBuilder: widget.customerPageBuilder),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 470),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0C8F86),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: const Icon(
                        Icons.hub_outlined,
                        color: Colors.white,
                        size: 31,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      'SRAMIC',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        letterSpacing: 2.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 34),
                  Text(
                    _isRegistering ? 'Create your account' : 'Welcome back',
                    style: theme.textTheme.displaySmall?.copyWith(fontSize: 28),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isRegistering
                        ? 'Join your local service community.'
                        : 'Find trusted local experts in a few taps.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: const Color(0xFF6D7B7B),
                    ),
                  ),
                  const SizedBox(height: 25),
                  SegmentedButton<AccountRole>(
                    segments: const [
                      ButtonSegment(
                        value: AccountRole.customer,
                        label: Text('Customer'),
                        icon: Icon(Icons.person_outline),
                      ),
                      ButtonSegment(
                        value: AccountRole.provider,
                        label: Text('Provider'),
                        icon: Icon(Icons.build_outlined),
                      ),
                      ButtonSegment(
                        value: AccountRole.admin,
                        label: Text('Admin'),
                        icon: Icon(Icons.admin_panel_settings_outlined),
                      ),
                    ],
                    selected: {_role},
                    onSelectionChanged: (roles) =>
                        setState(() => _role = roles.first),
                    showSelectedIcon: false,
                  ),
                  const SizedBox(height: 20),
                  if (_isRegistering)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: TextField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                    ),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                  ),
                  const SizedBox(height: 13),
                  TextField(
                    controller: _passwordController,
                    obscureText: _hidePassword,
                    onSubmitted: (_) => _continue(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _hidePassword = !_hidePassword),
                        icon: Icon(
                          _hidePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _continue,
                      child: Text(
                        _isRegistering ? 'Create account' : 'Continue',
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: TextButton(
                      onPressed: () =>
                          setState(() => _isRegistering = !_isRegistering),
                      child: Text(
                        _isRegistering
                            ? 'Already have an account? Sign in'
                            : 'New to SRAMIC? Create an account',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'Demo access: choose Admin or Provider above to preview their dashboard.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF84918E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
