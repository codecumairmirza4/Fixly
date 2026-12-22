import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../catalogue/service_catalogue.dart';
import 'request_draft.dart';
import 'request_record.dart';

class RequestService {
  RequestService(String uid)
    : requests = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('service_requests');
  final CollectionReference<Map<String, dynamic>> requests;
  String newId() => requests.doc().id;

  static ({Map<String, dynamic> listing, Map<String, dynamic> address}) payload(
    CatalogueService service,
    RequestDraft draft,
  ) {
    final place = draft.address!;
    final pin = place.pin;
    final preferred = draft.preferred;
    return (
      listing: <String, dynamic>{
        'serviceId': service.id,
        'details': draft.details.trim(),
        'city': place.city,
        'area': place.area,
        'district': place.district,
        'region': place.region,
        'preferredAt': preferred == null
            ? null
            : Timestamp.fromDate(preferred.subtract(const Duration(hours: 5))),
      },
      address: <String, dynamic>{
        'house': place.house,
        'street': place.street,
        'landmark': place.landmark,
        'pin': pin == null ? null : GeoPoint(pin.latitude, pin.longitude),
      },
    );
  }

  String get owner => requests.parent!.id;
  CollectionReference<Map<String, dynamic>> board(
    String service,
    String city,
  ) => requests.firestore
      .collection('request_boards')
      .doc(service)
      .collection('cities')
      .doc(city)
      .collection('jobs');

  void publish(
    Transaction tx,
    String id,
    Map<String, dynamic> listing,
    DateTime ends,
  ) {
    final target = board(listing['serviceId'], listing['city']).doc(id);
    tx.set(target, {
      'ownerId': owner,
      'expiresAt': Timestamp.fromDate(ends),
      for (final key in [
        'area',
        'district',
        'region',
        'details',
        'preferredAt',
      ])
        key: listing[key],
    });
  }

  Future<void> change(String id, {required bool cancel}) async {
    final doc = requests.doc(id);
    await requests.firestore.runTransaction((tx) async {
      final data = (await tx.get(doc)).data()!;
      final record = RequestRecord(id, data);
      if (!['Private', 'Open'].contains(record.status(DateTime.now()))) {
        throw StateError('Request closed');
      }
      if (cancel) {
        if (record.published) {
          tx.delete(board(record.service.id, data['city']).doc(id));
        }
        tx.update(doc, {
          'status': 'cancelled',
          'cancelledAt': FieldValue.serverTimestamp(),
        });
      } else if (!record.published) {
        tx.update(doc, {'expiresAt': Timestamp.fromDate(record.expires)});
        publish(tx, id, data, record.expires);
      }
    });
  }

  Future<Map<String, dynamic>> address(String id) async =>
      (await requests
              .doc(id)
              .collection('private')
              .doc('address')
              .get(const GetOptions(source: Source.server)))
          .data()!;

  Future<({List<RequestRecord> rows, DocumentSnapshot? cursor})> page({
    CatalogueService? service,
    String? city,
    DocumentSnapshot? after,
  }) async {
    Query<Map<String, dynamic>> q = service == null
        ? requests.orderBy('createdAt', descending: true)
        : board(service.id, city!)
              .where(
                'expiresAt',
                isGreaterThan: Timestamp.fromDate(
                  DateTime.now().add(const Duration(seconds: 30)),
                ),
              )
              .orderBy('expiresAt');
    if (after != null) q = q.startAfterDocument(after);
    final docs =
        (await q.limit(20).get(const GetOptions(source: Source.server))).docs;
    return (
      rows: docs
          .map(
            (d) => RequestRecord(d.id, {
              ...d.data(),
              if (service != null) ...{'serviceId': service.id, 'city': city},
            }),
          )
          .toList(),
      cursor: docs.length == 20 ? docs.last : null,
    );
  }

  Future<void> submit(CatalogueService service, RequestDraft draft) async {
    final id = draft.requestId;
    if (id == null || draft.error(RequestDraft.now()) != null) {
      throw ArgumentError('Invalid request');
    }
    final data = payload(service, draft);
    final doc = requests.doc(id);
    final address = doc.collection('private').doc('address');
    await doc.firestore.runTransaction((tx) async {
      final previous = (await tx.get(doc)).data();
      if (previous != null) {
        final saved = (await tx.get(address)).data();
        if (!mapEquals(saved, data.address) ||
            data.listing.entries.any((e) => previous[e.key] != e.value)) {
          throw const RequestAlreadySent();
        }
        return;
      }
      final ends = RequestRecord.deadline(
        DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
        (data.listing['preferredAt'] as Timestamp?)?.toDate(),
      );
      publish(tx, id, data.listing, ends);
      tx.set(doc, {
        'expiresAt': Timestamp.fromDate(ends),
        ...data.listing,
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.set(address, data.address);
    });
  }
}

class RequestAlreadySent implements Exception {
  const RequestAlreadySent();
}
