const technicianExperienceOptions = [
  'Less than 1 year',
  '1–2 years',
  '3–5 years',
  '6–10 years',
  'More than 10 years',
];

class TechnicianDetails {
  const TechnicianDetails(
    this.name,
    this.phone,
    this.experience,
    this.bio, [
    this.business = '',
  ]);
  factory TechnicianDetails.fromProfile(Map<String, dynamic> profile) =>
      TechnicianDetails(
        profile['fullName'] ?? '',
        profile['phoneNumber'] ?? '',
        profile['experienceRange'] ?? '',
        profile['bio'] ?? '',
        profile['businessName'] ?? '',
      );
  final String name, phone, experience, bio, business;

  static String? nameError(String? text) =>
      (text ?? '').trim().length < 3 ? 'Enter at least 3 characters' : null;
  static String? phoneError(String? text) {
    final phone = (text ?? '').trim();
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    return RegExp(r'^\+?[0-9 ()-]+$').hasMatch(phone) &&
            digits.length >= 10 &&
            digits.length <= 15
        ? null
        : 'Enter a valid phone number with 10 to 15 digits';
  }

  static String? bioError(String? text) {
    final length = (text ?? '').trim().length;
    return length < 20 || length > 300 ? 'Enter 20 to 300 characters' : null;
  }

  bool get valid =>
      business.length <= 80 &&
      nameError(name) == null &&
      phoneError(phone) == null &&
      bioError(bio) == null &&
      technicianExperienceOptions.contains(experience);
  Map<String, String> get fields => {
    'fullName': name,
    'phoneNumber': phone,
    'experienceRange': experience,
    'bio': bio,
    'businessName': business,
  };
}

class ProfileConflict implements Exception {
  const ProfileConflict();
}
