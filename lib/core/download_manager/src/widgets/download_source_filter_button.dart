// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../configs/manage/providers.dart';
import '../providers/internal_providers.dart';

class DownloadSourceFilterButton extends ConsumerWidget {
  const DownloadSourceFilterButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(
      downloadSourceFilterProvider.select((f) => f.isActive),
    );

    return IconButton(
      tooltip: context.t.download.source_filter.title,
      isSelected: active,
      icon: const Icon(Symbols.filter_alt),
      selectedIcon: const Icon(Symbols.filter_alt, fill: 1),
      onPressed: () {
        // Counted here, inside the page's scope, which the sheet is not.
        final counts = ref.read(downloadSourceCountsProvider);
        Kurumi.showModalBottomSheet(
          context: context,
          builder: (_) => _FilterSheet(counts: counts),
        );
      },
    );
  }
}

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet({required this.counts});

  final ({Map<String, int> sites, Map<int, int> profiles}) counts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(downloadSourceFilterProvider);
    final notifier = ref.watch(downloadSourceFilterProvider.notifier);
    final configs = ref.watch(booruConfigProvider);
    final t = context.t.download.source_filter;
    final textTheme = Theme.of(context).textTheme;

    final sites = counts.sites.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final profiles = [
      for (final c in configs)
        if (counts.profiles[c.id] case final count?)
          (id: c.id, name: c.name, count: count),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: KurumiDragLine()),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Text(t.title, style: textTheme.titleMedium)),
                // Kept in place while disabled, so the chips don't move.
                TextButton(
                  onPressed: filter.isActive ? notifier.clear : null,
                  child: Text(t.show_all),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(t.sites, style: textTheme.labelLarge),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final MapEntry(key: site, value: count) in sites)
                  FilterChip(
                    label: Text('$site ($count)'),
                    selected: filter.sites.contains(site),
                    onSelected: (_) => notifier.toggleSite(site),
                  ),
              ],
            ),
            if (profiles.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(t.profiles, style: textTheme.labelLarge),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final p in profiles)
                    FilterChip(
                      label: Text('${p.name} (${p.count})'),
                      selected: filter.profiles.contains(p.id),
                      onSelected: (_) => notifier.toggleProfile(p.id),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                t.profiles_note,
                style: textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
