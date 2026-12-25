// Package imports:
import 'package:background_downloader/background_downloader.dart';

/// A short, readable reason for a failed download.
///
/// For HTTP errors the plugin's description is the server's response body,
/// often a whole HTML page, which is unreadable in a toast or a list tile.
String readableTaskError(TaskException exception) {
  final description = exception.description;
  final lower = description.toLowerCase();
  final code = switch (exception) {
    final TaskHttpException e when e.httpResponseCode > 0 => e.httpResponseCode,
    _ => null,
  };

  if (lower.contains('insufficient space') ||
      lower.contains('no space left') ||
      lower.contains('enospc')) {
    return 'Not enough storage on the device. Free some space, then retry.';
  }

  return switch (code) {
    416 =>
      'HTTP 416 Requested range not satisfiable, this is likely because you '
          'have an invalid download location or filename rule. Please change '
          'the download location or filename rule and try again.',
    503 || 502 || 504 =>
      'The site is busy (HTTP $code). Retry in a moment, or lower '
          'simultaneous downloads in the download settings.',
    429 =>
      'The site is limiting requests (HTTP 429). Retry in a moment, or lower '
          'simultaneous downloads in the download settings.',
    403 => 'The site refused the download (HTTP 403).',
    404 => 'The file is no longer on the site (HTTP 404).',
    final c? => 'Failed: HTTP $c${_summary(description)}',
    null => 'Failed: ${_summary(description).trim()}',
  };
}

/// The page title of an HTML body, or the text itself cut to one line.
String _summary(String description) {
  final title = RegExp(
    '<title>(.*?)</title>',
    caseSensitive: false,
    dotAll: true,
  ).firstMatch(description)?.group(1)?.trim();
  final text = switch (title) {
    final t? when t.isNotEmpty => t,
    _ when description.contains('<') => '',
    _ => description.trim(),
  };
  if (text.isEmpty) return '';
  final line = text.split('\n').first;
  return ' ${line.length > 120 ? '${line.substring(0, 120)}…' : line}';
}
