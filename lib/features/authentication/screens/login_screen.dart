import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/inputs/app_text_field.dart';
import '../../../shared/widgets/buttons/primary_button.dart';
import '../../../shared/widgets/buttons/social_auth_button.dart';
import '../../../shared/widgets/inputs/app_checkbox.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _rememberMe = true;
  bool _identifierSubmitted = false;
  bool _useEmailLink = false;

  bool get _isPhoneNumber {
    final value = _identifierController.text.trim();
    final normalizedNumber = value.replaceAll(RegExp(r'[\s()-]'), '');

    return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(normalizedNumber);
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateIdentifier(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email or phone number';
    }

    final input = value.trim();

    final normalizedNumber = input.replaceAll(RegExp(r'[\s()-]'), '');

    if (RegExp(r'^\+?[0-9]{7,15}$').hasMatch(normalizedNumber)) {
      return null;
    }

    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    if (emailRegex.hasMatch(input)) {
      return null;
    }

    return 'Enter a valid email or phone number';
  }

  String? _validatePassword(String? value) {
    if (_identifierSubmitted && !_isPhoneNumber && !_useEmailLink) {
      if (value == null || value.isEmpty) {
        return 'Please enter your password';
      }

      if (value.length < 6) {
        return 'Password must be at least 6 characters';
      }
    }

    return null;
  }

  void _continueWithIdentifier() {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _identifierSubmitted = true;
      _useEmailLink = false;
    });
  }

  void _editIdentifier() {
    FocusScope.of(context).unfocus();

    setState(() {
      _identifierSubmitted = false;
      _useEmailLink = false;
      _passwordController.clear();
    });
  }

  Future<void> _authenticate() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_isPhoneNumber) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Phone OTP verification will be connected separately.'),
        ),
      );
      return;
    }

    final authProvider = context.read<AuthProvider>();

    final success = await authProvider.signInWithEmailPassword(
      email: _identifierController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              authProvider.errorMessage ??
                  'Unable to sign in. Please try again.',
            ),
          ),
        );
      return;
    }

    // Recover the Firestore profile if it is missing.
    final profileRecovered = await authProvider.recoverUserProfile();

    if (!mounted) return;

    if (!profileRecovered) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authProvider.errorMessage ??
                'Unable to load your profile. Please try again.',
          ),
        ),
      );
      return;
    }

    final profile = await authProvider.getCurrentUserProfile();

    if (!mounted) return;

    if (profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your profile could not be found.')),
      );
      return;
    }

    final profileCompleted = profile['profileCompleted'] == true;
    final role = profile['role']?.toString().toLowerCase();

    if (profileCompleted && role == 'technician') {
      try {
        await authProvider.publishTechnicianCard();
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not sync your professional listing. We’ll retry at next sign-in.',
            ),
          ),
        );
      }
      if (!mounted) return;
    }

    if (profileCompleted && (role == 'customer' || role == 'technician')) {
      context.go(
        Uri(path: '/dashboard', queryParameters: {'role': role}).toString(),
      );
    } else {
      context.go('/role-selection');
    }
  }

  void _sendEmailLink() {
    FocusScope.of(context).unfocus();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Email sign-in link will be connected to Firebase soon.'),
      ),
    );
  }

  void _showSocialMessage(SocialAuthProvider provider) {
    final providerName = provider == SocialAuthProvider.google
        ? 'Google'
        : 'Apple';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$providerName sign-in will be connected soon.')),
    );
  }

  Widget _buildAuthenticationOptions(
    BuildContext context,
    bool isDark,
    Color secondaryColor,
    bool isCompact,
  ) {
    if (!_identifierSubmitted) {
      return const SizedBox.shrink();
    }

    if (_isPhoneNumber) {
      return Column(
        key: const ValueKey('phone-options'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: secondaryColor.withValues(alpha: 0.18)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.sms_outlined,
                  color: AppColors.deepEmerald,
                  size: 21,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verify your phone number',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkText
                              : AppColors.lightText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'We will send you a verification code by SMS.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: secondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: isCompact ? 14 : 18),
        ],
      );
    }

    return Column(
      key: const ValueKey('email-options'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_useEmailLink) ...[
          AppTextField(
            label: 'Password',
            hintText: 'Enter your password',
            controller: _passwordController,
            isPassword: true,
            textInputAction: TextInputAction.done,
            prefixIcon: Icons.lock_outline,
            validator: _validatePassword,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: AppCheckbox(
                  value: _rememberMe,
                  label: 'Remember me',
                  onChanged: (value) {
                    setState(() {
                      _rememberMe = value;
                    });
                  },
                ),
              ),
              TextButton(
                onPressed: () {
                  context.go('/forgot-password');
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Forgot Password?',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepEmerald,
                  ),
                ),
              ),
            ],
          ),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: secondaryColor.withValues(alpha: 0.18)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.mark_email_read_outlined,
                  color: AppColors.deepEmerald,
                  size: 21,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sign in without a password',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkText
                              : AppColors.lightText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'We will send a secure sign-in link to your email address.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: secondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),

        // Authentication method switch
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () {
              setState(() {
                _useEmailLink = !_useEmailLink;
                _passwordController.clear();
              });
            },
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 5),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              _useEmailLink
                  ? 'Sign in with password instead'
                  : 'Sign in with an email link instead',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.deepEmerald,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChangeIdentifierAction(Color secondaryColor) {
    return Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _editIdentifier,
          style: TextButton.styleFrom(
            alignment: Alignment.centerLeft,
            foregroundColor: secondaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 5),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: const Icon(Icons.arrow_back_rounded, size: 15),
          label: const Text(
            'Change email or phone',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;

    final screenHeight = MediaQuery.of(context).size.height;
    final isCompact = screenHeight < 750;

    final textColor = isDark ? AppColors.darkText : AppColors.lightText;

    final secondaryColor = isDark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    final sectionGap = isCompact ? 18.0 : 25.0;
    final smallGap = isCompact ? 7.0 : 10.0;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final content = Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 26,
                vertical: isCompact ? 12 : 20,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Welcome heading
                      Text(
                        'WELCOME BACK',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.0,
                          color: AppColors.champagneGold,
                        ),
                      ),

                      SizedBox(height: smallGap),

                      Text(
                        'Sign in to Fixly',
                        style: TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.9,
                          color: textColor,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Your home deserves the best care. '
                        'Sign in to find trusted help whenever you need it.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.55,
                          color: secondaryColor,
                        ),
                      ),

                      SizedBox(height: sectionGap),

                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppTextField(
                              label: 'Phone Number or Email Address',
                              hintText: 'Enter phone number or email',
                              controller: _identifierController,
                              keyboardType: TextInputType.text,
                              textInputAction: TextInputAction.done,
                              prefixIcon: Icons.person_outline,
                              onChanged: (_) {
                                if (_identifierSubmitted) {
                                  setState(() {
                                    _identifierSubmitted = false;
                                    _useEmailLink = false;
                                    _passwordController.clear();
                                  });
                                } else {
                                  setState(() {});
                                }
                              },
                              validator: _validateIdentifier,
                            ),

                            AnimatedSize(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                switchInCurve: Curves.easeOut,
                                switchOutCurve: Curves.easeIn,
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SizeTransition(
                                      sizeFactor: animation,
                                      alignment: Alignment.topCenter,
                                      child: child,
                                    ),
                                  );
                                },
                                child: _buildAuthenticationOptions(
                                  context,
                                  isDark,
                                  secondaryColor,
                                  isCompact,
                                ),
                              ),
                            ),

                            if (_identifierSubmitted)
                              _buildChangeIdentifierAction(secondaryColor),

                            SizedBox(height: isCompact ? 15 : 20),

                            PrimaryButton(
                              text: !_identifierSubmitted
                                  ? 'Continue'
                                  : _isPhoneNumber
                                  ? 'Send OTP'
                                  : _useEmailLink
                                  ? 'Send Sign-In Link'
                                  : 'Sign In',
                              onPressed: !_identifierSubmitted
                                  ? _continueWithIdentifier
                                  : _useEmailLink
                                  ? _sendEmailLink
                                  : _authenticate,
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
                              color: secondaryColor.withValues(alpha: 0.22),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 13),
                            child: Text(
                              'OR SIGN IN WITH',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: secondaryColor,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: secondaryColor.withValues(alpha: 0.22),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: isCompact ? 13 : 17),

                      // Google and Apple sign-in buttons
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

                      SizedBox(height: isCompact ? 20 : 27),

                      // Create account navigation
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              "Don't have an account? ",
                              style: TextStyle(
                                fontSize: 13,
                                color: secondaryColor,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              context.go('/signup');
                            },
                            child: const Text(
                              'Create Account',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepEmerald,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );

            if (keyboardVisible) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: content,
                ),
              );
            }

            return SizedBox(height: constraints.maxHeight, child: content);
          },
        ),
      ),
    );
  }
}
