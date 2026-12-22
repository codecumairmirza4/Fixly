import '../weekly_schedule.dart';

import 'package:flutter/foundation.dart' show listEquals, mapEquals;

import '../technician_details.dart';
import '../../location/service_location.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

class ProfessionalPage {
  const ProfessionalPage(this.cards, this.next);
  final List<Map<String, dynamic>> cards;
  final Future<ProfessionalPage> Function()? next;
}

class TechnicianProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _profilesCollection =>
      _firestore.collection('technician_profiles');

  CollectionReference<Map<String, dynamic>> get _directory =>
      _firestore.collection('public_technicians');

  Map<String, dynamic> _card(Map<String, dynamic> data) => {
    if (data['businessName'] is String) 'businessName': data['businessName'],
    for (final key in [
      'fullName',
      'experienceRange',
      'serviceCategories',
      'cities',
      'serviceAreas',
      'profilePhotoUrl',
    ])
      key: data[key],
  };

  Map<String, dynamic> _readCard(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final card = _card(doc.data());
    for (final key in ['cities', 'serviceAreas', 'serviceCategories']) {
      final values = card[key];
      card[key] = values is List
          ? values.whereType<String>().toList()
          : <String>[];
    }
    final url = card['profilePhotoUrl'];
    if (url is! String ||
        (!url.startsWith('https://') &&
            !url.startsWith('data:image/jpeg;base64,'))) {
      card['profilePhotoUrl'] = null;
    }
    return {...card, 'userId': doc.id};
  }

  Future<ProfessionalPage> featuredProfiles(
    ServiceLocation? location, {
    QueryDocumentSnapshot<Map<String, dynamic>>? after,
  }) async {
    Query<Map<String, dynamic>> query = _directory;
    if (location != null) {
      final city = location.city.trim();
      final names = {
        city,
        city.toLowerCase(),
        city.toUpperCase(),
        city
            .split(RegExp(r'\s+'))
            .map(
              (word) => word[0].toUpperCase() + word.substring(1).toLowerCase(),
            )
            .join(' '),
      };
      query = query.where('cities', arrayContainsAny: names.toList());
    }
    if (after != null) query = query.startAfterDocument(after);
    final size = after == null && (location?.area ?? '').isEmpty ? 5 : 20;
    final docs = (await query.limit(size).get()).docs;
    final cards = docs
        .map(_readCard)
        .where(
          (card) =>
              location == null ||
              location.matchesCoverage(
                card['cities'] as List<String>,
                card['serviceAreas'] as List<String>,
              ),
        )
        .toList();
    return ProfessionalPage(
      cards,
      docs.length < size
          ? null
          : () => featuredProfiles(location, after: docs.last),
    );
  }

  // Create or update a technician's professional profile.
  Future<void> saveProfile({
    required String userId,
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
    final document = _profilesCollection.doc(userId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(document);

      final data = <String, dynamic>{
        'userId': userId,
        'fullName': fullName.trim(),
        'phoneNumber': phoneNumber.trim(),
        'profilePhotoUrl': profilePhotoUrl,
        'bio': bio.trim(),
        'experienceRange': experienceRange,
        'serviceCategories': serviceCategories,
        'cities': cities,
        'serviceAreas': serviceAreas,
        'availability': {
          'workingDays': workingDays,
          'startTime': startTime,
          'endTime': endTime,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (!snapshot.exists) {
        data['onboardingCompleted'] = false;
        data['createdAt'] = FieldValue.serverTimestamp();
      }

      transaction.set(document, data, SetOptions(merge: true));
      if (snapshot.data()?['onboardingCompleted'] == true) {
        transaction.set(_directory.doc(userId), _card(data));
      }
    });
  }

  Future<Map<String, dynamic>> updateDetails(
    String uid,
    TechnicianDetails original,
    TechnicianDetails next,
  ) async {
    if (!next.valid) throw ArgumentError('Invalid professional details');
    return _update(uid, (data) {
      final changes = Map<String, dynamic>.from(next.fields);
      final before = original.fields;
      changes.removeWhere((key, value) => before[key] == value);
      for (final key in changes.keys) {
        if ((data[key] ?? "") != before[key] && data[key] != changes[key]) {
          throw const ProfileConflict();
        }
      }
      return changes;
    });
  }

  Future<Map<String, dynamic>> updateSchedule(
    String uid,
    Map<String, dynamic> original,
    WeeklySchedule schedule,
  ) {
    final fields = schedule.fields;
    return _update(uid, (data) {
      final before = original['availability'] as Map? ?? {};
      final current = data['availability'] as Map? ?? {};
      if (!mapEquals<dynamic, dynamic>(
            before['exceptions'],
            current['exceptions'],
          ) ||
          before['startTime'] != current['startTime'] ||
          before['endTime'] != current['endTime'] ||
          !listEquals<dynamic>(before['workingDays'], current['workingDays'])) {
        throw const ProfileConflict();
      }
      return {
        'availability': {
          ...current,
          ...fields,
          'exceptions': schedule.exceptions,
        },
      };
    });
  }

  Future<Map<String, dynamic>> updateListing(
    String uid,
    Map<String, dynamic> original, {
    String? photo,
    List<String>? services,
  }) {
    if ((photo == null) == (services == null)) {
      throw ArgumentError('Select one change');
    }
    if (photo != null &&
        (!photo.startsWith('data:image/jpeg;base64,') ||
            photo.length > 32768)) {
      throw ArgumentError('Invalid thumbnail');
    }
    if (services != null &&
        (services.isEmpty ||
            services.toSet().length != services.length ||
            services.any((v) => v.trim().isEmpty))) {
      throw ArgumentError('Invalid services');
    }
    return _update(uid, (data) {
      if (photo != null) {
        if (data['profilePhotoUrl'] != original['profilePhotoUrl']) {
          throw const ProfileConflict();
        }
        return {'profilePhotoUrl': photo};
      }
      if (!listEquals<dynamic>(
        data['serviceCategories'],
        original['serviceCategories'],
      )) {
        throw const ProfileConflict();
      }
      return {'serviceCategories': services};
    });
  }

  Future<Map<String, dynamic>> updateCoverage(
    String uid,
    Map<String, dynamic> original,
    List<ServiceLocation> places,
  ) {
    final patch = coverageFields(places);
    return _update(uid, (data) {
      bool matches(Map<String, dynamic> source) => patch.keys.every(
        (key) => listEquals<dynamic>(source[key], data[key]),
      );
      if (matches(patch)) return {};
      if (!matches(original)) throw const ProfileConflict();
      return patch;
    });
  }

  Future<Map<String, dynamic>> _update(
    String uid,
    Map<String, dynamic> Function(Map<String, dynamic>) buildChanges,
  ) {
    final doc = _profilesCollection.doc(uid);
    return _firestore.runTransaction((tx) async {
      final data = (await tx.get(doc)).data();
      if (data == null ||
          data['userId'] != uid ||
          data['onboardingCompleted'] != true) {
        throw StateError('Completed profile required');
      }
      final changes = buildChanges(data);
      final updated = {...data, ...changes};
      if (changes.isNotEmpty) {
        tx.update(doc, {...changes, 'updatedAt': FieldValue.serverTimestamp()});
        if (changes.keys.any((key) => key != 'availability')) {
          tx.set(_directory.doc(uid), _card(updated));
        }
      }
      return updated;
    });
  }

  // Retrieve a technician's professional profile.
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    final document = await _profilesCollection.doc(userId).get();

    if (!document.exists) {
      return null;
    }

    return document.data();
  }

  // Retrieve multiple completed technician profiles by their UIDs.
  Future<List<Map<String, dynamic>>> getProfilesByIds(
    List<String> userIds,
  ) async {
    final normalizedIds = userIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    if (normalizedIds.isEmpty) {
      return [];
    }

    const batchSize = 30;

    final profilesById = <String, Map<String, dynamic>>{};

    for (var i = 0; i < normalizedIds.length; i += batchSize) {
      final end = (i + batchSize < normalizedIds.length)
          ? i + batchSize
          : normalizedIds.length;

      final batchIds = normalizedIds.sublist(i, end);

      final snapshot = await _directory
          .where(FieldPath.documentId, whereIn: batchIds)
          .get();
      for (final document in snapshot.docs) {
        profilesById[document.id] = _readCard(document);
      }
    }

    // Preserve the original UID order.
    return normalizedIds
        .where((id) => profilesById.containsKey(id))
        .map((id) => profilesById[id]!)
        .toList();
  }

  // Check whether technician onboarding is complete.
  Future<bool> isOnboardingCompleted(String userId) async {
    final profile = await getProfile(userId);

    return profile?['onboardingCompleted'] == true;
  }

  // Mark technician onboarding as complete.
  Future<void> completeOnboarding(String userId) async {
    final doc = _profilesCollection.doc(userId);
    await _firestore.runTransaction((tx) async {
      final data = (await tx.get(doc)).data();
      if (data == null) throw StateError('Missing technician profile');
      tx.update(doc, {
        'onboardingCompleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.set(_directory.doc(userId), _card(data));
    });
  }

  // Publish legacy profiles on their owner's next sign-in.
  Future<void> publishIfMissing(String userId) async {
    final card = _directory.doc(userId);
    await _firestore.runTransaction((tx) async {
      if ((await tx.get(card)).exists) return;
      final data = (await tx.get(_profilesCollection.doc(userId))).data();
      if (data != null && data['onboardingCompleted'] == true) {
        tx.set(card, _card(data));
      }
    });
  }
}

Map<String, List<String>> coverageFields(List<ServiceLocation> places) {
  if (places.isEmpty) throw ArgumentError('Add a service area');
  final seen = <ServiceLocation>[];
  for (final p in places) {
    if (!ServiceLocation.validPart(p.city) ||
        !ServiceLocation.validPart(p.area) ||
        seen.any((other) => other.serves(p) && p.serves(other))) {
      throw ArgumentError('Invalid or duplicate service area');
    }
    seen.add(p);
  }
  return {
    'cities': places.map((p) => p.city).toSet().toList(),
    'serviceAreas': places.map((p) => p.coverage).toList(),
  };
}
