import '../technician_details.dart';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class TechnicianProfessionalInfoScreen extends StatefulWidget {
  final ValueChanged<Map<String, String>> onContinue;

  const TechnicianProfessionalInfoScreen({super.key, required this.onContinue});

  @override
  State<TechnicianProfessionalInfoScreen> createState() =>
      _TechnicianProfessionalInfoScreenState();
}

class _TechnicianProfessionalInfoScreenState
    extends State<TechnicianProfessionalInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _bioController = TextEditingController();

  String? _selectedExperience;

  @override
  void dispose() {
    _bioController.dispose();
    super.dispose();
  }

  void _continue() {
    if (_selectedExperience == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your experience level.')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    widget.onContinue({
      'experienceRange': _selectedExperience!,
      'bio': _bioController.text.trim(),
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
          'Professional Information',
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
                        'Tell us about your work.',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          color: AppColors.lightText,
                        ),
                      ),

                      const SizedBox(height: 9),

                      const Text(
                        'Help customers understand your experience '
                        'and the work you specialise in.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          color: AppColors.lightSecondaryText,
                        ),
                      ),

                      const SizedBox(height: 30),

                      _buildSectionLabel('Professional Experience'),

                      const SizedBox(height: 7),

                      const Text(
                        'How long have you been working professionally?',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.lightSecondaryText,
                        ),
                      ),

                      const SizedBox(height: 15),

                      ...technicianExperienceOptions.map(
                        (option) => _buildExperienceOption(option),
                      ),

                      const SizedBox(height: 28),

                      _buildSectionLabel('About Your Work'),

                      const SizedBox(height: 7),

                      const Text(
                        'Briefly describe your skills and experience.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.lightSecondaryText,
                        ),
                      ),

                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _bioController,
                        maxLines: 5,
                        maxLength: 300,
                        textCapitalization: TextCapitalization.sentences,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please write a short professional bio.';
                          }

                          if (value.trim().length < 20) {
                            return 'Please enter at least 20 characters.';
                          }

                          return null;
                        },
                        decoration: InputDecoration(
                          hintText:
                              'Example: I specialise in home electrical '
                              'repairs, wiring, and troubleshooting. '
                              'I focus on reliable and quality work.',
                          hintStyle: const TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: AppColors.lightSecondaryText,
                          ),
                          filled: true,
                          fillColor: AppColors.lightSurface,
                          alignLabelWithHint: true,
                          contentPadding: const EdgeInsets.all(16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE5ECE8),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE5ECE8),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.deepEmerald,
                              width: 1.4,
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Colors.redAccent,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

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
                              Icons.lightbulb_outline_rounded,
                              color: AppColors.deepEmerald,
                              size: 19,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Keep your description clear and honest. '
                                'Customers will use it to understand '
                                'your professional experience.',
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

  Widget _buildExperienceOption(String option) {
    final isSelected = _selectedExperience == option;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () {
          setState(() {
            _selectedExperience = option;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFFEAF3F0)
                : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isSelected
                  ? AppColors.deepEmerald
                  : const Color(0xFFE5ECE8),
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  option,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: AppColors.lightText,
                  ),
                ),
              ),
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 21,
                color: isSelected
                    ? AppColors.deepEmerald
                    : AppColors.lightSecondaryText,
              ),
            ],
          ),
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
              'STEP 2 OF 4',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: AppColors.deepEmerald,
              ),
            ),
            Text(
              'Professional Information',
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
            value: 0.50,
            minHeight: 5,
            backgroundColor: Color(0xFFE4EBE7),
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.deepEmerald),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionLabel(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.lightText,
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
      decoration: const BoxDecoration(
        color: AppColors.lightSurface,
        border: Border(top: BorderSide(color: Color(0xFFE8EEEB))),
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
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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
