import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

part 'osm_index.dart';

class ServiceLocation {
  const ServiceLocation(
    this.city, {
    this.area = '',
    this.district = '',
    this.region = '',
    this.street = '',
    this.house = '',
    this.landmark = '',
    this.pin,
  });
  final LatLng? pin;
  final String city, area, district, region, street, house, landmark;
  String get label => [if (area.isNotEmpty) area, city].join(', ');
  String get contextLabel => {
    if (district.isNotEmpty && district != city) district,
    if (region.isNotEmpty) region,
    'Pakistan',
  }.join(', ');
  static bool validPart(String value) =>
      RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(value.trim());
  bool get complete => [city, area, street, house].every(validPart);

  // Only public coverage is encoded. Never include the address or pin.
  String get coverage => 'v1:${jsonEncode([city, area, district, region])}';
  static ServiceLocation? readCoverage(String value) {
    if (!value.startsWith('v1:')) return null;
    return decode(value.substring(3));
  }

  bool serves(ServiceLocation customer, {bool wholeCity = false}) {
    bool compatible(String a, String b) =>
        a.isEmpty || b.isEmpty || _normalize(a) == _normalize(b);
    String districtName(String d) =>
        d.replaceFirst(RegExp(r' District$', caseSensitive: false), '');
    return _normalize(city) == _normalize(customer.city) &&
        compatible(_region(region), _region(customer.region)) &&
        compatible(districtName(district), districtName(customer.district)) &&
        (wholeCity || customer.matchesArea([area]));
  }

  bool matchesCoverage(List<String> cities, List<String> entries) {
    final paired = entries.where((e) => e.startsWith('v1:'));
    if (paired.isNotEmpty) {
      return paired.any((e) => readCoverage(e)?.serves(this) ?? false);
    }
    // Older profiles cannot establish which city owns a neighbourhood.
    return cities.any((c) => _normalize(c) == _normalize(city)) &&
        (area.isEmpty || (cities.length == 1 && matchesArea(entries)));
  }

  bool matchesArea(List<String> areas) {
    if (area.isEmpty) return true;
    final key = _normalize(area);
    // A technician covering E-11 also covers E-11/2, but not vice versa.
    final sector = _normalize(city) == 'islamabad'
        ? RegExp(r'^([a-z]\d{1,2})/[1-4]$').firstMatch(key)?.group(1)
        : null;
    return areas.map(_normalize).any((a) => a == key || a == sector);
  }

  ServiceLocation refinedFrom(ServiceLocation previous, {LatLng? areaCentre}) {
    if (pin == null ||
        _normalize(city) != _normalize(previous.city) ||
        (region.isNotEmpty &&
            previous.region.isNotEmpty &&
            _region(region) != _region(previous.region))) {
      return this;
    }
    // Android may return E-11 for a pin explicitly placed on E-11/2.
    // Retain that finer selection only close to the original point.
    final origin = previous.pin ?? areaCentre;
    if (origin == null || const Distance()(pin!, origin) > 50) return this;
    final hasArea = previous.area.isNotEmpty;
    if (area.isNotEmpty && hasArea && !previous.matchesArea([area])) {
      return this;
    }
    // A sector centre alone cannot identify an individual address.
    final reuseDetails =
        previous.pin != null &&
        (street.isEmpty ||
            previous.street.isEmpty ||
            _normalize(street) == _normalize(previous.street));
    return ServiceLocation(
      city,
      region: region.isEmpty ? previous.region : region,
      district: district.isEmpty ? previous.district : district,
      area: hasArea ? previous.area : area,
      street: reuseDetails && previous.street.isNotEmpty
          ? previous.street
          : street,
      house: reuseDetails ? previous.house : '',
      landmark: reuseDetails ? previous.landmark : '',
      pin: pin,
    );
  }

  String encode() => jsonEncode([
    city,
    area,
    district,
    region,
    street,
    house,
    landmark,
    if (pin != null) ...[pin!.latitude, pin!.longitude],
  ]);
  static ServiceLocation? decode(String? raw) {
    if (raw == null) return null;
    try {
      final fields = jsonDecode(raw) as List<dynamic>;
      if (([4, 7, 9].contains(fields.length)) &&
          fields.first.trim().isNotEmpty) {
        return ServiceLocation(
          fields.first,
          pin: fields.length == 9
              ? LatLng(
                  (fields[7] as num).toDouble(),
                  (fields[8] as num).toDouble(),
                )
              : null,
          area: fields[1],
          district: fields[2],
          region: fields[3],
          street: fields.length >= 7 ? fields[4] : '',
          house: fields.length >= 7 ? fields[5] : '',
          landmark: fields.length >= 7 ? fields[6] : '',
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}

const regions = [
  'Punjab',
  'Sindh',
  'Khyber Pakhtunkhwa',
  'Balochistan',
  'Islamabad',
  'Gilgit-Baltistan',
  'Azad Jammu and Kashmir',
];
String regionLabel(String value) =>
    value == 'Islamabad' ? 'Islamabad Capital Territory' : value;

class PlaceIndex {
  final byRegion = <String, List<String>>{};
  final byInitial = <String, List<String>>{};
  PlaceIndex(String text) {
    for (final row in const LineSplitter().convert(text)) {
      if (row.isEmpty) continue;
      final region = row.substring(row.lastIndexOf('\t') + 1);
      (byRegion[region] ??= []).add(row);
      (byInitial[row[0].toLowerCase()] ??= []).add(row);
    }
  }
  List<ServiceLocation> search(String input, {String? region, int limit = 40}) {
    final q = input.trim().toLowerCase();
    final rows = q.isEmpty ? byRegion[region] : byInitial[q[0]];
    final exact = <ServiceLocation>[], prefix = <ServiceLocation>[];
    for (final row in rows ?? const <String>[]) {
      if (q.isNotEmpty &&
          (!row.toLowerCase().startsWith(q) ||
              region != null && !row.endsWith('\t$region'))) {
        continue;
      }
      final f = row.split('\t');
      final place = ServiceLocation(f[0], district: f[1], region: f[2]);
      if (q == f.first.toLowerCase()) {
        exact.add(place);
      } else if (prefix.length < limit) {
        prefix.add(place);
      }
      if (exact.length >= limit || q.isEmpty && prefix.length >= limit) break;
    }
    return [...exact, ...prefix].take(limit).toList();
  }
}

PlaceIndex? _index;
Future<PlaceIndex>? _loading;
Future<PlaceIndex> _loadIndex() async => compute(
  PlaceIndex.new,
  await rootBundle.loadString('assets/locations/pakistan.tsv'),
);
Future<List<ServiceLocation>> searchPlaces(
  String input, {
  String? region,
  int limit = 40,
}) async {
  try {
    final index = _index ??= await (_loading ??= _loadIndex());
    final places = index.search(input, region: region, limit: limit);
    if (input.trim().isEmpty) return places;
    final osm = await OsmIndex.load();
    return osm.merge(input, places, region: region, limit: limit);
  } finally {
    _loading = null;
  }
}

Future<Map<String, List<String>>> loadAreas() async {
  final data = jsonDecode(
    await rootBundle.loadString('assets/locations/areas.json'),
  ) as Map<String, dynamic>;
  return data.map((city, names) => MapEntry(city, List<String>.from(names)));
}

List<String> areaChoices(String city, Map<String, List<String>> data) {
  final key = city.trim().toLowerCase();
  return {
    if (key == 'islamabad') ...[
      'E-7',
      'E-8',
      'E-9',
      'E-11',
      'F-6',
      'F-7',
      'F-8',
      'F-10',
      'F-11',
      'G-6',
      'G-7',
      'G-8',
      'G-9',
      'G-10',
      'G-11',
      'G-13',
      'G-14',
      'H-8',
      'H-9',
      'H-11',
      'I-8',
      'I-9',
      'I-10',
      'I-11',
      'Blue Area',
      'Bahria Enclave',
      'DHA Phase 2',
    ],
    if (key == 'lahore') ...[
      'Gulberg',
      'Johar Town',
      'Model Town',
      'DHA',
      'Bahria Town',
    ],
    if (key == 'karachi') ...[
      'Clifton',
      'DHA',
      'Gulshan-e-Iqbal',
      'North Nazimabad',
    ],
    if (key == 'faisalabad') ...['D Ground', 'Madina Town', 'Peoples Colony'],
    ...?data[key],
  }.toList();
}

enum LocationIssue { disabled, denied, blocked, outside, unavailable }

Future<ServiceLocation> detectLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw LocationIssue.disabled;
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.deniedForever) {
    throw LocationIssue.blocked;
  }
  if (permission != LocationPermission.whileInUse &&
      permission != LocationPermission.always) {
    throw LocationIssue.denied;
  }
  final point = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 15),
    ),
  );
  return resolvePoint(
    LatLng(point.latitude, point.longitude),
    accuracy: point.accuracy,
  );
}

Future<ServiceLocation> resolvePoint(
  LatLng point, {
  double accuracy = 0,
}) async {
  Placemark? place;
  try {
    final results = await Geocoding()
        .placemarkFromCoordinates(point.latitude, point.longitude)
        .timeout(const Duration(seconds: 8));
    if (results.isNotEmpty) place = results.first;
  } catch (_) {
    // The on-device gazetteer still works when the native service is offline.
  }
  return suggestAddress(
    point,
    await OsmIndex.load(),
    place,
    accuracy: accuracy,
  );
}

ServiceLocation suggestAddress(
  LatLng point,
  OsmIndex index,
  Placemark? place, {
  required double accuracy,
}) {
  final precise = accuracy >= 0 && accuracy <= 60;
  final code = place?.isoCountryCode?.trim().toUpperCase();
  if (code != null && code.isNotEmpty && code != 'PK') {
    throw LocationIssue.outside;
  }
  final nativeCity = code == 'PK' ? place?.locality?.trim() ?? '' : '';
  final nearby = index.nearest(point, city: nativeCity);
  final city = nativeCity.isNotEmpty ? nativeCity : nearby?.city ?? '';
  if (city.isEmpty) throw LocationIssue.unavailable;
  String label(String? value, String? fallback) =>
      code == 'PK' && value != null && value.trim().isNotEmpty
      ? value.trim()
      : fallback ?? '';
  return ServiceLocation(
    city,
    area: accuracy >= 0 && accuracy <= 1000
        ? label(place?.subLocality, nearby?.area)
        : '',
    district: label(place?.subAdministrativeArea, nearby?.district),
    region: label(place?.administrativeArea, nearby?.region),
    street: precise && code == 'PK' ? place?.thoroughfare?.trim() ?? '' : '',
    pin: precise ? point : null,
  );
}
