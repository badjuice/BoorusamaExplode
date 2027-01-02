// Dart imports:
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

// Package imports:
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:selection_mode/selection_mode.dart';
import 'package:share_plus/share_plus.dart';

// Project imports:
import '../../../configs/config/providers.dart';
import '../../../configs/config/types.dart';
import '../../../configs/manage/providers.dart';
import '../../../posts/post/providers.dart';
import '../../../posts/post/types.dart' show PostIdOnly;
import '../../../../foundation/filesystem.dart';
import '../../../../foundation/platform.dart';
import '../../../../foundation/url_launcher.dart';
import '../../../downloads/background/types.dart';
import '../../../downloads/downloader/types.dart' show DownloaderMetadata;
import '../../../downloads/downloader/providers.dart';
import '../../../downloads/history/providers.dart';
import '../../../settings/providers.dart';
import '../../../settings/routes.dart';
import '../../../widgets/default_selection_bar.dart';
import '../../../widgets/widgets.dart';
import '../../types.dart';
import '../l10n.dart';
import '../data/file_downloader_task_client.dart';
import '../data/link_import.dart';
import '../data/task_link_export.dart';
import '../providers/download_task_updates_notifier.dart';
import '../providers/internal_providers.dart';
import '../providers/pause_all.dart';
import '../providers/post_link_queue.dart';
import '../widgets/download_selectable_item.dart';
import '../widgets/import_links_dialog.dart';
import '../widgets/retry_all_failed_button.dart';
import '../widgets/simple_download_tile.dart';
import 'downloaded_file_viewer.dart';
import 'downloaded_page.dart';

class DownloadManagerGatewayPage extends ConsumerWidget {
  const DownloadManagerGatewayPage({
    super.key,
    this.filter,
    this.group,
  });

  final String? filter;
  final String? group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ProviderScope(
      overrides: [
        downloadGroupProvider.overrideWithValue(
          group ?? FileDownloader.defaultGroup,
        ),
      ],
      child: DownloadManagerPage(
        filter: filter,
      ),
    );
  }
}

class DownloadManagerPage extends ConsumerStatefulWidget {
  const DownloadManagerPage({
    super.key,
    this.filter,
  });

  final String? filter;

  @override
  ConsumerState<DownloadManagerPage> createState() =>
      _DownloadManagerPageState();
}

class _DownloadManagerPageState extends ConsumerState<DownloadManagerPage>
    with SingleTickerProviderStateMixin {
  final _selectionModeController = SelectionModeController();
  final _scrollControllers = {
    for (final filter in kFilterOptions) filter: AutoScrollController(),
  };
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();

    final initialIndex = kFilterOptions.indexOf(convertFilter(widget.filter));

    _tabController = TabController(
      length: kFilterOptions.length,
      initialIndex: initialIndex == -1 ? 0 : initialIndex,
      vsync: this,
    )..addListener(_onTabChanged);
  }

  void _onTabChanged() {
    final filter = kFilterOptions[_tabController.index];
    final notifier = ref.read(downloadFilterProvider(widget.filter).notifier);

    if (notifier.state == filter) return;

    _selectionModeController.disable();
    notifier.state = filter;
  }

  void _clearWhere(String group, bool Function(TaskUpdate) test) {
    final removed = ref
        .read(downloadTaskUpdatesProvider.notifier)
        .removeWhere(group, test);

    if (removed.isEmpty) {
      Kurumi.showSimpleSnackBar(
        context: context,
        content: Text(context.t.download.nothing_to_clear),
        duration: const Duration(seconds: 1),
      );
      return;
    }

    unawaited(FileDownloader().database.deleteRecordsWithIds(removed));
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_onTabChanged)
      ..dispose();
    for (final controller in _scrollControllers.values) {
      controller.dispose();
    }
    _selectionModeController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(downloadFilteredProvider(widget.filter));
    final currentFilter = ref.watch(downloadFilterProvider(widget.filter));
    final config = ref.watchConfig;
    final group = ref.watch(downloadGroupProvider);
    final isDefaultGroup = group == FileDownloader.defaultGroup;

    return SelectionMode(
      controller: _selectionModeController,
      scrollController: _scrollControllers[currentFilter],
      child: Scaffold(
        appBar: DefaultSelectionAppBar(
          itemsCount: tasks.length,
          appBar: AppBar(
            title: Text(
              context.t.download.downloads,
            ),
            actions: [
              IconButton(
                tooltip: context.t.download.gallery.title,
                icon: const Icon(Symbols.photo_library),
                onPressed: () => openDownloadedPage(context),
              ),
              const _SortOrderButton(),
              const _PauseAllButton(),
              if (isDefaultGroup)
                IconButton(
                  icon: const Icon(Icons.settings),
                  onPressed: () => openDownloadSettingsPage(context),
                ),
              KurumiPopupMenuButton(
                items: [
                  KurumiPopupMenuItem(
                    icon: const Icon(Symbols.checklist),
                    title: Text(context.t.generic.action.select),
                    onTap: () {
                      _selectionModeController.enable();
                    },
                  ),
                  KurumiPopupMenuItem(
                    icon: const Icon(Symbols.refresh),
                    title: Text(context.t.download.retry_all_failed),
                    onTap: () => retryDownloadTasks(
                      ref,
                      ref
                          .read(downloadTaskUpdatesProvider)
                          .all(group)
                          .whereType<TaskStatusUpdate>()
                          .where((e) => _isUnsuccessful(e.status))
                          .map((e) => e.task),
                      auth: config.auth,
                    ),
                  ),
                  const _MenuDivider(),
                  KurumiPopupMenuItem(
                    icon: const Icon(Symbols.ios_share),
                    title: Text(context.t.download.export_tab_links),
                    onTap: () => _exportLinks(context, [currentFilter]),
                  ),
                  KurumiPopupMenuItem(
                    icon: const Icon(Symbols.file_export),
                    title: Text(context.t.download.export_all_links),
                    onTap: () => _exportLinks(context, kFilterOptions),
                  ),
                  const _MenuDivider(),
                  KurumiPopupMenuItem(
                    icon: const Icon(Symbols.file_open),
                    title: Text(context.t.download.import_links),
                    onTap: () => _importLinks(context),
                  ),
                  const _MenuDivider(),
                  KurumiPopupMenuItem(
                    icon: const Icon(Symbols.done_all),
                    title: Text(context.t.download.clear_completed),
                    onTap: () => _clearWhere(
                      group,
                      (u) =>
                          u is TaskStatusUpdate &&
                          u.status == TaskStatus.complete,
                    ),
                  ),
                  KurumiPopupMenuItem(
                    icon: const Icon(Symbols.error),
                    title: Text(context.t.download.clear_failed),
                    onTap: () => _clearWhere(
                      group,
                      (u) => u is TaskStatusUpdate && _isUnsuccessful(u.status),
                    ),
                  ),
                  KurumiPopupMenuItem(
                    icon: const Icon(Symbols.error, color: Colors.redAccent),
                    title: Text(context.t.download.clear_failed_only),
                    onTap: () => _clearWhere(
                      group,
                      (u) =>
                          u is TaskStatusUpdate &&
                          (u.status == TaskStatus.failed ||
                              u.status == TaskStatus.notFound),
                    ),
                  ),
                  KurumiPopupMenuItem(
                    icon: const Icon(
                      Symbols.cancel,
                      color: Colors.orangeAccent,
                    ),
                    title: Text(context.t.download.clear_canceled_only),
                    onTap: () => _clearWhere(
                      group,
                      (u) =>
                          u is TaskStatusUpdate &&
                          u.status == TaskStatus.canceled,
                    ),
                  ),
                  KurumiPopupMenuItem(
                    icon: const Icon(Symbols.delete_sweep),
                    title: Text(context.t.generic.action.clear),
                    onTap: () {
                      // clear default group only
                      var cleared = true;
                      ref
                          .read(downloadTaskUpdatesProvider.notifier)
                          .clear(
                            FileDownloader.defaultGroup,
                            onFailed: () {
                              cleared = false;
                              Kurumi.showSimpleSnackBar(
                                context: context,
                                content: Text(
                                  context.t.download.nothing_to_clear,
                                ),
                                duration: const Duration(seconds: 1),
                              );
                            },
                          );
                      if (cleared) {
                        unawaited(
                          FileDownloader().database.deleteAllRecords(
                            group: FileDownloader.defaultGroup,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectionConsumer(
                    builder: (_, controller, _) => IgnorePointer(
                      ignoring: controller.isActive,
                      child: _DownloadTabBar(controller: _tabController),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: SelectionConsumer(
                      builder: (_, controller, _) => TabBarView(
                        controller: _tabController,
                        physics: controller.isActive
                            ? const NeverScrollableScrollPhysics()
                            : null,
                        children: [
                          for (final filter in kFilterOptions)
                            _buildTab(filter, config),
                        ],
                      ),
                    ),
                  ),
                  RetryAllFailedButton(filter: widget.filter),
                ],
              ),
              SelectionConsumer(
                builder: (context, controller, _) {
                  final selectedItems = controller.selectedFrom(tasks).toList();

                  if (!controller.isActive) {
                    return const SizedBox.shrink();
                  }

                  return Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: MultiSelectionActionBar(
                      children: [
                        ..._bulkActions(context, selectedItems, config),
                        MultiSelectButton(
                          onPressed: selectedItems.isNotEmpty
                              ? () async {
                                  final futures = selectedItems
                                      .map(
                                        (task) => ref
                                            .read(downloadTaskClientProvider)
                                            .filePath(task.task),
                                      )
                                      .toList();
                                  final paths = await Future.wait(futures);

                                  await SharePlus.instance.share(
                                    ShareParams(
                                      files: paths
                                          .map((path) => XFile(path))
                                          .toList(),
                                    ),
                                  );
                                }
                              : null,
                          icon: const Icon(Symbols.share),
                          name: context.t.post.action.share,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportLinks(
    BuildContext context,
    List<DownloadFilter> filters,
  ) async {
    final strings = context.t.download;
    final shareLabel = context.t.post.action.share;
    final sections = [
      for (final f in filters)
        (f, f.localize(context), ref.read(downloadTasksByFilterProvider(f))),
    ];
    final configs = ref.read(booruConfigProvider);

    String? postLink(String siteUrl, int postId) {
      final host = Uri.tryParse(siteUrl)?.host;
      final config = configs
          .where((c) => Uri.tryParse(c.url)?.host == host)
          .firstOrNull;
      if (config == null) return null;
      return postLinkFromGenerator(
        ref.read(postLinkGeneratorProvider(config.auth)),
        postId,
      );
    }

    final text = formatTaskLinks(sections, postLink);
    final messenger = ScaffoldMessenger.of(context);
    if (text.isEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text(strings.nothing_to_export)),
      );
      return;
    }

    final fs = ref.read(appFileSystemProvider);
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(RegExp('[^0-9]'), '')
        .substring(0, 14);
    final name = 'download_links_$stamp.txt';
    final dirs = [
      if (isAndroid()) '/storage/emulated/0/Download/BoorusamaExplode',
      ?await fs.getDownloadPath(),
      ?await fs.getTemporaryPath(),
    ];

    for (final dir in dirs) {
      try {
        if (!fs.directoryExistsSync(dir)) {
          await fs.createDirectory(dir, recursive: true);
        }
        final path = '$dir/$name';
        await fs.writeString(path, '$text\n');
        messenger.showSnackBar(
          SnackBar(
            content: Text(strings.links_exported(path: path)),
            action: SnackBarAction(
              label: shareLabel,
              onPressed: () => SharePlus.instance.share(
                ShareParams(files: [XFile(path)]),
              ),
            ),
          ),
        );
        return;
      } catch (_) {
        continue;
      }
    }

    messenger.showSnackBar(SnackBar(content: Text(strings.export_failed)));
  }

  Future<void> _importLinks(BuildContext context) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const ImportLinksDialog(),
    );
    if (text == null || !context.mounted) return;

    final strings = context.t.download;
    final messenger = ScaffoldMessenger.of(context);
    final links = parsePostLinks(text);

    messenger.showSnackBar(
      SnackBar(content: Text(strings.import_links_started(n: links.length))),
    );

    final result = await ref.read(postLinkQueueProvider.notifier).queue(links);

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          strings.import_links_done(
            queued: result.queued,
            skipped: result.skipped,
            missing: result.missing,
            noProfile: result.noProfile,
          ),
        ),
      ),
    );
  }

  void _cancel(Task task) {
    if (isPreparingTask(task)) {
      ref
          .read(downloadTaskUpdatesProvider.notifier)
          .removeWhere(task.group, (u) => u.task == task);
      if (preparingLookupOf(task) case final lookup?) {
        ref.read(pendingLookupsProvider.notifier).remove(lookup);
      }
      return;
    }
    unawaited(ref.read(downloadTaskClientProvider).cancel(task.taskId));
  }

  void _removeFromList(Iterable<Task> tasks) {
    final ids = {for (final t in tasks) t.taskId};
    if (ids.isEmpty) return;
    ref
        .read(downloadTaskUpdatesProvider.notifier)
        .removeWhere(
          ref.read(downloadGroupProvider),
          (u) => ids.contains(u.task.taskId),
        );
    unawaited(FileDownloader().database.deleteRecordsWithIds(ids.toList()));
    _selectionModeController.disable();
  }

  Future<void> _deleteFiles(List<Task> tasks) async {
    final strings = context.t.download.selection;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.delete_title(n: tasks.length)),
        content: Text(strings.delete_body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.t.generic.action.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.t.generic.action.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final client = ref.read(downloadTaskClientProvider);
    var deleted = 0;
    for (final task in tasks) {
      try {
        final file = File(await client.filePath(task));
        if (file.existsSync()) {
          await file.delete();
          deleted++;
        }
      } on FileSystemException catch (_) {
        // Already gone or not ours to delete; it still leaves the list.
      }
    }
    _removeFromList(tasks);
    ref.invalidate(downloadHistoryProvider);
    if (!mounted) return;
    Kurumi.showSimpleSnackBar(
      context: context,
      content: Text(strings.deleted(n: deleted)),
      duration: const Duration(seconds: 2),
    );
  }

  /// Actions for the selected downloads. Each applies to the downloads it
  /// fits, so a mixed selection can still be paused or retried.
  List<Widget> _bulkActions(
    BuildContext context,
    List<TaskUpdate> selected,
    BooruConfig config,
  ) {
    final strings = context.t.download.selection;
    final client = ref.read(downloadTaskClientProvider);

    List<Task> where(bool Function(TaskStatus status, Task task) test) => [
      for (final u in selected)
        if (u case TaskStatusUpdate(:final status, :final task)
            when test(status, task))
          task,
    ];

    final paused = where((s, t) => s == TaskStatus.paused && t is DownloadTask);
    final running = runningDownloads(selected);
    final failed = where((s, _) => _isUnsuccessful(s));
    final unfinished = [
      for (final u in selected)
        if (switch (u) {
          TaskStatusUpdate(:final status) => !status.isFinalState,
          _ => true,
        })
          u.task,
    ];
    final completed = where((s, _) => s == TaskStatus.complete);
    final all = [for (final u in selected) u.task];

    VoidCallback? run(List<Task> tasks, void Function(List<Task>) action) =>
        tasks.isEmpty
        ? null
        : () {
            action(tasks);
            _selectionModeController.disable();
          };

    return [
      MultiSelectButton(
        icon: const Icon(Symbols.play_arrow),
        name: strings.resume,
        onPressed: run(paused, (tasks) {
          for (final t in tasks.whereType<DownloadTask>()) {
            unawaited(client.resume(t));
          }
        }),
      ),
      MultiSelectButton(
        icon: const Icon(Symbols.pause),
        name: strings.pause,
        onPressed: run(running, (tasks) {
          for (final t in tasks.whereType<DownloadTask>()) {
            unawaited(client.pause(t));
          }
        }),
      ),
      MultiSelectButton(
        icon: const Icon(Symbols.refresh),
        name: strings.retry,
        onPressed: run(
          failed,
          (tasks) => retryDownloadTasks(ref, tasks, auth: config.auth),
        ),
      ),
      MultiSelectButton(
        icon: const Icon(Symbols.cancel),
        name: strings.cancel,
        onPressed: run(unfinished, (tasks) => tasks.forEach(_cancel)),
      ),
      MultiSelectButton(
        icon: const Icon(Symbols.playlist_remove),
        name: strings.remove,
        onPressed: all.isEmpty ? null : () => _removeFromList(all),
      ),
      MultiSelectButton(
        icon: Icon(
          Symbols.delete,
          color: Theme.of(context).colorScheme.error,
        ),
        name: strings.delete_files,
        onPressed: completed.isEmpty
            ? null
            : () => unawaited(_deleteFiles(completed)),
      ),
    ];
  }

  Widget _buildTab(DownloadFilter filter, BooruConfig config) {
    final tasks = ref.watch(downloadTasksByFilterProvider(filter));
    final loading = !ref.watch(downloadsRestoredProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: switch ((tasks.isNotEmpty, loading)) {
        (true, _) => SelectionCanvas(
          child: _buildList(tasks, config, _scrollControllers[filter]),
        ),
        (false, true) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(context.t.download.loading),
            ],
          ),
        ),
        (false, false) => Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(filter.emptyLocalize(context)),
          ),
        ),
      },
    );
  }

  Future<void> _openCompleted(List<TaskUpdate> tasks, TaskUpdate tapped) async {
    final client = ref.read(downloadTaskClientProvider);
    final completed = [
      for (final t in tasks)
        if (t case TaskStatusUpdate(status: TaskStatus.complete)) t,
    ];
    final index = completed.indexWhere((t) => t.task == tapped.task);
    final paths = await Future.wait(
      completed.map((t) => client.filePath(t.task)),
    );
    if (!mounted) return;

    openDownloadedFiles(
      context,
      [
        for (final (i, path) in paths.indexed) _fileOf(path, completed[i]),
      ],
      index < 0 ? 0 : index,
    );
  }

  void _openPostPage(TaskUpdate task, BooruConfig current) {
    final meta = DownloaderMetadata.fromJsonString(task.task.metaData);
    final config = switch (meta.siteUrl) {
      final url? when url != current.url =>
        ref.read(booruConfigProvider).firstWhereOrNull((c) => c.url == url),
      _ => current,
    };
    final link = switch ((meta.postId, config)) {
      (final id?, final c?) =>
        ref.read(postLinkGeneratorProvider(c.auth)).getLink(PostIdOnly(id)),
      _ => '',
    };

    launchExternalUrlString(
      link.isNotEmpty ? link : task.task.url,
      launcher: ref.read(externalUrlLauncherProvider),
    );
  }

  Widget _buildList(
    List<TaskUpdate> tasks,
    BooruConfig config,
    ScrollController? scrollController,
  ) {
    return Scrollbar(
      controller: scrollController,
      thumbVisibility: true,
      interactive: true,
      child: ListView.builder(
        controller: scrollController,
        // Equal on both sides, so the rows stay centred and clear the thumb.
        padding: EdgeInsets.fromLTRB(
          10,
          0,
          10,
          MediaQuery.paddingOf(context).bottom + 16,
        ),
        itemCount: tasks.length,
        itemBuilder: (context, index) {
          final task = tasks[index];
          return DownloadSelectableItem(
            // Keyed by task, so a selection stays on its downloads while
            // the list reorders as they progress.
            key: ValueKey(task.task.taskId),
            index: index,
            item: SimpleDownloadTile(
              task: task,
              onTap: () {
                if (_selectionModeController.isActive) {
                  _selectionModeController.toggleItem(index);
                } else if (task case TaskStatusUpdate(
                  status: TaskStatus.complete,
                )) {
                  unawaited(_openCompleted(tasks, task));
                } else {
                  _openPostPage(task, config);
                }
              },
              onResume: () {
                final dt = castOrNull<DownloadTask>(task.task);

                if (dt == null) return;

                ref.read(downloadTaskClientProvider).resume(dt);
              },
              onPause: () {
                final dt = castOrNull<DownloadTask>(task.task);

                if (dt == null) return;

                ref.read(downloadTaskClientProvider).pause(dt);
              },
              onResumeFailed: () {
                final dt = castOrNull<DownloadTask>(task.task);

                if (dt == null) return;

                ref.read(downloadTaskClientProvider).resume(dt);
              },
              onRestart: () => retryDownloadTasks(
                ref,
                [task.task],
                auth: config.auth,
              ),
              onCancel: () => _cancel(task.task),
            ),
          );
        },
      ),
    );
  }
}

// Every tab fits on screen: the open one is wide enough for its name, the
// others show only their icon and count. The name slides in as a tab opens.
class _DownloadTabBar extends StatelessWidget {
  const _DownloadTabBar({required this.controller});

  final TabController controller;

  static const _narrow = 52.0;
  static const _height = 52.0;

  @override
  Widget build(BuildContext context) {
    final animation = controller.animation;

    return SizedBox(
      height: _height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = math.max(
            _narrow,
            constraints.maxWidth - _narrow * (kFilterOptions.length - 1),
          );

          return AnimatedBuilder(
            animation: animation ?? controller,
            builder: (context, _) {
              final selected = switch (animation) {
                final a? => a.value.round(),
                null => controller.index,
              };

              return Row(
                children: [
                  for (final (i, filter) in kFilterOptions.indexed)
                    _FilterTab(
                      filter: filter,
                      selected: i == selected,
                      width: i == selected ? wide : _narrow,
                      onTap: () => controller.animateTo(i),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _FilterTab extends ConsumerWidget {
  const _FilterTab({
    required this.filter,
    required this.selected,
    required this.width,
    required this.onTap,
  });

  final DownloadFilter filter;
  final bool selected;
  final double width;
  final VoidCallback onTap;

  static const _duration = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = selected ? colorScheme.primary : colorScheme.onSurfaceVariant;
    final label = filter.localize(context);

    return AnimatedContainer(
      duration: _duration,
      curve: Curves.easeOutCubic,
      width: width,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: selected ? colorScheme.primary : Colors.transparent,
            width: 3,
          ),
        ),
      ),
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_filterIcon(filter), size: 18, color: color),
                  Flexible(
                    child: AnimatedSwitcher(
                      duration: _duration,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SizeTransition(
                          sizeFactor: animation,
                          axis: Axis.horizontal,
                          child: child,
                        ),
                      ),
                      child: selected
                          ? Padding(
                              key: ValueKey(filter),
                              padding: const EdgeInsets.only(left: 6),
                              child: Text(
                                label,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.fade,
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              _CountPill(
                count: ref.watch(downloadCountByFilterProvider(filter)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _filterIcon(DownloadFilter filter) => switch (filter) {
  DownloadFilter.inProgress => Symbols.downloading,
  DownloadFilter.pending => Symbols.schedule,
  DownloadFilter.paused => Symbols.pause_circle,
  DownloadFilter.completed => Symbols.download_done,
  DownloadFilter.failed => Symbols.error,
  DownloadFilter.canceled => Symbols.cancel,
};

// Always rendered, with a fixed minimum width, so tab labels don't move when
// a count changes.
class _CountPill extends StatelessWidget {
  const _CountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final active = count > 0;

    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: active
            ? colorScheme.secondaryContainer
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        NumberFormat.decimalPattern().format(count),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: active
              ? colorScheme.onSecondaryContainer
              : colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

bool _isUnsuccessful(TaskStatus status) => switch (status) {
  TaskStatus.failed || TaskStatus.notFound || TaskStatus.canceled => true,
  _ => false,
};

class _PauseAllButton extends ConsumerWidget {
  const _PauseAllButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paused = ref.watch(allDownloadsPausedProvider);
    final strings = context.t.download;

    return IconButton(
      icon: Icon(paused ? Symbols.play_circle : Symbols.pause_circle),
      tooltip: paused ? strings.resume_all : strings.pause_all,
      onPressed: () => unawaited(
        paused ? _resume(context, ref) : _pause(context, ref),
      ),
    );
  }

  Future<void> _resume(BuildContext context, WidgetRef ref) async {
    final message = context.t.download.resumed_all;
    await ref.read(allDownloadsPausedProvider.notifier).resumeAll();
    if (!context.mounted) return;
    _notify(context, message);
  }

  Future<void> _pause(BuildContext context, WidgetRef ref) async {
    final waiting = ref.read(pendingLookupsProvider).length;
    final lookups = switch (waiting) {
      0 => false,
      _ => await showDialog<bool>(
        context: context,
        builder: (_) => _PauseLookupsDialog(waiting: waiting),
      ),
    };
    if (lookups == null || !context.mounted) return;

    final strings = context.t.download;
    final message = lookups ? strings.paused_all_lookups : strings.paused_all;
    await ref
        .read(allDownloadsPausedProvider.notifier)
        .pauseAll(lookups: lookups);
    if (!context.mounted) return;
    _notify(context, message);
  }

  void _notify(BuildContext context, String message) =>
      Kurumi.showSimpleSnackBar(
        context: context,
        content: Text(message),
        duration: const Duration(seconds: 2),
      );
}

class _PauseLookupsDialog extends StatelessWidget {
  const _PauseLookupsDialog({required this.waiting});

  final int waiting;

  @override
  Widget build(BuildContext context) {
    final strings = context.t.download.pause_lookups;

    return AlertDialog(
      title: Text(strings.title),
      content: Text(strings.body(n: waiting)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.t.generic.action.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.downloads_only),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(strings.both),
        ),
      ],
    );
  }
}

class _SortOrderButton extends ConsumerWidget {
  const _SortOrderButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final newestFirst = ref.watch(
      settingsProvider.select((s) => s.downloadsNewestFirst),
    );

    return IconButton(
      icon: Icon(newestFirst ? Symbols.arrow_downward : Symbols.arrow_upward),
      tooltip: newestFirst
          ? context.t.download.sort_newest_first
          : context.t.download.sort_oldest_first,
      onPressed: () {
        final settings = ref.read(settingsProvider);
        ref
            .read(settingsNotifierProvider.notifier)
            .updateSettings(
              settings.copyWith(downloadsNewestFirst: !newestFirst),
            );
      },
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) => const Divider(
    height: 9,
    thickness: 1,
    indent: 12,
    endIndent: 12,
  );
}

DownloadedFile _fileOf(String path, TaskUpdate update) {
  final meta = DownloaderMetadata.fromJsonString(update.task.metaData);
  return DownloadedFile(path, siteUrl: meta.siteUrl, postId: meta.postId);
}
