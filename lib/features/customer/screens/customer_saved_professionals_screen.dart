import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/containers/app_empty_state.dart';
import '../providers/professionals.dart';
import '../widgets/professional_card.dart';

class CustomerSavedProfessionalsScreen extends StatelessWidget {
  const CustomerSavedProfessionalsScreen({
    super.key,
    required this.onExploreTap,
  });
  final VoidCallback onExploreTap;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saved Professionals',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Quick access to your favourite professionals.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(child: _buildContent(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final state = context.watch<Professionals>();
    final professionals = state.favourites;
    if (state.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.failed) {
      return _buildErrorState(state);
    }

    if (professionals.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: professionals.length,
        separatorBuilder: (context, index) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          return ProfessionalCard(professionals[index]);
        },
      ),
    );
  }

  Widget _buildEmptyState() => AppEmptyState(
    icon: Icons.favorite_border_rounded,
    title: 'No Saved Professionals Yet',
    description:
        'Tap the heart on a professional’s card to keep their profile here.',
    actionLabel: 'Explore services',
    onActionPressed: onExploreTap,
  );

  Widget _buildErrorState(Professionals state) => AppEmptyState(
    icon: Icons.cloud_off_rounded,
    title: 'Couldn’t load saved professionals',
    description: 'Check your connection and try again.',
    actionLabel: 'Try again',
    onActionPressed: state.refresh,
  );
}
