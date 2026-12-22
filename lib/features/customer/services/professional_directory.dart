import '../../location/service_location.dart';

import 'package:firebase_auth/firebase_auth.dart';

import '../../authentication/services/user_profile_service.dart';
import '../../technician/services/technician_profile_service.dart';

typedef Profile = Map<String, dynamic>;
typedef Directory = ({
  List<Profile> cards,
  Set<String> featured,
  Set<String> saved,
  Future<ProfessionalPage> Function()? next,
});

Future<Directory> loadDirectory(User user, ServiceLocation? location) async {
  final technicians = TechnicianProfileService();
  final page = await technicians.featuredProfiles(location);
  final featured = page.cards;
  final ids = featured.map((card) => card['userId'] as String).toSet();
  final saved = (await UserProfileService().getSavedProfessionalIds(user.uid))
      .toSet();
  final remaining = await technicians.getProfilesByIds(
    saved.difference(ids).toList(),
  );
  return (
    cards: [...featured, ...remaining],
    featured: ids,
    saved: saved,
    next: page.next,
  );
}
