import 'package:material_ui/material_ui.dart';

class DashboardNavigation extends StatelessWidget {
  const DashboardNavigation({
    super.key,
    required this.index,
    required this.items,
    required this.onSelect,
  });
  final int index;
  final List<(String, IconData, IconData)> items;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: .45)),
        ),
      ),
      position: DecorationPosition.foreground,
      child: NavigationBar(
        height: 76,
        elevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        animationDuration: duration,
        indicatorColor: scheme.primary.withValues(alpha: .13),
        selectedIndex: index,
        onDestinationSelected: (i) {
          if (i != index) onSelect(i);
        },
        destinations: [
          for (final (i, item) in items.indexed)
            NavigationDestination(
              label: item.$1,
              icon: AnimatedScale(
                scale: index == i ? 1.09 : 1,
                duration: duration,
                curve: Curves.easeOutCubic,
                child: Icon(
                  index == i ? item.$3 : item.$2,
                  size: 23,
                  color: index == i ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
