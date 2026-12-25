// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/downloads/background/types.dart';

const _nginx503 = '''
<html>
<head><title>503 Service Temporarily Unavailable</title></head>
<body>
<center><h1>503 Service Temporarily Unavailable</h1></center>
<hr><center>nginx/1.26.3</center>
</body>
</html>''';

void main() {
  final cases = [
    (
      name: 'a busy server page',
      error: TaskHttpException(_nginx503, 503),
      contains: 'busy (HTTP 503)',
    ),
    (
      name: 'an unknown HTTP error page',
      error: TaskHttpException(
        '<html><head><title>Bad thing</title></head></html>',
        500,
      ),
      contains: 'HTTP 500 Bad thing',
    ),
    (
      name: 'a full disk',
      error: TaskFileSystemException('ENOSPC (No space left on device)'),
      contains: 'Not enough storage',
    ),
  ];

  for (final c in cases) {
    test('describes ${c.name} in one readable line', () {
      final text = readableTaskError(c.error);

      expect(text, contains(c.contains));
      expect(text, isNot(contains('<')));
    });
  }
}
