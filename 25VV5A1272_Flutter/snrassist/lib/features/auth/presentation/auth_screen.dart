import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/enums.dart';
import '../../../providers/auth_controller.dart';
import '../../caregiver/presentation/caregiver_dashboard.dart';
import '../../senior/presentation/senior_dashboard.dart';

enum _AuthMode { signIn, createAccount }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, required this.selectedRole});

  final UserRole selectedRole;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen>
    with TickerProviderStateMixin {
  /// One-shot screen entrance.
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..forward();

  /// Slow ambient drift for the background shapes.
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);

  final _formKey = GlobalKey<FormState>();
  final _seniorSignInKey = GlobalKey<FormState>();
  final _seniorFormKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  final _seniorNameController = TextEditingController();
  final _seniorEmailController = TextEditingController();
  final _seniorPasswordController = TextEditingController();
  final _seniorConfirmPasswordController = TextEditingController();
  final _caregiverPasswordController = TextEditingController();

  _AuthMode _mode = _AuthMode.createAccount;
  bool _addingAnotherSenior = false;

  @override
  void dispose() {
    _enter.dispose();
    _ambient.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _seniorNameController.dispose();
    _seniorEmailController.dispose();
    _seniorPasswordController.dispose();
    _seniorConfirmPasswordController.dispose();
    _caregiverPasswordController.dispose();
    super.dispose();
  }

  bool get _isSenior => widget.selectedRole == UserRole.senior;

  Future<void> _submitAuth(AuthController controller) async {
    FocusScope.of(context).unfocus();
    final key = _isSenior ? _seniorSignInKey : _formKey;
    if (!(key.currentState?.validate() ?? false)) return;

    if (_isSenior) {
      await controller.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      _redirectOnSuccess(controller, UserRole.senior);
      return;
    }

    if (_mode == _AuthMode.createAccount) {
      await controller.createAccount(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        role: UserRole.caregiver,
      );
      _redirectOnSuccess(controller, UserRole.caregiver);
    } else {
      await controller.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      _redirectOnSuccess(controller, UserRole.caregiver);
    }
  }

  /// After a successful sign-in/creation, jump straight to the next screen:
  /// seniors go to their home dashboard; caregivers go to the dashboard once
  /// they have linked a senior, otherwise the "add your senior" screen shows.
  void _redirectOnSuccess(AuthController controller, UserRole role) {
    if (!mounted) return;
    final state = ref.read(authControllerProvider);
    if (!state.isAuthenticated || state.message != null) return;
    if (role == UserRole.caregiver && state.profile!.linkedUids.isEmpty) {
      return;
    }
    _continueToDashboard(role);
  }

  Future<void> _addSenior(AuthController controller) async {
    FocusScope.of(context).unfocus();
    if (!(_seniorFormKey.currentState?.validate() ?? false)) return;
    await controller.createSeniorForCaregiver(
      seniorName: _seniorNameController.text,
      seniorEmail: _seniorEmailController.text,
      seniorPassword: _seniorPasswordController.text,
      caregiverPassword: _caregiverPasswordController.text,
    );
    if (mounted && ref.read(authControllerProvider).info != null) {
      setState(() => _addingAnotherSenior = false);
    }
  }

  void _continueToDashboard(UserRole role) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => role == UserRole.senior
            ? const SeniorDashboard()
            : const CaregiverDashboard(),
      ),
      (_) => false,
    );
  }

  String _bodyKeyFor(AuthState state) {
    if (state.isAuthenticated) {
      return _isSenior ? 'seniorReady' : 'caregiverHub';
    }
    return _isSenior ? 'seniorSignIn' : 'caregiverAuth';
  }

  Widget _buildCurrentBody(
    BuildContext context,
    AuthController controller,
    AuthState state,
  ) {
    if (state.isAuthenticated) {
      return _isSenior
          ? _buildSeniorReady(context)
          : _buildCaregiverHub(context, controller, state);
    }
    if (_isSenior) {
      return _buildSeniorSignIn(context, controller, state);
    }
    return _buildCaregiverAuth(context, controller, state);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final controller = ref.read(authControllerProvider.notifier);

    final bodyKey = _bodyKeyFor(authState);
    final body = KeyedSubtree(
      key: ValueKey(bodyKey),
      child: _buildCurrentBody(context, controller, authState),
    );

    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundTint,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: AppColors.deepSlateBlue,
            size: 26.sp,
          ),
          onPressed: authState.isLoading
              ? null
              : () {
                  controller.clearFeedback();
                  Navigator.of(context).pop();
                },
        ),
      ),
      body: Stack(
        children: [
          _buildDecorations(),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 32.h),
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: _enter,
                  curve: Curves.easeOutCubic,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 380),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeOut,
                  layoutBuilder: (currentChild, previousChildren) {
                    return Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        ...previousChildren,
                        ?currentChild,
                      ],
                    );
                  },
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.03),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                        child: child,
                      ),
                    );
                  },
                  child: body,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDecorations() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _ambient,
          builder: (context, _) {
            final drift = (_ambient.value - 0.5) * 14;
            return Stack(
              children: [
                Positioned(
                  top: -120.h + drift,
                  right: -80.w - drift,
                  child: _decorBlob(
                    260.w,
                    AppColors.primaryBlue.withValues(alpha: 0.05),
                  ),
                ),
                Positioned(
                  bottom: -140.h + drift,
                  left: -100.w + drift,
                  child: _decorBlob(
                    240.w,
                    AppColors.accentOrange.withValues(alpha: 0.04),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _decorBlob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }

  // ---------- Senior: sign in only ----------

  Widget _buildSeniorSignIn(
    BuildContext context,
    AuthController controller,
    AuthState authState,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        SizedBox(height: 28.h),
        Text(
          'Welcome back',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        SizedBox(height: 8.h),
        Text(
          'A family member set up your account for you. Just sign in.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                height: 1.4,
              ),
        ),
        SizedBox(height: 20.h),
        _buildInfoCard(
          icon: Icons.family_restroom_rounded,
          color: AppColors.primaryBlue,
          text: 'No account yet? Ask a family member to create one for you '
              'from their app — it takes under a minute.',
        ),
        SizedBox(height: 20.h),
        Form(
          key: _seniorSignInKey,
          child: Column(
            children: [
              _buildTextField(
                controller: _emailController,
                label: 'Email Address',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final isValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                      .hasMatch(v ?? '');
                  return isValid ? null : 'Enter your email address.';
                },
              ),
              SizedBox(height: 16.h),
              _buildTextField(
                controller: _passwordController,
                label: 'Password',
                icon: Icons.lock_outline_rounded,
                obscure: true,
                textInputAction: TextInputAction.done,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Enter your password.' : null,
              ),
            ],
          ),
        ),
        if (authState.message != null) ...[
          SizedBox(height: 16.h),
          _buildBanner(context, authState.message!, isError: true),
        ],
        SizedBox(height: 24.h),
        ElevatedButton.icon(
          onPressed: authState.isLoading ? null : () => _submitAuth(controller),
          icon: authState.isLoading
              ? _loadingIndicator()
              : Icon(Icons.login_rounded, size: 22.sp),
          label: Text(
            authState.isLoading ? 'Signing in…' : 'Sign In',
          ),
        ),
      ],
    );
  }

  // ---------- Senior: ready ----------

  Widget _buildSeniorReady(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        SizedBox(height: 40.h),
        _buildSuccessHeader(
          title: 'Welcome, ${authState.profile?.name}!',
          subtitle: 'Your family is looking out for you.',
        ),
        SizedBox(height: 20.h),
        _buildInfoCard(
          icon: Icons.check_circle_rounded,
          color: AppColors.successGreen,
          text: 'You are all set. Your caregiver can now see your meds, '
              'location and battery so they can help you stay safe.',
        ),
        if (authState.message != null) ...[
          SizedBox(height: 16.h),
          _buildBanner(context, authState.message!, isError: true),
        ],
        SizedBox(height: 28.h),
        ElevatedButton.icon(
          onPressed: () => _continueToDashboard(UserRole.senior),
          icon: Icon(Icons.home_outlined, size: 22.sp),
          label: const Text('Continue to my Home'),
        ),
      ],
    );
  }

  // ---------- Caregiver: create / sign in ----------

  Widget _buildCaregiverAuth(
    BuildContext context,
    AuthController controller,
    AuthState authState,
  ) {
    final isCreate = _mode == _AuthMode.createAccount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        SizedBox(height: 28.h),
        Text(
          'Create your family circle',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        SizedBox(height: 8.h),
        Text(
          'Set up your account, then add your senior so you can look '
          'after them from here.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                height: 1.4,
              ),
        ),
        SizedBox(height: 24.h),
        _buildModeSwitcher(authState.isLoading),
        SizedBox(height: 24.h),
        Form(
          key: _formKey,
          child: Column(
            children: [
              if (isCreate) ...[
                _buildTextField(
                  controller: _nameController,
                  label: 'Your Full Name',
                  icon: Icons.person_outline_rounded,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Please enter your name.'
                      : null,
                ),
                SizedBox(height: 16.h),
              ],
              _buildTextField(
                controller: _emailController,
                label: 'Your Email',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: _emailValidator,
              ),
              SizedBox(height: 16.h),
              _buildTextField(
                controller: _passwordController,
                label: 'Password',
                icon: Icons.lock_outline_rounded,
                obscure: true,
                textInputAction:
                    isCreate ? TextInputAction.next : TextInputAction.done,
                validator: (v) => (v == null || v.length < 6)
                    ? 'Password must be at least 6 characters.'
                    : null,
              ),
              if (isCreate) ...[
                SizedBox(height: 16.h),
                _buildTextField(
                  controller: _confirmController,
                  label: 'Confirm Password',
                  icon: Icons.lock_rounded,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) => v != _passwordController.text
                      ? 'Passwords do not match.'
                      : null,
                ),
              ],
            ],
          ),
        ),
        if (authState.message != null) ...[
          SizedBox(height: 16.h),
          _buildBanner(context, authState.message!, isError: true),
        ],
        SizedBox(height: 24.h),
        ElevatedButton.icon(
          onPressed: authState.isLoading ? null : () => _submitAuth(controller),
          icon: authState.isLoading
              ? _loadingIndicator()
              : Icon(
                  isCreate
                      ? Icons.person_add_alt_1_rounded
                      : Icons.login_rounded,
                  size: 22.sp,
                ),
          label: Text(
            authState.isLoading
                ? 'Please wait…'
                : (isCreate ? 'Create Account' : 'Sign In'),
          ),
        ),
      ],
    );
  }

  // ---------- Caregiver: add senior & link ----------

  Widget _buildCaregiverHub(
    BuildContext context,
    AuthController controller,
    AuthState authState,
  ) {
    final profile = authState.profile!;
    final hasSenior = profile.linkedUids.isNotEmpty;
    final showForm = !hasSenior || _addingAnotherSenior;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        SizedBox(height: 40.h),
        _buildSuccessHeader(
          title: 'Welcome, ${profile.name}!',
          subtitle: hasSenior
              ? 'You are connected to your senior.'
              : 'Let\u2019s add the person you care for.',
        ),
        SizedBox(height: 20.h),
        if (showForm)
          _buildAddSeniorForm(context, controller, authState)
        else ...[
          _buildBanner(
            context,
            'You\u2019re linked. You\u2019ll see your senior\u2019s battery, '
            'location and medication updates here.',
            isError: false,
          ),
          SizedBox(height: 12.h),
          TextButton.icon(
            onPressed: () => setState(() => _addingAnotherSenior = true),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
            label: const Text('Add another senior'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryBlue,
              minimumSize: Size(double.infinity, 56.h),
            ),
          ),
        ],
        if (authState.info != null) ...[
          SizedBox(height: 16.h),
          _buildBanner(context, authState.info!, isError: false),
        ],
        if (authState.message != null) ...[
          SizedBox(height: 16.h),
          _buildBanner(context, authState.message!, isError: true),
        ],
        SizedBox(height: 28.h),
        ElevatedButton.icon(
          onPressed: () => _continueToDashboard(UserRole.caregiver),
          icon: Icon(Icons.home_outlined, size: 22.sp),
          label: const Text('Continue to my Dashboard'),
        ),
      ],
    );
  }

  Widget _buildAddSeniorForm(
    BuildContext context,
    AuthController controller,
    AuthState authState,
  ) {
    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.self_improvement_rounded,
                size: 24.sp,
                color: AppColors.primaryBlue,
              ),
              SizedBox(width: 10.w),
              Text(
                'Add your senior',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepSlateBlue,
                    ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            'We\u2019ll create their sign-in account and link them to you '
            'automatically.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
                  height: 1.4,
                ),
          ),
          SizedBox(height: 16.h),
          Form(
            key: _seniorFormKey,
            child: Column(
              children: [
                _buildTextField(
                  controller: _seniorNameController,
                  label: 'Senior\u2019s Name',
                  icon: Icons.badge_outlined,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter their name.'
                      : null,
                ),
                SizedBox(height: 14.h),
                _buildTextField(
                  controller: _seniorEmailController,
                  label: 'Senior\u2019s Email',
                  icon: Icons.alternate_email_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: _emailValidator,
                ),
                SizedBox(height: 14.h),
                _buildTextField(
                  controller: _seniorPasswordController,
                  label: 'Temporary Password',
                  icon: Icons.key_rounded,
                  obscure: true,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.length < 6)
                      ? 'Password must be at least 6 characters.'
                      : null,
                ),
                SizedBox(height: 14.h),
                _buildTextField(
                  controller: _seniorConfirmPasswordController,
                  label: 'Confirm Temporary Password',
                  icon: Icons.key_outlined,
                  obscure: true,
                  textInputAction: TextInputAction.next,
                  validator: (v) => v != _seniorPasswordController.text
                      ? 'Passwords do not match.'
                      : null,
                ),
                SizedBox(height: 14.h),
                _buildTextField(
                  controller: _caregiverPasswordController,
                  label: 'Confirm Your Password',
                  icon: Icons.verified_user_outlined,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Enter to confirm.' : null,
                ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Why confirm your password? It\u2019s a one-time security check so '
            'only you can add a senior to your circle.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.deepSlateBlue.withValues(alpha: 0.5),
                  height: 1.4,
                ),
          ),
          SizedBox(height: 16.h),
          FilledButton.icon(
            onPressed:
                authState.isLoading ? null : () => _addSenior(controller),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              minimumSize: Size(double.infinity, 56.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            icon: authState.isLoading
                ? _loadingIndicator()
                : Icon(Icons.link_rounded, size: 22.sp),
            label: Text(
              authState.isLoading ? 'Linking…' : 'Create Account & Link',
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Shared widgets ----------

  Widget _buildModeSwitcher(bool isLoading) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        children: [
          _ModeButton(
            label: 'Sign In',
            selected: _mode == _AuthMode.signIn,
            onTap: isLoading
                ? null
                : () => setState(() => _mode = _AuthMode.signIn),
          ),
          _ModeButton(
            label: 'Create Account',
            selected: _mode == _AuthMode.createAccount,
            onTap: isLoading
                ? null
                : () => setState(() => _mode = _AuthMode.createAccount),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessHeader({
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 40.sp,
              color: AppColors.successGreen,
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                height: 1.4,
              ),
        ),
      ],
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24.sp, color: color),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.deepSlateBlue.withValues(alpha: 0.85),
                    height: 1.45,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBanner(BuildContext context, String text,
      {required bool isError}) {
    final color = isError ? AppColors.urgentRed : AppColors.successGreen;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline,
            size: 22.sp,
            color: color,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isError ? AppColors.urgentRed : AppColors.successGreen,
                    height: 1.4,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadingIndicator() {
    return SizedBox(
      width: 20.r,
      height: 20.r,
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        color: Colors.white,
      ),
    );
  }

  String? _emailValidator(String? v) {
    final isValid =
        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v ?? '');
    return isValid ? null : 'Enter a valid email address.';
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    TextInputAction textInputAction = TextInputAction.next,
    bool obscure = false,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      style: TextStyle(fontSize: 16.sp, color: AppColors.deepSlateBlue),
      decoration: _inputDecoration(label: label, icon: icon),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 22.sp, color: AppColors.primaryBlue),
      filled: true,
      fillColor: AppColors.cardSurface,
      labelStyle: TextStyle(fontSize: 15.sp, color: AppColors.deepSlateBlue),
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.h),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.r),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.r),
        borderSide: BorderSide(color: AppColors.primaryBlue, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.r),
        borderSide: BorderSide(color: AppColors.urgentRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.r),
        borderSide: BorderSide(color: AppColors.urgentRed, width: 1.6),
      ),
    );
  }

  Widget _buildHeader() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Image.asset(
        AppConstants.logoAsset,
        width: 68.w,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(vertical: 14.h),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: selected ? Colors.white : AppColors.deepSlateBlue,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ),
    );
  }
}