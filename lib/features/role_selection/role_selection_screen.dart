import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../authentication/providers/auth_provider.dart';
import '../location/customer_location.dart';
import '../location/location_picker.dart';
import '../location/service_location.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String? _selectedRole;
  late final CustomerLocation _customerLocation;
  ServiceLocation? _selectedLocation;
  bool _locationReady = false;
  bool _locationSaving = false;

  static const Color deepEmerald = Color(0xFF075E50);
  static const Color champagneGold = Color(0xFFD6B779);
  static const Color ivory = Color(0xFFF6F8F7);
  static const Color darkText = Color(0xFF172C28);
  static const Color mutedText = Color(0xFF78847F);

  @override
  void initState() {
    super.initState();
    _customerLocation = CustomerLocation(
      context.read<AuthProvider>().currentUser?.uid,
    );
    _restoreLocation();
  }

  @override
  void dispose() {
    _customerLocation.dispose();
    super.dispose();
  }

  Future<void> _restoreLocation() async {
    await _customerLocation.restore();
    if (!mounted) return;
    setState(() {
      _selectedLocation = _customerLocation.current;
      _locationReady = true;
    });
  }

  Future<void> _chooseLocation() async {
    if (!_locationReady || _locationSaving) return;
    final location = await pickLocation(context, current: _selectedLocation);
    if (!mounted || location == null) return;

    setState(() => _locationSaving = true);
    final saved = await _customerLocation.select(location);
    if (!mounted) return;
    setState(() {
      _locationSaving = false;
      if (saved) _selectedLocation = location;
    });

    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save your location on this device. Please try again.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _continue() async {
    if (_selectedRole == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select how you want to use Fixly.'),
        ),
      );
      return;
    }

    final authProvider = context.read<AuthProvider>();

    final selectedRole = _selectedRole!.toLowerCase();

    final success = await authProvider.completeUserProfile(role: selectedRole);

    if (!mounted) return;

    if (success) {
      if (selectedRole == 'customer') {
        context.go('/dashboard?role=customer');
      } else {
        context.go('/technician-onboarding');
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authProvider.errorMessage ?? 'Unable to save your selected role.',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 360;
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: ivory,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isShort = constraints.maxHeight < 650;

            final cardHeight = isCompact
                ? 164.0
                : isShort
                ? 172.0
                : 184.0;

            return Padding(
              padding: EdgeInsets.fromLTRB(
                22,
                isShort ? 12 : 18,
                22,
                isShort ? 12 : 18,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, contentConstraints) =>
                          SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: contentConstraints.maxHeight,
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'How will you use Fixly?',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: isCompact ? 25 : 29,
                                        fontWeight: FontWeight.w800,
                                        color: darkText,
                                        letterSpacing: -1.0,
                                        height: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'Choose the experience that works for you.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: mutedText,
                                        height: 1.5,
                                      ),
                                    ),
                                    SizedBox(height: isShort ? 22 : 30),
                                    _buildRoleCard(
                                      role: 'Customer',
                                      description: 'Find trusted professionals and book services easily.',
                                      imageAsset: 'assets/images/role_selection/customer.png',
                                      icon: Icons.home_rounded,
                                      height: cardHeight,
                                      isCompact: isCompact,
                                    ),
                                    if (_selectedRole == 'Customer') ...[
                                      const SizedBox(height: 14),
                                      _buildLocationOption(),
                                    ],
                                    const SizedBox(height: 16),
                                    _buildRoleCard(
                                      role: 'Technician',
                                      description: 'Showcase your skills, receive jobs and earn more.',
                                      imageAsset: 'assets/images/role_selection/technician.png',
                                      icon: Icons.handyman_rounded,
                                      height: cardHeight,
                                      isCompact: isCompact,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: authProvider.isLoading || _locationSaving
                          ? null
                          : _continue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: deepEmerald,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: deepEmerald.withValues(
                          alpha: 0.6,
                        ),
                        elevation: 2,
                        shadowColor: deepEmerald.withValues(alpha: 0.12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                        ),
                      ),
                      child: authProvider.isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Continue',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Icon(Icons.arrow_forward_rounded, size: 20),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Center(
                    child: Text(
                      'Your experience will be personalized around your choice.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, color: mutedText),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLocationOption() {
    final location = _selectedLocation;
    final title = location?.label ?? 'Add your service location';
    final subtitle = location == null
        ? 'Optional — helps us find professionals near you.'
        : 'Tap to review or change your location.';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: const ValueKey('role-selection-location'),
        onTap: _locationReady && !_locationSaving ? _chooseLocation : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, color: deepEmerald),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _locationReady ? title : 'Loading saved location…',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: darkText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      location?.contextLabel ?? subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: mutedText,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (_locationSaving)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: deepEmerald,
                  ),
                )
              else
                Icon(
                  location == null
                      ? Icons.add_circle_outline
                      : Icons.edit_location_alt_outlined,
                  color: deepEmerald,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required String role,
    required String description,
    required String imageAsset,
    required IconData icon,
    required double height,
    required bool isCompact,
  }) {
    final isSelected = _selectedRole == role;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() {
          _selectedRole = role;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFFCF5) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected ? champagneGold : const Color(0xFFEAE9E3),
            width: isSelected ? 1.8 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isSelected ? 0.035 : 0.025),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(5, 7, 3, 7),
                  child: Image.asset(
                    imageAsset,
                    fit: BoxFit.contain,
                    alignment: Alignment.center,
                    errorBuilder: (context, error, stackTrace) {
                      debugPrint('Fixly image error: $imageAsset - $error');

                      return Icon(icon, size: 45, color: deepEmerald);
                    },
                  ),
                ),
              ),
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(7, 12, 13, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        role,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isCompact ? 15 : 17,
                          fontWeight: FontWeight.w800,
                          color: deepEmerald,
                          letterSpacing: -0.35,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: isCompact ? 10 : 11.5,
                          height: 1.5,
                          color: mutedText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: isSelected ? 40 : 21,
                        height: 3,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? champagneGold
                              : const Color(0xFFE4E9E5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
