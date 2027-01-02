// Package imports:
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../bookmarks/providers.dart';
import '../../../posts/post/widgets.dart' show MediaTypeColors;
import '../../../tags/favorites/providers.dart';
import '../providers/data_usage_notifier.dart';
import '../providers/download_stats_provider.dart';
import '../providers/folder_stats_provider.dart';
import '../types/data_usage.dart';
import '../types/download_stats.dart';

const _kChartHeight = 160.0;

class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(downloadStatsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(context.t.usage_stats.title)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          Text(
            context.t.usage_stats.local_only,
            style: TextStyle(
              color: Kurumi.themeOf(context).colorScheme.hintColor,
            ),
          ),
          const SizedBox(height: 12),
          ...switch (stats) {
            AsyncData(:final value) => [
              _DownloadsCard(stats: value),
              _TypesCard(stats: value),
              _MonthsCard(stats: value),
              _SitesCard(stats: value),
            ],
            AsyncError() => [
              _Section(
                title: context.t.usage_stats.downloads,
                child: Text(context.t.usage_stats.no_data),
              ),
            ],
            _ => const [
              SizedBox(
                height: 240,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          },
          const _FolderCard(),
          const _DataUsageCard(),
          const _LibraryCard(),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.note});

  final String title;
  final String? note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (note case final n?) ...[
              const SizedBox(height: 2),
              Text(
                n,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.hintColor,
                ),
              ),
            ],
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);

    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(label)),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// A coloured icon with its label, so a legend never leans on colour alone.
class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color, fill: 1),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text(
            value,
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

final _numbers = NumberFormat.decimalPattern();

class _DownloadsCard extends StatelessWidget {
  const _DownloadsCard({required this.stats});

  final DownloadStats stats;

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: context.t.usage_stats.downloads,
      note: switch (stats.since) {
        final since? => context.t.usage_stats.history_since(
          date: _dateTime.format(since),
        ),
        null => null,
      },
      child: Column(
        spacing: 8,
        children: [
          _Figure(
            icon: Symbols.download_done,
            label: context.t.usage_stats.files,
            value: _numbers.format(stats.total),
          ),
          _Figure(
            icon: Symbols.hard_drive,
            label: context.t.usage_stats.on_disk,
            value: Filesize.parse(stats.totalBytes, round: 1),
          ),
        ],
      ),
    );
  }
}

extension on MediaKind {
  IconData get icon => switch (this) {
    MediaKind.image => Symbols.image,
    MediaKind.gif => Symbols.gif_box,
    MediaKind.video => Symbols.movie,
  };

  Color get color => switch (this) {
    MediaKind.image => MediaTypeColors.image,
    MediaKind.gif => MediaTypeColors.gif,
    MediaKind.video => MediaTypeColors.video,
  };

  String label(BuildContext context) => switch (this) {
    MediaKind.image => context.t.usage_stats.image,
    MediaKind.gif => context.t.usage_stats.gif,
    MediaKind.video => context.t.usage_stats.video,
  };
}

class _TypesCard extends StatelessWidget {
  const _TypesCard({required this.stats});

  final DownloadStats stats;

  @override
  Widget build(BuildContext context) {
    final kinds = MediaKind.values
        .where((k) => (stats.byKind[k] ?? 0) > 0)
        .toList();

    return _Section(
      title: context.t.usage_stats.types,
      child: kinds.isEmpty
          ? Text(context.t.usage_stats.no_data)
          : Row(
              children: [
                SizedBox.square(
                  dimension: 120,
                  child: PieChart(
                    PieChartData(
                      centerSpaceRadius: 30,
                      sectionsSpace: 2,
                      sections: [
                        for (final kind in kinds)
                          PieChartSectionData(
                            value: stats.byKind[kind]!.toDouble(),
                            color: kind.color,
                            radius: 28,
                            showTitle: false,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      for (final kind in kinds)
                        _LegendRow(
                          icon: kind.icon,
                          color: kind.color,
                          label: kind.label(context),
                          value:
                              '${_numbers.format(stats.byKind[kind])} · '
                              '${Filesize.parse(stats.bytesByKind[kind] ?? 0, round: 0)}',
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _MonthsCard extends StatelessWidget {
  const _MonthsCard({required this.stats});

  final DownloadStats stats;

  @override
  Widget build(BuildContext context) {
    final months = lastMonths(DateTime.now(), 12);
    final counts = [for (final m in months) stats.byMonth[m] ?? 0];

    return _Section(
      title: context.t.usage_stats.per_month,
      child: SizedBox(
        height: _kChartHeight,
        child: _MonthBarChart(
          months: months,
          stacks: [
            for (final n in counts)
              [(n.toDouble(), Kurumi.themeOf(context).colorScheme.primary)],
          ],
          tooltip: (i) => _numbers.format(counts[i]),
        ),
      ),
    );
  }
}

class _MonthBarChart extends StatelessWidget {
  const _MonthBarChart({
    required this.months,
    required this.stacks,
    required this.tooltip,
  });

  final List<String> months;

  /// Each month's parts, bottom first.
  final List<List<(double, Color)>> stacks;
  final String Function(int index) tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final short = DateFormat.MMM();

    return BarChart(
      BarChartData(
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => theme.colorScheme.surfaceContainerHighest,
            fitInsideHorizontally: true,
            getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                BarTooltipItem(
                  tooltip(groupIndex),
                  theme.textTheme.bodySmall ?? const TextStyle(),
                ),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(
                  // Every other month, so the labels fit on a phone.
                  switch (value.toInt()) {
                    final i when (months.length - 1 - i).isEven => short.format(
                      DateTime.parse('${months[i]}-01'),
                    ),
                    _ => '',
                  },
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ),
          ),
        ),
        barGroups: [
          for (final (i, parts) in stacks.indexed)
            BarChartGroupData(
              x: i,
              barRods: [
                _stackedRod(parts),
              ],
            ),
        ],
      ),
    );
  }

  BarChartRodData _stackedRod(List<(double, Color)> parts) {
    var from = 0.0;
    final items = <BarChartRodStackItem>[];
    for (final (value, color) in parts) {
      items.add(BarChartRodStackItem(from, from + value, color));
      from += value;
    }

    return BarChartRodData(
      toY: from,
      width: 12,
      color: parts.isEmpty ? null : parts.first.$2,
      rodStackItems: items.length > 1 ? items : const [],
      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
    );
  }
}

class _SitesCard extends StatelessWidget {
  const _SitesCard({required this.stats});

  final DownloadStats stats;

  @override
  Widget build(BuildContext context) {
    final sites = stats.sitesRanked.take(8).toList();
    final top = sites.isEmpty ? 1 : sites.first.value;
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return _Section(
      title: context.t.usage_stats.sites,
      child: sites.isEmpty
          ? Text(context.t.usage_stats.no_data)
          : Column(
              spacing: 10,
              children: [
                for (final MapEntry(key: site, value: count) in sites)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 4,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              site,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(_numbers.format(count)),
                        ],
                      ),
                      ClipRRect(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(3),
                        ),
                        child: LinearProgressIndicator(
                          value: count / top,
                          minHeight: 6,
                          color: colorScheme.primary,
                          backgroundColor: colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}

extension on ConnectionKind {
  IconData get icon => switch (this) {
    ConnectionKind.wifi => Symbols.wifi,
    ConnectionKind.mobile => Symbols.signal_cellular_alt,
    ConnectionKind.other => Symbols.device_unknown,
  };

  Color color(ColorScheme scheme) => switch (this) {
    ConnectionKind.wifi => scheme.primary,
    ConnectionKind.mobile => scheme.tertiary,
    ConnectionKind.other => scheme.outline,
  };

  String label(BuildContext context) => switch (this) {
    ConnectionKind.wifi => context.t.usage_stats.wifi,
    ConnectionKind.mobile => context.t.usage_stats.mobile,
    ConnectionKind.other => context.t.usage_stats.other,
  };
}

final _dateTime = DateFormat.yMMMd().add_Hm();

class _FolderCard extends ConsumerWidget {
  const _FolderCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.usage_stats;

    return _Section(
      title: t.folder,
      note: t.folder_note,
      child: switch (ref.watch(folderStatsProvider)) {
        AsyncData(:final value) when value.files > 0 => Column(
          spacing: 8,
          children: [
            _Figure(
              icon: Symbols.folder,
              label: t.files,
              value: _numbers.format(value.files),
            ),
            _Figure(
              icon: Symbols.hard_drive,
              label: t.on_disk,
              value: Filesize.parse(value.bytes, round: 1),
            ),
            for (final kind in MediaKind.values)
              if (value.byKind[kind] case final n?)
                _LegendRow(
                  icon: kind.icon,
                  color: kind.color,
                  label: kind.label(context),
                  value: _numbers.format(n),
                ),
            for (final MapEntry(key: folder, value: n) in value.foldersRanked)
              _LegendRow(
                icon: Symbols.folder_open,
                color: Kurumi.themeOf(context).colorScheme.primary,
                label: folder.isEmpty ? t.folder_top_level : folder,
                value:
                    '${_numbers.format(n)} · ${Filesize.parse(value.bytesByFolder[folder] ?? 0, round: 1)}',
              ),
          ],
        ),
        AsyncData() || AsyncError() => Text(t.no_data),
        _ => const SizedBox(
          height: 96,
          child: Center(child: CircularProgressIndicator()),
        ),
      },
    );
  }
}

class _DataUsageCard extends ConsumerWidget {
  const _DataUsageCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(dataUsageProvider);
    final scheme = Kurumi.themeOf(context).colorScheme;
    final months = lastMonths(DateTime.now(), 6);

    final since = ref.read(dataUsageProvider.notifier).since();

    return _Section(
      title: context.t.usage_stats.data_usage,
      note: context.t.usage_stats.data_usage_since(
        date: _dateTime.format(since),
      ),
      child: Column(
        children: [
          for (final kind in ConnectionKind.values)
            _LegendRow(
              icon: kind.icon,
              color: kind.color(scheme),
              label: kind.label(context),
              value: Filesize.parse(usage.totalOf(kind), round: 1),
            ),
          if (usage.months.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: _kChartHeight,
              child: _MonthBarChart(
                months: months,
                stacks: [
                  for (final m in months)
                    [
                      for (final kind in ConnectionKind.values)
                        if (usage.months[m]?[kind] case final bytes?)
                          (bytes.toDouble(), kind.color(scheme)),
                    ],
                ],
                tooltip: (i) => Filesize.parse(
                  ConnectionKind.values.fold<int>(
                    0,
                    (sum, k) => sum + (usage.months[months[i]]?[k] ?? 0),
                  ),
                  round: 1,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LibraryCard extends ConsumerWidget {
  const _LibraryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(favoriteTagsProvider);
    final bookmarks = switch (ref.watch(bookmarkProvider)) {
      AsyncData(:final value) => _numbers.format(value.bookmarks.length),
      _ => '…',
    };
    final labelSizes = <String, int>{};
    for (final label in tags.expand((t) => t.labels ?? const <String>[])) {
      labelSizes.update(label, (n) => n + 1, ifAbsent: () => 1);
    }
    final topLabels = labelSizes.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final primary = Kurumi.themeOf(context).colorScheme.primary;

    return _Section(
      title: context.t.usage_stats.library,
      child: Column(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Figure(
            icon: Symbols.tag,
            label: context.t.usage_stats.favorite_tags,
            value: _numbers.format(tags.length),
          ),
          _Figure(
            icon: Symbols.label,
            label: context.t.usage_stats.tag_labels,
            value: _numbers.format(labelSizes.length),
          ),
          _Figure(
            icon: Symbols.bookmark,
            label: context.t.usage_stats.bookmarks,
            value: bookmarks,
          ),
          if (topLabels.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              context.t.usage_stats.top_labels,
              style: Kurumi.themeOf(context).textTheme.labelLarge,
            ),
            for (final MapEntry(key: label, value: n) in topLabels.take(5))
              _LegendRow(
                icon: Symbols.label,
                color: primary,
                label: label,
                value: _numbers.format(n),
              ),
          ],
        ],
      ),
    );
  }
}
