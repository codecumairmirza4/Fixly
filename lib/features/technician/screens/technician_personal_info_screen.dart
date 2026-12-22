
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_colors.dart';
import '../../authentication/providers/auth_provider.dart';

class TechnicianPersonalInfoScreen extends StatefulWidget {
  final ValueChanged<Map<String, String>> onContinue;

  const TechnicianPersonalInfoScreen({
    super.key,
    required this.onContinue,
  });

  @override
  State<TechnicianPersonalInfoScreen> createState() =>
      _TechnicianPersonalInfoScreenState();
}

class _TechnicianPersonalInfoScreenState
    extends State<TechnicianPersonalInfoScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  final TextEditingController _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: context.read<AuthProvider>().currentUser?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) return;

    widget.onContinue({
      'fullName': _nameController.text.trim(),
      'phoneNumber': _phoneController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: AppColors.lightBackground,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
            color: AppColors.lightText,
          ),
        ),
        title: const Text(
          'Technician Registration',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.lightText,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 25),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProgressIndicator(),
                      const SizedBox(height: 30),

                      const Text(
                        'Let’s get to know you.',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          color: AppColors.lightText,
                        ),
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'Start with your personal details to create '
                        'your professional Fixly profile.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          color: AppColors.lightSecondaryText,
                        ),
                      ),

                      const SizedBox(height: 30),

                      Center(
                        child: Column(
                          children: [
                            Container(
                              height: 105,
                              width: 105,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF3F0),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.champagneGold,
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.person_outline_rounded,
                                size: 46,
                                color: AppColors.deepEmerald,
                              ),
                            ),
                            const SizedBox(height: 11),
                            const Text(
                              'Profile photo',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepEmerald,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Photo upload will be available soon',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.lightSecondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      _buildFieldLabel('Full Name'),
                      const SizedBox(height: 9),
                      _buildTextField(
                        controller: _nameController,
                        hint: 'Enter your full name',
                        icon: Icons.person_outline_rounded,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your full name.';
                          }

                          if (value.trim().length < 3) {
                            return 'Name must contain at least 3 characters.';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 22),

                      _buildFieldLabel('Phone Number'),
                      const SizedBox(height: 9),
                      _buildTextField(
                        controller: _phoneController,
                        hint: 'Enter your phone number',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          final phone = value?.trim() ?? '';

                          if (phone.isEmpty) {
                            return 'Please enter your phone number.';
                          }

                          final digits =
                              phone.replaceAll(RegExp(r'\D'), '');

                          if (digits.length < 10 ||
                              digits.length > 15) {
                            return 'Please enter a valid phone number.';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF3F0),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.deepEmerald,
                              size: 19,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Your phone number helps customers '
                                'contact you after accepting your quotation.',
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 1.5,
                                  color: AppColors.deepEmerald,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'STEP 1 OF 4',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: AppColors.deepEmerald,
              ),
            ),
            Text(
              'Personal Information',
              style: TextStyle(
                fontSize: 10,
                color: AppColors.lightSecondaryText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: const LinearProgressIndicator(
            value: 0.25,
            minHeight: 5,
            backgroundColor: Color(0xFFE4EBE7),
            valueColor: AlwaysStoppedAnimation<Color>(
              AppColors.deepEmerald,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.lightText,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(
        fontSize: 13,
        color: AppColors.lightText,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontSize: 12,
          color: AppColors.lightSecondaryText,
        ),
        prefixIcon: Icon(
          icon,
          color: AppColors.deepEmerald,
          size: 19,
        ),
        filled: true,
        fillColor: AppColors.lightSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(
            color: Color(0xFFE5ECE8),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(
            color: Color(0xFFE5ECE8),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(
            color: AppColors.deepEmerald,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(
            color: Colors.redAccent,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(
            color: Colors.redAccent,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
      decoration: const BoxDecoration(
        color: AppColors.lightSurface,
        border: Border(
          top: BorderSide(
            color: Color(0xFFE8EEEB),
          ),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _continue,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.deepEmerald,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Continue',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 9),
              Icon(Icons.arrow_forward_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
