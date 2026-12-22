part of 'service_location.dart';

// Public map features only. Private addresses never enter the search index.
final _spacing = RegExp(r'[\s-]+');
String _normalize(String text) => text.toLowerCase().replaceAll(_spacing, '');
String _region(String value) {
  final name = value.toLowerCase();
  if (name.contains('islamabad')) return 'Islamabad';
  if (name.contains('azad')) return 'Azad Jammu and Kashmir';
  return regions.firstWhere(
    (r) => name.contains(r.toLowerCase()),
    orElse: () => value,
  );
}

Future<Uint8List> _asset(String name) async {
  final data = await rootBundle.load('assets/locations/osm/$name.tsv.gz');
  return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

Iterable<List<String>> _records(Uint8List bytes) sync* {
  final text = utf8.decode(gzip.decode(bytes));
  for (final row in const LineSplitter().convert(text)) {
    if (row.isNotEmpty) yield row.split('\t');
  }
}

class _Feature {
  _Feature(this.place, this.point)
    : key = _normalize(place.area.isEmpty ? place.city : place.area);
  final ServiceLocation place;
  final LatLng point;
  final String key;
}

class OsmIndex {
  final _prefix = <String, List<_Feature>>{};
  final _cities = <String, List<_Feature>>{};
  final _grid = <int, List<_Feature>>{};
  static OsmIndex? _cache;
  static Future<OsmIndex>? _loading;
  static Future<OsmIndex> load() async {
    try {
      return _cache ??= await (_loading ??= _build());
    } catch (error) {
      debugPrint('Offline OSM suggestions unavailable: $error');
      return OsmIndex.fromRows([]);
    } finally {
      _loading = null;
    }
  }

  static Future<OsmIndex> _build() async =>
      compute(_parse, await _asset('places'));
  static OsmIndex _parse(Uint8List bytes) => OsmIndex.fromRows(_records(bytes));

  OsmIndex.fromRows(Iterable<List<String>> rows) {
    for (final f in rows) {
      final place = ServiceLocation(
        f[2],
        region: f[0],
        district: f[1],
        area: f[3],
      );
      final point = LatLng(int.parse(f[4]) / 1e5, int.parse(f[5]) / 1e5);
      final entry = _Feature(place, point);
      if (entry.key.isEmpty) continue;
      (_prefix[entry.key[0]] ??= []).add(entry);
      (_cities[_normalize(place.city)] ??= []).add(entry);
      (_grid[_cell(point)] ??= []).add(entry);
    }
  }

  static int _cell(LatLng p) =>
      (p.latitude * 20).floor() * 10000 + (p.longitude * 20).floor();

  Iterable<_Feature> _inCity(ServiceLocation p) sync* {
    final district = _normalize(
      p.district.replaceAll(RegExp(' District', caseSensitive: false), ''),
    );
    for (final f in _cities[_normalize(p.city)] ?? const <_Feature>[]) {
      if (p.region.isNotEmpty && _region(p.region) != f.place.region) continue;
      if (district.isNotEmpty &&
          f.place.district.isNotEmpty &&
          district != _normalize(f.place.district)) {
        continue;
      }
      yield f;
    }
  }

  List<String> areas(ServiceLocation p) =>
      _inCity(p)
          .map((f) => f.place.area)
          .where((v) => v.isNotEmpty)
          .toSet()
          .toList();

  LatLng? centre(ServiceLocation p, {bool allowCityFallback = true}) {
    LatLng? city;
    for (final feature in _inCity(p)) {
      if (feature.place.area.isEmpty) city = feature.point;
      if (_normalize(feature.place.area) == _normalize(p.area)) {
        return feature.point;
      }
    }
    return allowCityFallback ? city : null;
  }

  ServiceLocation? nearest(LatLng point, {String? city}) {
    final cell = _cell(point);
    double best = 2000;
    ServiceLocation? found;
    for (var y = -1; y <= 1; y++) {
      for (var x = -1; x <= 1; x++) {
        for (final f in _grid[cell + y * 10000 + x] ?? const <_Feature>[]) {
          if (city != null &&
              city.isNotEmpty &&
              _normalize(city) != _normalize(f.place.city)) {
            continue;
          }
          final distance = const Distance().as(
            LengthUnit.Meter,
            point,
            f.point,
          );
          if (distance < best && (f.place.area.isEmpty || distance < 850)) {
            best = distance;
            found = f.place;
          }
        }
      }
    }
    return found;
  }

  List<ServiceLocation> merge(
    String input,
    List<ServiceLocation> base, {
    String? region,
    required int limit,
  }) {
    final query = _normalize(input);
    if (query.isEmpty) return base;
    final seen = <String>{};
    final exact = <ServiceLocation>[],
        other = <ServiceLocation>[],
        local = <ServiceLocation>[];
    void add(ServiceLocation p, bool fromOsm) {
      if (!seen.add(
        [p.region, p.district, p.city, p.area].map(_normalize).join('|'),
      )) {
        return;
      }
      final n = _normalize(p.area.isEmpty ? p.city : p.area);
      if (n == query) {
        exact.add(p);
      } else {
        (fromOsm ? local : other).add(p);
      }
    }

    for (final p in base) {
      add(p, false);
    }
    for (final f in _prefix[query[0]] ?? const <_Feature>[]) {
      if (region != null && f.place.region != region) continue;
      if (f.key.startsWith(query) && (local.length < limit || f.key == query)) {
        add(f.place, true);
      }
    }
    return [
      ...exact,
      ...other.take(4),
      ...local,
      ...other.skip(4),
    ].take(limit).toList();
  }
}

class AddressSuggestions {
  const AddressSuggestions({
    this.streets = const [],
    this.landmarks = const [],
  });
  final List<String> streets, landmarks;
  static const _files = {
    'Balochistan': '02',
    'Khyber Pakhtunkhwa': '03',
    'Punjab': '04',
    'Sindh': '05',
    'Azad Jammu and Kashmir': '06',
    'Gilgit-Baltistan': '07',
    'Islamabad': '08',
  };
  static Future<AddressSuggestions> forPlace(ServiceLocation place) async {
    final file = _files[_region(place.region)];
    if (file == null) return const AddressSuggestions();
    try {
      // Only send public locality fields to the index worker.
      return await compute(_read, (
        await _asset('details$file'),
        ServiceLocation(place.city, district: place.district),
      ));
    } catch (error) {
      debugPrint('Offline address suggestions unavailable: $error');
      return const AddressSuggestions();
    }
  }

  static AddressSuggestions _read((Uint8List, ServiceLocation) args) {
    final p = args.$2;
    final name = _normalize(p.city);
    final district = _normalize(
      p.district.replaceAll(RegExp(' District', caseSensitive: false), ''),
    );
    final roads = <String>{}, landmarks = <String>{};
    for (final row in _records(args.$1)) {
      if (_normalize(row[0]) != name) continue;
      if (district.isNotEmpty &&
          row[1].isNotEmpty &&
          district != _normalize(row[1])) {
        continue;
      }
      (row[2] == 'street' ? roads : landmarks).add(row[3]);
    }
    return AddressSuggestions(
      streets: roads.toList(),
      landmarks: landmarks.toList(),
    );
  }
}
