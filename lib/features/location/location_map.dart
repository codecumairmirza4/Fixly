import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared/widgets/buttons/primary_button.dart';
import 'service_location.dart';

class MapCredit extends StatelessWidget {
  const MapCredit({super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () async {
          final url = Uri.https('www.openstreetmap.org', '/copyright');
          if (!await launchUrl(url) && context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(url.toString())));
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Text(
            '© OpenStreetMap contributors · ODbL',
            style: TextStyle(
              color: scheme.primary,
              fontSize: 12,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
    );
  }
}

class LocationMap extends StatefulWidget {
  const LocationMap({super.key, this.start, this.exact = false});
  final LatLng? start;
  final bool exact;
  @override
  State<LocationMap> createState() => _LocationMapState();
}

class _LocationMapState extends State<LocationMap> {
  final controller = MapController();
  bool busy = false, failed = false;
  String? error;
  late bool closeEnough = widget.exact;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final point = controller.camera.center;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await resolvePoint(point);
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e == LocationIssue.outside ? 'Choose a point in Pakistan.' : 'Could not identify this point. Move the pin or choose a locality from search.';
        });
      }
    }
  }

  void _zoom(double change) {
    final camera = controller.camera;
    controller.move(
      camera.center,
      (camera.zoom + change).clamp(5, 19).toDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Choose on map')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AbsorbPointer(
                    absorbing: busy,
                    child: FlutterMap(
                      mapController: controller,
                      options: MapOptions(
                        initialCenter:
                            widget.start ?? const LatLng(30.3753, 69.3451),
                        initialZoom: widget.exact
                            ? 17
                            : widget.start != null
                            ? 13
                            : 5,
                        minZoom: 5,
                        maxZoom: 19,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                        onTap: (_, point) =>
                            controller.move(point, controller.camera.zoom),
                        onPositionChanged: (camera, _) {
                          final ready = camera.zoom >= 15;
                          if (ready != closeEnough && mounted) {
                            setState(() => closeEnough = ready);
                          }
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: const String.fromEnvironment(
                            'FIXLY_MAP_TILES',
                            defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          ),
                          userAgentPackageName: 'com.fixly.app.fixly',
                          panBuffer: 0,
                          maxNativeZoom: 19,
                          errorTileCallback: (_, _, _) {
                            if (mounted && !failed) {
                              setState(() => failed = true);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 46),
                      child: Icon(
                        Icons.location_pin,
                        size: 48,
                        color: scheme.primary,
                        shadows: const [
                          Shadow(color: Colors.white, blurRadius: 5),
                        ],
                      ),
                    ),
                  ),
                  const Positioned(left: 6, bottom: 6, child: MapCredit()),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Material(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        children: [
                          IconButton(
                            tooltip: 'Zoom in',
                            onPressed: busy ? null : () => _zoom(1),
                            icon: const Icon(Icons.add),
                          ),
                          IconButton(
                            tooltip: 'Zoom out',
                            onPressed: busy ? null : () => _zoom(-1),
                            icon: const Icon(Icons.remove),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    error ??
                        (failed
                            ? 'Some tiles could not load. Search by name if the map is incomplete.'
                            : closeEnough
                            ? 'Move the map or tap a spot to position the pin.'
                            : 'Zoom in to street level, then position the pin.'),
                    style: TextStyle(color: scheme.onSurface),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    text: 'Review pinned location',
                    onPressed: _confirm,
                    isLoading: busy,
                    isEnabled: closeEnough,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
