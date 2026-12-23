import '../../bookings/booking_screen.dart';
import '../../quotations/quotation_screen.dart';
import '../../requests/request_list_screen.dart';
import '../../../shared/widgets/buttons/dashboard_navigation.dart';
import '../../../shared/widgets/buttons/press_surface.dart';
import 'portfolio_screen.dart';
import 'technician_schedule_editor.dart';
import '../weekly_schedule.dart';
import '../../../shared/widgets/containers/profile_photo.dart';
import 'technician_service_editor.dart';
import 'technician_coverage_editor.dart';
import 'technician_profile_editor.dart';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/containers/app_avatar.dart';
import '../../../shared/widgets/containers/app_empty_state.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../catalogue/service_catalogue.dart';
import '../../catalogue/service_icon.dart';
import '../../location/service_location.dart';

class TechnicianDashboardScreen extends StatefulWidget {
  const TechnicianDashboardScreen({super.key});
  @override
  State<TechnicianDashboardScreen> createState() =>
      _TechnicianDashboardScreenState();
}

class _TechnicianDashboardScreenState extends State<TechnicianDashboardScreen> {
  late final auth = context.read<AuthProvider>();
  late final sessions = auth.authStateChanges.map((u) => u?.uid).distinct();

  @override
  Widget build(BuildContext context) => StreamBuilder<String?>(
    initialData: auth.currentUser?.uid,
    stream: sessions,
    builder: (context, session) {
      final uid = session.data;
      if (uid == null || session.hasError || uid != auth.currentUser?.uid) {
        return _access(context);
      }
      return _Account(key: ValueKey(uid), uid: uid);
    },
  );
}

Widget _access(BuildContext context) => Scaffold(
  body: SafeArea(
    child: AppEmptyState(
      icon: Icons.lock_outline_rounded,
      title: 'Technician account required',
      description:
          'Sign in with your technician account to open this workspace.',
      actionLabel: 'Go to login',
      onActionPressed: () => context.go('/login'),
    ),
  ),
);

class _Account extends StatefulWidget {
  const _Account({super.key, required this.uid});
  final String uid;
  @override
  State<_Account> createState() => _AccountState();
}

class _AccountState extends State<_Account> {
  late Future<Map<String, dynamic>?> profile = _load();
  Future<Map<String, dynamic>?> _load() async {
    final auth = context.read<AuthProvider>();
    final user = await auth.getCurrentUserProfile();
    if (user?['role'] != 'technician' ||
        user?['profileCompleted'] != true ||
        auth.currentUser?.uid != widget.uid) {
      return null;
    }
    final data = await auth.getTechnicianProfile();
    if (data == null ||
        data['userId'] != widget.uid ||
        auth.currentUser?.uid != widget.uid) {
      throw StateError('Profile unavailable');
    }
    return data;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
    future: profile,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return Scaffold(
          body: SafeArea(
            child: AppEmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Couldn’t load your workspace',
              description: 'Check your connection and try again.',
              actionLabel: 'Retry',
              onActionPressed: () => setState(() => profile = _load()),
            ),
          ),
        );
      }
      final data = snapshot.data;
      if (data == null) return _access(context);
      if (data['onboardingCompleted'] != true) {
        return Scaffold(
          body: SafeArea(
            child: AppEmptyState(
              icon: Icons.handyman_outlined,
              title: 'Finish your profile',
              description:
                  'Complete technician onboarding to open your workspace.',
              actionLabel: 'Continue onboarding',
              onActionPressed: () => context.go('/technician-onboarding'),
            ),
          ),
        );
      }
      return TechnicianWorkspace(profile: data);
    },
  );
}

class TechnicianWorkspace extends StatefulWidget {
  const TechnicianWorkspace({super.key, required this.profile});
  final Map<String, dynamic> profile;
  @override
  State<TechnicianWorkspace> createState() => _TechnicianWorkspaceState();
}

class _TechnicianWorkspaceState extends State<TechnicianWorkspace> {
  int tab = 0;
  bool signingOut = false;
  bool editingSchedule = false;
  bool editingServices = false;
  bool editing = false, editingCoverage = false;
  late Map<String, dynamic> data = widget.profile;
  static const titles = ['Overview', 'Services', 'Schedule', 'Profile'];
  static const icons = [
    Icons.dashboard_outlined,
    Icons.handyman_outlined,
    Icons.calendar_month_outlined,
    Icons.person_outline_rounded,
  ];
  Widget _dayTile(
    WeeklySchedule schedule,
    int index,
    String label,
    ColorScheme scheme,
  ) {
    final today = WeeklySchedule.today();
    final date = DateTime(
      today.year,
      today.month,
      today.day + index + 1 - today.weekday,
    );
    final active = schedule.hoursOn(date) != null;
    final current = today.weekday == index + 1;
    return Semantics(
      label: '$label, ${active ? "working" : "off"}',
      selected: current,
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: active
              ? scheme.primary.withValues(alpha: .11)
              : scheme.surfaceContainerHighest.withValues(alpha: .55),
          border: Border.all(
            color: current ? scheme.primary : Colors.transparent,
          ),
        ),
        child: Column(
          children: [
            FittedBox(
              child: Text(
                label.substring(0, 2),
                style: TextStyle(
                  fontSize: 11,
                  color: active ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                date.day.toString(),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            if (active)
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary,
                ),
              )
            else
              const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => signingOut = true);
    if (await context.read<AuthProvider>().signOut()) {
      router.go('/login');
    } else if (mounted) {
      setState(() => signingOut = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not sign out. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (editingSchedule) {
      return TechnicianScheduleEditor(
        profile: data,
        onClose: (updated) => setState(() {
          if (updated != null) data = updated;
          editingSchedule = false;
        }),
      );
    }
    if (editingServices) {
      return TechnicianServiceEditor(
        profile: data,
        onClose: (updated) => setState(() {
          if (updated != null) data = updated;
          editingServices = false;
        }),
      );
    }
    if (editingCoverage) {
      return TechnicianCoverageEditor(
        profile: data,
        onClose: (updated) => setState(() {
          if (updated != null) data = updated;
          editingCoverage = false;
        }),
      );
    }
    if (editing) {
      return TechnicianProfileEditor(
        profile: data,
        onClose: (updated) {
          setState(() {
            if (updated != null) data = updated;
            editing = false;
          });
        },
      );
    }
    String field(String key) => data[key]?.toString().trim() ?? '';
    List<String> values(dynamic list) => list is List
        ? list.whereType<String>().where((v) => v.trim().isNotEmpty).toList()
        : [];
    final name = field('fullName');
    final services = values(data['serviceCategories']);
    final areas = values(data['serviceAreas']);
    final cities = values(data['cities']);
    final availability = data['availability'] is Map
        ? data['availability'] as Map
        : const {};
    final weekly = WeeklySchedule.read(availability);
    final special =
        weekly.exceptions.keys
            .where(
              (key) =>
                  key.compareTo(WeeklySchedule.key(WeeklySchedule.today())) >=
                  0,
            )
            .toList()
          ..sort();
    final days = values(availability['workingDays']);
    final hours = ['startTime', 'endTime']
        .map((key) {
          final raw = availability[key];
          return raw is String && raw.contains(':')
              ? WeeklySchedule.parse(raw)?.format(context) ?? raw
              : raw;
        })
        .whereType<String>()
        .join(' – ');
    final coverage = areas
        .map(ServiceLocation.readCoverage)
        .whereType<ServiceLocation>()
        .toList();
    Widget row(IconData icon, String title, String subtitle, {int? target}) =>
        ListTile(
          leading: CircleAvatar(
            backgroundColor: scheme.primary.withValues(alpha: 0.09),
            foregroundColor: scheme.primary,
            child: Icon(icon, size: 21),
          ),
          title: Text(title),
          subtitle: subtitle.isEmpty ? null : Text(subtitle),
          trailing: target == null ? null : const Icon(Icons.chevron_right),
          onTap: target == null ? null : () => setState(() => tab = target),
        );
    Widget section(String title, List<Widget> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        Material(
          color: scheme.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: scheme.onSurface.withValues(alpha: 0.08)),
          ),
          child: Column(
            children: [
              for (final (i, item) in items.indexed) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 68,
                    color: scheme.outlineVariant.withValues(alpha: .45),
                  ),
                item,
              ],
            ],
          ),
        ),
      ],
    );
    Widget service(String label) {
      final item = CatalogueService.values
          .where((s) => s.offeredBy([label]))
          .firstOrNull;
      return ListTile(
        leading: item == null ? Icon(icons[1]) : ServiceIcon(item),
        title: Text(label),
        subtitle: item == null ? null : Text(item.group.name),
      );
    }

    return Scaffold(
      bottomNavigationBar: DashboardNavigation(
        index: tab,
        onSelect: (i) => setState(() => tab = i),
        items: [
          for (final (i, title) in titles.indexed)
            (
              title,
              icons[i],
              const [
                Icons.dashboard_rounded,
                Icons.handyman_rounded,
                Icons.calendar_month_rounded,
                Icons.person_rounded,
              ][i],
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          key: PageStorageKey(tab),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            Text(
              tab == 0 ? 'My workspace' : titles[tab],
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            if (tab == 0 || tab == 3) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.deepEmerald, Color(0xff06483f)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Material(
                          shape: const CircleBorder(),
                          color: Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: AppAvatar(
                              name: name,
                              imageUrl: field('profilePhotoUrl'),
                              size: 64,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              if (field('businessName').isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Text(
                                    field('businessName'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.champagneGold,
                                    ),
                                  ),
                                ),
                              if (field('experienceRange').isNotEmpty)
                                Text(
                                  field('experienceRange'),
                                  style: const TextStyle(color: Colors.white70),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (tab == 0) ...[
                      const Divider(height: 36, color: Colors.white24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final stat in [
                            (services.length, 'Services offered'),
                            (cities.toSet().length, 'Cities served'),
                            (days.length, 'Days per week'),
                          ])
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    stat.$1.toString(),
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.champagneGold,
                                    ),
                                  ),
                                  Text(
                                    stat.$2,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (tab == 3)
                Center(
                  child: PhotoButton(
                    public: true,
                    onSave: (photo) async {
                      final updated = await context
                          .read<AuthProvider>()
                          .updateListing(data['userId'], data, photo: photo);
                      if (mounted) setState(() => data = updated);
                    },
                  ),
                ),
            ],
            if (tab == 0) ...[
              const SizedBox(height: 18),
              Material(
                color: scheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: .45),
                  ),
                ),
                child: PressSurface(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => tab = 2),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: scheme.primary.withValues(
                                alpha: .1,
                              ),
                              foregroundColor: scheme.primary,
                              child: const Icon(Icons.schedule_rounded),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Today in Pakistan',
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    weekly.hoursOn(WeeklySchedule.today()) ??
                                        (days.isEmpty
                                            ? 'Set working hours'
                                            : 'Day off'),
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: scheme.primary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            for (final (index, day)
                                in WeeklySchedule.weekdays.indexed)
                              Expanded(
                                child: _dayTile(weekly, index, day, scheme),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (tab == 0)
              section('Manage business', [
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: scheme.primary.withValues(alpha: .09),
                    foregroundColor: scheme.primary,
                    child: const Icon(Icons.assignment_outlined),
                  ),
                  title: const Text('Job requests'),
                  subtitle: const Text('Find work in your service areas'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openRequests(context, technician: data),
                ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: scheme.primary.withValues(alpha: .09),
                    foregroundColor: scheme.primary,
                    child: const Icon(Icons.event_available_outlined),
                  ),
                  title: const Text('My bookings'),
                  subtitle: const Text('Appointments, active jobs and history'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openTechnicianBookings(context),
                ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: scheme.primary.withValues(alpha: .09),
                    foregroundColor: scheme.primary,
                    child: const Icon(Icons.receipt_long_outlined),
                  ),
                  title: const Text('My quotations'),
                  subtitle: const Text('Manage your offers'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openQuotes(context, technician: data),
                ),
                row(
                  icons[1],
                  'Services and coverage',
                  services.take(3).join(' • '),
                  target: 1,
                ),

                row(
                  icons[3],
                  'Professional profile',
                  'View your details',
                  target: 3,
                ),
              ]),
            if (tab == 1) ...[
              section('Services offered', [
                for (final label in services) service(label),
                if (services.isEmpty)
                  const ListTile(title: Text('No services listed')),
              ]),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: () => setState(() => editingServices = true),
                icon: const Icon(Icons.tune_rounded),
                label: const Text('Edit services'),
              ),
              section('Service coverage', [
                if (coverage.isNotEmpty)
                  for (final p in coverage)
                    row(Icons.location_on_outlined, p.label, p.contextLabel)
                else ...[
                  row(
                    Icons.location_city_outlined,
                    'Cities',
                    cities.join(', '),
                  ),
                  row(Icons.map_outlined, 'Areas', areas.join(', ')),
                ],
              ]),
              FilledButton.icon(
                onPressed: () => setState(() => editingCoverage = true),
                icon: const Icon(Icons.edit_location_alt_outlined),
                label: const Text('Edit coverage'),
              ),
            ],
            if (tab == 2) ...[
              if (special.isNotEmpty)
                section('Schedule exceptions', [
                  for (final key in special)
                    row(
                      Icons.event_outlined,
                      key,
                      weekly.exceptions[key] == 'closed'
                          ? 'Day off'
                          : weekly.exceptions[key]!,
                    ),
                ]),
              section('Weekly availability', [
                if (days.isEmpty)
                  const ListTile(title: Text('No working days listed')),
                for (final day in days) row(Icons.schedule, day, hours),
              ]),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => setState(() => editingSchedule = true),
                icon: const Icon(Icons.edit_calendar_outlined),
                label: const Text('Edit availability'),
              ),
            ],
            if (tab == 3) ...[
              section('About you', [
                row(Icons.badge_outlined, 'Professional bio', field('bio')),
                row(
                  Icons.phone_outlined,
                  'Private phone number',
                  field('phoneNumber'),
                ),
              ]),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: signingOut
                    ? null
                    : () {
                        ScaffoldMessenger.of(context).removeCurrentSnackBar();
                        setState(() => editing = true);
                      },
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit profile'),
              ),
              const SizedBox(height: 8),
              PortfolioLink(data['userId'], editable: true),
              OutlinedButton.icon(
                onPressed: signingOut ? null : _signOut,
                icon: const Icon(Icons.logout),
                label: const Text('Sign out'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
