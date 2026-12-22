import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'service_catalogue.dart';

class ServiceIcon extends StatelessWidget {
  const ServiceIcon(this.service, {super.key, this.size = 24, this.color});
  final CatalogueService service;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? Theme.of(context).colorScheme.primary;
    Widget glyph(IconData data) => Icon(data, size: size, color: ink);
    Widget line(String path) => SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="$path" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.8" fill="none"/></svg>',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
    return switch (service) {
      CatalogueService.cleaning => glyph(Icons.cleaning_services_outlined),
      CatalogueService.deep => line(
        'M4 21V11L7 8V5H5V3H14V5L10 6V8L13 11V21ZM4 14H13M18 8V14M15 11H21M17 3H18M20 5H21',
      ),
      CatalogueService.sofa => glyph(Icons.weekend_outlined),
      CatalogueService.carpet => line(
        'M5 4H19V20H5ZM8 2V4M12 2V4M16 2V4M8 20V22M12 20V22M16 20V22M8 12L12 7L16 12L12 17Z',
      ),
      CatalogueService.tank => line(
        'M8 5V2H16V5M4 20V9Q4 5 8 5H16Q20 5 20 9V20ZM4 10H20M4 15H20M7 20V22M17 20V22',
      ),
      CatalogueService.plumbing => glyph(Icons.plumbing_outlined),
      CatalogueService.drain => line(
        'M2 5H22M6 5V9H18V5M10 9V16A5 5 0 0 0 20 16V13H22M6 9V16Q6 22 12 22M12 2V3',
      ),
      CatalogueService.tap => line(
        'M2 8H9Q12 5 15 8H17Q22 8 22 14H17V12H15Q12 15 9 12H2ZM12 7V3M8 3H16M19 17Q15 22 19 22Q23 22 19 17Z',
      ),
      CatalogueService.toilet => line(
        'M3 3H9V12H3ZM3 12H21Q21 18 15 18L16 21H6L7 17Q4 16 3 12ZM5 6H6M12 10H20',
      ),
      CatalogueService.pump => line(
        'M2 19H22M5 19V16M18 19V16M10 7H20V16H10M14 10V13M17 10V13M7 8V4H2M11 12A4 4 0 1 1 3 12A4 4 0 1 1 11 12ZM7 12H7.1',
      ),
      CatalogueService.ac => line(
        'M2 5H22V12Q22 14 20 14H4Q2 14 2 12ZM5 14V11H19V14M17 8H19M7 17Q7 20 4 20M12 17V21M17 17Q17 20 20 20',
      ),
      CatalogueService.appliance => glyph(Icons.blender_outlined),
      CatalogueService.fridge => glyph(Icons.kitchen_outlined),
      CatalogueService.freezer => line(
        'M2 5H22V9H2ZM3 9V20H21V9M6 20V22M18 20V22M10 7H14M12 11V18M9 13L15 16M9 16L15 13',
      ),
      CatalogueService.oven => line(
        'M4 3H20V21H4ZM4 8H20M8 5.5H8.1M12 5.5H12.1M16 5.5H16.1M7 11H17M8 14H16V18H8Z',
      ),
      CatalogueService.microwave => glyph(Icons.microwave_outlined),
      CatalogueService.washer => glyph(Icons.local_laundry_service_outlined),
      CatalogueService.dryer => line(
        'M4 2H20V22H4ZM4 7H20M7 4.5H9M17 14A5 5 0 1 1 7 14A5 5 0 1 1 17 14M10 14Q12 12 14 14',
      ),
      CatalogueService.dishwasher => line(
        'M4 3H20V21H4ZM4 8H20M7 5.5H10M17 5.5H17.1M7 17H17M8 17L7 12M11 17L10 12M14 17L13 12M17 17L16 12',
      ),
      CatalogueService.geyser => line(
        'M5 6Q5 2 12 2Q19 2 19 6V17H5ZM9 17V22M15 17V22M14 8A2 2 0 1 1 10 8A2 2 0 1 1 14 8M5 13H19',
      ),
      CatalogueService.dispenser => line(
        'M8 9V4Q8 2 10 2H14Q16 2 16 4V9M5 9H19V22H5ZM8 12H16M10 12V14M14 12V14M10 17L11 20H13L14 17',
      ),
      CatalogueService.cooler => line(
        'M5 3H19V20H5ZM8 7H16M8 10H16M8 13H16M5 16H19M8 20V22M16 20V22',
      ),
      CatalogueService.small => glyph(Icons.iron_outlined),
      CatalogueService.mobile => glyph(Icons.smartphone_rounded),
      CatalogueService.computer => glyph(Icons.desktop_windows_outlined),
      CatalogueService.laptop => glyph(Icons.laptop_mac_rounded),
      CatalogueService.tablet => glyph(Icons.tablet_mac_rounded),
      CatalogueService.tv => glyph(Icons.live_tv_rounded),
      CatalogueService.printer => glyph(Icons.print_outlined),
      CatalogueService.network => glyph(Icons.router_outlined),
      CatalogueService.vehicle => glyph(Icons.directions_car_outlined),
      CatalogueService.oil => line(
        'M3 9H14L17 12L22 9L17 17H6L3 14ZM9 9V5M6 5H12M3 9L2 7M20 16Q17 21 20 21Q23 21 20 16Z',
      ),
      CatalogueService.battery => line(
        'M2 7H22V20H2ZM5 7V4H9V7M15 7V4H19V7M5 13H9M7 11V15M15 13H19',
      ),
      CatalogueService.brakes => line(
        'M20 15A9 9 0 1 1 10 3M15 12A3 3 0 1 1 9 12A3 3 0 1 1 15 12M13 2Q22 3 22 12H18Q17 7 13 6ZM6 12H6.1M12 18H12.1',
      ),
      CatalogueService.tyre => line(
        'M22 12A10 10 0 1 1 2 12A10 10 0 1 1 22 12M18 12A6 6 0 1 1 6 12A6 6 0 1 1 18 12M12 6V12L7 15M12 12L17 15',
      ),
      CatalogueService.bike => glyph(Icons.two_wheeler_rounded),
      CatalogueService.carAc => line(
        'M3 5H21L19 12H5ZM7 8H17M8 15Q6 18 8 21M12 15Q10 18 12 21M16 15Q14 18 16 21',
      ),
      CatalogueService.painting => glyph(Icons.format_paint_outlined),
      CatalogueService.carpentry => glyph(Icons.carpenter_outlined),
      CatalogueService.tiles => glyph(Icons.grid_view_rounded),
      CatalogueService.locks => glyph(Icons.lock_outline_rounded),
      CatalogueService.handyman => glyph(Icons.handyman_outlined),
      CatalogueService.roof => glyph(Icons.roofing_rounded),
      CatalogueService.electrical => glyph(Icons.electrical_services_rounded),
      CatalogueService.wiring => glyph(Icons.cable_rounded),
      CatalogueService.switches => line(
        'M3 3H21V21H3ZM8 9V12M16 9V12M12 15V16',
      ),
      CatalogueService.lights => glyph(Icons.lightbulb_outline_rounded),
      CatalogueService.fans => line(
        'M14 12A2 2 0 1 1 10 12A2 2 0 1 1 14 12M10 11Q4 3 12 2Q17 2 13 10M14 11Q24 9 21 17Q19 21 13 14M11 14Q8 23 3 17Q1 12 10 12',
      ),
      CatalogueService.breaker => line(
        'M5 2H19V22H5ZM9 5H15M9 19H15M8 9H16V14H8ZM8 11H16',
      ),
      CatalogueService.ups => line(
        'M5 2H19V22H5ZM8 5H16M13 8L10 12H14L11 16M9 19H15',
      ),
    };
  }
}
