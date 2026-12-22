import '../weekly_schedule.dart';
import '../../location/service_location.dart';
import '../../location/location_picker.dart';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class TechnicianServiceAreaScreen extends StatefulWidget {
  final ValueChanged<Map<String, dynamic>> onContinue;

  const TechnicianServiceAreaScreen({super.key, required this.onContinue});

  @override
  State<TechnicianServiceAreaScreen> createState() =>
      _TechnicianServiceAreaScreenState();
}

class _TechnicianServiceAreaScreenState
    extends State<TechnicianServiceAreaScreen> {
  final _coverage = <ServiceLocation>[];
  final Set<String> _selectedDays = {};

  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  static const _weekDays = WeeklySchedule.weekdays;
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _selectTime({required bool isStart}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: isStart
          ? (_startTime ?? const TimeOfDay(hour: 9, minute: 0))
          : (_endTime ?? const TimeOfDay(hour: 18, minute: 0)),
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (isStart) {
        _startTime = selected;
      } else {
        _endTime = selected;
      }
    });
  }

  String _formatTime(TimeOfDay? time) {
    if (time == null) return 'Select time';

    return time.format(context);
  }

  void _continue() {
    if (_coverage.isEmpty) {
      _showMessage('Please add at least one service area.');
      return;
    }

    final schedule = WeeklySchedule(_selectedDays, _startTime, _endTime);
    if (schedule.error != null) {
      _showMessage(schedule.error!);
      return;
    }

    widget.onContinue({
      'cities': _coverage.map((p) => p.city).toSet().toList(),
      'serviceAreas': _coverage.map((p) => p.coverage).toList(),
      ...schedule.fields,
    });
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
          'Service Areas & Availability',
          style: TextStyle(
            fontSize: 15,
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
                      'Where and when do you work?',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.lightText,
                      ),
                    ),

                    const SizedBox(height: 9),

                    const Text(
                      'Tell customers which locations you serve '
                      'and when you are available.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: AppColors.lightSecondaryText,
                      ),
                    ),

                    const SizedBox(height: 28),

                    _buildSectionTitle('Service coverage'),
                    const SizedBox(height: 8),
                    const Text(
                      'Add each neighbourhood with its city. Only these locations appear on your public profile.',
                      style: _descriptionStyle,
                    ),
                    for (final place in _coverage)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(place.label),
                        subtitle: Text(place.contextLabel),
                        trailing: IconButton(
                          tooltip: 'Remove location',
                          icon: const Icon(Icons.close),
                          onPressed: () =>
                              setState(() => _coverage.remove(place)),
                        ),
                      ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: const Text('Add service area'),
                      onPressed: () async {
                        final place = await pickLocation(
                          context,
                          coverageOnly: true,
                        );
                        if (!mounted || place == null) return;
                        if (_coverage.any(
                          (p) => p.serves(place) && place.serves(p),
                        )) {
                          _showMessage('This area is already included.');
                          return;
                        }
                        setState(() => _coverage.add(place));
                      },
                    ),
                    const SizedBox(height: 28),
                    _buildSectionTitle('Working Days'),
                    const SizedBox(height: 7),
                    const Text(
                      'Select the days you are available for work.',
                      style: _descriptionStyle,
                    ),
                    const SizedBox(height: 14),

                    Wrap(
                      spacing: 9,
                      runSpacing: 10,
                      children: _weekDays.map((day) {
                        final selected = _selectedDays.contains(day);

                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            setState(() {
                              if (selected) {
                                _selectedDays.remove(day);
                              } else {
                                _selectedDays.add(day);
                              }
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.deepEmerald
                                  : AppColors.lightSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? AppColors.deepEmerald
                                    : const Color(0xFFE5ECE8),
                              ),
                            ),
                            child: Text(
                              day.substring(0, 3),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? Colors.white
                                    : AppColors.lightText,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 28),

                    _buildSectionTitle('Working Hours'),
                    const SizedBox(height: 7),
                    const Text(
                      'Set your usual daily working hours.',
                      style: _descriptionStyle,
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: _buildTimeCard(
                            title: 'START TIME',
                            time: _startTime,
                            onTap: () => _selectTime(isStart: true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTimeCard(
                            title: 'END TIME',
                            time: _endTime,
                            onTap: () => _selectTime(isStart: false),
                          ),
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
                              'Your availability helps customers '
                              'find professionals who can serve '
                              'their location.',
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.lightText,
      ),
    );
  }

  Widget _buildTimeCard({
    required String title,
    required TimeOfDay? time,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.lightSurface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFE5ECE8)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: AppColors.lightSecondaryText,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  size: 17,
                  color: AppColors.deepEmerald,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    _formatTime(time),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.lightText,
                    ),
                  ),
                ),
              ],
            ),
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
              'STEP 4 OF 4',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: AppColors.deepEmerald,
              ),
            ),
            Text(
              'Service Areas & Availability',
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
            value: 1,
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

  static const TextStyle _descriptionStyle = TextStyle(
    fontSize: 11,
    color: AppColors.lightSecondaryText,
  );
}
