import '../../../shared/widgets/containers/app_avatar.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../location/service_location.dart';
import '../providers/professionals.dart';
import '../screens/professional_details_screen.dart';
import 'save_professional_button.dart';

class ProfessionalCard extends StatelessWidget {
  const ProfessionalCard(this.professional, {super.key});
  final Map<String, dynamic> professional;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = context.read<Professionals>();

    final technicianId = professional['userId']?.toString() ?? '';
    final name = professional['fullName']?.toString() ?? 'Professional';
    final experience = professional['experienceRange']?.toString() ?? '';

    final photoUrl = professional['profilePhotoUrl']?.toString();

    final categories = List<String>.from(
      professional['serviceCategories'] ?? [],
    );

    final serviceAreas = List<String>.from(professional['serviceAreas'] ?? []);

    final cities = List<String>.from(professional['cities'] ?? []);

    final pairs = serviceAreas
        .map(ServiceLocation.readCoverage)
        .whereType<ServiceLocation>()
        .toList();
    final location = pairs.isNotEmpty
        ? pairs.map((p) => p.label).join(' • ')
        : [
            ...serviceAreas,
            ...cities,
          ].where((item) => item.trim().isNotEmpty).toSet().join(', ');

    return Material(
      color: scheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.12)),
      ),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ChangeNotifierProvider.value(
              value: state,
              child: ProfessionalDetailsScreen(professional),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAvatar(name: name, imageUrl: photoUrl, size: 54),
              SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (professional['businessName'] case final String business
                        when business.isNotEmpty)
                      Text(
                        business,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (experience.isNotEmpty) ...[
                      SizedBox(height: 5),
                      Text(
                        experience,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (categories.isNotEmpty) ...[
                      SizedBox(height: 9),
                      Text(
                        categories.join(' • '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                    if (location.isNotEmpty) ...[
                      SizedBox(height: 7),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 5),
              SaveProfessionalButton(technicianId),
            ],
          ),
        ),
      ),
    );
  }
}
