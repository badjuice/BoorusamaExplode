// Dart imports:
import 'dart:async';

// Package imports:
import 'package:dio/dio.dart';

/// A plain reason for a request that got no response, without the URL.
String networkFailureReason(DioException err) {
  final cause = '${err.error ?? ''} ${err.message ?? ''}'.toLowerCase();
  return switch (err.type) {
    DioExceptionType.connectionTimeout => 'connection timed out',
    DioExceptionType.sendTimeout => 'sending timed out',
    DioExceptionType.receiveTimeout => 'response timed out',
    DioExceptionType.cancel => 'canceled',
    DioExceptionType.badCertificate => 'bad TLS certificate',
    _ when err.error is TimeoutException => 'timed out',
    _
        when cause.contains('failed host lookup') ||
            cause.contains('no address associated') =>
      'DNS lookup failed (no internet, or the site name did not resolve)',
    _ when cause.contains('connection reset') =>
      'connection reset by the server',
    _ when cause.contains('connection refused') => 'connection refused',
    _ when cause.contains('connection closed') =>
      'connection closed before the response finished',
    _ when cause.contains('network is unreachable') => 'network unreachable',
    _ when cause.contains('handshake') => 'TLS handshake failed',
    _ when err.error != null => '${err.type.name} (${err.error.runtimeType})',
    _ => err.type.name,
  };
}

/// Response body size from Content-Length, or from the decoded body.
int? responseSizeBytes(Response<dynamic> response) => switch (int.tryParse(
  response.headers.value(Headers.contentLengthHeader) ?? '',
)) {
  final n? when n >= 0 => n,
  _ => switch (response.data) {
    final String s => s.length,
    final List<int> b => b.length,
    _ => null,
  },
};

String sizeLogText(int? bytes) => switch (bytes) {
  null => '',
  < 1024 => ', $bytes B',
  < 1024 * 1024 => ', ${(bytes / 1024).toStringAsFixed(1)} KB',
  _ => ', ${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB',
};
