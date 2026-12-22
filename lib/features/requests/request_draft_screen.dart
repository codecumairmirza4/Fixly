import 'request_service.dart';

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../authentication/providers/auth_provider.dart';
import '../catalogue/service_catalogue.dart';
import '../catalogue/service_icon.dart';
import '../location/location_picker.dart';
import '../location/customer_location.dart';
import '../location/service_location.dart';
import 'request_draft.dart';

Future<void> openRequestDraft(
  BuildContext context,
  CatalogueService service,
) async {
  final location = context.read<CustomerLocation>();

  final auth = context.read<AuthProvider>();
  final uid = location.uid;
  if (uid == null || uid != auth.currentUser?.uid) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sign in as a customer to prepare a request.'),
      ),
    );
    return;
  }
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => StreamBuilder<String?>(
        stream: auth.authStateChanges.map((user) => user?.uid).distinct(),
        initialData: uid,
        builder: (_, snapshot) {
          if (snapshot.hasError ||
              snapshot.data != uid ||
              auth.currentUser?.uid != uid) {
            return Scaffold(
              appBar: AppBar(),
              body: const Center(
                child: Text('Sign in again to open this draft.'),
              ),
            );
          }
          return ChangeNotifierProvider.value(
            value: location,
            child: RequestDraftScreen(service, uid),
          );
        },
      ),
    ),
  );
}

class RequestDraftScreen extends StatefulWidget {
  const RequestDraftScreen(this.service, this.uid, {super.key});
  final CatalogueService service;
  final String uid;
  @override
  State<RequestDraftScreen> createState() => _DraftState();
}

class _DraftState extends State<RequestDraftScreen> {
  late final store = DraftStore(widget.uid, widget.service);
  final details = TextEditingController();
  ServiceLocation? address;
  DateTime? preferred;
  bool loading = true, failed = false, saving = false;
  String? error, requestId;
  RequestDraft? review;
  bool sent = false;
  late final api = RequestService(widget.uid);
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    details.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final location = context.read<CustomerLocation>();
    try {
      await location.restore();
      final draft = await store.load();
      if (!mounted) return;
      details.text = draft?.details ?? '';
      preferred = draft?.preferred;
      requestId = draft?.requestId;
      address = draft == null ? location.current : draft.address;
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> chooseAddress() async {
    final saved = context
        .read<CustomerLocation>()
        .addresses
        .where((a) => a.complete)
        .toList();
    final index = saved.isEmpty
        ? -1
        : await showModalBottomSheet<int>(
            context: context,
            showDragHandle: true,
            useSafeArea: true,
            builder: (sheet) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final (i, item) in saved.indexed)
                    ListTile(
                      leading: const Icon(Icons.location_on_outlined),
                      title: Text(item.label),
                      subtitle: Text('${item.house}, ${item.street}'),
                      onTap: () => Navigator.pop(sheet, i),
                    ),
                  ListTile(
                    leading: const Icon(Icons.add_location_alt_outlined),
                    title: const Text('Different address for this request'),
                    onTap: () => Navigator.pop(sheet, -1),
                  ),
                ],
              ),
            ),
          );
    if (index == null || !mounted) return;
    final selected = index < 0 ? await pickLocation(context) : saved[index];
    if (!mounted || selected == null) return;
    setState(() {
      address = selected;
      error = null;
    });
  }

  Future<void> chooseTime() async {
    final current = RequestDraft.now();
    final today = DateTime(current.year, current.month, current.day);
    final day = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDate: preferred?.isAfter(current) == true
          ? DateTime(preferred!.year, preferred!.month, preferred!.day)
          : today,
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: preferred == null
          ? const TimeOfDay(hour: 10, minute: 0)
          : TimeOfDay.fromDateTime(preferred!),
      helpText: 'Preferred time in Pakistan',
    );
    if (time == null || !mounted) return;
    setState(() {
      preferred = DateTime.utc(
        day.year,
        day.month,
        day.day,
        time.hour,
        time.minute,
      );
      error = null;
    });
  }

  Future<void> save({bool preview = false}) async {
    if (saving) return;
    final auth = context.read<AuthProvider>();
    if (auth.currentUser?.uid != widget.uid) return;
    final draft = RequestDraft(
      requestId: requestId,
      details: details.text.trim(),
      address: address,
      preferred: preferred,
    );
    final issue = draft.error(RequestDraft.now());
    if (issue != null) {
      setState(() => error = issue);
      return;
    }
    if (preview) {
      FocusScope.of(context).unfocus();
      setState(() {
        review = draft;
        error = null;
      });
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await store.save(draft);
      if (!mounted || auth.currentUser?.uid != widget.uid) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Draft saved on this device. Reopen this service to continue.',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save your draft. Please try again.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> submit() async {
    if (saving || sent || review == null) return;
    final auth = context.read<AuthProvider>();
    if (auth.currentUser?.uid != widget.uid) return;
    final source = review!;
    final issue = source.error(RequestDraft.now());
    if (issue != null) {
      setState(() => error = issue);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final id = requestId ??= api.newId();
      final draft = RequestDraft(
        details: source.details,
        address: source.address,
        preferred: source.preferred,
        requestId: id,
      );
      await store.save(draft);
      if (!mounted || auth.currentUser?.uid != widget.uid) return;
      await api.submit(widget.service, draft);
      sent = true;
      try {
        await store.clearSubmitted(id);
      } catch (_) {
        error = 'Request received. The saved copy could not be removed from this device.';
      }
    } on RequestAlreadySent {
      error = 'This draft was already submitted with different details. Your changes were not sent.';
    } on FirebaseException catch (e) {
      error = e.code == 'permission-denied'
          ? 'Submission is unavailable for this account. Your draft is saved.'
          : 'Could not confirm submission. Check your connection and retry this draft.';
    } catch (_) {
      error = 'Could not submit. Please try again.';
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget reviewScreen(RequestDraft draft) {
    final place = draft.address!;
    final time = draft.preferred;
    void edit() => setState(() {
      review = null;
      error = null;
    });
    return PopScope(
      canPop: sent && !saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !saving && !sent) edit();
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: sent ? null : BackButton(onPressed: saving ? () {} : edit),
          title: Text(sent ? 'Request received' : 'Review request'),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (sent) ...[
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  widget.service.name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                SelectableText(
                  'Reference $requestId',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Track your request in Bookings → My Requests. No appointment has been booked.',
                ),
              ] else ...[
                Text(
                  widget.service.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Text(draft.details),
                const SizedBox(height: 18),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.location_on_outlined),
                        title: const Text('Service area'),
                        subtitle: Text(place.label),
                      ),
                      ListTile(
                        leading: const Icon(Icons.event_outlined),
                        title: const Text('Preferred time'),
                        subtitle: Text(
                          time == null
                              ? 'Flexible'
                              : '${MaterialLocalizations.of(context).formatMediumDate(time)} · ${TimeOfDay.fromDateTime(time).format(context)} PKT',
                        ),
                      ),
                      ListTile(
                        leading: const Icon(Icons.lock_outline),
                        title: const Text('Private address'),
                        subtitle: Text(
                          [
                            place.house,
                            place.street,
                            place.landmark,
                            if (place.pin != null) 'Map pin included',
                          ].where((v) => v.isNotEmpty).join(', '),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Technicians offering this service in your city can see your description, area and preferred time. Leave out personal details. Your exact address remains private. Requests close after about seven days or at your preferred time, whichever comes first.',
                ),
              ],
              if (error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: saving
                    ? null
                    : sent
                    ? () => Navigator.pop(context)
                    : submit,
                child: Text(
                  saving
                      ? 'Submitting…'
                      : sent
                      ? 'Done'
                      : 'Submit request',
                ),
              ),
              if (!sent)
                TextButton(
                  onPressed: saving ? null : edit,
                  child: const Text('Edit details'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (review != null) return reviewScreen(review!);
    final theme = Theme.of(context);
    final place = address;
    final date = preferred;
    return Scaffold(
      appBar: AppBar(title: const Text('Service request')),
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : failed
            ? Center(
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      failed = false;
                      loading = true;
                    });
                    load();
                  },
                  child: const Text('Could not open draft. Retry'),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: theme.colorScheme.primary.withValues(
                          alpha: .1,
                        ),
                        child: ServiceIcon(widget.service),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.service.name,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: details,
                    enabled: !saving,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'What needs doing?',
                      alignLabelWithHint: true,
                      hintText: 'Describe the issue. Leave out contact and address details.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.location_on_outlined),
                          title: const Text('Service address'),
                          subtitle: Text(
                            place?.complete == true
                                ? '${place!.house}, ${place.street}, ${place.label}'
                                : 'Choose a complete address',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: saving ? null : chooseAddress,
                        ),
                        const Divider(height: 1, indent: 56),
                        ListTile(
                          leading: const Icon(Icons.event_outlined),
                          title: const Text('Preferred time'),
                          subtitle: Text(
                            date == null
                                ? 'Flexible'
                                : '${MaterialLocalizations.of(context).formatMediumDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)} PKT',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: saving ? null : chooseTime,
                        ),
                        if (date != null)
                          TextButton(
                            onPressed: saving
                                ? null
                                : () => setState(() {
                                    preferred = null;
                                    error = null;
                                  }),
                            child: const Text('Use flexible timing'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Save a private draft on this device or review your request before submitting.',
                  ),
                  if (error != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: saving ? null : () => save(preview: true),
                    child: const Text('Review request'),
                  ),
                  OutlinedButton(
                    onPressed: saving ? null : () => save(),
                    child: Text(saving ? 'Saving…' : 'Save draft'),
                  ),
                ],
              ),
      ),
    );
  }
}
