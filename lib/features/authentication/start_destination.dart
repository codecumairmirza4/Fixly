/// Where an account belongs, based on its saved profile.
String accountRoute(Map<String, dynamic> profile) {
  final role = profile['role']?.toString().toLowerCase();
  if (profile['profileCompleted'] == true &&
      (role == 'customer' || role == 'technician')) {
    return '/dashboard?role=$role';
  }
  return '/role-selection';
}
