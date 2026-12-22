import 'package:flutter/foundation.dart';

import '../services/professional_directory.dart';
import '../../technician/services/technician_profile_service.dart';

class Professionals extends ChangeNotifier {
  Professionals(this.load, this.write);
  final Future<Directory> Function() load;
  final Future<bool> Function(String id, bool save) write;
  Directory? _data;
  bool loading = false, failed = false, _disposed = false;
  final _pending = <String>{};
  bool pending(String id) => _pending.contains(id);
  bool saved(String id) => _data?.saved.contains(id) ?? false;
  List<Profile> get featured => discovered.take(5).toList();
  List<Profile> get discovered =>
      _data?.cards
          .where((p) => _data!.featured.contains(p['userId']))
          .toList() ??
      [];
  List<Profile> get favourites =>
      _data?.cards.where((p) => saved(p['userId'])).toList() ?? [];

  Future<ProfessionalPage> Function()? _next;
  bool get hasMore => _next != null;
  bool loadingMore = false, pageFailed = false;
  Future<void> loadMore() async {
    final next = _next;
    final data = _data;
    if (_disposed || loading || loadingMore || next == null || data == null) {
      return;
    }
    loadingMore = true;
    pageFailed = false;
    notifyListeners();
    try {
      final page = await next();
      if (_disposed || loading || _data != data) return;
      final ids = data.cards.map((card) => card['userId']).toSet();
      for (final card in page.cards) {
        final id = card['userId'] as String;
        if (ids.add(id)) data.cards.add(card);
        data.featured.add(id);
      }
      _next = page.next;
    } catch (_) {
      if (_data == data && !loading) pageFailed = true;
    } finally {
      loadingMore = false;
      if (!_disposed) notifyListeners();
    }
  }

  bool _reloadRequested = false;

  Future<void> refresh() async {
    if (_disposed) return;
    if (loading || _pending.isNotEmpty) {
      _reloadRequested = true;
      return;
    }
    _reloadRequested = false;
    loading = true;
    failed = false;
    pageFailed = false;
    _next = null;
    notifyListeners();
    try {
      _data = await load();
      _next = _data!.next;
    } catch (_) {
      failed = true;
    }
    loading = false;
    if (_reloadRequested) return refresh();
    if (!_disposed) notifyListeners();
  }

  Future<bool> toggle(String id) async {
    if (_disposed || loading || _data == null || !_pending.add(id)) {
      return false;
    }
    final save = !saved(id);
    notifyListeners();
    try {
      if (!await write(id, save) || _disposed) return false;
      if (save) {
        _data!.saved.add(id);
      } else {
        _data!.saved.remove(id);
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      _pending.remove(id);
      if (_reloadRequested && _pending.isEmpty) await refresh();
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
