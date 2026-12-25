// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:readmore/readmore.dart';
import 'package:share_plus/share_plus.dart';

// Project imports:
import '../../../../foundation/clipboard.dart';
import '../../../../foundation/filesystem.dart';
import '../../../../foundation/loggers.dart';
import '../../../settings/providers.dart';
import '../../../widgets/widgets.dart';
import '../data/log_export.dart';
import '../providers/providers.dart';
import '../types/log_data.dart';
import '../types/log_options.dart';
import '../types/write_log_status.dart';
import '../widgets/log_text_highlighting.dart';

class DebugLogsPage extends ConsumerStatefulWidget {
  const DebugLogsPage({
    super.key,
  });

  @override
  ConsumerState<DebugLogsPage> createState() => _DebugLogsPageState();
}

class _DebugLogsPageState extends ConsumerState<DebugLogsPage> {
  final scrollController = ScrollController();
  final _hiddenLevels = <LogLevel>{};

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logs = ref.watch(debugLogsProvider);
    final redactSensitiveDetails = ref.watch(redactSensitiveLogsProvider);
    final selectedCategory = ref.watch(selectedDebugLogCategoryProvider);

    void copyLogsToClipboard() {
      final data = ref.read(appLoggerProvider).dump();
      AppClipboard.copyAndToast(
        context,
        data,
        message: context.t.settings.debug_logs.logs_copied,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t.settings.debug_logs.debug_logs),
        actions: [
          IconButton(
            icon: const Icon(Symbols.content_copy),
            tooltip: context.t.settings.debug_logs.copy,
            onPressed: copyLogsToClipboard,
          ),
          IconButton(
            icon: const Icon(Symbols.download),
            tooltip: context.t.settings.debug_logs.save,
            onPressed: () async {
              final fs = ref.read(appFileSystemProvider);
              await writeLogsToFile(
                fs,
                context,
                ref.read(appLoggerProvider).logs,
                reportContext: ref.read(appLoggerProvider).reportContext,
              );
            },
          ),
          KurumiPopupMenuButton(
            semanticLabel: 'Log options'.hc,
            items: [
              KurumiPopupMenuItem(
                icon: const Icon(Symbols.info),
                title: Text(
                  ref.watch(settingsProvider.select((s) => s.showErrorDetails))
                      ? context.t.generic.errors.hide_details
                      : context.t.generic.errors.show_details,
                ),
                onTap: () {
                  final settings = ref.read(settingsProvider);
                  ref
                      .read(settingsNotifierProvider.notifier)
                      .updateSettings(
                        settings.copyWith(
                          showErrorDetails: !settings.showErrorDetails,
                        ),
                      );
                },
              ),
              KurumiPopupMenuItem(
                icon: const Icon(Symbols.save),
                title: Text(
                  context.t.settings.debug_logs.saved_logs(
                    size: _limitLabel(
                      context,
                      ref.watch(
                        logOptionsProvider.select((o) => o.storageLimitMb),
                      ),
                    ),
                  ),
                ),
                onTap: () => _showStorageLimitPicker(context, ref),
              ),
              KurumiPopupMenuItem(
                icon: const Icon(Symbols.delete),
                title: Text(
                  context.t.settings.debug_logs.clear,
                  style: TextStyle(
                    color: Kurumi.themeOf(context).colorScheme.error,
                  ),
                ),
                onTap: () => _confirmClear(context, ref),
              ),
              KurumiPopupMenuItem(
                icon: const Icon(Symbols.visibility_off),
                title: Text(
                  redactSensitiveDetails
                      ? 'Include sensitive details'.hc
                      : 'Redact sensitive details'.hc,
                ),
                onTap: () async {
                  try {
                    await ref
                        .read(logOptionsProvider.notifier)
                        .setRedactSensitiveDetails(!redactSensitiveDetails);
                  } catch (_) {
                    if (context.mounted) {
                      Kurumi.showErrorToast(
                        context,
                        'Could not save log redaction preference'.hc,
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: KurumiScrollToBottom(
        scrollController: scrollController,
        child: KurumiScrollToBottomButton(
          onPressed: () {
            scrollController.animateToWithAccessibility(
              scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              reduceAnimations: ref.read(settingsProvider).reduceAnimations,
            );
          },
        ),
      ),
      body: Column(
        children: [
          const _DebugCategorySelector(),
          _LevelFilter(
            logs: [
              for (final log in logs)
                if (selectedCategory == null ||
                    log.serviceName == selectedCategory)
                  log,
            ],
            hidden: _hiddenLevels,
            onToggle: (level) => setState(
              () => _hiddenLevels.contains(level)
                  ? _hiddenLevels.remove(level)
                  : _hiddenLevels.add(level),
            ),
          ),
          Expanded(
            child: _LogsList(
              logs: [
                for (final log in logs)
                  if ((selectedCategory == null ||
                          log.serviceName == selectedCategory) &&
                      !_hiddenLevels.contains(log.level))
                    log,
              ],
              scrollController: scrollController,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> writeLogsToFile(
  AppFileSystem fs,
  BuildContext context,
  List<LogData> logs, {
  Map<String, String> reportContext = const {},
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final strings = context.t.settings.debug_logs;
  final result = await writeLogs(
    fs,
    logs,
    context: reportContext,
  ).catchError((Object e) => WriteLogFailure(e.toString()));

  switch (result) {
    case WriteLogFailure(:final message):
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(strings.save_failed(error: message))),
        );
    case WriteLogSuccess(:final filePath):
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(strings.saved_to(path: filePath)),
            duration: const Duration(seconds: 6),
            action: SnackBarAction(
              label: strings.share,
              onPressed: () => SharePlus.instance.share(
                ShareParams(files: [XFile(filePath)]),
              ),
            ),
          ),
        );
  }
}

String _limitLabel(BuildContext context, int mb) =>
    mb == 0 ? context.t.settings.debug_logs.saved_logs_off : '$mb MB';

Future<void> _showStorageLimitPicker(BuildContext context, WidgetRef ref) {
  final store = ref.read(appLoggerProvider).store;
  final usedMb = (store?.sizeBytes ?? 0) / (1024 * 1024);
  final current = ref.read(logOptionsProvider).storageLimitMb;
  final strings = context.t.settings.debug_logs;

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(strings.saved_logs_title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.saved_logs_description(
              used: '${usedMb.toStringAsFixed(1)} MB',
            ),
          ),
          const SizedBox(height: 8),
          RadioGroup<int>(
            groupValue: current,
            onChanged: (mb) async {
              if (mb == null) return;
              Navigator.of(dialogContext).pop();
              await ref.read(logOptionsProvider.notifier).setStorageLimitMb(mb);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final mb in kLogStorageLimitOptionsMb)
                  RadioListTile<int>(
                    value: mb,
                    contentPadding: EdgeInsets.zero,
                    title: Text(_limitLabel(context, mb)),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
  final strings = context.t.settings.debug_logs;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(strings.clear_title),
      content: Text(strings.clear_description),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(context.t.generic.action.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(
            foregroundColor: Kurumi.themeOf(context).colorScheme.error,
          ),
          child: Text(strings.clear),
        ),
      ],
    ),
  );
  if (confirmed ?? false) {
    ref.read(appLoggerProvider).clearLogsAtOrBelow(LogLevel.error);
  }
}

class _DebugCategorySelector extends ConsumerWidget {
  const _DebugCategorySelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(debugLogsProvider);
    final counts = <String, int>{};
    for (final log in logs) {
      counts.update(log.serviceName, (n) => n + 1, ifAbsent: () => 1);
    }
    final selectedCategory = ref.watch(selectedDebugLogCategoryProvider);

    return ChoiceOptionSelectorList(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      options: counts.keys.toList(),
      selectedOption: selectedCategory,
      searchable: false,
      optionLabelBuilder: (option) => switch (option) {
        null => '${context.t.settings.debug_logs.all} ${logs.length}',
        final name => '$name ${counts[name] ?? 0}',
      },
      onSelected: (value) {
        ref.read(selectedDebugLogCategoryProvider.notifier).state = value;
      },
    );
  }
}

class _LevelStyle {
  const _LevelStyle(this.icon, this.label, this.color);

  factory _LevelStyle.of(LogLevel level, LogTextColors colors) =>
      switch (level) {
        LogLevel.debug => _LevelStyle(
          Symbols.bug_report,
          'Debug',
          colors.muted,
        ),
        LogLevel.verbose => _LevelStyle(Symbols.notes, 'Verbose', colors.muted),
        LogLevel.info => _LevelStyle(Symbols.info, 'Info', colors.url),
        LogLevel.warning => _LevelStyle(
          Symbols.warning,
          'Warning',
          colors.warning,
        ),
        LogLevel.error => _LevelStyle(Symbols.error, 'Error', colors.error),
      };

  final IconData icon;
  final String label;
  final Color color;
}

class _LevelFilter extends StatelessWidget {
  const _LevelFilter({
    required this.logs,
    required this.hidden,
    required this.onToggle,
  });

  final List<LogData> logs;
  final Set<LogLevel> hidden;
  final void Function(LogLevel level) onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = LogTextColors.forBrightness(
      Kurumi.themeOf(context).colorScheme.brightness,
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        spacing: 6,
        children: [
          for (final level in LogLevel.values.reversed)
            if (logs.where((e) => e.level == level).length case final count
                when count > 0)
              _levelChip(level, count, colors),
        ],
      ),
    );
  }

  Widget _levelChip(LogLevel level, int count, LogTextColors colors) {
    final style = _LevelStyle.of(level, colors);
    final selected = !hidden.contains(level);

    return FilterChip(
      selected: selected,
      showCheckmark: false,
      avatar: Icon(style.icon, size: 18, color: style.color, fill: 1),
      label: Text('${style.label} $count'),
      side: BorderSide(color: style.color.withValues(alpha: 0.6)),
      selectedColor: style.color.withValues(alpha: 0.18),
      onSelected: (_) => onToggle(level),
    );
  }
}

class _LogsList extends StatelessWidget {
  const _LogsList({
    required this.logs,
    required this.scrollController,
  });

  final List<LogData> logs;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final colors = LogTextColors.forBrightness(colorScheme.brightness);
    final annotations = logTextAnnotations(colors);

    if (logs.isEmpty) {
      return Center(
        child: Text(
          context.t.generic.errors.no_data,
          style: TextStyle(color: colors.muted),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 88),
      controller: scrollController,
      itemCount: logs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final log = logs[index];
        final style = _LevelStyle.of(log.level, colors);
        final highlighted =
            log.level == LogLevel.warning || log.level == LogLevel.error;

        return SelectionArea(
          child: Container(
            decoration: BoxDecoration(
              color: highlighted
                  ? style.color.withValues(alpha: 0.08)
                  : colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
              border: Border(
                left: BorderSide(color: style.color, width: 4),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                Row(
                  spacing: 6,
                  children: [
                    Icon(style.icon, size: 16, color: style.color, fill: 1),
                    Text(
                      style.label.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: style.color,
                      ),
                    ),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          log.serviceName,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colors.text,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _formatTime(log.dateTime),
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                ReadMoreText(
                  log.message,
                  annotations: annotations,
                  trimCollapsedText: context.t.misc.trailing_more,
                  trimExpandedText: context.t.misc.trailing_less,
                  trimMode: TrimMode.Line,
                  trimLines: 3,
                  style: TextStyle(
                    fontSize: 13,
                    color: highlighted ? style.color : colors.text,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

String _formatTime(DateTime time) {
  String two(int v) => v.toString().padLeft(2, '0');
  final ms = time.millisecond.toString().padLeft(3, '0');

  return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}.$ms';
}
