"""Rebuild Fixly's offline OSM suggestion tables. Run from project root:
python3 tool/build_osm_index.py pakistan-latest.osm.pbf PK.zip
Dependencies: osmium and scipy in a separate Python environment.
Inputs and licensing: assets/locations/NOTICE.md. No network or Firebase access.
"""
import collections
import gzip
from pathlib import Path
import re
import sys
import zipfile

import osmium
from scipy.spatial import cKDTree

target = Path("assets/locations/osm")
target.mkdir(exist_ok=True)
regions = {'02':'Balochistan', '03':'Khyber Pakhtunkhwa', '04':'Punjab',
           '05':'Sindh', '06':'Azad Jammu and Kashmir', '07':'Gilgit-Baltistan',
           '08':'Islamabad'}
def clean(value):
    return ' '.join((value or '').split())

def key(value):
    return re.sub(r'[\s-]+', '', value.lower())

def point(lat, lon):
    # Approximate km for candidate grouping, not a coverage boundary.
    return (float(lat)*111, float(lon)*95)

class Features(osmium.SimpleHandler):
    def __init__(self):
        super().__init__()
        self.rows = []
        self.count = collections.Counter()

    def node(self, n):
        self.read(n, False)

    def way(self, w):
        self.read(w, True)

    def read(self, obj, way):
        tags = obj.tags
        name = clean(tags.get('name:en') or tags.get('name'))
        if not name or len(name)>90:
            return
        place = tags.get('place')
        if place in ('city','town','village','hamlet'):
            kind = 'place'
        elif place in ('suburb','neighbourhood','quarter','city_block','borough','housing_estate') or tags.get('landuse')=='residential':
            kind = 'area'
        elif way and tags.get('highway') in ('residential','living_street','primary','secondary','tertiary','unclassified','trunk','pedestrian','service'):
            kind = 'street'
        elif tags.get('amenity') in ('hospital','school','college','university','place_of_worship','marketplace','bus_station','library','post_office') or tags.get('leisure')=='park' or tags.get('railway')=='station' or tags.get('shop')=='mall':
            kind = 'landmark'
        else:
            return
        if way and not obj.nodes:
            return
        loc = obj.nodes[len(obj.nodes)//2].location if way else obj.location
        if not loc.valid():
            return
        self.rows.append((kind, name, loc.lat, loc.lon, clean(tags.get('addr:city'))))
        self.count[kind]+=1

def build(pbf, geonames):
    features = Features()
    # Use a sparse node index since OSM IDs are not contiguous.
    features.apply_file(pbf, locations=True, idx='sparse_mem_array',
        filters=[osmium.filter.KeyFilter('name','name:en')])
    print('Named objects',features.count,flush=True)
    with zipfile.ZipFile(geonames) as z:
        rows = [s.split('\t') for s in z.read('PK.txt').decode().splitlines()]
    districts = {r[0]:r[2].removesuffix(' District') for r in rows if r[7]=='ADM2'}
    places = [r for r in rows if r[6]=='P' and r[10] in regions and r[7] not in ('PPLQ','PPLH','PPLW')]
    centres = [r for r in places if r[7].startswith('PPL') and (r[7].startswith('PPLA') or r[7]=='PPLC' or int(r[14] or 0)>=10000)]
    positions = [point(row[2], row[3]) for row in features.rows]
    def nearest(items):
        return cKDTree([point(r[4],r[5]) for r in items]).query(positions)
    _, nearby = nearest(places)
    radii, towns = nearest(centres)
    tables = collections.defaultdict(dict)
    for i,(kind,name,lat,lon,explicit) in enumerate(features.rows):
        local = places[nearby[i]]
        centre = centres[towns[i]]
        # Group by a nearby urban centre, with a rural locality fallback.
        radius = 20 if int(centre[14] or 0)>1000000 else 12
        parent = centre if radii[i] <= radius and centre[10]==local[10] else local
        if kind=='place':
            parent=local
        region = regions[parent[10]]
        district = districts.get(parent[11],'')
        city = name if kind=='place' else explicit or parent[2]
        if not city or len(city)>80 or (kind=='area' and key(city)==key(name)):
            continue
        area = name if kind=='area' else ''
        coords = (round(lat*100000),round(lon*100000))
        if kind in ('place','area'):
            # Keep the first representative point for duplicate labels.
            label = (region,district,city,area)
            tables['places'].setdefault(label,coords)
        else:
            tables['details'+parent[10]].setdefault((city,district,kind,name),coords)
    # City anchors are used for centring the map and joining GeoNames results.
    for r in centres:
        label=(regions[r[10]],districts.get(r[11],''),r[2],'')
        tables['places'].setdefault(label,(round(float(r[4])*100000),round(float(r[5])*100000)))
    for table, entries in sorted(tables.items()):
        out = target/(table+'.tsv.gz')
        raw=''.join('\t'.join((*k,str(v[0]),str(v[1])))+'\n' for k,v in sorted(entries.items()))
        out.write_bytes(gzip.compress(raw.encode(),mtime=0))
        print(table,len(entries),out.stat().st_size)
    print('Unique rows',collections.Counter('area' if x[3] else 'locality' for x in tables['places']))
    print('Details',collections.Counter(x[2] for name,table in tables.items() if name!='places' for x in table))

if __name__=='__main__':
    build(*sys.argv[1:])
