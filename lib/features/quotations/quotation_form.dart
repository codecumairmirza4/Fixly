import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:material_ui/material_ui.dart';

import '../requests/request_record.dart';
import 'quotation.dart';

class QuotationForm extends StatefulWidget {
  const QuotationForm({
    super.key,
    required this.job,
    required this.name,
    required this.previous,
    required this.busy,
    required this.onSave,
    required this.onCancel,
  });
  final RequestRecord job;
  final String name;
  final Quotation? previous;
  final bool busy;
  final ValueChanged<Map<String, dynamic>> onSave;
  final VoidCallback onCancel;
  @override
  State<QuotationForm> createState() => _FormState();
}

class _FormState extends State<QuotationForm> {
  final form = GlobalKey<FormState>();
  late final fields = {
    for (final key in [...Quotation.costs.keys, 'scope', 'duration'])
      key: TextEditingController(
        text:
            widget.previous?.data[key]?.toString() ??
            (key == 'materials' || key == 'inspection' ? '0' : ''),
      ),
  };
  int hours = 0;
  String? error;
  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  int get total => Quotation.costs.keys.fold<int>(
    0,
    (sum, key) => sum + (Quotation.parse(fields[key]!.text) ?? 0),
  );
  void submit() {
    if (!form.currentState!.validate()) return;
    if (total == 0) {
      setState(() => error = 'Include at least one charge.');
      return;
    }
    final now = DateTime.now().toUtc();
    final end = Quotation.until(
      now,
      widget.job.expires,
      hours == 0 ? null : hours,
    );
    if (!end.isAfter(now)) {
      setState(() => error = 'This request has closed.');
      return;
    }
    widget.onSave({
      'name': widget.name,
      'city': widget.job.area.city,
      'serviceId': widget.job.service.id,
      for (final key in Quotation.costs.keys)
        key: Quotation.parse(fields[key]!.text)!,
      'scope': fields['scope']!.text.trim(),
      'duration': fields['duration']!.text.trim(),
      'expiresAt': Timestamp.fromDate(end),
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Price breakdown', style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          const Text(
            'Enter whole Pakistani rupees. Use 0 for any charge that does not apply. For an inspection alone, enter only the inspection fee and describe what it covers.',
          ),
          for (final entry in Quotation.costs.entries)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: TextFormField(
                enabled: !widget.busy,
                controller: fields[entry.key],
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  prefixText: 'Rs. ',
                  labelText: entry.value,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() => error = null),
                validator: (text) => Quotation.parse(text ?? '') == null
                    ? 'Enter 0 to 10,000,000 in whole rupees'
                    : null,
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Text(
              'Total  ${Quotation.price(total)}',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          for (final key in ['scope', 'duration'])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextFormField(
                controller: fields[key],
                enabled: !widget.busy,
                minLines: key == 'scope' ? 3 : 1,
                maxLines: key == 'scope' ? 6 : 2,
                maxLength: key == 'scope' ? 800 : 80,
                decoration: InputDecoration(
                  labelText: key == 'scope'
                      ? 'Work included and conditions'
                      : 'Estimated duration',
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                ),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
              ),
            ),
          DropdownButtonFormField<int>(
            initialValue: hours,
            decoration: const InputDecoration(
              labelText: 'Valid for',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final h in [0, 12, 24, 48])
                DropdownMenuItem(
                  value: h,
                  child: Text(h == 0 ? 'Until request closes' : '$h hours'),
                ),
            ],
            onChanged: widget.busy ? null : (v) => setState(() => hours = v!),
          ),
          const SizedBox(height: 8),
          const Text(
            'A quote always expires when the request closes, even if you choose a longer period.',
          ),
          if (error != null)
            Text(error!, style: TextStyle(color: theme.colorScheme.error)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: widget.busy ? null : submit,
            child: Text(
              widget.previous == null ? 'Send quotation' : 'Save changes',
            ),
          ),
          TextButton(
            onPressed: widget.busy ? null : widget.onCancel,
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
