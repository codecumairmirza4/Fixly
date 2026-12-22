import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../authentication/providers/auth_provider.dart';
import '../catalogue/service_catalogue.dart';
import '../requests/request_record.dart';
import 'quotation.dart';
import 'quotation_form.dart';
import 'quotation_service.dart';

Future<void> openQuotes(
  BuildContext context, {
  RequestRecord? request,
  Map<String, dynamic>? technician,
}) async {
  final auth = context.read<AuthProvider>();
  final uid = auth.currentUser?.uid;
  if (uid == null || technician != null && technician['userId'] != uid) return;
  final sessions = auth.authStateChanges.map((u) => u?.uid).distinct();
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => StreamBuilder<String?>(
        stream: sessions,
        initialData: uid,
        builder: (_, session) {
          if (session.hasError ||
              session.data != uid ||
              auth.currentUser?.uid != uid) {
            return Scaffold(
              appBar: AppBar(),
              body: const Center(
                child: Text('Sign in again to see quotations.'),
              ),
            );
          }
          return _Quotes(uid, request, technician);
        },
      ),
    ),
  );
}

class _Quotes extends StatefulWidget {
  const _Quotes(this.uid, this.request, this.tech);
  final String uid;
  final RequestRecord? request;
  final Map<String, dynamic>? tech;
  @override
  State<_Quotes> createState() => _QuotesState();
}

class _QuotesState extends State<_Quotes> {
  bool get technician => widget.tech != null;
  late RequestRecord? job = widget.request;
  late String owner = technician ? job?.data['ownerId'] ?? '' : widget.uid;
  QuotationService get api => QuotationService(owner, job!.id);
  List<Quotation> offers = [];
  final history = <QuoteDoc>[];
  bool busy = false, editing = false, more = false, failed = false;
  String? error;
  Map<String, dynamic>? address;
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    refresh();
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  Future<void> refresh({bool next = false, QuoteDoc? choice}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      failed = false;
    });
    try {
      if (choice != null) {
        final parent = choice.reference.parent.parent!;
        owner = parent.parent.parent!.id;
        job = await QuotationService(owner, parent.id).request();
      }
      if (job == null) {
        final page = await QuotationService.history(
          widget.uid,
          next ? history.last : null,
        );
        if (!next) history.clear();
        history.addAll(page);
        more = page.length == 20;
      } else if (technician) {
        final mine = await api.own(widget.uid);
        offers = mine == null ? [] : [mine];
        if (mine != null) {
          job = await api.request();
          if (mine.data['status'] == 'accepted') {
            address = await api.api.address(job!.id);
          }
        }
      } else {
        job = await api.request();
        offers = await api.compare();
        final now = DateTime.now();
        int rank(Quotation q) => switch (q.status(now, job)) {
          'Accepted' => 0,
          'Active' => 1,
          _ => 2,
        };
        offers.sort(
          (a, b) => rank(a) == rank(b)
              ? a.total.compareTo(b.total)
              : rank(a).compareTo(rank(b)),
        );
      }
    } catch (_) {
      failed = true;
      error = 'Could not refresh quotations. Check your connection and retry.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> write(Future<void> Function() action) async {
    if (busy || context.read<AuthProvider>().currentUser?.uid != widget.uid) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      if (!mounted) return;
      editing = false;
    } on QuoteChanged {
      error = 'The request or quotation has changed. Refresh and check the latest price and status.';
      editing = false;
    } catch (_) {
      error = 'Could not confirm the change. Refresh before retrying. The request or quote may have closed.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted && error == null) await refresh();
  }

  Future<void> confirm(Quotation q) async {
    final accept = !technician;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(accept ? 'Confirm booking?' : 'Withdraw quotation?'),
        content: Text(
          accept
              ? 'Accept ${q.data['name']} for ${Quotation.price(q.total)}? This closes the request and shares your exact service address with this technician. No payment will be taken.'
              : 'Withdrawal is final. You cannot submit another quote for this request.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(accept ? 'Confirm booking' : 'Withdraw'),
          ),
        ],
      ),
    );
    if (mounted && yes == true) {
      await write(
        () => accept ? api.accept(q) : api.write(widget.uid, q, null),
      );
    }
  }

  String expiry(Quotation q) {
    final pk = q.expiry.add(const Duration(hours: 5));
    return '${MaterialLocalizations.of(context).formatMediumDate(pk)} · ${TimeOfDay.fromDateTime(pk).format(context)} PKT';
  }

  Widget card(Quotation q) {
    final theme = Theme.of(context);
    final status = q.status(DateTime.now(), job);
    final d = q.data;
    final inspection = d['labour'] == 0 && d['materials'] == 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              status == 'Accepted' ? 'Booking confirmed' : status,
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(d['name'], style: theme.textTheme.titleLarge),
            const SizedBox(height: 10),
            Text(
              inspection ? 'Inspection only' : 'Proposed work',
              style: theme.textTheme.titleSmall,
            ),
            Text(d['scope']),
            const SizedBox(height: 8),
            Text('Estimated duration  ${d['duration']}'),
            const Divider(height: 28),
            for (final entry in Quotation.costs.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(child: Text(entry.value)),
                    Text(Quotation.price(d[entry.key])),
                  ],
                ),
              ),
            Text(
              'Total  ${Quotation.price(q.total)}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            if (status == 'Active') ...[
              Text('Expires ${expiry(q)}'),
              const SizedBox(height: 12),
              if (technician) ...[
                FilledButton(
                  onPressed: busy ? null : () => setState(() => editing = true),
                  child: const Text('Edit quotation'),
                ),
                TextButton(
                  onPressed: busy ? null : () => confirm(q),
                  child: const Text('Withdraw quotation'),
                ),
              ] else
                FilledButton(
                  onPressed: busy ? null : () => confirm(q),
                  child: Text(
                    inspection ? 'Accept inspection only' : 'Accept quotation',
                  ),
                ),
            ],
            if (status == 'Accepted') ...[
              const Divider(),
              SelectableText('Booking reference  ${job!.id}'),
              if (address != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Service address'),
                  subtitle: SelectableText(
                    [
                      address!['house'],
                      address!['street'],
                      job!.area.label,
                      address!['landmark'],
                    ].whereType<String>().where((s) => s.isNotEmpty).join(', '),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final record = job;
    final list = record == null;
    final historyDetail = widget.request == null && !list;
    final nested = editing || historyDetail;
    void back() {
      if (busy) return;
      setState(() {
        if (editing) {
          editing = false;
        } else {
          job = null;
          offers = [];
          address = null;
        }
        error = null;
        failed = false;
      });
    }

    return PopScope(
      canPop: !nested && !busy,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && nested) back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: nested ? BackButton(onPressed: back) : null,
          title: Text(
            list
                ? 'My quotations'
                : technician
                ? 'Quotation'
                : 'Compare quotations',
          ),
          actions: [
            if (!editing)
              IconButton(
                tooltip: 'Refresh',
                onPressed: busy ? null : () => refresh(),
                icon: const Icon(Icons.refresh),
              ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            key: ValueKey((record?.id, editing)),
            padding: const EdgeInsets.all(18),
            children: [
              if (busy) const LinearProgressIndicator(),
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
              if (!failed && list) ...[
                if (history.isEmpty && !busy)
                  const Text(
                    'Your quotations will appear here after you send one from Job requests.',
                  ),
                for (final row in history)
                  Card(
                    child: ListTile(
                      title: Text(
                        CatalogueService.values
                            .firstWhere((s) => s.id == row.data()!['serviceId'])
                            .name,
                      ),
                      subtitle: Text(
                        '${row.data()!['city']} · ${Quotation.price(Quotation(widget.uid, row.data()!).total)}\n${row.data()!['status'] == 'accepted' ? 'Booking confirmed' : 'View details and status'}',
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: busy ? null : () => refresh(choice: row),
                    ),
                  ),
                if (more)
                  OutlinedButton(
                    onPressed: busy ? null : () => refresh(next: true),
                    child: const Text('Load more'),
                  ),
              ] else if (!failed && record != null) ...[
                Text(
                  record.service.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(record.area.label),
                if (record.preferred case final DateTime time)
                  Text(
                    'Requested time  ${MaterialLocalizations.of(context).formatMediumDate(time)} · ${TimeOfDay.fromDateTime(time).format(context)} PKT',
                  )
                else
                  const Text('Flexible timing'),
                Text(record.data['details']),
                const SizedBox(height: 14),
                if (editing)
                  QuotationForm(
                    job: record,
                    name: widget.tech!['fullName'],
                    previous: offers.firstOrNull,
                    busy: busy,
                    onSave: (fields) => write(
                      () => api.write(widget.uid, offers.firstOrNull, fields),
                    ),
                    onCancel: back,
                  )
                else ...[
                  if (offers.isEmpty && !busy)
                    if (technician && record.status(DateTime.now()) == 'Open')
                      FilledButton(
                        onPressed: () => setState(() => editing = true),
                        child: const Text('Prepare quotation'),
                      )
                    else
                      const Text('No quotations yet.'),
                  for (final q in offers) card(q),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
