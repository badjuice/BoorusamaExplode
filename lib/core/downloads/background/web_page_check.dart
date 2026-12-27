// Dart imports:
import 'dart:convert';
import 'dart:io';

const kWebPageInsteadOfFileMessage =
    'The site sent a web page instead of the file, '
    'likely a verification check. Retry after opening the site';

const _textExtensions = {'.html', '.htm', '.xml', '.svg', '.txt', '.json'};

/// Whether the first bytes of a download are an HTML page, which a site sends
/// in place of the file when it wants a captcha solved or blocks hotlinks.
bool looksLikeWebPage(List<int> head) {
  final text = utf8
      .decode(head.take(256).toList(), allowMalformed: true)
      .replaceFirst('\uFEFF', '')
      .trimLeft()
      .toLowerCase();
  return text.startsWith('<!doctype html') ||
      text.startsWith('<html') ||
      text.startsWith('<head') ||
      (text.startsWith('<!--') && text.contains('<html'));
}

/// Reads the start of [path]; files meant to be text are never flagged.
Future<bool> isWebPageFile(String path) async {
  final lower = path.toLowerCase();
  if (_textExtensions.any(lower.endsWith)) return false;
  final file = File(path);
  if (!file.existsSync()) return false;
  final head = <int>[];
  await for (final chunk in file.openRead(0, 256)) {
    head.addAll(chunk);
  }
  return looksLikeWebPage(head);
}
