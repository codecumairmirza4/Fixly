import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/inputs/app_text_field.dart';
import '../../../shared/widgets/buttons/primary_button.dart';
import '../../../shared/widgets/buttons/social_auth_button.dart';
import '../../../shared/widgets/inputs/app_checkbox.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _acceptTerms = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _signup() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (!_acceptTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept the Terms and Conditions.'),
        ),
      );
      return;
    }

    final authProvider = context.read<AuthProvider>();

    final success = await authProvider.createAccountWithEmailPassword(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      context.go('/role-selection');
      return;
    }

    // If Firebase authenticated the user but Firestore profile
    // creation failed, attempt profile recovery.
    if (authProvider.currentUser != null) {
      final recovered = await authProvider.recoverUserProfile();

      if (!mounted) return;

      if (recovered) {
        context.go('/role-selection');
        return;
      }
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            authProvider.errorMessage ??
                'Unable to create your account. Please try again.',
          ),
        ),
      );
  }

  void _showSocialMessage(SocialAuthProvider provider) {
    final providerName = provider == SocialAuthProvider.google
        ? 'Google'
        : 'Apple';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$providerName sign-up will be connected soon.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textColor = isDark ? AppColors.darkText : AppColors.lightText;

    final secondaryColor = isDark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxHeight < 760;

            final fieldGap = isCompact ? 11.0 : 15.0;
            final sectionGap = isCompact ? 16.0 : 21.0;

            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 26,
                      vertical: isCompact ? 12 : 20,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Heading
                        const Text(
                          'JOIN FIXLY',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.0,
                            color: AppColors.champagneGold,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'Create your account',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.9,
                            height: 1.15,
                            color: textColor,
                          ),
                        ),

                        SizedBox(height: sectionGap),

                        // Registration form
                        Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Full name
                              AppTextField(
                                label: 'Full Name',
                                hintText: 'Enter your full name',
                                controller: _nameController,
                                keyboardType: TextInputType.name,
                                textInputAction: TextInputAction.next,
                                prefixIcon: Icons.person_outline,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your name';
                                  }

                                  if (value.trim().length < 3) {
                                    return 'Name must be at least 3 characters';
                                  }

                                  return null;
                                },
                              ),

                              SizedBox(height: fieldGap),

                              // Email
                              AppTextField(
                                label: 'Email Address',
                                hintText: 'Enter your email address',
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                prefixIcon: Icons.email_outlined,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your email';
                                  }

                                  final emailRegex = RegExp(
                                    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                  );

                                  if (!emailRegex.hasMatch(value.trim())) {
                                    return 'Please enter a valid email';
                                  }

                                  return null;
                                },
                              ),

                              SizedBox(height: fieldGap),

                              // Password
                              AppTextField(
                                label: 'Password',
                                hintText: 'Create a password',
                                controller: _passwordController,
                                isPassword: true,
                                textInputAction: TextInputAction.next,
                                prefixIcon: Icons.lock_outline,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please create a password';
                                  }

                                  if (value.length < 8) {
                                    return 'Use at least 8 characters';
                                  }

                                  return null;
                                },
                              ),

                              SizedBox(height: fieldGap),

                              // Confirm password
                              AppTextField(
                                label: 'Confirm Password',
                                hintText: 'Re-enter your password',
                                controller: _confirmPasswordController,
                                isPassword: true,
                                textInputAction: TextInputAction.done,
                                prefixIcon: Icons.lock_outline,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please confirm your password';
                                  }

                                  if (value != _passwordController.text) {
                                    return 'Passwords do not match';
                                  }

                                  return null;
                                },
                              ),

                              SizedBox(height: isCompact ? 10 : 14),

                              // Terms and conditions
                              AppCheckbox(
                                value: _acceptTerms,
                                label: 'I agree to the Terms and Conditions',
                                onChanged: (value) {
                                  setState(() {
                                    _acceptTerms = value;
                                  });
                                },
                              ),

                              SizedBox(height: isCompact ? 14 : 19),

                              // Create account
                              PrimaryButton(
                                text: 'Create Account',
                                onPressed: _signup,
                                isLoading: authProvider.isLoading,
                                height: 54,
                                icon: Icons.arrow_forward_rounded,
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: sectionGap),

                        // Social authentication divider
                        Row(
                          children: [
                            Expanded(
                              child: Divider(
                                color: secondaryColor.withValues(alpha: 0.20),
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              child: Text(
                                'OR SIGN UP WITH',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.3,
                                  color: secondaryColor,
                                ),
                              ),
                            ),

                            Expanded(
                              child: Divider(
                                color: secondaryColor.withValues(alpha: 0.20),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 15),

                        // Google and Apple sign-up buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SocialAuthButton(
                              provider: SocialAuthProvider.google,
                              onPressed: () {
                                _showSocialMessage(SocialAuthProvider.google);
                              },
                              height: 52,
                              width: 52,
                            ),

                            const SizedBox(width: 14),

                            SocialAuthButton(
                              provider: SocialAuthProvider.apple,
                              onPressed: () {
                                _showSocialMessage(SocialAuthProvider.apple);
                              },
                              height: 52,
                              width: 52,
                            ),
                          ],
                        ),

                        SizedBox(height: isCompact ? 19 : 25),

                        // Sign-in navigation
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                'Already have an account? ',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: secondaryColor,
                                ),
                              ),
                            ),

                            GestureDetector(
                              onTap: () {
                                context.go('/login');
                              },
                              child: const Text(
                                'Sign In',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.deepEmerald,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
