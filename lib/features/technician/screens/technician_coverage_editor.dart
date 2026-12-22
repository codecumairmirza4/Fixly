import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../authentication/providers/auth_provider.dart';
import '../../location/location_picker.dart';
import '../../location/service_location.dart';
import '../technician_details.dart';

class TechnicianCoverageEditor extends StatefulWidget {
  const TechnicianCoverageEditor({
    super.key,
    required this.profile,
    required this.onClose,
  });
  final Map<String, dynamic> profile;
  final ValueChanged<Map<String, dynamic>?> onClose;
  @override
  State<TechnicianCoverageEditor> createState() => _CoverageState();
}

class _CoverageState extends State<TechnicianCoverageEditor> {
  final places = <ServiceLocation>[];
  bool saving = false, review = false, confirmed = false, conflict = false;
  String? error;
  List<String> values(String key) =>
      (widget.profile[key] as List? ?? []).whereType<String>().toList();

  @override
  void initState() {
    super.initState();
    final cities = values('cities');
    for (final raw in values('serviceAreas')) {
      final p =
          ServiceLocation.readCoverage(raw) ??
          (cities.length == 1 && !raw.startsWith('v1:')
              ? ServiceLocation(cities.single, area: raw)
              : null);
      if (p == null ||
          !ServiceLocation.validPart(p.city) ||
          !ServiceLocation.validPart(p.area) ||
          duplicate(p)) {
        review = true;
      } else {
        places.add(p);
      }
    }
    review = review || cities.any((c) => !places.any((p) => p.city == c));
  }

  bool duplicate(ServiceLocation p) =>
      places.any((other) => other.serves(p) && p.serves(other));

  Future<void> add() async {
    final p = await pickLocation(context, coverageOnly: true);
    if (!mounted || p == null) return;
    setState(() {
      if (duplicate(p)) {
        error = 'This area is already listed.';
        return;
      }
      places.add(p);
      error = null;
    });
  }

  Future<void> save() async {
    if (saving) return;
    final auth = context.read<AuthProvider>();
    final owner = widget.profile['userId'] as String;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final updated = conflict
          ? await auth.getTechnicianProfile()
          : await auth.updateTechnicianCoverage(
              owner,
              widget.profile,
              List.unmodifiable(places),
            );
      if (!mounted) return;
      if (updated == null ||
          updated['userId'] != owner ||
          auth.currentUser?.uid != owner) {
        throw StateError('Account changed');
      }
      if (!conflict) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Service coverage updated.')),
        );
      }
      widget.onClose(updated);
    } on ProfileConflict {
      if (mounted) setState(() => conflict = true);
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Could not update coverage. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locked = saving || conflict;
    void cancel() => widget.onClose(null);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !saving) cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit coverage'),
          leading: IconButton(
            tooltip: 'Cancel',
            onPressed: saving ? null : cancel,
            icon: const Icon(Icons.close),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              Text('Where do you work?', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'Add the neighbourhoods you serve. Customers see your service areas on your public profile.',
              ),
              if (review) ...[
                const SizedBox(height: 16),
                Text(
                  'Check your older listing. Some areas could not be matched to a city. Add any missing areas before saving.',
                ),
                Text(
                  [
                    ...values('cities'),
                    ...values('serviceAreas')
                        .where((s) => !s.startsWith('v1:')),
                  ].join(', '),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Replace my old listing with the areas below',
                  ),
                  value: confirmed,
                  onChanged: locked
                      ? null
                      : (v) => setState(() => confirmed = v == true),
                ),
              ],
              const SizedBox(height: 16),
              for (final place in places)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.location_on_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(place.label),
                  subtitle: Text(place.contextLabel),
                  trailing: IconButton(
                    tooltip: 'Remove ${place.label}',
                    icon: const Icon(Icons.close),
                    onPressed: locked
                        ? null
                        : () => setState(() {
                            places.remove(place);
                            error = null;
                          }),
                  ),
                ),
              if (places.isEmpty)
                const Text('Add at least one service area to save.'),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: locked ? null : add,
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Add service area'),
              ),
              if (conflict)
                const Text(
                  'Coverage changed elsewhere. Reload to discard your draft and see the latest areas.',
                ),
              if (error != null)
                Text(error!, style: TextStyle(color: theme.colorScheme.error)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed:
                    saving ||
                        (!conflict && (places.isEmpty || review && !confirmed))
                    ? null
                    : save,
                child: Text(
                  saving
                      ? 'Please wait…'
                      : conflict
                      ? 'Reload coverage'
                      : 'Save coverage',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
