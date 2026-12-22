import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/containers/app_avatar.dart';
import '../../../shared/widgets/containers/profile_photo.dart';
import '../services/portfolio_service.dart';
import '../technician_details.dart';

class PortfolioLink extends StatelessWidget {
  const PortfolioLink(this.uid, {super.key, this.editable = false});
  final String uid;
  final bool editable;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.collections_outlined),
    label: Text(editable ? 'Manage portfolio' : 'View portfolio'),
    onPressed: () => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => _Portfolio(uid, editable))),
  );
}

class _Portfolio extends StatefulWidget {
  const _Portfolio(this.uid, this.editable);
  final String uid;
  final bool editable;
  @override
  State<_Portfolio> createState() => _PortfolioState();
}

class _PortfolioState extends State<_Portfolio> {
  late final service = PortfolioService(widget.uid);
  late Future<Map<String, String>> photos = service.load();
  bool busy = false;

  Future<void> change(String key, String? before, String? after) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final result = await service.change(key, before, after);
      if (mounted) setState(() => photos = Future.value(result));
    } on ProfileConflict {
      if (mounted) {
        setState(() => photos = service.load());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Portfolio changed elsewhere. Refreshing photos.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not save. Check your connection and try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget picture(String value) {
    const fallback = Center(child: Icon(Icons.broken_image_outlined));
    if (!value.startsWith(photoPrefix) || value.length > photoLimit) {
      return fallback;
    }
    try {
      return Image.memory(
        base64Decode(value.substring(photoPrefix.length)),
        cacheWidth: 192,
        cacheHeight: 192,
        errorBuilder: (_, _, _) => fallback,
        fit: BoxFit.cover,
      );
    } on FormatException {
      return fallback;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Work portfolio')),
    body: SafeArea(
      child: FutureBuilder<Map<String, String>>(
        future: photos,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.hasData) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => photos = service.load()),
                child: const Text('Could not load portfolio. Retry'),
              ),
            );
          }
          final data = snap.data!;
          final next = PortfolioService.slots
              .where((k) => !data.containsKey(k))
              .firstOrNull;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Recent work',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              if (widget.editable)
                const Text(
                  'Show up to three examples of your work. Only share photos you have permission to publish. Keep faces, addresses and personal details out of view.',
                )
              else if (data.isEmpty)
                const Text('This professional hasn’t shared work photos yet.'),
              if (busy) const LinearProgressIndicator(),
              for (final key in PortfolioService.slots)
                if (data[key] case final String value) ...[
                  const SizedBox(height: 18),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: picture(value),
                        ),
                      ),
                    ),
                  ),
                  if (widget.editable)
                    TextButton.icon(
                      onPressed: busy
                          ? null
                          : () async {
                              final remove = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Remove work photo?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('Cancel'),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Remove'),
                                    ),
                                  ],
                                ),
                              );
                              if (mounted && remove == true) {
                                await change(key, value, null);
                              }
                            },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remove photo'),
                    ),
                ],
              if (widget.editable && next != null)
                IgnorePointer(
                  ignoring: busy,
                  child: PhotoButton(
                    portfolio: true,
                    public: true,
                    onSave: (value) => change(next, null, value),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
