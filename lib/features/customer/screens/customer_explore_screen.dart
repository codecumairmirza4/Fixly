import '../../requests/request_draft_screen.dart';
import '../../catalogue/service_icon.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../catalogue/service_catalogue.dart';
import '../../location/customer_location.dart';
import '../providers/professionals.dart';
import '../widgets/professional_card.dart';

class CustomerExploreScreen extends StatefulWidget {
  const CustomerExploreScreen({
    super.key,
    this.initialGroup,
    this.initialService,
  });
  final ServiceGroup? initialGroup;
  final CatalogueService? initialService;
  @override
  State<CustomerExploreScreen> createState() => _CustomerExploreScreenState();
}

class _CustomerExploreScreenState extends State<CustomerExploreScreen> {
  final search = TextEditingController();
  late ServiceGroup? group =
      widget.initialService?.group ?? widget.initialGroup;
  late CatalogueService? selected = widget.initialService;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _filter(ServiceGroup? next) {
    FocusScope.of(context).unfocus();
    setState(() {
      group = next;
      selected = null;
      search.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final directory = context.watch<Professionals>();
    final location = context.watch<CustomerLocation>();
    final query = search.text.trim().toLowerCase();
    final services = CatalogueService.values.where(
      (s) => group == null || s.group == group,
    );
    final visible = services.where((s) => s.matches(query)).toList();
    final active = selected;
    final cards = active == null
        ? const <Map<String, dynamic>>[]
        : directory.discovered.where((card) {
            final labels = (card['serviceCategories'] as List? ?? [])
                .whereType<String>();
            final name = (card['fullName'] as String? ?? '').toLowerCase();
            return active.offeredBy(labels) && name.contains(query);
          }).toList();
    final heading = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
    );
    return Scaffold(
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
          children: [
            Text('Explore', style: heading.copyWith(fontSize: 26)),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => chooseCustomerLocation(context),
                icon: const Icon(Icons.location_on_outlined, size: 19),
                label: Text(
                  location.discovery?.label ?? 'Choose service location',
                ),
              ),
            ),
            TextField(
              controller: search,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                filled: true,
                fillColor: scheme.surface,
                hintText: active == null
                    ? 'Search services'
                    : 'Search professionals by name',
                prefixIcon: Icon(Icons.search, color: scheme.primary),
                suffixIcon: search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () => setState(search.clear),
                        icon: const Icon(Icons.close),
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: scheme.outlineVariant),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (group != null) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _filter(null),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('All services'),
                ),
              ),
              SingleChildScrollView(
                key: ValueKey(group),
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final other in ServiceGroup.values.where(
                      (item) => item != group,
                    ))
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(other.name),
                          avatar: Icon(
                            other.icon,
                            size: 18,
                            color: scheme.primary,
                          ),
                          side: BorderSide(
                            color: scheme.primary.withValues(alpha: 0.18),
                          ),
                          backgroundColor: scheme.surface,
                          onPressed: () => _filter(other),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    group?.name ??
                        (query.isEmpty ? 'All services' : 'Search results'),
                    style: heading,
                  ),
                ),
                if (active != null)
                  TextButton(
                    onPressed: () => _filter(group),
                    child: const Text('Change service'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (active == null && visible.isEmpty)
              const Text('No services match this search.'),
            if (group == null && query.isEmpty && selected == null)
              for (final section in ServiceGroup.values)
                ListTile(
                  leading: Icon(section.icon, color: scheme.primary),
                  title: Text(section.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _filter(section),
                )
            else
              for (final service in active == null ? visible : [active])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: scheme.surface,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: selected == service
                            ? scheme.primary
                            : scheme.onSurface.withValues(alpha: 0.08),
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: scheme.primary.withValues(alpha: 0.1),
                        child: ServiceIcon(service),
                      ),
                      title: Text(
                        service.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(service.description),
                      trailing: Icon(
                        selected == service
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: scheme.primary,
                      ),
                      selected: selected == service,
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        setState(() {
                          group = service.group;
                          selected = selected == service ? null : service;
                          search.clear();
                        });
                      },
                    ),
                  ),
                ),
            if (active != null) ...[
              FilledButton.icon(
                onPressed: () => openRequestDraft(context, active),
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Prepare service request'),
              ),
              const SizedBox(height: 20),
              Text('Professionals for ${active.name}', style: heading),
              if (directory.hasMore)
                Text(
                  'Search filters the professionals loaded so far.',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              if (location.current?.complete == true)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () {
                      location.changeScope(!location.wholeCity);
                      directory.refresh();
                    },
                    child: Text(
                      location.wholeCity
                          ? 'Search my area'
                          : 'Search the whole city',
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              if (directory.loading)
                const LinearProgressIndicator()
              else if (directory.failed)
                TextButton(
                  onPressed: directory.refresh,
                  child: const Text('Retry loading professionals'),
                )
              else if (cards.isEmpty)
                Text(
                  directory.hasMore
                      ? 'No matches in this batch.'
                      : query.isNotEmpty
                      ? 'No matching names for this service.'
                      : 'No matches. Try another service or location.',
                )
              else
                for (final card in cards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ProfessionalCard(card),
                  ),
              if (directory.loadingMore)
                const LinearProgressIndicator()
              else if (directory.hasMore && !directory.loading)
                OutlinedButton(
                  onPressed: directory.loadMore,
                  child: Text(
                    directory.pageFailed
                        ? 'Retry loading more'
                        : 'Load more professionals',
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
