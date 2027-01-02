// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../configs/manage/providers.dart';
import '../../../downloads/background/types.dart';
import '../../../downloads/downloader/types.dart' show DownloaderMetadata;
import '../../../settings/providers.dart';
import '../types/download_filter.dart';
import '../types/download_source_filter.dart';
import '../types/download_task_update.dart';
import 'download_task_updates_notifier.dart';

final downloadFilterProvider = StateProvider.family<DownloadFilter, String?>((
  ref,
  initialFilter,
) {
  return convertFilter(initialFilter);
});

final downloadGroupProvider = Provider<String>(
  (ref) => FileDownloader.defaultGroup,
  name: 'downloadGroupProvider',
);

final downloadFilteredProvider = Provider.family<List<TaskUpdate>, String?>(
  (ref, initialFilter) {
    final filter = ref.watch(downloadFilterProvider(initialFilter));

    return ref.watch(downloadTasksByFilterProvider(filter));
  },
  dependencies: [
    downloadGroupProvider,
    downloadTasksByFilterProvider,
    settingsProvider,
  ],
);

final downloadTasksByFilterProvider =
    Provider.family<List<TaskUpdate>, DownloadFilter>(
      (ref, filter) {
        final group = ref.watch(downloadGroupProvider);
        final state = ref.watch(downloadTaskUpdatesProvider);
        final newestFirst = ref.watch(
          settingsProvider.select((s) => s.downloadsNewestFirst),
        );

        return sortTaskUpdatesByDate(
          _applySourceFilter(ref, state.byFilter(group, filter)),
          newestFirst: newestFirst,
        );
      },
      dependencies: [
        downloadGroupProvider,
        settingsProvider,
        downloadSourceFilterProvider,
        _profileSitesProvider,
      ],
    );

/// How many downloads a tab holds, without sorting them, for the tab bar.
final downloadCountByFilterProvider = Provider.family<int, DownloadFilter>(
  (ref, filter) => _applySourceFilter(
    ref,
    ref
        .watch(downloadTaskUpdatesProvider)
        .byFilter(ref.watch(downloadGroupProvider), filter),
  ).length,
  dependencies: [
    downloadGroupProvider,
    downloadSourceFilterProvider,
    _profileSitesProvider,
  ],
);

final downloadSourceFilterProvider =
    NotifierProvider<DownloadSourceFilterNotifier, DownloadSourceFilter>(
      DownloadSourceFilterNotifier.new,
    );

class DownloadSourceFilterNotifier extends Notifier<DownloadSourceFilter> {
  @override
  DownloadSourceFilter build() => const DownloadSourceFilter();

  void toggleSite(String site) => state = state.toggleSite(site);

  void toggleProfile(int profile) => state = state.toggleProfile(profile);

  void clear() => state = const DownloadSourceFilter();
}

final _profileSitesProvider = Provider<List<({int id, String? site})>>(
  (ref) => [
    for (final c in ref.watch(booruConfigProvider))
      (id: c.id, site: downloadSiteOf(c.url)),
  ],
  dependencies: [booruConfigProvider],
);

({String? site, int? profile}) _sourceOf(
  TaskUpdate update,
  List<({int id, String? site})> profiles,
) {
  final meta = DownloaderMetadata.fromJsonString(update.task.metaData);
  final site = downloadSiteOf(meta.siteUrl);
  return (
    site: site,
    profile: downloadProfileOf(
      recorded: meta.profileId,
      site: site,
      profiles: profiles,
    ),
  );
}

List<TaskUpdate> _applySourceFilter(Ref ref, List<TaskUpdate> tasks) {
  final filter = ref.watch(downloadSourceFilterProvider);
  if (!filter.isActive) return tasks;
  final profiles = ref.watch(_profileSitesProvider);
  return [
    for (final t in tasks)
      if (_sourceOf(t, profiles) case (:final site, :final profile)
          when filter.allows(site: site, profile: profile))
        t,
  ];
}

/// How many downloads each site and profile has, for the filter sheet.
final downloadSourceCountsProvider =
    Provider.autoDispose<({Map<String, int> sites, Map<int, int> profiles})>(
      (ref) {
        final profiles = ref.watch(_profileSitesProvider);
        final sites = <String, int>{};
        final byProfile = <int, int>{};
        for (final t
            in ref
                .watch(downloadTaskUpdatesProvider)
                .all(ref.watch(downloadGroupProvider))) {
          final (:site, :profile) = _sourceOf(t, profiles);
          if (site != null) sites[site] = (sites[site] ?? 0) + 1;
          if (profile != null) {
            byProfile[profile] = (byProfile[profile] ?? 0) + 1;
          }
        }
        return (sites: sites, profiles: byProfile);
      },
      dependencies: [downloadGroupProvider, _profileSitesProvider],
    );

List<TaskUpdate> sortTaskUpdatesByDate(
  List<TaskUpdate> tasks, {
  required bool newestFirst,
}) {
  // Ties keep their current order, so a bulk download stays in post order.
  final indexed = tasks.indexed.toList()
    ..sort((a, b) {
      final byTime = a.$2.task.creationTime.compareTo(b.$2.task.creationTime);
      return switch (byTime) {
        0 => a.$1.compareTo(b.$1),
        _ => newestFirst ? -byTime : byTime,
      };
    });
  return [for (final (_, t) in indexed) t];
}
