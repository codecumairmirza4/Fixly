import 'package:cloud_firestore/cloud_firestore.dart';

import '../requests/request_record.dart';

class Quotation {
  const Quotation(this.tech, this.data);
  final String tech;
  final Map<String, dynamic> data;
  static const costs = {
    'labour': 'Labour',
    'materials': 'Materials',
    'inspection': 'Inspection',
  };
  static int? parse(String raw) {
    final value = raw.trim();
    if (!RegExp(r'^[0-9]{1,8}$').hasMatch(value)) return null;
    final result = int.parse(value);
    return result <= 10000000 ? result : null;
  }

  static String price(int amount) =>
      'Rs. ${amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}';
  int get total =>
      costs.keys.fold<int>(0, (subtotal, key) => subtotal + (data[key] as int));
  DateTime get expiry => (data['expiresAt'] as Timestamp).toDate().toUtc();
  String status(DateTime now, RequestRecord? job) {
    if (data['status'] == 'accepted') return 'Accepted';
    if (data['status'] == 'withdrawn') return 'Withdrawn';
    if (job?.data['status'] == 'booked') return 'Not selected';
    if (job?.data['status'] == 'cancelled') return 'Cancelled';
    if (!expiry.isAfter(now) || job?.status(now) == 'Expired') return 'Expired';
    return 'Active';
  }

  static DateTime until(DateTime now, DateTime deadline, int? hours) {
    if (hours == null) return deadline;
    final end = now.add(Duration(hours: hours));
    return end.isBefore(deadline) ? end : deadline;
  }
}
