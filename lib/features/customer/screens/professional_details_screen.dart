import '../../technician/screens/portfolio_screen.dart';
import '../../../shared/widgets/containers/app_avatar.dart';

import 'package:material_ui/material_ui.dart';

import '../../catalogue/service_catalogue.dart';
import '../../catalogue/service_icon.dart';
import '../../location/service_location.dart';
import '../services/professional_directory.dart';
import '../widgets/save_professional_button.dart';

class ProfessionalDetailsScreen extends StatelessWidget {
  const ProfessionalDetailsScreen(this.profile, {super.key});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final photo = profile['profilePhotoUrl'] as String?;
    final experience = profile['experienceRange']?.toString().trim() ?? '';
    List<String> labels(String key) => (profile[key] as List? ?? [])
        .whereType<String>()
        .map((v) => v.trim())
        .where((v) => v.isNotEmpty)
        .toSet()
        .toList();
    final services = labels('serviceCategories');
    final areas = labels('serviceAreas');
    final cities = labels('cities');
    final paired = areas
        .map(ServiceLocation.readCoverage)
        .whereType<ServiceLocation>()
        .toList();
    Widget section(String heading, List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Text(
          heading,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        Material(
          color: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: scheme.primary.withValues(alpha: 0.12)),
          ),
          child: Column(
            children: [
              for (final (i, row) in rows.indexed) ...[
                if (i > 0)
                  Divider(
                    indent: 56,
                    height: 1,
                    color: scheme.onSurface.withValues(alpha: 0.08),
                  ),
                row,
              ],
            ],
          ),
        ),
      ],
    );
    Widget serviceRow(String label) {
      final item = CatalogueService.values
          .where((s) => s.offeredBy([label]))
          .firstOrNull;
      return ListTile(
        leading: item == null
            ? Icon(Icons.handyman_outlined, color: scheme.primary)
            : ServiceIcon(item),
        title: Text(item?.name ?? label),
        subtitle: item == null ? null : Text(item.group.name),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Professional profile'),
        actions: [
          SaveProfessionalButton(profile['userId'] as String),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  AppAvatar(
                    name: profile['fullName'],
                    imageUrl: photo,
                    size: 88,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    profile['fullName'] as String? ?? 'Professional',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (profile['businessName'] case final String business
                      when business.isNotEmpty)
                    Text(
                      business,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (experience.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '$experience of experience',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
            if (profile['userId'] case final String uid when uid.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: PortfolioLink(uid),
              ),
            section('Services offered', [
              for (final label in services) serviceRow(label),
              if (services.isEmpty)
                const ListTile(title: Text('No services listed')),
            ]),
            section('Service coverage', [
              for (final p in paired)
                ListTile(
                  leading: Icon(
                    Icons.location_on_outlined,
                    color: scheme.primary,
                  ),
                  title: Text(p.label),
                  subtitle: Text(p.contextLabel),
                ),
              if (paired.isEmpty) ...[
                if (cities.isNotEmpty)
                  ListTile(
                    leading: Icon(
                      Icons.location_city_outlined,
                      color: scheme.primary,
                    ),
                    title: Text(cities.join(', ')),
                  ),
                if (areas.isNotEmpty)
                  ListTile(
                    leading: Icon(Icons.map_outlined, color: scheme.primary),
                    title: Text(areas.join(', ')),
                  ),
                if (cities.isEmpty && areas.isEmpty)
                  const ListTile(title: Text('No coverage listed')),
              ],
            ]),
          ],
        ),
      ),
    );
  }
}
