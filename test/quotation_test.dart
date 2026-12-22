import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fixly/features/quotations/quotation.dart';
import 'package:fixly/features/quotations/quotation_form.dart';
import 'package:fixly/features/requests/request_record.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final end = DateTime.now().toUtc().add(const Duration(days: 1));
  final job = RequestRecord('job', {
    'status': 'open',
    'serviceId': 'home_cleaning',
    'city': 'Islamabad',
    'area': 'E11',
    'region': '',
    'district': '',
    'expiresAt': Timestamp.fromDate(end),
  });
  test('whole PKR charges and itemized total', () {
    for (final text in ['-1', '1.5', '', '10000001', '1e6']) {
      expect(Quotation.parse(text), isNull);
    }
    expect(Quotation.parse('0'), 0);
    expect(Quotation.parse('10000000'), 10000000);
    const q = Quotation('tech', {
      'labour': 1200,
      'materials': 200,
      'inspection': 150,
    });
    expect(Quotation.price(q.total), 'Rs. 1,550');
  });
  test(
    'deadline, withdrawal and booking take precedence over an active quote',
    () {
      final q = Quotation('a', {
        'expiresAt': Timestamp.fromDate(end),
        'status': 'active',
      });
      expect(q.status(end, job), 'Expired');
      expect(
        Quotation.until(end.subtract(const Duration(hours: 2)), end, 12),
        end,
      );
      final booked = RequestRecord('job', {'status': 'booked'});
      expect(booked.status(end), 'Booked');
      expect(q.status(end, booked), 'Not selected');
      expect(
        const Quotation('b', {'status': 'accepted'}).status(end, booked),
        'Accepted',
      );
      expect(
        const Quotation('a', {'status': 'withdrawn'}).status(end, job),
        'Withdrawn',
      );
    },
  );
  testWidgets('inspection-only quotation requires scope and positive price', (
    tester,
  ) async {
    Map<String, dynamic>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: QuotationForm(
              job: job,
              name: 'Technician',
              previous: null,
              busy: false,
              onCancel: () {},
              onSave: (data) => result = data,
            ),
          ),
        ),
      ),
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, '0');
    await tester.enterText(fields.at(3), 'Inspection only');
    await tester.enterText(fields.last, '30 minutes');
    Future<void> send() async {
      final button = find.text('Send quotation');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await send();
    expect(result, isNull);
    expect(find.text('Include at least one charge.'), findsOneWidget);
    await tester.enterText(fields.at(2), '500');
    await send();
    expect(result!['inspection'], 500);
    expect(result!['labour'], 0);
    expect(result!['expiresAt'], Timestamp.fromDate(end));
  });
}
