// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../download_manager/providers.dart';
import '../../../download_manager/types.dart';
import '../providers.dart';
import '../types.dart';

/// Asks whether to cancel the post's running download and cancels it on
/// yes. Returns false when the post has nothing downloading, so the caller
/// can start a download instead.
///
/// Works from a menu that closes on tap: the navigator and the provider
/// container are taken before anything awaits.
Future<bool> promptCancelPostDownload(
  BuildContext context,
  DownloadedPostKey key,
) async {
  final ref = ProviderScope.containerOf(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final task = ref.read(postActiveDownloadProvider(key));
  final pending =
      ref.read(postDownloadStatusProvider(key)) == PostDownloadStatus.pending;
  if (task == null && !pending) return false;

  final strings = context.t.download;
  final confirmed = await showDialog<bool>(
    context: navigator.context,
    builder: (context) => AlertDialog(
      title: Text(strings.cancel_download_title),
      content: Text(strings.cancel_download_body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.keep_downloading),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(strings.cancel_download),
        ),
      ],
    ),
  );

  if (confirmed != true) return true;

  switch (task) {
    case final t? when isPreparingTask(t):
      ref
          .read(downloadTaskUpdatesProvider.notifier)
          .removeWhere(t.group, (u) => u.task == t);
    case final t?:
      await ref.read(downloadTaskClientProvider).cancel(t.taskId);
    case null:
      break;
  }
  await ref.read(downloadHistoryProvider.notifier).clearPending(key);
  return true;
}
