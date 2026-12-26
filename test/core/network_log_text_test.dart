// Dart imports:
import 'dart:io';

// Package imports:
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/http/client/types.dart';

void main() {
  final options = RequestOptions(path: 'https://realbooru.com/');

  final cases = [
    (
      name: 'a DNS failure',
      error: DioException.connectionError(
        requestOptions: options,
        reason: 'x',
        error: const SocketException('Failed host lookup: realbooru.com'),
      ),
      reason: 'DNS lookup failed',
    ),
    (
      name: 'a reset connection',
      error: DioException(
        requestOptions: options,
        error: const SocketException('Connection reset by peer'),
      ),
      reason: 'connection reset by the server',
    ),
    (
      name: 'a receive timeout',
      error: DioException.receiveTimeout(
        timeout: const Duration(seconds: 30),
        requestOptions: options,
      ),
      reason: 'response timed out',
    ),
  ];

  for (final c in cases) {
    test('${c.name} is described as "${c.reason}"', () {
      expect(networkFailureReason(c.error), startsWith(c.reason));
    });
  }
}
