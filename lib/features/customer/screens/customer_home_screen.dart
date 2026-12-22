import '../../../shared/widgets/buttons/dashboard_navigation.dart';
import '../../../shared/widgets/buttons/press_surface.dart';
import '../../../shared/widgets/containers/app_avatar.dart';
import '../../catalogue/service_catalogue.dart';
import '../../location/customer_location.dart';

import 'package:provider/provider.dart';

import '../../authentication/providers/auth_provider.dart';
import '../providers/professionals.dart';
import '../services/professional_directory.dart';
import '../widgets/professional_card.dart';
import 'customer_explore_screen.dart';
import 'customer_profile_screen.dart';
import 'customer_bookings_screen.dart';
import 'customer_saved_professionals_screen.dart';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth, User;
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  final _session = FirebaseAuth.instance.authStateChanges();
  ColorScheme get scheme => Theme.of(context).colorScheme;
  int _selectedIndex = 0;

  void _openExplore([ServiceGroup? group, CatalogueService? service]) {
    setState(() {
      _pages[1] = CustomerExploreScreen(
        key: UniqueKey(),
        initialGroup: group,
        initialService: service,
      );
      _selectedIndex = 1;
    });
  }

  late final List<Widget> _pages = [
    _HomeTab(onExploreTap: _openExplore),
    const CustomerExploreScreen(),
    CustomerSavedProfessionalsScreen(onExploreTap: _openExplore),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: StreamBuilder<User?>(
        stream: _session,
        initialData: FirebaseAuth.instance.currentUser,
        builder: (context, snapshot) {
          final user = snapshot.data;
          final auth = context.read<AuthProvider>();
          return ChangeNotifierProvider(
            key: ValueKey(user?.uid),
            create: (_) => CustomerLocation(user?.uid),
            child: ChangeNotifierProvider(
              create: (scope) => Professionals(
                () async {
                  if (user == null) throw StateError('Sign in required');
                  final location = scope.read<CustomerLocation>();
                  await location.restore();
                  return loadDirectory(user, location.discovery);
                },
                (id, save) async {
                  if (user == null || auth.currentUser?.uid != user.uid) {
                    return false;
                  }
                  return save
                      ? auth.saveProfessional(id)
                      : auth.removeSavedProfessional(id);
                },
              )..refresh(),
              child: StreamProvider<({String? photo})?>(
                initialData: null,
                create: (_) => user == null
                    ? const Stream.empty()
                    : auth.customerPhotos(user.uid),
                catchError: (_, _) => null,
                child: IndexedStack(
                  index: _selectedIndex,
                  children: [
                    ..._pages,
                    CustomerBookingsScreen(
                      onExplore: _openExplore,
                      customerId: _selectedIndex == 3 ? user?.uid : null,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: DashboardNavigation(
        index: _selectedIndex,
        onSelect: (i) => setState(() => _selectedIndex = i),
        items: const [
          ('Home', Icons.home_outlined, Icons.home_rounded),
          ('Explore', Icons.explore_outlined, Icons.explore_rounded),
          ('Saved', Icons.favorite_border_rounded, Icons.favorite_rounded),
          (
            'Bookings',
            Icons.calendar_month_outlined,
            Icons.calendar_month_rounded,
          ),
        ],
      ),
    );
  }
}

// CUSTOMER HOME

class _HomeTab extends StatefulWidget {
  final void Function([ServiceGroup?, CatalogueService?]) onExploreTap;

  const _HomeTab({required this.onExploreTap});

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  ColorScheme get scheme => Theme.of(context).colorScheme;
  bool _showRecentlyUsed = false;
  bool _showAllPopularServices = false;

  @override
  Widget build(BuildContext context) {
    final address = context.watch<CustomerLocation>();
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 15, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            if (address.current != null && !address.current!.complete)
              TextButton.icon(
                onPressed: () => chooseCustomerLocation(context),
                icon: const Icon(Icons.info_outline),
                label: Text('Complete your service address'),
              ),
            SizedBox(height: 10),
            _buildSearchBar(),
            SizedBox(height: 16),
            _buildFeaturedBanner(),
            SizedBox(height: 26),
            _buildSectionHeading(
              'Our Services',
              'See All',
              widget.onExploreTap,
            ),
            const SizedBox(height: 4),
            _buildCategories(),
            SizedBox(height: 22),
            _buildSectionHeading(
              'Services for You',
              'See All',
              widget.onExploreTap,
            ),
            const SizedBox(height: 4),
            _buildServiceTabs(),
            SizedBox(height: 14),
            _showRecentlyUsed
                ? _buildRecentlyUsedServices()
                : _buildPopularServices(),
            SizedBox(height: 27),
            _buildSectionHeading(
              'Recommended Professionals',
              'Refresh',
              context.read<Professionals>().refresh,
            ),
            SizedBox(height: 14),
            if (address.current?.complete == true)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final city in [false, true])
                      ChoiceChip(
                        label: Text(city ? 'Whole city' : 'My area'),
                        selected: address.wholeCity == city,
                        onSelected: (selected) {
                          if (!selected) return;
                          address.changeScope(city);
                          context.read<Professionals>().refresh();
                        },
                      ),
                  ],
                ),
              ),
            Consumer<Professionals>(
              builder: (context, state, _) {
                if (state.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.failed) {
                  return TextButton.icon(
                    onPressed: state.refresh,
                    icon: Icon(Icons.refresh),
                    label: Text('Could not load professionals. Retry'),
                  );
                }
                final profiles = state.featured;
                if (profiles.isEmpty && state.hasMore) {
                  return state.loadingMore
                      ? const LinearProgressIndicator()
                      : OutlinedButton(
                          onPressed: state.loadMore,
                          child: Text(
                            state.pageFailed
                                ? 'Retry search'
                                : 'Check more professionals in this area',
                          ),
                        );
                }
                if (profiles.isEmpty) {
                  return Material(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    child: ListTile(
                      leading: Icon(
                        Icons.travel_explore,
                        color: scheme.primary,
                      ),
                      title: Text(
                        address.wholeCity
                            ? 'No matches in this city yet'
                            : 'No matching professionals yet',
                      ),
                      subtitle: Text(
                        address.current?.complete == true && !address.wholeCity
                            ? 'Try Whole city or change your location.'
                            : 'Choose a different service location.',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => chooseCustomerLocation(context),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final profile in profiles)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ProfessionalCard(profile),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // HEADER

  void _openProfile() {
    final auth = context.read<AuthProvider>();
    final location = context.read<CustomerLocation>();
    final professionals = context.read<Professionals>();
    final photo = context.read<({String? photo})?>();
    final uid = location.uid;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (route) => StreamBuilder<String?>(
          stream: auth.authStateChanges.map((user) => user?.uid).distinct(),
          initialData: uid,
          builder: (_, session) {
            if (session.hasError ||
                session.data != uid ||
                auth.currentUser?.uid != uid) {
              return Scaffold(
                appBar: AppBar(),
                body: const Center(
                  child: Text('Sign in again to view your profile.'),
                ),
              );
            }
            return MultiProvider(
              providers: [
                ChangeNotifierProvider.value(value: location),
                ChangeNotifierProvider.value(value: professionals),
                StreamProvider<({String? photo})?>(
                  initialData: photo,
                  create: (_) => uid == null
                      ? const Stream.empty()
                      : auth.customerPhotos(uid),
                  catchError: (_, _) => photo,
                ),
              ],
              child: CustomerProfileScreen(onBack: () => Navigator.pop(route)),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final user = context.watch<AuthProvider>().currentUser;
    final fullName = user?.displayName?.trim();

    final firstName = (fullName == null || fullName.isEmpty)
        ? 'there'
        : fullName.split(RegExp(r'\s+')).first;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, $firstName',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: scheme.onSurface,
                ),
              ),
              SizedBox(height: 2),
              PressSurface(
                onTap: () => chooseCustomerLocation(context),
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        size: 18,
                        color: scheme.primary,
                      ),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          context.watch<CustomerLocation>().current?.label ??
                              'Select location',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: scheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          button: true,
          label: 'Open profile settings',
          excludeSemantics: true,
          onTap: _openProfile,
          child: Tooltip(
            message: 'Open profile settings',
            child: PressSurface(
              onTap: _openProfile,
              borderRadius: BorderRadius.circular(36),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    width: 1.5,
                    color: scheme.primary.withValues(alpha: .36),
                  ),
                ),
                child: AppAvatar(
                  key: ValueKey(user?.uid),
                  size: 62,
                  name: fullName,
                  imageUrl:
                      context.watch<({String? photo})?>()?.photo ??
                      user?.photoURL,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // SEARCH BAR

  Widget _buildSearchBar() {
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: PressSurface(
        borderRadius: BorderRadius.circular(18),
        onTap: widget.onExploreTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.onSurface.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 23, color: scheme.primary),
              SizedBox(width: 11),
              Expanded(
                child: Text(
                  'Search services',
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // FEATURED BANNER

  Widget _buildFeaturedBanner() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(19),
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/services/home_cleaning_feature.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: const Color(0xFF164F43),
                    child: const Align(
                      alignment: Alignment.centerRight,
                      child: Icon(
                        Icons.chair_rounded,
                        size: 115,
                        color: Color(0xFF477D6B),
                      ),
                    ),
                  );
                },
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      const Color(0xFF064C40).withValues(alpha: 0.98),
                      const Color(0xFF064C40).withValues(alpha: 0.92),
                      const Color(0xFF064C40).withValues(alpha: 0.12),
                    ],
                    stops: [
                      0.0,
                      MediaQuery.textScalerOf(context).scale(12) > 15
                          ? 0.86
                          : 0.55,
                      1.0,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(19, 18, 16, 17),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 170 * MediaQuery.textScalerOf(context).scale(12) / 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 3,
                        width: 34,
                        decoration: BoxDecoration(
                          color: AppColors.champagneGold,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Home Cleaning',
                        style: TextStyle(
                          fontSize: 21,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Professional cleaning services for your home.',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.45,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 13),
                      Material(
                        color: AppColors.champagneGold,
                        borderRadius: BorderRadius.circular(25),
                        child: PressSurface(
                          borderRadius: BorderRadius.circular(25),
                          onTap: () => widget.onExploreTap(
                            ServiceGroup.cleaning,
                            CatalogueService.cleaning,
                          ),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 14,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Explore',
                                  style: TextStyle(
                                    color: AppColors.deepEmerald,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(width: 7),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
                                  color: AppColors.deepEmerald,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SECTION HEADING

  Widget _buildSectionHeading(String title, String action, VoidCallback onTap) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.35,
              color: scheme.onSurface,
            ),
          ),
        ),
        PressSurface(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Row(
              children: [
                Text(
                  action,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
                SizedBox(width: 3),
                Icon(
                  action == 'Refresh'
                      ? Icons.refresh_rounded
                      : Icons.arrow_forward_rounded,
                  size: 16,
                  color: scheme.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // SERVICE CATEGORIES

  Widget _buildCategories() {
    const categories = ServiceGroup.values;
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    return SizedBox(
      height: 86 + 34 * scale,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, _) => SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = categories[index];

          return PressSurface(
            onTap: () => widget.onExploreTap(category),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 22 + 82 * scale,
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 12),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: scheme.onSurface.withValues(alpha: 0.08),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: scheme.primary.withValues(alpha: .09),
                    child: Icon(category.icon, size: 24, color: scheme.primary),
                  ),
                  SizedBox(height: 9),
                  Text(
                    category.name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.15,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // SERVICES FOR YOU TABS

  Widget _buildServiceTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _buildServiceTab(
            title: 'Featured',
            icon: Icons.local_fire_department_rounded,
            isSelected: !_showRecentlyUsed,
            onTap: () {
              setState(() => _showRecentlyUsed = false);
            },
          ),
          _buildServiceTab(
            title: 'Recently Used',
            icon: Icons.history_rounded,
            isSelected: _showRecentlyUsed,
            onTap: () {
              setState(() => _showRecentlyUsed = true);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildServiceTab({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: PressSurface(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 5),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.deepEmerald : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : scheme.onSurfaceVariant,
              ),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // RECENTLY USED SERVICES

  Widget _buildRecentlyUsedServices() => ListTile(
    tileColor: scheme.surface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    leading: Icon(Icons.history_rounded, color: scheme.primary),
    title: const Text('No recent services'),
    subtitle: const Text('Explore services to find a professional.'),
    trailing: const Icon(Icons.chevron_right),
    onTap: widget.onExploreTap,
  );

  // POPULAR SERVICES

  Widget _buildPopularServices() {
    const services = CatalogueService.featured;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final columns = MediaQuery.sizeOf(context).width < 300 * scale ? 1 : 2;
    final visibleCount = _showAllPopularServices ? services.length : 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // SERVICE GRID
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: GridView.builder(
            key: ValueKey(_showAllPopularServices),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: visibleCount,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 142 + 56 * scale,
            ),
            itemBuilder: (context, index) {
              final service = services[index];

              return Material(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: PressSurface(
                  onTap: () => widget.onExploreTap(service.group, service),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: scheme.onSurface.withValues(alpha: 0.08),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // SERVICE PHOTOGRAPH
                        Expanded(
                          flex: 6,
                          child: Image.asset(
                            'assets/images/services/${service.id}.png',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return ColoredBox(
                                color: scheme.onSurface.withValues(alpha: 0.08),
                                child: Icon(
                                  Icons.image_outlined,
                                  color: scheme.onSurfaceVariant,
                                ),
                              );
                            },
                          ),
                        ),

                        // SERVICE INFORMATION
                        Padding(
                          padding: const EdgeInsets.fromLTRB(11, 8, 11, 9),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                  color: scheme.onSurface,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'View service',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // SHOW MORE / SHOW LESS
        if (services.length > 2) ...[
          SizedBox(height: 4),

          Center(
            child: Material(
              color: Colors.transparent,
              child: PressSurface(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  setState(() {
                    _showAllPopularServices = !_showAllPopularServices;
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _showAllPopularServices
                            ? 'Show Less'
                            : 'Show More Services',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                      SizedBox(width: 5),
                      AnimatedRotation(
                        turns: _showAllPopularServices ? 0.5 : 0,
                        duration: const Duration(milliseconds: 220),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 19,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
