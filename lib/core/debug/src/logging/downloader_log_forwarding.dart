// Package imports:
import 'package:logging/logging.dart' as plugin;

// Project imports:
import '../../../../foundation/loggers.dart';

/// Names the background downloader logs under.
const _kDownloaderLoggers = {
  'BaseDownloader',
  'FileDownloader',
  'FileDownloader.request',
  'Database',
};

/// Writes the downloader plugin's warnings and errors to the app log under
/// "Download", where its internal failures were invisible before.
void forwardDownloaderLogs(Logger logger) {
  plugin.Logger.root.level = plugin.Level.INFO;
  plugin.Logger.root.onRecord.listen((record) {
    if (!_kDownloaderLoggers.contains(record.loggerName)) return;

    final text = switch (record.error) {
      null => record.message,
      final error => '${record.message}: $error',
    };

    switch (record.level) {
      case final level when level >= plugin.Level.SEVERE:
        logger.error('Download', text);
      case final level when level >= plugin.Level.WARNING:
        logger.warn('Download', text);
      default:
        logger.debug('Download', text);
    }
  });
}
