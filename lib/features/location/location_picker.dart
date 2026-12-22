import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/buttons/primary_button.dart';
import 'location_map.dart';
import 'service_location.dart';

Future<ServiceLocation?> pickLocation(
  BuildContext context, {
  ServiceLocation? current,
  bool coverageOnly = false,
  bool reviewCurrent = false,
}) => Navigator.of(context).push<ServiceLocation>(
  MaterialPageRoute(
    builder: (_) => LocationPicker(
      current: current,
      coverageOnly: coverageOnly,
      reviewCurrent: reviewCurrent,
    ),
  ),
);

class LocationPicker extends StatefulWidget {
  const LocationPicker({
    super.key,
    this.current,
    this.detect = detectLocation,
    this.coverageOnly = false,
    this.reviewCurrent = false,
  });
  final ServiceLocation? current;
  final Future<ServiceLocation> Function() detect;
  final bool coverageOnly, reviewCurrent;
  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  final search = TextEditingController(),
      area = TextEditingController(),
      street = TextEditingController(),
      house = TextEditingController(),
      landmark = TextEditingController();
  final houseFocus = FocusNode();
  final areaFocus = FocusNode();
  final streetFocus = FocusNode(), landmarkFocus = FocusNode();
  final drafts = <String, ServiceLocation>{};
  final edited = <TextEditingController>{};
  List<String> areaOptions = [];
  OsmIndex? osm;
  LatLng? pin;
  bool pinRemoved = false;
  late ServiceLocation initialAddress;
  bool mapOpening = false;
  AddressSuggestions details = const AddressSuggestions();
  int detailGeneration = 0;
  final form = GlobalKey<FormState>();
  String? region;
  int generation = 0, limit = 40;
  bool searching = false, detecting = false, showAreas = false;
  LocationIssue? issue;
  String? searchError;
  List<ServiceLocation> results = [];
  Map<String, List<String>> areas = {};
  ServiceLocation? selected;
  String get query => search.text.trim();
  ColorScheme get _scheme => Theme.of(context).colorScheme;

  @override
  void initState() {
    super.initState();
    if (widget.reviewCurrent && widget.current != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _edit(widget.current!);
      });
    }
    OsmIndex.load().then((value) {
      if (mounted) {
        setState(() {
          osm = value;
          _updateAreas();
        });
      }
    });
    for (final node in [streetFocus, landmarkFocus]) {
      node.addListener(() {
        if (mounted) setState(() {});
      });
    }
    loadAreas()
        .then((data) {
          if (mounted) {
            setState(() {
              areas = data;
              _updateAreas();
            });
          }
        })
        .catchError((_) {});
    areaFocus.addListener(() {
      if (mounted) setState(() => showAreas = areaFocus.hasFocus);
    });
  }

  @override
  void dispose() {
    houseFocus.dispose();
    streetFocus.dispose();
    landmarkFocus.dispose();
    areaFocus.dispose();
    for (final input in [search, area, street, house, landmark]) {
      input.dispose();
    }
    super.dispose();
  }

  Future<void> _search({bool more = false}) async {
    final id = ++generation;
    setState(() {
      limit = more ? limit + 40 : 40;
      if (!more) results = [];
      searching = query.isNotEmpty || region != null;
      searchError = null;
    });
    if (!searching) return;
    try {
      final found = await searchPlaces(query, region: region, limit: limit);
      if (mounted && id == generation) {
        setState(() {
          results = found;
          searching = false;
        });
      }
    } catch (_) {
      if (mounted && id == generation) {
        setState(() {
          searchError = 'Search unavailable. Type your locality to continue.';
          searching = false;
        });
      }
    }
  }

  void _region(String? value) {
    FocusScope.of(context).unfocus();
    region = value;
    search.clear();
    _search();
  }

  void _edit(ServiceLocation place) {
    FocusScope.of(context).unfocus();
    final draft = drafts[place.encode()] ?? place;
    initialAddress = draft;
    pinRemoved = false;
    edited.clear();
    area.text = draft.area;
    street.text = widget.coverageOnly ? '' : draft.street;
    house.text = widget.coverageOnly ? '' : draft.house;
    landmark.text = widget.coverageOnly ? '' : draft.landmark;
    pin = widget.coverageOnly ? null : draft.pin;
    setState(() {
      selected = place;
      _updateAreas();
      issue = null;
      showAreas = false;
      details = const AddressSuggestions();
    });
    final id = ++detailGeneration;
    if (!widget.coverageOnly) {
      AddressSuggestions.forPlace(place).then((value) {
        if (mounted && id == detailGeneration) setState(() => details = value);
      });
    }
  }

  ServiceLocation? get _currentDraft {
    if (selected != null) return _value();
    final current = widget.current;
    return current == null ? null : drafts[current.encode()] ?? current;
  }

  void _reviewPoint(ServiceLocation result, {LatLng? areaCentre}) {
    final previous = _currentDraft;
    if (selected != null) drafts[selected!.encode()] = previous!;
    _edit(
      previous == null
          ? result
          : result.refinedFrom(previous, areaCentre: areaCentre),
    );
  }

  Future<void> _map() async {
    if (mapOpening) return;
    FocusScope.of(context).unfocus();
    final address = _currentDraft;
    final source = selected;
    setState(() => mapOpening = true);
    try {
      final index = osm ?? await OsmIndex.load();
      if (!mounted || source != selected) return;
      final areaCentre = address == null || address.area.isEmpty
          ? null
          : index.centre(address, allowCityFallback: false);
      final result = await Navigator.push<ServiceLocation>(
        context,
        MaterialPageRoute(
          builder: (_) => LocationMap(
            start:
                address?.pin ??
                areaCentre ??
                (address == null ? null : index.centre(address)),
            exact: address?.pin != null,
          ),
        ),
      );
      if (!mounted || result == null) return;
      _reviewPoint(result, areaCentre: areaCentre);
    } finally {
      if (mounted) setState(() => mapOpening = false);
    }
  }

  // Restore prefill if the customer retypes the original area. Never undo
  // intentional edits, including clearing a field or removing the pin.
  void _areaChanged(String value) {
    final draft = initialAddress;
    if (draft.area.isNotEmpty && !widget.coverageOnly) {
      final same = _areaKey(draft.area) == _areaKey(value);
      final sameStreet =
          !edited.contains(street) ||
          _areaKey(street.text) == _areaKey(draft.street);
      pin = same && sameStreet && !pinRemoved ? draft.pin : null;
      for (final (field, original) in [
        (street, draft.street),
        (house, draft.house),
        (landmark, draft.landmark),
      ]) {
        if (!edited.contains(field)) {
          field.text = same && sameStreet ? original : '';
        }
      }
    }
    setState(() {});
  }

  Future<void> _detect() async {
    FocusScope.of(context).unfocus();
    setState(() {
      detecting = true;
      issue = null;
    });
    try {
      final place = await widget.detect();
      if (mounted) _reviewPoint(place);
    } catch (error) {
      if (mounted) {
        setState(
          () => issue = error is LocationIssue
              ? error
              : LocationIssue.unavailable,
        );
      }
    } finally {
      if (mounted) setState(() => detecting = false);
    }
  }

  ServiceLocation _value() => ServiceLocation(
    selected!.city,
    district: selected!.district,
    region: selected!.region,
    area: area.text.trim(),
    street: widget.coverageOnly ? '' : street.text.trim(),
    house: widget.coverageOnly ? '' : house.text.trim(),
    landmark: widget.coverageOnly ? '' : landmark.text.trim(),
    pin: widget.coverageOnly ? null : pin,
  );

  void _confirm() {
    final value = _value();
    if (!form.currentState!.validate()) {
      if (!ServiceLocation.validPart(area.text)) {
        areaFocus.requestFocus();
      } else if (!ServiceLocation.validPart(street.text)) {
        streetFocus.requestFocus();
      } else {
        houseFocus.requestFocus();
      }
      return;
    }
    Navigator.pop(context, value);
  }

  Widget _entry(ServiceLocation place, {bool current = false}) {
    final scheme = _scheme;
    return Material(
      color: current ? scheme.primary.withValues(alpha: 0.08) : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: current ? scheme.primary : Colors.transparent),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => _edit(place),
        leading: Icon(
          current ? Icons.check_circle : Icons.location_on_outlined,
          color: scheme.primary,
        ),
        title: Text(
          place.label,
          style: TextStyle(
            color: scheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          place.contextLabel,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        trailing: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
      ),
    );
  }

  InputDecoration _decoration({String? label, String? hint}) {
    final scheme = _scheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      prefixIcon: hint == null
          ? null
          : Icon(Icons.search, color: scheme.primary),
      filled: true,
      fillColor: scheme.surface,
      counterText: '',
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
    );
  }

  Widget _browse() => ListView(
    key: const ValueKey('browse'),
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    children: [
      TextField(
        enabled: !detecting,
        controller: search,
        onChanged: (_) => _search(),
        maxLength: 80,
        decoration: _decoration(hint: 'Search city, village or area').copyWith(
          suffixIcon: query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    search.clear();
                    _search();
                  },
                ),
        ),
      ),
      const SizedBox(height: 12),
      PrimaryButton(
        text: detecting ? 'Finding location…' : 'Use my current location',
        icon: Icons.my_location,
        isLoading: detecting,
        onPressed: _detect,
      ),
      const SizedBox(height: 6),
      TextButton.icon(
        onPressed: mapOpening ? null : _map,
        icon: const Icon(Icons.map_outlined),
        label: const Text('Choose on map'),
      ),
      if (issue != null) ...[
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(switch (issue!) {
            LocationIssue.disabled =>
              'Turn on location services or choose manually.',
            LocationIssue.denied =>
              'Location access was declined. You can still choose manually.',
            LocationIssue.blocked =>
              'Allow location in Settings or choose manually.',
            LocationIssue.outside => 'Choose a service location in Pakistan.',
            LocationIssue.unavailable => 'We couldn’t identify your locality. Try again or enter it manually.',
          }),
        ),
        if (issue == LocationIssue.disabled || issue == LocationIssue.blocked)
          TextButton(
            onPressed: issue == LocationIssue.disabled
                ? Geolocator.openLocationSettings
                : Geolocator.openAppSettings,
            child: const Text('Open settings'),
          ),
      ],
      const SizedBox(height: 20),
      if (widget.current != null && query.isEmpty && region == null) ...[
        _entry(widget.current!, current: true),
        const SizedBox(height: 20),
      ],
      Text(
        region != null
            ? regionLabel(region!)
            : query.isNotEmpty
            ? 'Search results'
            : 'Provinces and regions',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: _scheme.onSurface,
        ),
      ),
      const SizedBox(height: 12),
      if (query.isEmpty && region == null)
        Material(
          color: _scheme.surface,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final r in regions) ...[
                ListTile(
                  enabled: !detecting,
                  onTap: () => _region(r),
                  leading: const Icon(Icons.map_outlined),
                  title: Text(
                    regionLabel(r),
                    style: TextStyle(
                      color: _scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: _scheme.onSurfaceVariant,
                  ),
                ),
                if (r != regions.last)
                  Divider(
                    indent: 56,
                    endIndent: 16,
                    height: 1,
                    color: _scheme.onSurface.withValues(alpha: 0.10),
                  ),
              ],
            ],
          ),
        )
      else ...[
        if (region == null && query.isNotEmpty)
          for (final r in regions.where(
            (name) =>
                regionLabel(name).toLowerCase().startsWith(query.toLowerCase()),
          ))
            Material(
              color: _scheme.surface,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: () => _region(r),
                leading: const Icon(Icons.map_outlined),
                title: Text(
                  regionLabel(r),
                  style: TextStyle(color: _scheme.onSurface),
                ),
                subtitle: Text(
                  'Browse all localities',
                  style: TextStyle(color: _scheme.onSurfaceVariant),
                ),
                trailing: Icon(
                  Icons.chevron_right,
                  color: _scheme.onSurfaceVariant,
                ),
              ),
            ),
        if (searching) const LinearProgressIndicator(),
        if (searchError != null) Text(searchError!),
        if (!searching && results.isEmpty && searchError == null)
          Text(
            'No matches. Check the spelling or use the name you typed.',
            style: TextStyle(color: _scheme.onSurface),
          ),
        for (final p in results) ...[_entry(p), const SizedBox(height: 6)],
        if (ServiceLocation.validPart(query) &&
            !searching &&
            !results.any(
              (p) =>
                  _areaKey(p.city) == _areaKey(query) ||
                  (p.area.isNotEmpty && _areaKey(p.area) == _areaKey(query)),
            ))
          TextButton.icon(
            onPressed: detecting
                ? null
                : () => _edit(ServiceLocation(query, region: region ?? '')),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: Text('Use “$query” as a city, town or village'),
          ),
        if (results.length == limit)
          TextButton(
            onPressed: () => _search(more: true),
            child: const Text('Show more places'),
          ),
        const SizedBox(height: 12),
        Text(
          'GeoNames · CC BY 4.0\n© OpenStreetMap contributors · ODbL',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: _scheme.onSurfaceVariant),
        ),
      ],
    ],
  );

  void _detailChanged(TextEditingController field) {
    edited.add(field);
    if (field != street || initialAddress.street.isEmpty) return;
    final same =
        _areaKey(street.text) == _areaKey(initialAddress.street) &&
        _areaKey(area.text) == _areaKey(initialAddress.area);
    pin = same && !pinRemoved ? initialAddress.pin : null;
    if (!edited.contains(house)) house.text = same ? initialAddress.house : '';
    if (!edited.contains(landmark)) {
      landmark.text = same ? initialAddress.landmark : '';
    }
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    String? hint,
  }) {
    final focus = controller == street
        ? streetFocus
        : controller == landmark
        ? landmarkFocus
        : controller == house
        ? houseFocus
        : null;
    final list = controller == street ? details.streets : details.landmarks;
    final typed = controller.text.trim().toLowerCase();
    final options =
        controller != house && focus?.hasFocus == true && typed.isNotEmpty
        ? list
              .where(
                (value) =>
                    value.toLowerCase().contains(typed) &&
                    value.toLowerCase() != typed,
              )
              .take(5)
              .toList()
        : const <String>[];
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          TextFormField(
            controller: controller,
            focusNode: focus,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (value) =>
                controller == landmark || ServiceLocation.validPart(value ?? '')
                ? null
                : controller == street
                ? 'Enter a street number or road name'
                : 'Enter a house, flat or building number',
            autofillHints: controller == street
                ? const [AutofillHints.streetAddressLine1]
                : null,
            maxLength: 100,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) {
              _detailChanged(controller);
              setState(() {});
            },
            textInputAction: controller == landmark
                ? TextInputAction.done
                : TextInputAction.next,
            decoration: _decoration(label: label).copyWith(
              hintText: hint,
              prefixIcon: Icon(icon, color: _scheme.primary, size: 20),
            ),
          ),
          if (options.isNotEmpty)
            TextFieldTapRegion(
              child: Material(
                color: _scheme.surface,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final value in options)
                      ListTile(
                        leading: Icon(icon, color: _scheme.primary),
                        title: Text(
                          value,
                          style: TextStyle(color: _scheme.onSurface),
                        ),
                        onTap: () {
                          controller.text = value;
                          _detailChanged(controller);
                          focus?.unfocus();
                        },
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  static final _spacing = RegExp(r'[\s-]+');
  String _areaKey(String value) => value.toLowerCase().replaceAll(_spacing, '');

  void _updateAreas() {
    final place = selected;
    if (place == null) return;
    final city = place.city;
    final isDifferentDistrict =
        place.district.isNotEmpty &&
        place.district.toLowerCase() != city.toLowerCase() &&
        place.region.isNotEmpty;
    areaOptions =
        isDifferentDistrict &&
            ['Islamabad', 'Faisalabad', 'Lahore'].contains(city) &&
            !place.district.toLowerCase().contains(city.toLowerCase())
        ? <String>[]
        : {...areaChoices(city, areas), ...?osm?.areas(place)}.toList();
  }

  Widget _areaField() {
    final city = selected!.city;
    final typed = _areaKey(area.text);
    final visible = !showAreas || typed.isEmpty || area.text == selected!.area
        ? areaOptions
        : areaOptions.where((a) => _areaKey(a).contains(typed)).toList();
    return Column(
      children: [
        TextFormField(
          controller: area,
          focusNode: areaFocus,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (value) => ServiceLocation.validPart(value ?? '')
              ? null
              : 'Enter an area or neighbourhood',
          onChanged: _areaChanged,
          maxLength: 80,
          textInputAction: TextInputAction.next,
          onTap: () => setState(() => showAreas = true),
          decoration:
              _decoration(
                label: city.toLowerCase() == 'islamabad'
                    ? 'Sector or area'
                    : 'Area or neighbourhood',
              ).copyWith(
                hintText: 'Type or select an area',
                prefixIcon: Icon(
                  Icons.map_outlined,
                  color: _scheme.primary,
                  size: 20,
                ),
                suffixIcon: areaOptions.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Show areas',
                        icon: Icon(
                          showAreas ? Icons.expand_less : Icons.expand_more,
                          color: _scheme.onSurfaceVariant,
                        ),
                        onPressed: () {
                          if (showAreas) {
                            areaFocus.unfocus();
                            setState(() => showAreas = false);
                          } else {
                            areaFocus.requestFocus();
                            setState(() => showAreas = true);
                          }
                        },
                      ),
              ),
        ),
        if (showAreas && visible.isNotEmpty)
          TextFieldTapRegion(
            child: Material(
              color: _scheme.surface,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: ListView.builder(
                  shrinkWrap: true,
                  primary: false,
                  itemCount: visible.length,
                  itemBuilder: (context, i) => ListTile(
                    title: Text(
                      visible[i],
                      style: TextStyle(color: _scheme.onSurface),
                    ),
                    selected: _areaKey(visible[i]) == typed,
                    onTap: () {
                      area.text = visible[i];
                      _areaChanged(area.text);
                      areaFocus.unfocus();
                      setState(() => showAreas = false);
                    },
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _review() => Form(
    key: form,
    child: SingleChildScrollView(
      key: const ValueKey('review'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: _scheme.surface,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: _back,
              leading: CircleAvatar(
                backgroundColor: _scheme.primary.withValues(alpha: 0.10),
                child: Icon(Icons.location_on_rounded, color: _scheme.primary),
              ),
              title: Text(
                selected!.city,
                style: TextStyle(
                  color: _scheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                selected!.contextLabel,
                style: TextStyle(color: _scheme.onSurfaceVariant),
              ),
              trailing: Text(
                'Change',
                style: TextStyle(
                  color: _scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: mapOpening ? null : _map,
                icon: const Icon(Icons.map_outlined),
                label: Text(pin == null ? 'Choose on map' : 'Adjust map pin'),
              ),
              if (pin != null)
                TextButton(
                  onPressed: () => setState(() {
                    pinRemoved = true;
                    pin = null;
                  }),
                  child: const Text('Remove pin'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.coverageOnly ? 'Service coverage' : 'Address details',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.coverageOnly ? 'Choose a neighbourhood you serve.' : 'Add your neighbourhood, street and house or flat number. Check any suggested details.',
            style: TextStyle(
              color: _scheme.onSurfaceVariant,
              height: 1.4,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          _areaField(),
          if (!widget.coverageOnly) ...[
            _field(
              street,
              'Street no. or road',
              Icons.signpost_outlined,
              hint: 'Street 12 or a road name',
            ),
            _field(
              house,
              'House, flat or building no.',
              Icons.home_outlined,
              hint: 'House 8 or Flat 4B',
            ),
            _field(
              landmark,
              'Landmark (optional)',
              Icons.flag_outlined,
              hint: 'Near a school, shop or mosque',
            ),
          ],
          if (!widget.coverageOnly)
            Text(
              'Your street, house number and pin stay private on this device.',
              style: TextStyle(
                color: _scheme.onSurfaceVariant,
                height: 1.4,
                fontSize: 13,
              ),
            ),
          const SizedBox(height: 12),
          PrimaryButton(
            text: widget.coverageOnly
                ? 'Add service location'
                : 'Confirm location',
            onPressed: _confirm,
          ),
        ],
      ),
    ),
  );
  void _back() {
    if (selected != null) {
      drafts[selected!.encode()] = _value();
      FocusScope.of(context).unfocus();
      setState(() => selected = null);
    } else {
      _region(null);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<ServiceLocation>(
    canPop: selected == null && region == null,
    onPopInvokedWithResult: (popped, result) {
      if (!popped) _back();
    },
    child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(selected == null ? 'Select location' : 'Review location'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: selected == null
            ? AbsorbPointer(
                absorbing: detecting || mapOpening,
                child: _browse(),
              )
            : _review(),
      ),
    ),
  );
}
