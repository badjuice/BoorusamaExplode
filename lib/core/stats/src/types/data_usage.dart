// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:equatable/equatable.dart';

enum ConnectionKind { wifi, mobile, other }

/// Bytes downloaded per month and connection, tallied as downloads finish.
class DataUsage extends Equatable {
  const DataUsage(this.months);

  factory DataUsage.fromJsonString(String? json) {
    final decoded = switch (json) {
      final s? when s.isNotEmpty => _tryDecode(s),
      _ => null,
    };
    if (decoded is! Map<String, dynamic>) return empty;

    return DataUsage({
      for (final MapEntry(:key, :value) in decoded.entries)
        if (value is Map<String, dynamic>)
          key: {
            for (final kind in ConnectionKind.values)
              if (value[kind.name] case final int bytes when bytes > 0)
                kind: bytes,
          },
    });
  }

  static const empty = DataUsage({});

  /// `yyyy-mm` to bytes per connection.
  final Map<String, Map<ConnectionKind, int>> months;

  DataUsage add(String month, ConnectionKind kind, int bytes) {
    if (bytes <= 0) return this;
    final current = months[month] ?? const {};

    return DataUsage({
      ...months,
      month: {...current, kind: (current[kind] ?? 0) + bytes},
    });
  }

  int totalOf(ConnectionKind kind) => months.values.fold(
    0,
    (sum, m) => sum + (m[kind] ?? 0),
  );

  String toJsonString() => jsonEncode({
    for (final MapEntry(:key, :value) in months.entries)
      key: {for (final e in value.entries) e.key.name: e.value},
  });

  @override
  List<Object?> get props => [months];
}

Object? _tryDecode(String s) {
  try {
    return jsonDecode(s);
  } on FormatException {
    return null;
  }
}
