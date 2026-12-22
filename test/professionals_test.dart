import 'package:fixly/features/technician/services/technician_profile_service.dart';

import 'dart:async';

import 'package:fixly/features/customer/providers/professionals.dart';
import 'package:fixly/features/customer/widgets/professional_card.dart';
import 'package:fixly/features/customer/screens/customer_saved_professionals_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  final card = <String, dynamic>{
    'userId': 'a',
    'fullName': 'Test professional',
  };
  final data = (cards: [card], next: null, featured: {'a'}, saved: <String>{});
  test('Explore pages preserve saved profiles and the Home limit', () async {
    final page = Completer<ProfessionalPage>();
    var reads = 0;
    final state = Professionals(
      () async => (
        cards: [
          card,
          {'userId': 'saved'},
        ],
        saved: {'saved'},
        featured: {'a'},
        next: () {
          reads++;
          return page.future;
        },
      ),
      (_, _) async => true,
    );
    await state.refresh();
    final request = state.loadMore();
    await state.loadMore();
    page.complete(
      ProfessionalPage([
        card,
        {'userId': 'saved'},
        for (var i = 0; i < 6; i++) {'userId': 'u$i'},
      ], null),
    );
    await request;
    expect(reads, 1);
    expect(state.featured.length, 5);
    expect(state.discovered.length, 8);
    expect(state.favourites.length, 1);
    expect(state.hasMore, isFalse);
  });
  testWidgets('profile shows public details and shares bookmark state', (
    tester,
  ) async {
    final person = <String, dynamic>{
      ...card,
      'serviceCategories': ['Mobile Phone Repair'],
      'experienceRange': '1–2 years',
      'cities': ['Islamabad'],
      'serviceAreas': ['E11'],
      'phoneNumber': 'private number',
    };
    final state = Professionals(
      () async =>
          (cards: [person], featured: {'a'}, saved: <String>{}, next: null),
      (_, _) async => true,
    );
    await state.refresh();
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider.value(
          value: state,
          child: Scaffold(body: ProfessionalCard(person)),
        ),
      ),
    );
    await tester.tap(find.text('Test professional'));
    await tester.pumpAndSettle();
    expect(find.text('Professional profile'), findsOneWidget);
    expect(find.text('Mobile Phone Repair'), findsOneWidget);
    expect(find.text('E11'), findsOneWidget);
    expect(find.text('private number'), findsNothing);
    await tester.tap(find.byTooltip('Save professional'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from saved'), findsOneWidget);
    expect(state.favourites, hasLength(1));
  });
  test('duplicate taps and refresh cannot race a pending save', () async {
    final result = Completer<bool>();
    var writes = 0;
    final state = Professionals(() async => data, (id, save) {
      writes++;
      return result.future;
    });
    await state.refresh();
    final first = state.toggle('a');
    expect(await state.toggle('a'), false);
    await state.refresh();
    result.complete(false);
    expect(await first, false);
    expect(writes, 1);
    expect(state.pending('a'), false);
    expect(state.favourites, isEmpty);
  });
  test('load failure is distinct from empty and supports retry', () async {
    var fail = true;
    final state = Professionals(() async {
      if (fail) throw Exception();
      return data;
    }, (id, save) async => true);
    await state.refresh();
    expect(state.failed, true);
    fail = false;
    await state.refresh();
    expect(state.failed, false);
    expect(state.featured.single, card);
  });
  testWidgets('Home card saves and Saved removes using one provider', (
    tester,
  ) async {
    final writes = <bool>[];
    final state = Professionals(() async => data, (id, save) async {
      writes.add(save);
      return true;
    });
    await state.refresh();
    Widget app(Widget child) => ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(home: Scaffold(body: child)),
    );
    await tester.pumpWidget(app(ProfessionalCard(card)));
    await tester.tap(find.byTooltip('Save professional'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from saved'), findsOneWidget);
    await tester.pumpWidget(
      app(CustomerSavedProfessionalsScreen(onExploreTap: () {})),
    );
    expect(find.text('Test professional'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove from saved'));
    await tester.pumpAndSettle();
    expect(find.text('No Saved Professionals Yet'), findsOneWidget);
    expect(writes, [true, false]);
  });
}
