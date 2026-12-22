import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Reference to the users collection.
  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  Stream<({String? photo})> photos(String uid) => _usersCollection
      .doc(uid)
      .snapshots()
      .map((doc) => (photo: doc.data()?['photoURL'] as String?))
      .distinct();

  // Create an initial incomplete user profile.
  // Merge prevents accidental overwriting of existing profile data.
  Future<void> createInitialProfile({
    required User user,
    required String fullName,
  }) async {
    final email = user.email;

    if (email == null || email.isEmpty) {
      throw Exception('The authenticated user has no email address.');
    }

    await _usersCollection.doc(user.uid).set({
      'fullName': fullName.trim(),
      'email': email,
      'role': null,
      'profileCompleted': false,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Save the user's selected role.
  Future<void> completeProfile({
    required String userId,
    required String role,
  }) async {
    final normalizedRole = role.toLowerCase();

    if (!['customer', 'technician'].contains(normalizedRole)) {
      throw ArgumentError('Invalid user role.');
    }

    await _usersCollection.doc(userId).update({
      'role': normalizedRole,
      'profileCompleted': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Retrieve a user's profile.
  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    final document = await _usersCollection.doc(userId).get();

    if (!document.exists) {
      return null;
    }

    return document.data();
  }

  // Check whether the user has completed registration.
  Future<bool> isProfileCompleted(String userId) async {
    final profile = await getUserProfile(userId);

    return profile?['profileCompleted'] == true;
  }

  // Update customer personal information.
  // Email and account role remain unchanged.
  Future<void> updateCustomerProfile({
    required String userId,
    required String fullName,
    required String phoneNumber,
  }) async {
    final normalizedName = fullName.trim();
    final normalizedPhone = phoneNumber.trim();

    if (normalizedName.isEmpty) {
      throw ArgumentError('Full name cannot be empty.');
    }

    if (normalizedPhone.isEmpty) {
      throw ArgumentError('Phone number cannot be empty.');
    }

    await _usersCollection.doc(userId).update({
      'fullName': normalizedName,
      'phoneNumber': normalizedPhone,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update the customer's profile picture URL.
  Future<void> updateProfilePhoto({
    required String userId,
    required String photoURL,
  }) async {
    await _usersCollection.doc(userId).update({
      'photoURL': photoURL,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Reference to a customer's saved professionals collection.
  CollectionReference<Map<String, dynamic>> _savedProfessionalsCollection(
    String userId,
  ) {
    return _usersCollection.doc(userId).collection('saved_professionals');
  }

  // Save a technician to the customer's favourites.
  Future<void> saveProfessional({
    required String userId,
    required String technicianId,
  }) async {
    final normalizedTechnicianId = technicianId.trim();

    if (normalizedTechnicianId.isEmpty) {
      throw ArgumentError('Technician ID cannot be empty.');
    }

    final savedDocument = _savedProfessionalsCollection(userId)
        .doc(normalizedTechnicianId);

    // Avoid attempting to update an existing saved document.
    final existingDocument = await savedDocument.get();

    if (existingDocument.exists) {
      return;
    }

    await savedDocument.set({
      'technicianId': normalizedTechnicianId,
      'savedAt': FieldValue.serverTimestamp(),
    });
  }

  // Remove a technician from the customer's favourites.
  Future<void> removeSavedProfessional({
    required String userId,
    required String technicianId,
  }) async {
    final normalizedTechnicianId = technicianId.trim();

    if (normalizedTechnicianId.isEmpty) {
      throw ArgumentError('Technician ID cannot be empty.');
    }

    await _savedProfessionalsCollection(userId)
        .doc(normalizedTechnicianId)
        .delete();
  }

  // Retrieve all technician IDs saved by a customer.
  Future<List<String>> getSavedProfessionalIds(String userId) async {
    final snapshot = await _savedProfessionalsCollection(userId).get();

    return snapshot.docs.map((document) => document.id).toList();
  }
}
