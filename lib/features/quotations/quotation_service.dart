import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../requests/request_record.dart';
import '../requests/request_service.dart';
import 'quotation.dart';

typedef QuoteDoc = DocumentSnapshot<Map<String, dynamic>>;

class QuotationService {
  QuotationService(this.owner, this.id) : api = RequestService(owner);
  final String owner, id;
  final RequestService api;
  DocumentReference<Map<String, dynamic>> get job => api.requests.doc(id);
  CollectionReference<Map<String, dynamic>> get quotes =>
      job.collection('request_quotes');
  static Stream<List<RequestRecord>> confirmed(
    String uid,
  ) => RequestService(uid).requests
      .where('status', isEqualTo: 'booked')
      .snapshots()
      .map(
        (page) =>
            page.docs.map((row) => RequestRecord(row.id, row.data())).toList()
              ..sort(
                (a, b) => (b.time('acceptedAt') ?? b.time('createdAt')!)
                    .compareTo(a.time('acceptedAt') ?? a.time('createdAt')!),
              ),
      );
  static const server = GetOptions(source: Source.server);
  Future<RequestRecord> request() async =>
      RequestRecord(id, (await job.get(server)).data()!);
  Future<Quotation?> own(String uid) async {
    final row = await quotes.doc(uid).get(server);
    return row.exists ? Quotation(uid, row.data()!) : null;
  }

  Future<List<Quotation>> compare() async {
    final rows = await quotes.get(server);
    return rows.docs.map((r) => Quotation(r.id, r.data())).toList();
  }

  static Future<List<QuoteDoc>> history(String uid, QuoteDoc? after) async {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collectionGroup('request_quotes')
        .where('technicianId', isEqualTo: uid);
    if (after != null) query = query.startAfterDocument(after);
    return (await query.limit(20).get(server)).docs;
  }

  Future<void> write(
    String uid,
    Quotation? previous,
    Map<String, dynamic>? fields,
  ) async {
    final ref = quotes.doc(uid);
    await job.firestore.runTransaction((tx) async {
      final saved = (await tx.get(ref)).data();
      if (!mapEquals(saved, previous?.data)) throw const QuoteChanged();
      if (fields == null) {
        tx.update(ref, {
          'status': 'withdrawn',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        tx.set(ref, {
          ...fields,
          'technicianId': uid,
          'status': 'active',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> accept(Quotation shown) async {
    final ref = quotes.doc(shown.tech);
    await job.firestore.runTransaction((tx) async {
      final source = (await tx.get(job)).data()!;
      final data = (await tx.get(ref)).data();
      if (data == null ||
          !mapEquals(data, shown.data) ||
          shown.status(DateTime.now(), RequestRecord(id, source)) != 'Active') {
        throw const QuoteChanged();
      }
      tx.update(job, {
        'status': 'booked',
        'technicianId': shown.tech,
        'acceptedAt': FieldValue.serverTimestamp(),
      });
      tx.update(ref, {'status': 'accepted'});
      tx.set(job.collection('bookings').doc('confirmed'), {
        'status': 'confirmed',
        'createdAt': FieldValue.serverTimestamp(),
        'technicianId': shown.tech,
        'quote': {...data, 'status': 'accepted'},
        'preferredAt': source['preferredAt'],
        'serviceId': source['serviceId'],
      });
      tx.delete(api.board(source['serviceId'], source['city']).doc(id));
    });
  }
}

class QuoteChanged implements Exception {
  const QuoteChanged();
}
