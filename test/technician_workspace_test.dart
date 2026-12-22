import 'package:fixly/app/theme/app_theme.dart';
import 'package:fixly/features/technician/weekly_schedule.dart';

import 'dart:convert';

import 'package:image/image.dart' as img;
import 'package:fixly/shared/widgets/containers/profile_photo.dart';
import 'package:fixly/features/location/service_location.dart';
import 'package:fixly/features/technician/services/technician_profile_service.dart';
import 'package:fixly/features/technician/technician_details.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:fixly/features/authentication/providers/auth_provider.dart';
import 'package:fixly/features/technician/screens/technician_dashboard_screen.dart';
import 'package:fixly/shared/widgets/containers/app_avatar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _User implements User {
  @override
  String get uid => 'tech';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends ChangeNotifier implements AuthProvider {
  _Auth(this.role);
  final String? role;
  @override
  User? get currentUser => role == null ? null : _User();
  @override
  Stream<User?> get authStateChanges => Stream.value(currentUser);
  @override
  Future<Map<String, dynamic>?> getCurrentUserProfile() async => {
    'role': role,
    'profileCompleted': true,
  };
  @override
  Future<Map<String, dynamic>?> getTechnicianProfile() async => {
    'userId': 'tech',
    'onboardingCompleted': true,
    'fullName': 'Test Professional',
    'experienceRange': '1–2 years',
    'serviceCategories': ['AC Service'],
    'cities': ['Islamabad'],
    'serviceAreas': ['E11'],
    'availability': {
      'workingDays': ['Monday'],
      'startTime': '9 AM',
      'endTime': '5 PM',
    },
    'phoneNumber': 'private phone',
  };
  @override
  Future<Map<String, dynamic>> updateTechnicianCoverage(
    String owner,
    Map<String, dynamic> original,
    List<ServiceLocation> next,
  ) async {
    return {...original, ...coverageFields(next)};
  }

  @override
  Future<Map<String, dynamic>> updateSchedule(
    String uid,
    Map<String, dynamic> original,
    WeeklySchedule schedule,
  ) async => {...original, 'availability': schedule.fields};
  @override
  Future<Map<String, dynamic>> updateListing(
    String owner,
    Map<String, dynamic> original, {
    String? photo,
    List<String>? services,
  }) async => {...original, 'serviceCategories': services};
  @override
  Future<Map<String, dynamic>> updateTechnicianDetails(
    String owner,
    TechnicianDetails original,
    TechnicianDetails next,
  ) async {
    expect(owner, 'tech');
    expect(next.valid, true);
    if (next.name == 'Conflicting name') throw const ProfileConflict();
    return {...(await getTechnicianProfile())!, ...next.fields};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Widget app(String? role) => ChangeNotifierProvider<AuthProvider>(
    create: (_) => _Auth(role),
    child: MaterialApp(
      theme: ThemeData.dark(),
      home: const TechnicianDashboardScreen(),
    ),
  );
  for (final role in [null, 'customer']) {
    testWidgets('workspace blocks $role', (tester) async {
      await tester.pumpWidget(app(role));
      await tester.pumpAndSettle();
      expect(find.text('Technician account required'), findsOneWidget);
      expect(find.byType(TechnicianWorkspace), findsNothing);
    });
  }
  testWidgets('technician sees own services, coverage, hours and profile', (
    tester,
  ) async {
    await tester.pumpWidget(app('technician'));
    await tester.pumpAndSettle();
    expect(find.text('TP'), findsOneWidget);
    for (final (tab, value) in [
      ('Services', 'E11'),
      ('Schedule', '9 AM – 5 PM'),
      ('Profile', 'private phone'),
    ]) {
      await tester.tap(
        find
            .descendant(
              of: find.byType(NavigationBar),
              matching: find.text(tab),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text(value), findsOneWidget);
    }
  });
  testWidgets('editing validates, preserves a conflicting draft and reloads', (
    tester,
  ) async {
    await tester.pumpWidget(app('technician'));
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      await tester.pumpAndSettle();
      final target = find.text(label).first;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Professional profile');
    await tap('Edit profile');
    expect(find.text('Test Professional'), findsOneWidget);
    await tap('Save changes');
    expect(find.textContaining('10 to 15 digits'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'Updated name');
    await tester.enterText(fields.at(1), 'Capital Workshop');
    await tester.enterText(fields.at(2), '03001234567');
    await tester.enterText(
      fields.last,
      'Air conditioner maintenance and repair',
    );
    await tap('Save changes');
    expect(find.text('Capital Workshop'), findsOneWidget);
    expect(find.text('Updated name'), findsOneWidget);
    expect(find.text('Edit profile'), findsOneWidget);
    await tap('Edit profile');
    await tester.enterText(fields.first, 'Conflicting name');
    await tap('Save changes');
    expect(find.text('Conflicting name'), findsOneWidget);
    await tap('Reload profile');
    expect(find.text('Test Professional'), findsOneWidget);
  });
  test('coverage is public only and rejects duplicates and empty lists', () {
    const p = ServiceLocation(
      'Islamabad',
      area: 'E11',
      house: 'private',
      street: 'private',
    );
    final fields = coverageFields([
      p,
      const ServiceLocation('Islamabad', area: 'F8'),
    ]);
    expect(fields['cities'], ['Islamabad']);
    expect(fields['serviceAreas']!.first, isNot(contains('private')));
    expect(
      p.matchesCoverage(fields['cities']!, fields['serviceAreas']!),
      isTrue,
    );
    expect(() => coverageFields([]), throwsArgumentError);
    expect(
      () =>
          coverageFields([p, const ServiceLocation('Islamabad', area: 'E-11')]),
      throwsArgumentError,
    );
  });
  testWidgets(
    'legacy service area can be saved but removing the last blocks save',
    (tester) async {
      await tester.pumpWidget(app('technician'));
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        await tester.pumpAndSettle();
        final target = find.text(label).first;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('Services and coverage');
      await tap('Edit coverage');
      expect(find.text('E11, Islamabad'), findsOneWidget);
      await tester.tap(find.byTooltip('Remove E11, Islamabad'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save coverage'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      await tap('Edit coverage');
      await tap('Save coverage');
      expect(find.text('Service coverage updated.'), findsOneWidget);
      expect(find.text('E11, Islamabad'), findsOneWidget);
    },
  );
  testWidgets('photo becomes a bounded square JPEG', (tester) async {
    final encoded = await tester.runAsync(
      () => thumbnail(img.encodePng(img.Image(width: 410, height: 210))),
    );
    expect(encoded, startsWith(photoPrefix));
    expect(encoded!.length, lessThanOrEqualTo(photoLimit));
    final decoded = img.decodeJpg(
      base64Decode(encoded.substring(photoPrefix.length)),
    )!;
    expect([decoded.width, decoded.height], [192, 192]);
  });
  testWidgets('edit services retains existing selection across search', (
    tester,
  ) async {
    await tester.pumpWidget(app('technician'));
    await tester.pumpAndSettle();
    for (final label in ['Services and coverage', 'Edit services']) {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    await tester.enterText(find.byType(TextField), 'tablet');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tablet Repair'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save services (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Tablet Repair'), findsOneWidget);
    expect(find.text('AC Service'), findsOneWidget);
  });
  test('weekly hours handle noon, midnight and reject reversed hours', () {
    expect(WeeklySchedule.parse('12 AM')!.hour, 0);
    expect(WeeklySchedule.parse('12:30 PM')!.hour, 12);
    expect(WeeklySchedule.parse('25:30'), isNull);
    expect(
      WeeklySchedule(
        ['Monday'],
        WeeklySchedule.parse('17:00'),
        WeeklySchedule.parse('9 AM'),
      ).error,
      isNotNull,
    );
    expect(
      WeeklySchedule(
        ['Tuesday', 'Monday'],
        WeeklySchedule.parse('9 AM'),
        WeeklySchedule.parse('5 PM'),
      ).fields,
      {
        'workingDays': ['Monday', 'Tuesday'],
        'startTime': '09:00',
        'endTime': '17:00',
      },
    );
  });
  testWidgets('schedule requires a day and reflects saved changes', (
    tester,
  ) async {
    await tester.pumpWidget(app('technician'));
    await tester.pumpAndSettle();
    Future<void> tap(String text) async {
      final target = find.text(text).first;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Schedule');
    await tap('Edit availability');
    await tap('Monday');
    expect(find.text('Choose at least one working day.'), findsOneWidget);
    await tap('Friday');
    await tap('Save availability');
    expect(find.text('Friday'), findsOneWidget);
    expect(find.text('Monday'), findsNothing);
  });
  test('exceptions override only the chosen date and round trip', () {
    final weekly = WeeklySchedule(
      ['Monday'],
      WeeklySchedule.parse('09:00'),
      WeeklySchedule.parse('17:00'),
      {'2027-01-04': 'closed', '2027-01-05': '10:00 – 13:00'},
    );
    final copy = WeeklySchedule.read(weekly.fields);
    expect(copy.hoursOn(DateTime(2027, 1, 4)), isNull);
    expect(copy.hoursOn(DateTime(2027, 1, 5)), '10:00 – 13:00');
    expect(copy.hoursOn(DateTime(2027, 1, 11)), '09:00 – 17:00');
    expect(copy.hoursOn(DateTime(2027, 1, 12)), isNull);
  });
  testWidgets(
    'weekly overview opens Schedule in both themes on compact devices',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: theme,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.3),
                disableAnimations: true,
              ),
              child: TechnicianWorkspace(
                profile: (await _Auth('technician').getTechnicianProfile())!,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final today = find.text('Today in Pakistan');
        await tester.scrollUntilVisible(
          today,
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(today);
        await tester.pumpAndSettle();
        expect(find.text('Weekly availability'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
  testWidgets('avatar uses account initials when photo is missing', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppAvatar(name: 'Amina Khan', imageUrl: 'invalid'),
        ),
      ),
    );
    expect(find.text('AK'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
