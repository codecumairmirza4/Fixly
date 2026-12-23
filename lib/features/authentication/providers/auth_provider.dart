import '../../technician/weekly_schedule.dart';
import '../../location/service_location.dart';
import '../../technician/technician_details.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';
import '../services/user_profile_service.dart';
import '../start_destination.dart';
import '../../technician/services/technician_profile_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final UserProfileService _userProfileService = UserProfileService();
  final TechnicianProfileService _technicianProfileService =
      TechnicianProfileService();

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  User? get currentUser => _authService.currentUser;

  Stream<User?> get authStateChanges => _authService.authStateChanges;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Sign in with email and password.
  Future<bool> signInWithEmailPassword({
    required String email,
    required String password,
    bool remember = true,
  }) async {
    _errorMessage = null;
    _setLoading(true);

    try {
      await _authService.signInWithEmailPassword(
        email: email,
        password: password,
      );
      await _setRemembered(remember);

      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getErrorMessage(e);
      return false;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  static const _rememberKey = 'rememberSession';

  // A failed preference write must not undo a successful sign-in.
  Future<void> _setRemembered(bool value) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_rememberKey, value);
    } catch (error) {
      debugPrint('Could not save the session preference: $error');
    }
  }

  // Returns the signed-in account's route, or null when sign-in is needed.
  // Throws when the account exists but its profile cannot be loaded.
  Future<String?> restoreSession() async {
    final user = await authStateChanges.first;
    if (user == null) return null;

    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(_rememberKey) == false) {
      await _authService.signOut();
      return null;
    }

    // Everyone may read their own profile, so a refusal means the saved
    // sign-in is no longer valid.
    try {
      await getCurrentUserProfile();
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied' &&
          error.code != 'unauthenticated') {
        rethrow;
      }
      await _authService.signOut();
      return null;
    }

    if (!await recoverUserProfile()) throw StateError('Profile unavailable');
    final profile = await getCurrentUserProfile();
    if (profile == null) throw StateError('Profile unavailable');

    if (profile['role'] == 'technician') {
      publishTechnicianCard().catchError(
        (Object error) => debugPrint('Listing sync failed: $error'),
      );
    }
    return accountRoute(profile);
  }

  // Create account and initial Firestore profile.
  Future<bool> createAccountWithEmailPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _errorMessage = null;
    _setLoading(true);

    try {
      final credential = await _authService.createAccountWithEmailPassword(
        fullName: fullName,
        email: email,
        password: password,
      );

      await _setRemembered(true);

      final user = credential.user;

      if (user == null) {
        throw Exception('Account creation failed.');
      }

      await _userProfileService.createInitialProfile(
        user: user,
        fullName: fullName,
      );

      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getErrorMessage(e);
      return false;
    } catch (e) {
      debugPrint('Profile creation failed: $e');
      _errorMessage =
          'Your account was created, but your profile could not be saved. '
          'Please sign in again to resume registration.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Recover a missing Firestore profile without overwriting existing data.
  Future<bool> recoverUserProfile() async {
    _errorMessage = null;
    _setLoading(true);

    try {
      final user = _authService.currentUser;

      if (user == null) {
        throw Exception('No authenticated user found.');
      }

      final existingProfile = await _userProfileService.getUserProfile(
        user.uid,
      );

      if (existingProfile != null) {
        return true;
      }

      final fullName = user.displayName?.trim();
      final email = user.email;

      if (fullName == null ||
          fullName.isEmpty ||
          email == null ||
          email.isEmpty) {
        throw Exception(
          'User information is insufficient to recover the profile.',
        );
      }

      await _userProfileService.createInitialProfile(
        user: user,
        fullName: fullName,
      );

      return true;
    } catch (e) {
      debugPrint('Profile recovery failed: $e');
      _errorMessage = 'Unable to recover your profile. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Retrieve the current user's Firestore profile.
  Future<Map<String, dynamic>?> getCurrentUserProfile() async {
    final user = _authService.currentUser;

    if (user == null) return null;

    return _userProfileService.getUserProfile(user.uid);
  }

  // Check whether the current user's basic profile is complete.
  Future<bool> isCurrentProfileCompleted() async {
    final user = _authService.currentUser;

    if (user == null) return false;

    return _userProfileService.isProfileCompleted(user.uid);
  }

  // Save the selected role and complete the basic user profile.
  Future<bool> completeUserProfile({required String role}) async {
    _errorMessage = null;
    _setLoading(true);

    try {
      final user = _authService.currentUser;

      if (user == null) {
        throw Exception('No authenticated user found.');
      }

      await _userProfileService.completeProfile(userId: user.uid, role: role);

      return true;
    } catch (error) {
      debugPrint('Profile completion failed: $error');
      _errorMessage = 'Unable to save your selected role. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Update customer name and phone number.
  // Email remains unchanged.
  Future<bool> updateCustomerProfile({
    required String fullName,
    required String phoneNumber,
  }) async {
    _errorMessage = null;
    _setLoading(true);

    try {
      final user = _authService.currentUser;

      if (user == null) {
        throw Exception('No authenticated user found.');
      }

      await _userProfileService.updateCustomerProfile(
        userId: user.uid,
        fullName: fullName,
        phoneNumber: phoneNumber,
      );

      // Keep the Firebase Authentication display name synchronized.
      try {
        await user.updateDisplayName(fullName.trim());
      } catch (error) {
        debugPrint('Firebase display name sync failed: $error');
      }

      return true;
    } catch (error) {
      debugPrint('Customer profile update failed: $error');
      _errorMessage = 'Unable to update your profile. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Stream<({String? photo})> customerPhotos(String uid) =>
      _userProfileService.photos(uid);

  Future<Map<String, dynamic>> updateSchedule(
    String uid,
    Map<String, dynamic> original,
    WeeklySchedule schedule,
  ) async {
    if (currentUser?.uid != uid) throw StateError('Sign in required');
    final result = await _technicianProfileService.updateSchedule(
      uid,
      original,
      schedule,
    );
    if (currentUser?.uid != uid) throw StateError('Session changed');
    return result;
  }

  Future<Map<String, dynamic>> updateListing(
    String owner,
    Map<String, dynamic> original, {
    String? photo,
    List<String>? services,
  }) async {
    if (currentUser?.uid != owner) throw StateError('Session changed');
    final result = await _technicianProfileService.updateListing(
      owner,
      original,
      photo: photo,
      services: services,
    );
    if (currentUser?.uid != owner) throw StateError('Session changed');
    return result;
  }

  // Update customer profile photo URL.
  Future<bool> updateCustomerProfilePhoto({required String photoURL}) async {
    _errorMessage = null;
    _setLoading(true);

    try {
      final user = _authService.currentUser;

      if (user == null) {
        throw Exception('No authenticated user found.');
      }

      await _userProfileService.updateProfilePhoto(
        userId: user.uid,
        photoURL: photoURL,
      );

      if (photoURL.startsWith('https://')) await user.updatePhotoURL(photoURL);
      return true;
    } catch (error) {
      debugPrint('Customer profile photo update failed: $error');
      _errorMessage =
          'Unable to update your profile picture. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Save technician professional information.
  Future<bool> saveTechnicianProfile({
    required String fullName,
    required String phoneNumber,
    String? profilePhotoUrl,
    required String bio,
    required String experienceRange,
    required List<String> serviceCategories,
    required List<String> cities,
    required List<String> serviceAreas,
    required List<String> workingDays,
    required String startTime,
    required String endTime,
  }) async {
    _errorMessage = null;
    _setLoading(true);

    try {
      final user = _authService.currentUser;

      if (user == null) {
        throw Exception('No authenticated user found.');
      }

      await _technicianProfileService.saveProfile(
        userId: user.uid,
        fullName: fullName,
        phoneNumber: phoneNumber,
        profilePhotoUrl: profilePhotoUrl,
        bio: bio,
        experienceRange: experienceRange,
        serviceCategories: serviceCategories,
        cities: cities,
        serviceAreas: serviceAreas,
        workingDays: workingDays,
        startTime: startTime,
        endTime: endTime,
      );

      return true;
    } catch (error) {
      debugPrint('Technician profile save failed: $error');
      _errorMessage = 'Unable to save your professional profile. Try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> updateTechnicianDetails(
    String owner,
    TechnicianDetails original,
    TechnicianDetails next,
  ) async {
    if (currentUser?.uid != owner) throw StateError('Sign in required');
    final updated = await _technicianProfileService.updateDetails(
      owner,
      original,
      next,
    );
    if (currentUser?.uid != owner) throw StateError('Session changed');
    return updated;
  }

  Future<Map<String, dynamic>> updateTechnicianCoverage(
    String owner,
    Map<String, dynamic> original,
    List<ServiceLocation> next,
  ) async {
    if (currentUser?.uid != owner) throw StateError('Sign in required');
    final updated = await _technicianProfileService.updateCoverage(
      owner,
      original,
      next,
    );
    if (currentUser?.uid != owner) throw StateError('Session changed');
    return updated;
  }

  // Retrieve the current technician's professional profile.
  Future<Map<String, dynamic>?> getTechnicianProfile() async {
    final user = _authService.currentUser;

    if (user == null) return null;

    return _technicianProfileService.getProfile(user.uid);
  }

  // Retrieve multiple completed technician profiles by their UIDs.
  Future<List<Map<String, dynamic>>> getTechnicianProfilesByIds(
    List<String> technicianIds,
  ) async {
    if (technicianIds.isEmpty) return [];

    try {
      return await _technicianProfileService.getProfilesByIds(technicianIds);
    } catch (error) {
      debugPrint('Technician profiles retrieval failed: $error');
      _errorMessage = 'Unable to load technician profiles. Please try again.';
      return [];
    }
  }

  Future<void> publishTechnicianCard() async {
    final user = currentUser;
    if (user != null) {
      await _technicianProfileService.publishIfMissing(user.uid);
    }
  }

  // Check technician onboarding completion.
  Future<bool> isTechnicianOnboardingCompleted() async {
    final user = _authService.currentUser;

    if (user == null) return false;

    return _technicianProfileService.isOnboardingCompleted(user.uid);
  }

  // Mark technician onboarding as complete.
  Future<bool> completeTechnicianOnboarding() async {
    _errorMessage = null;
    _setLoading(true);

    try {
      final user = _authService.currentUser;

      if (user == null) {
        throw Exception('No authenticated user found.');
      }

      await _technicianProfileService.completeOnboarding(user.uid);

      return true;
    } catch (error) {
      debugPrint('Technician onboarding completion failed: $error');
      _errorMessage = 'Unable to complete technician onboarding. Try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Save a professional to the current customer's favourites.
  Future<bool> saveProfessional(String technicianId) async {
    _errorMessage = null;

    try {
      final user = _authService.currentUser;

      if (user == null) {
        throw Exception('No authenticated user found.');
      }

      await _userProfileService.saveProfessional(
        userId: user.uid,
        technicianId: technicianId,
      );

      return true;
    } catch (error) {
      debugPrint('Save professional failed: $error');
      _errorMessage = 'Unable to save this professional. Please try again.';
      return false;
    }
  }

  // Remove a professional from the current customer's favourites.
  Future<bool> removeSavedProfessional(String technicianId) async {
    _errorMessage = null;

    try {
      final user = _authService.currentUser;

      if (user == null) {
        throw Exception('No authenticated user found.');
      }

      await _userProfileService.removeSavedProfessional(
        userId: user.uid,
        technicianId: technicianId,
      );

      return true;
    } catch (error) {
      debugPrint('Remove saved professional failed: $error');
      _errorMessage = 'Unable to remove this professional. Please try again.';
      return false;
    }
  }

  // Retrieve IDs of professionals saved by the current customer.
  Future<List<String>> getSavedProfessionalIds() async {
    final user = _authService.currentUser;

    if (user == null) return [];

    try {
      return await _userProfileService.getSavedProfessionalIds(user.uid);
    } catch (error) {
      debugPrint('Get saved professionals failed: $error');
      _errorMessage = 'Unable to load saved professionals. Please try again.';
      return [];
    }
  }

  // Send password reset email.
  Future<bool> sendPasswordResetEmail({required String email}) async {
    _errorMessage = null;
    _setLoading(true);

    try {
      await _authService.sendPasswordResetEmail(email: email);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getErrorMessage(e);
      return false;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign out.
  Future<bool> signOut() async {
    _errorMessage = null;
    _setLoading(true);

    try {
      await _authService.signOut();
      return true;
    } catch (_) {
      _errorMessage = 'Unable to sign out. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Convert Firebase errors into readable messages.
  String _getErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Please choose a stronger password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Please check your internet connection.';
      case 'operation-not-allowed':
        return 'This sign-in method is currently unavailable.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
