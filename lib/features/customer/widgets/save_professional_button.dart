import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/professionals.dart';

class SaveProfessionalButton extends StatelessWidget {
  const SaveProfessionalButton(this.technicianId, {super.key});
  final String technicianId;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<Professionals>();
    final scheme = Theme.of(context).colorScheme;
    final saved = state.saved(technicianId);
    final busy = state.pending(technicianId);
    return IconButton(
      onPressed: busy || technicianId.isEmpty
          ? null
          : () async {
              final success = await state.toggle(technicianId);
              if (context.mounted && !success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Could not update saved professionals. Please try again.',
                    ),
                  ),
                );
              }
            },
      tooltip: saved ? 'Remove from saved' : 'Save professional',
      icon: busy
          ? SizedBox(
              height: 19,
              width: 19,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.primary,
              ),
            )
          : Icon(
              saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: scheme.primary,
              size: 23,
            ),
    );
  }
}
