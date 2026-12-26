// Package imports:
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

// Project imports:
import '../../../../foundation/filesystem.dart';
import '../../../../foundation/platform.dart';
import '../logging/log_formatter.dart';
import '../types/log_data.dart';
import '../types/write_log_status.dart';

/// Android keeps Pictures for images and videos and refuses a text file
/// there, so logs go to the shared Download folder.
const kAndroidLogExportPath = '/storage/emulated/0/Download/BoorusamaExplode';

Future<WriteLogStatus> writeLogs(
  AppFileSystem fs,
  List<LogData> logs, {
  Map<String, String> context = const {},
}) async {
  final failures = <String>[];

  for (final dir in await _exportDirectories(fs)) {
    try {
      if (!fs.directoryExistsSync(dir)) {
        await fs.createDirectory(dir, recursive: true);
      }
      return WriteLogSuccess(
        await writeDebugLogsToFilePath(fs, dir, logs, context: context),
      );
    } catch (e) {
      failures.add('$dir: $e');
    }
  }

  return WriteLogFailure(
    failures.isEmpty ? 'No folder to save to' : failures.join('; '),
  );
}

/// Shared folders first, then the app's own cache, which the share button
/// can still send from.
Future<List<String>> _exportDirectories(AppFileSystem fs) async => [
  if (isAndroid()) kAndroidLogExportPath,
  ?await fs.getDownloadPath(),
  ?await fs.getTemporaryPath(),
];

Future<String> writeDebugLogsToFilePath(
  AppFileSystem fs,
  String directoryPath,
  List<LogData> logs, {
  Map<String, String> context = const {},
}) async {
  final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
  final filePath = p.join(directoryPath, 'boorusama_logs_$timestamp.txt');
  await fs.writeString(filePath, formatLogs(logs, context: context));
  return filePath;
}
