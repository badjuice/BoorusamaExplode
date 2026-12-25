// Package imports:
import 'package:background_downloader/background_downloader.dart';

const _preparingPrefix = 'preparing:';

/// Stands in for a post of a bulk download until its file url is known.
///
/// Sites like realbooru need the post page fetched first, one post at a
/// time, so without this the queue would fill up slowly in the manager.
DownloadTask preparingDownloadTask({
  required String siteUrl,
  required int postId,
  required String group,
  required String metaData,
  required String pageUrl,
}) => DownloadTask(
  taskId: '$_preparingPrefix$siteUrl#$postId',
  url: pageUrl,
  filename: '#$postId',
  group: group,
  metaData: metaData,
);

bool isPreparingTask(Task task) => task.taskId.startsWith(_preparingPrefix);
