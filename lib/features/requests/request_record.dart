import 'package:cloud_firestore/cloud_firestore.dart';

import '../catalogue/service_catalogue.dart';
import '../location/service_location.dart';
import '../technician/weekly_schedule.dart';

class RequestRecord {
  final String id;
  final Map<String, dynamic> data;
  RequestRecord(this.id, this.data);
  CatalogueService get service =>
      CatalogueService.values.firstWhere((s) => s.id == data['serviceId']);
  DateTime? time(String key) => (data[key] as Timestamp?)?.toDate().toUtc();
  DateTime? get preferred => time('preferredAt')?.add(const Duration(hours: 5));
  bool get published => data['expiresAt'] != null;
  DateTime get expires =>
      time('expiresAt') ?? deadline(time('createdAt')!, time('preferredAt'));
  static DateTime deadline(DateTime created, DateTime? preferred) {
    final limit = created.add(const Duration(days: 7));
    return preferred != null && preferred.isBefore(limit) ? preferred : limit;
  }

  String status(DateTime now) {
    if (data['status'] == 'booked') return 'Booked';
    if (data['status'] == 'cancelled') return 'Cancelled';
    if (!expires.isAfter(now)) return 'Expired';
    return published ? 'Open' : 'Private';
  }

  ServiceLocation get area => ServiceLocation(
    data['city'],
    area: data['area'],
    region: data['region'],
    district: data['district'],
  );
  bool matches(Map<String, dynamic> profile) {
    List<String> values(String key) => List<String>.from(profile[key] ?? []);
    if (!service.offeredBy(values('serviceCategories')) ||
        !area.matchesCoverage(values('cities'), values('serviceAreas'))) {
      return false;
    }
    final date = preferred;
    if (date == null) return true;
    final hours = WeeklySchedule.read(profile['availability'] ?? {})
        .hoursOn(date)
        ?.split(' – ');
    if (hours == null || hours.length != 2) return false;
    final clock = date.toIso8601String().substring(11, 16);
    return clock.compareTo(hours.first) >= 0 && clock.compareTo(hours.last) < 0;
  }
}
