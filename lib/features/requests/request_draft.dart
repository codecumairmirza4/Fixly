import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../catalogue/service_catalogue.dart';
import '../location/service_location.dart';

class RequestDraft {
  const RequestDraft({
    required this.details,
    this.address,
    this.preferred,
    this.requestId,
  });
  final String? requestId;
  final String details;
  final ServiceLocation? address;
  // Wall clock in Pakistan, independent of the device's local time zone.
  final DateTime? preferred;
  static DateTime now() {
    final pk = DateTime.now().toUtc().add(const Duration(hours: 5));
    return DateTime.utc(pk.year, pk.month, pk.day, pk.hour, pk.minute);
  }

  String? error(DateTime current) {
    if (details.trim().isEmpty) return 'Describe the work you need.';
    if (address?.complete != true) return 'Choose a complete service address.';
    if (details.length > 1000) {
      return 'Shorten your description to 1,000 characters.';
    }
    final place = address!;
    if (place.city.contains('/') || place.city == '.' || place.city == '..') {
      return 'Choose a single city for this request.';
    }
    if ([
          place.city,
          place.area,
          place.district,
          place.region,
          place.house,
        ].any((part) => part.length > 150) ||
        place.street.length > 200 ||
        place.landmark.length > 300) {
      return 'Shorten the service address and landmark.';
    }
    if (preferred != null && !preferred!.isAfter(current)) {
      return 'Choose a future time or use flexible timing.';
    }
    return null;
  }

  String encode() => jsonEncode({
    'requestId': requestId,
    'details': details,
    'address': address?.encode(),
    'preferred': preferred?.millisecondsSinceEpoch,
  });
  factory RequestDraft.decode(String value) {
    final data = jsonDecode(value) as Map;
    return RequestDraft(
      requestId: data['requestId'],
      details: data['details'],
      address: ServiceLocation.decode(data['address']),
      preferred: data['preferred'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(data['preferred'], isUtc: true),
    );
  }
}

class DraftStore {
  DraftStore(String uid, CatalogueService service)
    : key = 'fixly.draft.${Uri.encodeComponent(uid)}.${service.id}';
  final String key;
  static const storage = FlutterSecureStorage();
  Future<RequestDraft?> load() async {
    final value = await storage.read(key: key);
    return value == null ? null : RequestDraft.decode(value);
  }

  Future<void> clearSubmitted(String id) async {
    if ((await load())?.requestId == id) await storage.delete(key: key);
  }

  Future<void> save(RequestDraft draft) =>
      storage.write(key: key, value: draft.encode());
}
