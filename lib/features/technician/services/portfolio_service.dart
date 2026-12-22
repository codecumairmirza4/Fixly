import 'package:cloud_firestore/cloud_firestore.dart';

import '../technician_details.dart';

class PortfolioService {
  static const slots = ['first', 'second', 'third'];
  final String owner;
  PortfolioService(this.owner);
  DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.collection('technician_portfolios').doc(owner);
  Future<Map<String, String>> load() async =>
      Map<String, String>.from((await _doc.get()).data() ?? {});
  Future<Map<String, String>> change(
    String slot,
    String? previous,
    String? photo,
  ) async {
    if (!slots.contains(slot)) throw ArgumentError('Unknown portfolio slot');
    final doc = _doc;
    return FirebaseFirestore.instance.runTransaction((tx) async {
      final current = Map<String, String>.from(
        (await tx.get(doc)).data() ?? {},
      );
      if (current[slot] != previous) throw const ProfileConflict();
      if (photo == null) {
        current.remove(slot);
      } else {
        current[slot] = photo;
      }
      tx.set(doc, current);
      return current;
    });
  }
}
