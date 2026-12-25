// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import 'entries.dart';
import 'providers.dart';

class ChangelogPage extends ConsumerWidget {
  const ChangelogPage({
    super.key,
    required this.dialog,
  });

  final bool dialog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fullChangelog = ref.watch(fullChangelogProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t.settings.changelog),
        automaticallyImplyLeading: !dialog,
        actions: [
          if (dialog)
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Symbols.close,
                size: 24,
              ),
            ),
        ],
      ),
      body: fullChangelog.when(
        data: (content) => _ChangelogList(releases: parseChangelog(content)),
        loading: () => const Center(
          child: CircularProgressIndicator.adaptive(),
        ),
        error: (error, stack) => Center(
          child: Text('Error: $error'),
        ),
      ),
    );
  }
}

class _ChangelogList extends StatelessWidget {
  const _ChangelogList({required this.releases});

  final List<ChangelogRelease> releases;

  @override
  Widget build(BuildContext context) {
    final fork = releases.where((r) => !r.upstream).toList();
    final upstream = releases.where((r) => r.upstream).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
      children: [
        const _SectionHeader(
          title: 'BoorusamaExplode',
          subtitle: 'Releases of this fork',
          icon: Symbols.rocket_launch,
          accent: true,
        ),
        for (final release in fork) _ReleaseCard(release: release),
        if (upstream.isNotEmpty) ...[
          const SizedBox(height: 16),
          const _SectionHeader(
            title: 'Boorusama',
            subtitle:
                'The original app this fork is based on, by Nguyen Duc Khoa',
            icon: Symbols.fork_right,
            accent: false,
          ),
          for (final release in upstream) _ReleaseCard(release: release),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final color = accent
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Row(
        spacing: 12,
        children: [
          Icon(icon, color: color, fill: 1),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard({required this.release});

  final ChangelogRelease release;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final unreleased = release.date?.toLowerCase() == 'unreleased';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Row(
              spacing: 8,
              children: [
                Text(
                  release.version,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (release.date case final date?)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 3,
                    children: [
                      Icon(
                        unreleased ? Symbols.construction : Symbols.event,
                        size: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      Text(
                        unreleased ? 'In progress' : date,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            ChangeEntryList(entries: release.entries),
          ],
        ),
      ),
    );
  }
}
