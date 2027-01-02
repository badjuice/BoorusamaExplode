// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../downloads/background/types.dart';
import '../../../settings/providers.dart';
import '../types/download_filter.dart';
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
          state.byFilter(group, filter),
          newestFirst: newestFirst,
        );
      },
      dependencies: [
        downloadGroupProvider,
        settingsProvider,
      ],
    );

/// How many downloads a tab holds, without sorting them, for the tab bar.
final downloadCountByFilterProvider = Provider.family<int, DownloadFilter>(
  (ref, filter) => ref
      .watch(downloadTaskUpdatesProvider)
      .byFilter(ref.watch(downloadGroupProvider), filter)
      .length,
  dependencies: [downloadGroupProvider],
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
