import 'package:material_ui/material_ui.dart';

enum ServiceGroup {
  cleaning('Cleaning', Icons.cleaning_services_rounded),
  plumbing('Plumbing', Icons.plumbing_rounded),
  appliances('Electrical Appliances', Icons.local_laundry_service_rounded),
  vehicle('Vehicle Service', Icons.directions_car_rounded),
  home('Home Repair', Icons.home_repair_service_rounded),
  electronics('Electronics', Icons.devices_rounded),
  electrical('Electrician', Icons.electrical_services_rounded);

  const ServiceGroup(this.name, this.icon);
  final String name;
  final IconData icon;
}

enum CatalogueService {
  cleaning(
    'home_cleaning',
    'Home Cleaning',
    ServiceGroup.cleaning,
    'Regular and deep cleaning',
  ),
  ac(
    'ac_service',
    'AC Service',
    ServiceGroup.appliances,
    'AC repair, installation and maintenance',
  ),
  plumbing(
    'plumbing_repair',
    'Plumbing',
    ServiceGroup.plumbing,
    'Pipe repairs, taps and water leaks',
  ),
  electrical(
    'electrical_repair',
    'Electrical Repair',
    ServiceGroup.electrical,
    'Wiring, switches and electrical faults',
  ),
  vehicle(
    'vehicle_service',
    'Vehicle Service',
    ServiceGroup.vehicle,
    'Car maintenance and repair',
  ),
  appliance(
    'appliance_repair',
    'Appliance Repair',
    ServiceGroup.appliances,
    'Kitchen and household appliances',
  ),
  painting(
    'painting',
    'Painting',
    ServiceGroup.home,
    'Interior and exterior painting',
  ),
  carpentry(
    'carpentry',
    'Carpentry',
    ServiceGroup.home,
    'Furniture and woodwork repairs',
  ),
  deep(
    'cleaning_deep',
    'Deep Cleaning',
    ServiceGroup.cleaning,
    'Full home, bathrooms and kitchen',
  ),
  sofa(
    'cleaning_sofa',
    'Sofa Cleaning',
    ServiceGroup.cleaning,
    'Upholstery and stain removal',
  ),
  carpet(
    'cleaning_carpet',
    'Carpet Cleaning',
    ServiceGroup.cleaning,
    'Rugs and fitted carpets',
  ),
  tank(
    'cleaning_tank',
    'Water Tank Cleaning',
    ServiceGroup.cleaning,
    'Cleaning and disinfection',
  ),
  drain(
    'plumbing_drain',
    'Drain Cleaning',
    ServiceGroup.plumbing,
    'Blocked sinks, sewers and drains',
  ),
  tap(
    'plumbing_tap',
    'Tap & Sink Repair',
    ServiceGroup.plumbing,
    'Faucets, basins and fittings',
  ),
  toilet(
    'plumbing_toilet',
    'Toilet Repair',
    ServiceGroup.plumbing,
    'Flush tanks and leaking toilets',
  ),
  pump(
    'plumbing_pump',
    'Water Pump Service',
    ServiceGroup.plumbing,
    'Motor installation and pressure problems',
  ),
  fridge(
    'appliances_fridge',
    'Fridge Repair',
    ServiceGroup.appliances,
    'Refrigerator cooling and compressor faults',
  ),
  freezer(
    'appliances_freezer',
    'Deep Freezer Repair',
    ServiceGroup.appliances,
    'Temperature control and ice buildup',
  ),
  oven(
    'appliances_oven',
    'Oven Repair',
    ServiceGroup.appliances,
    'Electric ovens, heating elements and controls',
  ),
  microwave(
    'appliances_microwave',
    'Microwave Repair',
    ServiceGroup.appliances,
    'Heating, turntable and power faults',
  ),
  washer(
    'appliances_washer',
    'Washing Machine Repair',
    ServiceGroup.appliances,
    'Automatic and semi-automatic washers',
  ),
  dryer(
    'appliances_dryer',
    'Dryer Repair',
    ServiceGroup.appliances,
    'Tumble dryers and spin dryers',
  ),
  dishwasher(
    'appliances_dishwasher',
    'Dishwasher Repair',
    ServiceGroup.appliances,
    'Drainage and wash cycles',
  ),
  geyser(
    'appliances_geyser',
    'Electric Geyser Repair',
    ServiceGroup.appliances,
    'Water heaters and thermostats',
  ),
  dispenser(
    'appliances_dispenser',
    'Water Dispenser Repair',
    ServiceGroup.appliances,
    'Hot and cold water dispensers',
  ),
  cooler(
    'appliances_cooler',
    'Air Cooler Service',
    ServiceGroup.appliances,
    'Fans, pumps and cooling pads',
  ),
  small(
    'appliances_small',
    'Small Appliances',
    ServiceGroup.appliances,
    'Irons, kettles, mixers and blenders',
  ),
  mobile(
    'electronics_mobile',
    'Mobile Phone Repair',
    ServiceGroup.electronics,
    'Smartphone screens, batteries and charging',
  ),
  computer(
    'electronics_computer',
    'Computer Repair',
    ServiceGroup.electronics,
    'Desktop PC hardware and software',
  ),
  laptop(
    'electronics_laptop',
    'Laptop Repair',
    ServiceGroup.electronics,
    'Notebook displays, keyboards and upgrades',
  ),
  tablet(
    'electronics_tablet',
    'Tablet Repair',
    ServiceGroup.electronics,
    'iPad and Android tablet screens',
  ),
  tv(
    'electronics_tv',
    'TV Repair',
    ServiceGroup.electronics,
    'LED and smart television displays',
  ),
  printer(
    'electronics_printer',
    'Printer Repair',
    ServiceGroup.electronics,
    'Paper feed, toner and connectivity',
  ),
  network(
    'electronics_network',
    'Wi-Fi & Networking',
    ServiceGroup.electronics,
    'Router setup and internet troubleshooting',
  ),
  oil(
    'vehicle_oil',
    'Oil & Filter Change',
    ServiceGroup.vehicle,
    'Engine oil and routine maintenance',
  ),
  battery(
    'vehicle_battery',
    'Car Battery Service',
    ServiceGroup.vehicle,
    'Starting problems and replacement',
  ),
  brakes(
    'vehicle_brakes',
    'Brake Repair',
    ServiceGroup.vehicle,
    'Brake pads, discs and inspection',
  ),
  tyre(
    'vehicle_tyre',
    'Tyre Service',
    ServiceGroup.vehicle,
    'Puncture repair and wheel changes',
  ),
  bike(
    'vehicle_bike',
    'Motorbike Repair',
    ServiceGroup.vehicle,
    'Motorcycle tuning and maintenance',
  ),
  carAc(
    'vehicle_carac',
    'Car AC Service',
    ServiceGroup.vehicle,
    'Vehicle air conditioning and cooling',
  ),
  tiles(
    'home_tiles',
    'Tile & Masonry Work',
    ServiceGroup.home,
    'Walls, floors and plaster repairs',
  ),
  locks(
    'home_locks',
    'Locksmith',
    ServiceGroup.home,
    'Door locks, keys and handles',
  ),
  handyman(
    'home_handyman',
    'Handyman',
    ServiceGroup.home,
    'Shelf mounting and minor household fixes',
  ),
  roof(
    'home_roof',
    'Waterproofing',
    ServiceGroup.home,
    'Roof leaks and damp walls',
  ),
  wiring(
    'electrical_wiring',
    'House Wiring',
    ServiceGroup.electrical,
    'New circuits and rewiring',
  ),
  switches(
    'electrical_switches',
    'Switches & Sockets',
    ServiceGroup.electrical,
    'Power outlets and switchboards',
  ),
  lights(
    'electrical_lights',
    'Lighting Installation',
    ServiceGroup.electrical,
    'Indoor and outdoor light fixtures',
  ),
  fans(
    'electrical_fans',
    'Ceiling Fan Service',
    ServiceGroup.electrical,
    'Fan fitting and regulator repair',
  ),
  breaker(
    'electrical_breaker',
    'Circuit Breaker Repair',
    ServiceGroup.electrical,
    'Distribution boards and tripping circuits',
  ),
  ups(
    'electrical_ups',
    'UPS & Inverters',
    ServiceGroup.electrical,
    'Backup power and inverter installation',
  );

  const CatalogueService(this.id, this.name, this.group, this.description);
  final String id, name, description;
  final ServiceGroup group;

  static const featured = [cleaning, ac, plumbing, electrical, vehicle];

  bool matches(String query) {
    final text = '$name ${group.name} $description ${id.replaceAll('_', ' ')}'
        .toLowerCase();
    return query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .every(text.contains);
  }

  // Published technician profiles use the original service labels.
  bool offeredBy(Iterable<String> labels) => labels.any((label) {
    final value = label.trim().toLowerCase();
    return value == name.toLowerCase() ||
        value == id ||
        (this == plumbing && value == 'plumbing repair') ||
        (this == ac && value == 'ac repair');
  });
}
