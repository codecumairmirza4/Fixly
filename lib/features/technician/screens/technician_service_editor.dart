import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../authentication/providers/auth_provider.dart';
import '../../catalogue/service_catalogue.dart';
import '../../catalogue/service_icon.dart';
import '../technician_details.dart';

class TechnicianServiceEditor extends StatefulWidget {
  const TechnicianServiceEditor({
    super.key,
    required this.profile,
    required this.onClose,
  });
  final Map<String, dynamic> profile;
  final ValueChanged<Map<String, dynamic>?> onClose;
  @override
  State<TechnicianServiceEditor> createState() => _EditorState();
}

class _EditorState extends State<TechnicianServiceEditor> {
  late final selected = (widget.profile['serviceCategories'] as List)
      .whereType<String>()
      .toSet();
  String query = '';
  bool saving = false, conflict = false;
  String? error;
  Future<void> submit() async {
    final auth = context.read<AuthProvider>();
    final owner = widget.profile['userId'] as String;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final result = conflict
          ? await auth.getTechnicianProfile()
          : await auth.updateListing(
              owner,
              widget.profile,
              services: selected.toList(),
            );
      if (!mounted) return;
      if (result == null ||
          auth.currentUser?.uid != owner ||
          result['userId'] != owner) {
        throw StateError('Session changed');
      }
      widget.onClose(result);
    } on ProfileConflict {
      if (mounted) setState(() => conflict = true);
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Could not update services. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final matches = CatalogueService.values
        .where((s) => s.matches(query))
        .toList();
    final legacy = selected
        .where(
          (label) => !CatalogueService.values.any((s) => s.offeredBy([label])),
        )
        .toList();
    void cancel() => widget.onClose(null);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !saving) cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit services'),
          leading: IconButton(
            onPressed: saving ? null : cancel,
            icon: const Icon(Icons.close),
            tooltip: 'Cancel',
          ),
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  onChanged: (value) => setState(() => query = value),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search services',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  key: ValueKey(query),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    if (query.isEmpty)
                      for (final item in legacy)
                        ListTile(
                          title: Text(item),
                          subtitle: const Text('Previously listed'),
                          trailing: IconButton(
                            tooltip: 'Remove service',
                            onPressed: saving || conflict
                                ? null
                                : () => setState(() => selected.remove(item)),
                            icon: const Icon(Icons.close),
                          ),
                        ),
                    if (matches.isEmpty)
                      const Center(child: Text('No matching services')),
                    for (final item in matches)
                      CheckboxListTile(
                        secondary: ServiceIcon(item),
                        title: Text(item.name),
                        subtitle: Text(item.group.name),
                        value: item.offeredBy(selected),
                        onChanged: saving || conflict
                            ? null
                            : (v) => setState(() {
                                selected.removeWhere(
                                  (label) => item.offeredBy([label]),
                                );
                                if (v == true) selected.add(item.name);
                              }),
                      ),
                  ],
                ),
              ),
              if (conflict)
                const Text(
                  'Your services changed elsewhere. Reload to discard these edits.',
                ),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: saving || (!conflict && selected.isEmpty)
                      ? null
                      : submit,
                  child: Text(
                    saving
                        ? 'Please wait…'
                        : conflict
                        ? 'Reload services'
                        : 'Save services (${selected.length})',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
