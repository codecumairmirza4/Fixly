import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/buttons/primary_button.dart';
import '../../authentication/providers/auth_provider.dart';
import '../technician_details.dart';

class TechnicianProfileEditor extends StatefulWidget {
  const TechnicianProfileEditor({
    super.key,
    required this.profile,
    required this.onClose,
  });
  final Map<String, dynamic> profile;
  final ValueChanged<Map<String, dynamic>?> onClose;
  @override
  State<TechnicianProfileEditor> createState() =>
      _TechnicianProfileEditorState();
}

class _TechnicianProfileEditorState extends State<TechnicianProfileEditor> {
  final form = GlobalKey<FormState>();
  late TechnicianDetails original = TechnicianDetails.fromProfile(
    widget.profile,
  );
  late final name = TextEditingController(text: original.name);
  late final business = TextEditingController(text: original.business);
  late final phone = TextEditingController(text: original.phone);
  late final bio = TextEditingController(text: original.bio);
  late String experience = original.experience;
  bool busy = false, conflict = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    business.dispose();
    phone.dispose();
    bio.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (busy || (!conflict && !form.currentState!.validate())) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final owner = widget.profile['userId'] as String;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (conflict) {
        final latest = await auth.getTechnicianProfile();
        if (!mounted) return;
        if (latest == null ||
            latest['userId'] != owner ||
            auth.currentUser?.uid != owner) {
          throw StateError('Account changed');
        }
        widget.onClose(latest);
        return;
      }
      final updated = await auth.updateTechnicianDetails(
        owner,
        original,
        TechnicianDetails(
          name.text.trim(),
          phone.text.trim(),
          experience,
          bio.text.trim(),
          business.text.trim(),
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Professional profile saved.')),
      );
      widget.onClose(updated);
    } on ProfileConflict {
      if (mounted) {
        setState(() {
          conflict = true;
          error = 'This profile changed elsewhere. Reload to discard your draft and see the latest details.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = conflict ? 'Could not reload. Try again.' : 'Could not save your changes. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    InputDecoration decoration(String label, IconData icon) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: scheme.primary),
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    );
    void cancel() => widget.onClose(null);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !busy) cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit profile'),
          leading: IconButton(
            tooltip: 'Cancel',
            onPressed: busy ? null : cancel,
            icon: const Icon(Icons.close),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(20),
            child: Form(
              key: form,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Public listing',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: name,
                    enabled: !busy,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: decoration('Full name', Icons.person_outline),
                    validator: TechnicianDetails.nameError,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: business,
                    enabled: !busy,
                    maxLength: 80,
                    textCapitalization: TextCapitalization.words,
                    decoration:
                        decoration(
                          'Business name (optional)',
                          Icons.storefront_outlined,
                        ).copyWith(
                          helperText:
                              'Shop, workshop or company shown to customers',
                          helperMaxLines: 2,
                        ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue:
                        technicianExperienceOptions.contains(experience)
                        ? experience
                        : null,
                    isExpanded: true,
                    decoration: decoration('Experience', Icons.work_outline),
                    items: [
                      for (final option in technicianExperienceOptions)
                        DropdownMenuItem(value: option, child: Text(option)),
                    ],
                    validator: (v) =>
                        v == null ? 'Choose your experience' : null,
                    onChanged: busy
                        ? null
                        : (value) => experience = value ?? '',
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Private details',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your phone number and bio are not shown on your public listing.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: phone,
                    enabled: !busy,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: decoration(
                      'Phone number',
                      Icons.phone_outlined,
                    ),
                    validator: TechnicianDetails.phoneError,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: bio,
                    enabled: !busy,
                    minLines: 3,
                    maxLines: 6,
                    maxLength: 300,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: decoration(
                      'Professional bio',
                      Icons.badge_outlined,
                    ),
                    validator: TechnicianDetails.bioError,
                  ),
                  if (error != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error!,
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    text: conflict ? 'Reload profile' : 'Save changes',
                    onPressed: _submit,
                    isLoading: busy,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
