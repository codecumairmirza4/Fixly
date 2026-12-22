Pakistan populated places adapted from [GeoNames](https://www.geonames.org/), [PK.zip](https://download.geonames.org/export/dump/PK.zip), under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Locality, district and region labels were simplified, filtered, sorted by population and deduplicated. Coverage and administrative labels may be incomplete.

Area suggestions use GeoNames PPLX records grouped by proximity to a populated centre within 12 km in the same region. These are suggestions, not administrative boundaries.

## Offline map suggestions

The derivative database in `assets/locations/osm/` contains data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) and adapted [GeoNames](https://www.geonames.org/) data under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The combined database is available under the [Open Database License 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Its machine-readable gzip-compressed TSV files are distributed in the app assets. When publishing the app, also provide a publicly accessible download of the corresponding database or rebuilding materials under the ODbL.

Use the [Geofabrik Pakistan extract](https://download.geofabrik.de/asia/pakistan.html) and the GeoNames PK.zip linked above. Run the following from the project root in a Python environment with osmium and scipy installed.

    python3 tool/build_osm_index.py pakistan-latest.osm.pbf PK.zip

The script selects named nodes and ways, groups features by nearby GeoNames centres, adds city anchors, and deduplicates labels. The places table contains region, district, city, area, latitude and longitude. Regional details tables contain city, district, type, name, latitude and longitude. Coordinates are representative points in units of 0.00001 degrees. Names, coverage and inferred districts may be incomplete or inaccurate. The tables contain no map tiles or customer data.
