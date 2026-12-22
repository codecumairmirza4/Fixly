import '../../catalogue/service_icon.dart';
import '../../catalogue/service_catalogue.dart';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class TechnicianServicesScreen extends StatefulWidget {
  final ValueChanged<List<String>> onContinue;

  const TechnicianServicesScreen({super.key, required this.onContinue});

  @override
  State<TechnicianServicesScreen> createState() =>
      _TechnicianServicesScreenState();
}

class _TechnicianServicesScreenState extends State<TechnicianServicesScreen> {
  final Set<String> _selectedServices = {};

  static const _categories = CatalogueService.values;

  void _toggleService(String service) {
    setState(() {
      if (_selectedServices.contains(service)) {
        _selectedServices.remove(service);
      } else {
        _selectedServices.add(service);
      }
    });
  }

  void _continue() {
    if (_selectedServices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one service.')),
      );
      return;
    }

    widget.onContinue(
      _categories
          .where((category) => _selectedServices.contains(category.id))
          .map((category) => category.name)
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: AppColors.lightBackground,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
            color: AppColors.lightText,
          ),
        ),
        title: const Text(
          'Services Offered',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.lightText,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 25),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProgressIndicator(),

                    const SizedBox(height: 30),

                    const Text(
                      'What services do you offer?',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: AppColors.lightText,
                      ),
                    ),

                    const SizedBox(height: 9),

                    const Text(
                      'Choose all the services you are qualified '
                      'and available to provide.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: AppColors.lightSecondaryText,
                      ),
                    ),

                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'SERVICE CATEGORIES',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: AppColors.deepEmerald,
                          ),
                        ),
                        Text(
                          '${_selectedServices.length} selected',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.lightSecondaryText,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    for (final group in ServiceGroup.values)
                      ExpansionTile(
                        leading: Icon(group.icon, color: AppColors.deepEmerald),
                        title: Text(
                          group.name,
                          style: const TextStyle(
                            color: AppColors.lightText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${_categories.where((s) => s.group == group && _selectedServices.contains(s.id)).length} selected',
                          style: const TextStyle(color: AppColors.deepEmerald),
                        ),
                        children: [
                          for (final service in _categories.where(
                            (s) => s.group == group,
                          ))
                            CheckboxListTile(
                              secondary: ServiceIcon(
                                service,
                                color: AppColors.deepEmerald,
                              ),
                              value: _selectedServices.contains(service.id),
                              onChanged: (_) => _toggleService(service.id),
                              title: Text(
                                service.name,
                                style: const TextStyle(
                                  color: AppColors.lightText,
                                ),
                              ),
                              subtitle: Text(
                                service.description,
                                style: const TextStyle(
                                  color: AppColors.lightText,
                                ),
                              ),
                              activeColor: AppColors.deepEmerald,
                            ),
                        ],
                      ),
                    const SizedBox(height: 20),

                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF3F0),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.deepEmerald,
                            size: 19,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Select only the services you can '
                              'personally provide. You can update '
                              'your service categories later.',
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.5,
                                color: AppColors.deepEmerald,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'STEP 3 OF 4',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: AppColors.deepEmerald,
              ),
            ),
            Text(
              'Services Offered',
              style: TextStyle(
                fontSize: 10,
                color: AppColors.lightSecondaryText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: const LinearProgressIndicator(
            value: 0.75,
            minHeight: 5,
            backgroundColor: Color(0xFFE4EBE7),
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.deepEmerald),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
      decoration: const BoxDecoration(
        color: AppColors.lightSurface,
        border: Border(top: BorderSide(color: Color(0xFFE8EEEB))),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _continue,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.deepEmerald,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Continue',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              SizedBox(width: 9),
              Icon(Icons.arrow_forward_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
