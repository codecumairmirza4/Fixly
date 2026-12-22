import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../customer/providers/professionals.dart';
import 'location_picker.dart';
import 'service_location.dart';

class CustomerLocation extends ChangeNotifier {
  CustomerLocation(this.uid);
  static const _storage = FlutterSecureStorage();
  final String? uid;
  String get _key => 'fixly.serviceLocation.$uid';
  List<ServiceLocation> _addresses = const [];
  List<ServiceLocation> get addresses => List.unmodifiable(_addresses);
  ServiceLocation? get current => _addresses.firstOrNull;
  bool _saving = false;
  bool wholeCity = false;
  ServiceLocation? get discovery {
    final p = current;
    if (p == null) return null;
    return ServiceLocation(
      p.city,
      region: p.region,
      district: p.district,
      area: wholeCity ? '' : p.area,
    );
  }

  void changeScope(bool city) {
    wholeCity = city;
    notifyListeners();
  }

  bool _disposed = false;
  bool _ready = false;
  Future<void> restore() async {
    if (_ready || uid == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = await _storage.read(key: _key);
      if (!_disposed && !_ready) {
        final raw = stored ?? prefs.getString(_key);
        if (raw != null) {
          final data = jsonDecode(raw);
          final rows = data is Map ? data['addresses'] as List : [raw];
          _addresses = rows
              .map((row) => ServiceLocation.decode(row as String)!)
              .toList();
        }
        _ready = true;
        notifyListeners();
      }
    } catch (_) {
      // A failed read must never allow overwriting an existing book.
      return;
    }
  }

  Future<bool> select(
    ServiceLocation next, {
    ServiceLocation? replacing,
  }) async {
    if (!next.complete) return false;
    await restore();
    return _save([
      next,
      for (final p in _addresses)
        if (p != replacing && p.encode() != next.encode()) p,
    ]);
  }

  Future<bool> remove(ServiceLocation entry) async {
    if (!_addresses.contains(entry)) return false;
    return _save(_addresses.where((p) => p != entry).toList());
  }

  Future<bool> _save(List<ServiceLocation> next) async {
    if (_disposed || _saving || (!_ready && uid != null)) return false;
    _saving = true;
    try {
      if (uid != null) {
        await _storage.write(
          key: _key,
          value: jsonEncode({
            'addresses': next.map((p) => p.encode()).toList(),
          }),
        );
        try {
          await (await SharedPreferences.getInstance()).remove(_key);
        } catch (_) {
          // The secure copy takes precedence over legacy preferences.
        }
      }
      if (_disposed) return false;
      _addresses = next;
      wholeCity = false;
      notifyListeners();
      return uid != null;
    } catch (_) {
      return false;
    } finally {
      _saving = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

Future<void> chooseCustomerLocation(BuildContext context) async {
  final location = context.read<CustomerLocation>();
  final directory = context.read<Professionals>();
  await location.restore();
  if (!context.mounted) return;
  ServiceLocation? original;
  if (location.addresses.isNotEmpty) {
    final choice =
        await showModalBottomSheet<({String action, ServiceLocation? place})>(
          context: context,
          useSafeArea: true,
          showDragHandle: true,
          builder: (sheet) {
            final scheme = Theme.of(sheet).colorScheme;
            return SafeArea(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: [
                  Text(
                    'Saved addresses',
                    style: Theme.of(sheet).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Select an address to use for services.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  for (final place in location.addresses)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: place == location.current
                            ? scheme.primary.withValues(alpha: 0.09)
                            : scheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: Icon(
                            place == location.current
                                ? Icons.check_circle
                                : Icons.location_on_outlined,
                            color: scheme.primary,
                          ),
                          title: Text(
                            place.label,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            place.complete
                                ? [place.house, place.street].join(', ')
                                : 'Complete this address',
                          ),
                          onTap: () => Navigator.pop(sheet, (
                            action: place.complete ? 'use' : 'edit',
                            place: place,
                          )),
                          trailing: PopupMenuButton<String>(
                            tooltip: 'Address options',
                            onSelected: (action) => Navigator.pop(sheet, (
                              action: action,
                              place: place,
                            )),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit address'),
                              ),
                              PopupMenuItem(
                                value: 'remove',
                                child: Text('Remove address'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  FilledButton.icon(
                    onPressed: () =>
                        Navigator.pop(sheet, (action: 'add', place: null)),
                    icon: const Icon(Icons.add),
                    label: const Text('Add another address'),
                  ),
                ],
              ),
            );
          },
        );
    if (!context.mounted || choice == null) return;
    original = choice.place;
    if (choice.action == 'remove') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Remove address?'),
          content: Text('Remove ${original!.label} from this device?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Remove'),
            ),
          ],
        ),
      );
      if (!context.mounted || confirmed != true) return;
      await _finish(context, location, directory, location.remove(original!));
      return;
    }
    if (choice.action == 'use') {
      await _finish(context, location, directory, location.select(original!));
      return;
    }
  }
  final next = await pickLocation(
    context,
    current: original,
    reviewCurrent: original != null,
  );
  if (next == null || !context.mounted) return;
  await _finish(
    context,
    location,
    directory,
    location.select(next, replacing: original),
  );
}

Future<void> _finish(
  BuildContext context,
  CustomerLocation location,
  Professionals directory,
  Future<bool> change,
) async {
  final saved = await change;
  if (!context.mounted) return;
  if (!saved) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          location.uid == null
              ? 'Address changed for this session only.'
              : 'Could not save address changes. Please try again.',
        ),
      ),
    );
    if (location.uid != null) return;
  }
  await directory.refresh();
}
