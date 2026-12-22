
import 'package:material_ui/material_ui.dart';

import 'app_bottom_navigation.dart';

class AppBottomNavigationPreviewScreen extends StatefulWidget {
  const AppBottomNavigationPreviewScreen({super.key});

  @override
  State<AppBottomNavigationPreviewScreen> createState() =>
      _AppBottomNavigationPreviewScreenState();
}

class _AppBottomNavigationPreviewScreenState
    extends State<AppBottomNavigationPreviewScreen> {
  int _selectedIndex = 0;

  static const List<AppBottomNavigationItem> _items = [
    AppBottomNavigationItem(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    AppBottomNavigationItem(
      label: 'Explore',
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore_rounded,
    ),
    AppBottomNavigationItem(
      label: 'Bookings',
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
    ),
    AppBottomNavigationItem(
      label: 'Chat',
      icon: Icons.chat_bubble_outline_rounded,
      selectedIcon: Icons.chat_bubble_rounded,
    ),
    AppBottomNavigationItem(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bottom Navigation'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _items[_selectedIndex].selectedIcon,
              size: 64,
              color: const Color(0xFF075E50),
            ),
            const SizedBox(height: 16),
            Text(
              '${_items[_selectedIndex].label} Selected',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap a navigation item below to switch tabs.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNavigation(
        items: _items,
        selectedIndex: _selectedIndex,
        onItemSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}
